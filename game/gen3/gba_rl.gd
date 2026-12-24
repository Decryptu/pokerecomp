class_name GbaRl
extends RefCounted # The BIOS's run-length packing: a flag byte, then one byte to repeat or that many to copy.

const HEADER: int = 0x30


static func decompress(data: PackedByteArray, offset: int, limit: int = 0x8000) -> PackedByteArray:
	if offset < 0 or offset + 4 > data.size() or data[offset] != HEADER:
		return PackedByteArray()
	var size: int = data.decode_u32(offset) >> 8
	if size <= 0 or size > limit:
		return PackedByteArray()
	var out := PackedByteArray()
	var at: int = offset + 4
	while out.size() < size:
		if at + 1 >= data.size():
			return PackedByteArray()
		var flag: int = data[at]
		var count: int = flag & 0x7F
		if flag & 0x80 != 0:
			var run := PackedByteArray()
			run.resize(count + 3)
			run.fill(data[at + 1])
			out.append_array(run)
			at += 2
		else:
			out.append_array(data.slice(at + 1, at + count + 2))
			at += count + 2
	return out.slice(0, size)
