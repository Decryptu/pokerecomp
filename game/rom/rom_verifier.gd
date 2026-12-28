class_name RomVerifier
extends RefCounted

## Identifies a user-supplied dump by SHA-1 against [RomRegistry].

enum Status {
	OK,
	NOT_FOUND,
	WRONG_SIZE,
	UNKNOWN_ROM,
}

## Read in chunks so a dump is never held in memory just to be hashed.
const CHUNK_SIZE: int = 65536


static func sha1_of_file(path: String) -> String:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""

	var context := HashingContext.new()
	if context.start(HashingContext.HASH_SHA1) != OK:
		return ""

	var remaining: int = file.get_length()
	while remaining > 0:
		var chunk: PackedByteArray = file.get_buffer(mini(CHUNK_SIZE, remaining))
		if chunk.is_empty():
			return ""
		context.update(chunk)
		remaining -= chunk.size()

	return context.finish().hex_encode()


## Identifies a candidate ROM.
## Returns { status, sha1, id, title, revision, message }. Callers should look
## at [code]status[/code]; [code]message[/code] is a ready-to-show string.
static func identify(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return _refusal(Status.NOT_FOUND, "No file at %s" % path)
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _refusal(Status.NOT_FOUND, "Could not open %s." % path)
	var size: int = file.get_length()
	file.close()
	if not RomRegistry.is_known_size(size):
		return wrong_size(size)
	return _identify_hash(sha1_of_file(path))


static func identify_bytes(bytes: PackedByteArray) -> Dictionary:
	if not RomRegistry.is_known_size(bytes.size()):
		return wrong_size(bytes.size())
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA1)
	context.update(bytes)
	return _identify_hash(context.finish().hex_encode())


static func wrong_size(size: int) -> Dictionary:
	return _refusal(Status.WRONG_SIZE, "The file size (%d bytes) does not match a supported dump." % size)


static func _refusal(status: Status, message: String, sha1: String = "") -> Dictionary:
	return {
		"status": status, "sha1": sha1, "id": &"", "title": "", "revision": "", "message": message,
	}


static func _identify_hash(sha1: String) -> Dictionary:
	var row: Dictionary = RomRegistry.lookup(sha1)
	if row.is_empty():
		return _refusal(Status.UNKNOWN_ROM, "Unrecognised ROM (sha1 %s). pokerecomp supports %s." % [
			sha1, RomRegistry.titles_of(RomRegistry.offered(false)),
		], sha1)
	return {
		"status": Status.OK, "sha1": sha1, "id": row["id"], "title": row["title"],
		"revision": row["revision"], "message": "%s (%s)" % [row["title"], row["revision"]],
	}


static func is_valid(path: String) -> bool:
	return identify(path)["status"] == Status.OK


## The files in [param dir_path] with a dump's extension, sorted.
static func candidates_in(dir_path: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return out
	dir.list_dir_begin()
	var name: String = dir.get_next()
	while name != "":
		if not dir.current_is_dir() and RomRegistry.EXTENSIONS.has(name.get_extension().to_lower()):
			out.append("%s/%s" % [dir_path, name])
		name = dir.get_next()
	dir.list_dir_end()
	out.sort()
	return out
