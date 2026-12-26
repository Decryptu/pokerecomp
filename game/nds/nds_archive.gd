class_name NdsArchive
extends RefCounted

## A NARC's members. The three blocks are BTAF (offsets), BTNF (names, unused)
## and GMIF (the bytes themselves).

const MAGIC: int = 0x4352414E ## "NARC"
const HEADER: int = 0x10


static func is_archive(data: PackedByteArray) -> bool:
	return data.size() > HEADER + 12 and data.decode_u32(0) == MAGIC


## `[from, to]` byte pairs into [param data], one per member; empty for no archive.
static func spans(data: PackedByteArray) -> PackedInt32Array:
	var out := PackedInt32Array()
	if not is_archive(data):
		return out
	var count: int = data.decode_u16(HEADER + 8)
	var names: int = HEADER + data.decode_u32(HEADER + 4)
	var base: int = names + data.decode_u32(names + 4) + 8
	out.resize(count * 2)
	for index: int in count * 2:
		out[index] = base + data.decode_u32(HEADER + 12 + index * 4)
		if out[index] > data.size():
			return PackedInt32Array()
	return out


static func members(data: PackedByteArray) -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	var at: PackedInt32Array = spans(data)
	for index: int in range(0, at.size(), 2):
		out.append(data.slice(at[index], at[index + 1]))
	return out
