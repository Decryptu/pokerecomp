class_name Gen4Files
extends RefCounted

## The cartridge's own files as the import packed them: `files.bin` holds every archive member
## one after another, `files.idx` where each lies, `files.json` which run of them an archive is.
## A member is read from disk when asked for, so nothing the game is not showing stays in memory.

const BLOB: String = "files.bin"
const INDEX: String = "files.idx"
const NAMES: String = "files.json"
const ROW: int = 3 ## Offset, stored length, unpacked length.
const WORTH: float = 0.95 ## A member zstd barely shortens is stored as it is.


class Writer extends RefCounted:
	var directory: String
	var names: Dictionary = {}
	var index := PackedInt32Array()
	var _blob: FileAccess

	func _init(into: String) -> void:
		directory = into
		_blob = FileAccess.open("%s/%s" % [into, BLOB], FileAccess.WRITE)

	func add(name: StringName, members: Array[PackedByteArray]) -> void:
		if _blob == null:
			return
		names[name] = [index.size() / ROW, members.size()]
		for member: PackedByteArray in members:
			var packed: PackedByteArray = member.compress(FileAccess.COMPRESSION_ZSTD) if member.size() > 64 else member
			var kept: PackedByteArray = packed if packed.size() < member.size() * WORTH else member
			index.append_array(PackedInt32Array([_blob.get_position(), kept.size(), member.size()]))
			_blob.store_buffer(kept)

	func finish() -> bool:
		if _blob == null or _blob.get_error() != OK:
			return false
		_blob.close()
		return RomCache.write_json("%s/%s" % [directory, NAMES], names) \
				and RomCache.write_indices("%s/%s" % [directory, INDEX], index.to_byte_array())


var _names: Dictionary = {}
var _index: PackedInt32Array
var _blob: FileAccess
var _lock := Mutex.new() ## Maps load on a worker thread.
var added: Array[int] = [] ## The species mods add, by [NdsAdded].
var _replaced: Dictionary = {}


static func open(directory: String) -> Gen4Files:
	var out := Gen4Files.new()
	var names: Variant = RomCache.read_json("%s/%s" % [directory, NAMES])
	out._names = names if names is Dictionary else {}
	out._index = RomCache.read_indices("%s/%s" % [directory, INDEX]).to_int32_array()
	out._blob = FileAccess.open("%s/%s" % [directory, BLOB], FileAccess.READ)
	return out


## For tests: archives already in memory.
static func from_members(archives: Dictionary) -> Gen4Files:
	var out := Gen4Files.new()
	for name: StringName in archives:
		out._names[String(name)] = [out._index.size() / ROW, (archives[name] as Array).size()]
		for index: int in (archives[name] as Array).size():
			out._index.append_array([0, 0, 0])
			out._replaced[[name, index]] = archives[name][index]
	return out


func is_open() -> bool:
	return _blob != null or not _replaced.is_empty()


func names() -> Array:
	return _names.keys()


func has(archive: StringName) -> bool:
	return _names.has(String(archive))


func count(archive: StringName) -> int:
	return int(_names[String(archive)][1]) if has(archive) else 0


func replace(archive: StringName, index: int, with: Variant) -> void: ## A mod's version of one member: its bytes, or what makes them out of these files when it is first read.
	_replaced[[archive, index]] = with


func holds(archive: StringName, index: int) -> bool:
	return index >= 0 and index < count(archive) or _replaced.has([archive, index])


func _made(name: Array) -> PackedByteArray:
	_lock.lock()
	if _replaced[name] is Callable:
		_replaced[name] = (_replaced[name] as Callable).call(self)
	_lock.unlock()
	return _replaced[name]


## A member's bytes; empty when the archive or the member is missing.
func member(archive: StringName, index: int = 0) -> PackedByteArray:
	if _replaced.has([archive, index]):
		return _made([archive, index])
	if index < 0 or index >= count(archive) or _blob == null:
		return PackedByteArray()
	var row: int = (int(_names[String(archive)][0]) + index) * ROW
	if _index[row + 2] == 0:
		return PackedByteArray()
	_lock.lock()
	_blob.seek(_index[row])
	var stored: PackedByteArray = _blob.get_buffer(_index[row + 1])
	_lock.unlock()
	return stored if stored.size() == _index[row + 2] else stored.decompress(_index[row + 2], FileAccess.COMPRESSION_ZSTD)


## [method member] with the cartridge's own LZ77 undone.
func unpacked(archive: StringName, index: int = 0) -> PackedByteArray:
	return NdsCompression.unpacked(member(archive, index))
