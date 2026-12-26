class_name NdsModelDict
extends RefCounted

## What every Nintendo DS 3D file is built from: blocks found by their four letters, and
## dictionaries of sixteen letter names (`NNSG3dResDict`) that lead to fixed size records.

const NAME: int = 16

var names := PackedStringArray()
var offsets := PackedInt32Array() ## Where each record starts in the file.


static func block(file: PackedByteArray, magic: String) -> int: ## Where the block with this magic starts, -1 when the file has none.
	if file.size() < 0x14:
		return -1
	for index: int in file.decode_u16(0x0E):
		if 0x14 + index * 4 > file.size():
			break
		var at: int = file.decode_u32(0x10 + index * 4)
		if at + 4 <= file.size() and file.slice(at, at + 4).get_string_from_ascii() == magic:
			return at
	return -1


static func read(file: PackedByteArray, at: int) -> NdsModelDict:
	var out := NdsModelDict.new()
	var count: int = file[at + 1]
	var records: int = at + file.decode_u16(at + 6)
	var size: int = file.decode_u16(records)
	var letters: int = records + file.decode_u16(records + 2)
	for index: int in count:
		out.offsets.append(records + 4 + index * size)
		out.names.append(file.slice(letters + index * NAME, letters + (index + 1) * NAME).get_string_from_ascii())
	return out


func find(name: String) -> int:
	return names.find(name)
