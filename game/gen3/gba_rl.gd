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
	out.resize(size)
	var at: int = offset + 4
	var to: int = 0
	while to < size:
		if at + 1 >= data.size():
			return PackedByteArray()
		var flag: int = data[at]
		var count: int = flag & 0x7F
		if flag & 0x80 != 0:
			var end: int = mini(to + count + 3, size)
			var value: int = data[at + 1]
			while to < end:
				out[to] = value
				to += 1
			at += 2
		else:
			var length: int = count + 1
			if at + 1 + length > data.size():
				return PackedByteArray()
			var end: int = mini(to + length, size)
			var src: int = at + 1
			while to < end:
				out[to] = data[src]
				to += 1
				src += 1
			at += 1 + length
	return out
