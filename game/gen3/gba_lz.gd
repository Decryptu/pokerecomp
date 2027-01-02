class_name GbaLz
extends RefCounted

## BIOS LZ77 (0x10): high flags first; final references finish past size, as pokeruby's tilesets.mk -overflow reproduces.
static func decompress(data: PackedByteArray, offset: int, limit: int = 0x8000) -> PackedByteArray:
	if offset < 0 or offset + 4 > data.size() or data[offset] != 0x10:
		return PackedByteArray()
	var size: int = data[offset + 1] | data[offset + 2] << 8 | data[offset + 3] << 16
	if size <= 0 or size > limit:
		return PackedByteArray()
	var out := PackedByteArray()
	out.resize(mini(size + 18, limit))
	var to: int = 0
	var at: int = offset + 4
	var end: int = data.size()
	while to < size:
		if at >= end:
			return PackedByteArray()
		var flags: int = data[at]
		at += 1
		for bit: int in range(7, -1, -1):
			if to >= size:
				out.resize(to)
				return out
			if at >= end:
				return PackedByteArray()
			if flags & (1 << bit) == 0:
				out[to] = data[at]
				to += 1
				at += 1
			else:
				if at + 2 > end:
					return PackedByteArray()
				var length: int = (data[at] >> 4) + 3
				var distance: int = ((data[at] & 15) << 8 | data[at + 1]) + 1
				at += 2
				if distance > to or to + length > limit:
					return PackedByteArray()
				for copied: int in length:
					out[to] = out[to - distance]
					to += 1
	out.resize(to)
	return out
