class_name RomZip
extends RefCounted

const LOCAL_HEADER: int = 0x04034b50
const CENTRAL_HEADER: int = 0x02014b50
const DIRECTORY_END: int = 0x06054b50
const ZIP64_LOCATOR: int = 0x07064b50
const END_BYTES: int = 22
const CENTRAL_HEADER_BYTES: int = 46
const MAX_COMMENT_BYTES: int = 65535
const MAX_DIRECTORY_BYTES: int = 8 * 1024 * 1024
const MAX_ENTRIES: int = 2048

var error: String = ""
var entries: PackedStringArray = []
var _sizes: PackedInt64Array = []
var _reader: ZIPReader = ZIPReader.new()


static func matches(path: String) -> bool:
	if path.uri_decode().get_extension().to_lower() == "zip":
		return true
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 4:
		return false
	return file.get_32() in [LOCAL_HEADER, DIRECTORY_END]


static func open(path: String) -> RomZip:
	var archive := RomZip.new()
	archive.error = archive._index(path)
	return archive


func read(index: int, source: String) -> Dictionary:
	var length: int = _sizes[index]
	if length < 0:
		return {"message": "The ZIP archive contains more than one entry with this name."}
	if not RomRegistry.is_known_size(length):
		return RomVerifier.wrong_size(length)
	var bytes: PackedByteArray = _reader.read_file(entries[index])
	if bytes.size() != length:
		return {"message": "Could not read this ZIP entry. It may be damaged or encrypted."}
	return RomFile.verify_bytes(bytes, source)


func cartridge_entries() -> PackedInt32Array:
	var indices: PackedInt32Array = []
	for index: int in entries.size():
		var entry: String = entries[index]
		if not entry.ends_with("/") and not entry.begins_with("__MACOSX/") \
			and not entry.get_file().begins_with("._") \
			and RomRegistry.EXTENSIONS.has(entry.get_extension().to_lower()):
			indices.append(index)
	return indices


func _index(path: String) -> String:
	# ZIPReader allocates the entry's declared size before reading it.
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return "Could not open the ZIP archive."
	var directory: Dictionary = _directory(file)
	if directory.has("error"):
		return directory["error"]
	if not _index_sizes(file, directory) or _reader.open(path) != OK:
		return "Could not read the ZIP archive."
	entries = _reader.get_files()
	if entries.size() != _sizes.size():
		return "Could not read the complete ZIP directory."
	var names: Dictionary[String, int] = {}
	for index: int in entries.size():
		var entry: String = entries[index]
		if names.has(entry):
			_sizes[names[entry]] = -1
			_sizes[index] = -1
		else:
			names[entry] = index
	return ""


static func _directory(file: FileAccess) -> Dictionary:
	var length: int = file.get_length()
	if length < END_BYTES:
		return {"error": "The ZIP archive is incomplete."}
	var tail_start: int = maxi(0, length - END_BYTES - MAX_COMMENT_BYTES - 20)
	file.seek(tail_start)
	var tail: PackedByteArray = file.get_buffer(length - tail_start)
	var end_offset: int = -1
	for offset: int in range(tail.size() - 4, -1, -1):
		var signature: int = tail.decode_u32(offset)
		if signature == ZIP64_LOCATOR:
			return {"error": "Use a standard ZIP archive without ZIP64."}
		if end_offset == -1 and signature == DIRECTORY_END:
			end_offset = offset
	if end_offset < 0 or end_offset + END_BYTES > tail.size() \
		or end_offset + END_BYTES + tail.decode_u16(end_offset + 20) != tail.size():
		return {"error": "Could not read the ZIP archive."}
	return _directory_at(tail, end_offset, tail_start + end_offset)


static func _directory_at(tail: PackedByteArray, offset: int, end: int) -> Dictionary:
	var count: int = tail.decode_u16(offset + 10)
	var size: int = tail.decode_u32(offset + 12)
	var start: int = tail.decode_u32(offset + 16)
	if tail.decode_u32(offset + 4) != 0 or tail.decode_u16(offset + 8) != count:
		return {"error": "Use a ZIP archive without split volumes."}
	if count > MAX_ENTRIES or size > MAX_DIRECTORY_BYTES:
		return {"error": "The ZIP archive contains too many entries or its directory is too large."}
	if start + size != end:
		return {"error": "Could not read the ZIP directory."}
	return {"start": start, "size": size, "count": count}


func _index_sizes(file: FileAccess, directory: Dictionary) -> bool:
	file.seek(directory["start"])
	var data: PackedByteArray = file.get_buffer(directory["size"])
	var offset: int = 0
	for _index: int in int(directory["count"]):
		if offset + CENTRAL_HEADER_BYTES > data.size() \
			or data.decode_u32(offset) != CENTRAL_HEADER:
			return false
		_sizes.append(data.decode_u32(offset + 24))
		offset += CENTRAL_HEADER_BYTES + data.decode_u16(offset + 28) \
			+ data.decode_u16(offset + 30) + data.decode_u16(offset + 32)
	return offset == data.size() and data.size() == directory["size"]
