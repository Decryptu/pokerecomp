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
	if HEADER + 12 + count * 8 > data.size():
		return out
	var names: int = HEADER + data.decode_u32(HEADER + 4)
	if names < HEADER + 12 or names + 8 > data.size():
		return out
	var base: int = names + data.decode_u32(names + 4) + 8
	if base < names + 8 or base > data.size():
		return out
	out.resize(count * 2)
	for index: int in count:
		var from: int = base + data.decode_u32(HEADER + 12 + index * 8)
		var to: int = base + data.decode_u32(HEADER + 16 + index * 8)
		if from < base or to < from or to > data.size():
			return PackedInt32Array()
		out[index * 2] = from
		out[index * 2 + 1] = to
	return out


static func members(data: PackedByteArray) -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	var at: PackedInt32Array = spans(data)
	for index: int in range(0, at.size(), 2):
		out.append(data.slice(at[index], at[index + 1]))
	return out
