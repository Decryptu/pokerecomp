class_name NdsCompression
extends RefCounted

## The BIOS LZ77 streams (types 0x10 and 0x11) archives hold, and the backwards
## stream `MIi_UncompressBackward` undoes on the ARM9 binary and its overlays.

const LZ10: int = 0x10
const LZ11: int = 0x11
const HEADER: int = 4
const MIN_RUN: int = 3
const BLZ_FOOTER: int = 8
const MODULE_PARAMS: int = 12 ## `_start_ModuleParams`' trailer, after an ARM9 binary's own footer.


## [param data] unpacked, or as it stands when it is not a whole stream.
static func unpacked(data: PackedByteArray) -> PackedByteArray:
	if data.size() <= HEADER or data[0] != LZ10 and data[0] != LZ11:
		return data
	var size: int = data[1] | data[2] << 8 | data[3] << 16
	var out: PackedByteArray = _lz(data, size, data[0] == LZ11) if size > 0 else PackedByteArray()
	return out if out.size() == size and size > 0 else data


static func _lz(data: PackedByteArray, size: int, extended: bool) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(size)
	var at: int = HEADER
	var to: int = 0
	var end: int = data.size()
	while to < size:
		if at >= end:
			return PackedByteArray()
		var flags: int = data[at]
		at += 1
		for bit: int in 8:
			if to >= size:
				break
			if flags & 0x80 >> bit == 0:
				if at >= end:
					return PackedByteArray()
				out[to] = data[at]
				at += 1
				to += 1
				continue
			if at + 1 >= end:
				return PackedByteArray()
			var length: int = data[at] >> 4
			if not extended:
				length += MIN_RUN
			elif length > 1:
				length += 1
			elif length == 0:
				length = ((data[at] & 0xF) << 4 | data[at + 1] >> 4) + 0x11
				at += 1
			else:
				if at + 3 >= end:
					return PackedByteArray()
				length = ((data[at] & 0xF) << 12 | data[at + 1] << 4 | data[at + 2] >> 4) + 0x111
				at += 2
			if at + 1 >= end:
				return PackedByteArray()
			var from: int = to - ((data[at] & 0xF) << 8 | data[at + 1]) - 1
			at += 2
			if from < 0:
				return PackedByteArray()
			for index: int in mini(length, size - to):
				out[to] = out[from + index]
				to += 1
	return out


## A module unpacked from its end, or as it stands when it carries no footer.
static func module(data: PackedByteArray) -> PackedByteArray:
	for tail: int in [0, MODULE_PARAMS]:
		var end: int = data.size() - tail
		if end < BLZ_FOOTER:
			continue
		var word: int = data.decode_u32(end - BLZ_FOOTER)
		var growth: int = data.decode_u32(end - 4)
		var footer: int = word >> 24
		var packed: int = word & 0xFFFFFF
		if growth > 0 and footer >= BLZ_FOOTER and footer < 0xC and packed <= end and packed > footer:
			var unpacked_module: PackedByteArray = _backward(data.slice(0, end), end - footer, end - packed, growth)
			if not unpacked_module.is_empty():
				return unpacked_module
	return data


static func _backward(out: PackedByteArray, from: int, stop: int, growth: int) -> PackedByteArray:
	var to: int = out.size() + growth
	out.resize(to)
	var limit: int = out.size()
	while from > stop:
		from -= 1
		var flags: int = out[from]
		for bit: int in 8:
			if from <= stop:
				break
			if flags & 0x80 >> bit == 0:
				if to <= 0:
					return PackedByteArray()
				from -= 1
				to -= 1
				out[to] = out[from]
				continue
			if from - 2 < stop:
				return PackedByteArray()
			from -= 2
			var word: int = out.decode_u16(from)
			var back: int = (word & 0xFFF) + MIN_RUN
			var count: int = (word >> 12) + MIN_RUN
			if to < count or to - 1 + back >= limit:
				return PackedByteArray()
			for index: int in count:
				to -= 1
				out[to] = out[to + back]
	return out
