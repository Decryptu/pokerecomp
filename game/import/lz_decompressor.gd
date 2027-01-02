class_name Gen2Lz
extends RefCounted

## Generation 2's LZ: commands to $FF, a 3-bit opcode and a length, opcode 7
## the long form. A back-reference may overlap the bytes being written.

enum Op {
	LITERAL,
	ITERATE,
	ALTERNATE,
	ZERO,
	REPEAT,
	FLIPPED,
	REVERSED,
	LONG,
}

const TERMINATOR: int = 0xFF
const MAX_SHORT_LENGTH: int = 32
const LONG_OFFSET_MASK: int = 0x80

## No Gen 2 graphic decompresses to anything near this. It only bounds the
## damage when a bad offset points at data that happens to decode forever.
const MAX_OUTPUT: int = 0x4000

## Set when the last decompression ran off the end of the data, hit an
## impossible back-reference, or overran [constant MAX_OUTPUT].
var failed: bool = false

## Bytes of compressed input the last successful decompression consumed,
## including the terminator.
var consumed: int = 0

static var _reversed_bits: PackedByteArray = PackedByteArray()

var _pos: int = 0
var _written: int = 0


## Decompresses the stream starting at [param offset]. Returns the decompressed
## bytes, or an empty array on failure; check [member failed] to tell that
## apart from a legitimately empty stream.
func decompress(data: PackedByteArray, offset: int) -> PackedByteArray:
	failed = false
	consumed = 0

	var out: PackedByteArray = PackedByteArray()
	out.resize(MAX_OUTPUT)
	_pos = offset
	_written = 0
	var size: int = data.size()

	while true:
		if _pos < 0 or _pos >= size:
			return _fail()

		var command: int = data[_pos]
		_pos += 1
		if command == TERMINATOR:
			consumed = _pos - offset
			out.resize(_written)
			return out

		var op: int = command >> 5
		var length: int = (command & 0x1F) + 1
		if op == Op.LONG:
			if _pos >= size:
				return _fail()
			op = (command >> 2) & 0x07
			if op == Op.LONG:
				return _fail()
			length = (((command & 0x03) << 8) | data[_pos]) + 1
			_pos += 1

		if _written + length > MAX_OUTPUT:
			return _fail()

		var ok: bool = _back_reference(data, out, op, length) \
			if op >= Op.REPEAT else _inline_bytes(data, out, op, length)
		if not ok:
			return _fail()

	return out


## Literal, iterate, alternate and zero. False for a stream that ends inside one.
func _inline_bytes(data: PackedByteArray, out: PackedByteArray, op: int, length: int) -> bool:
	var size: int = data.size()
	match op:
		Op.LITERAL:
			if _pos + length > size:
				return false
			for i: int in length:
				out[_written + i] = data[_pos + i]
			_pos += length
			_written += length
			return true
		Op.ITERATE:
			if _pos >= size:
				return false
			var value: int = data[_pos]
			for i: int in length:
				out[_written + i] = value
			_pos += 1
			_written += length
			return true
		Op.ALTERNATE:
			if _pos + 2 > size:
				return false
			var first: int = data[_pos]
			var second: int = data[_pos + 1]
			for i: int in length:
				out[_written + i] = second if i & 1 else first
			_pos += 2
			_written += length
			return true
		Op.ZERO:
			_written += length
			return true
	return false


## Repeat, flipped and reversed. False when the stream or the source runs out.
func _back_reference(data: PackedByteArray, out: PackedByteArray, op: int, length: int) -> bool:
	var size: int = data.size()
	if _pos >= size:
		return false
	var source: int = 0
	var high: int = data[_pos]
	_pos += 1
	if high & LONG_OFFSET_MASK:
		source = _written - (high & 0x7F) - 1
	else:
		if _pos >= size:
			return false
		source = (high << 8) | data[_pos]
		_pos += 1
	if source < 0 or source >= _written:
		return false
	var table: PackedByteArray = _bit_reversal_table() if op == Op.FLIPPED else PackedByteArray()
	for i: int in length:
		var from: int = source - i if op == Op.REVERSED else source + i
		if from < 0 or from >= _written:
			return false
		var value: int = out[from]
		out[_written] = table[value] if op == Op.FLIPPED else value
		_written += 1
	return true


func _fail() -> PackedByteArray:
	failed = true
	consumed = 0
	return PackedByteArray()


static func _bit_reversal_table() -> PackedByteArray:
	if not _reversed_bits.is_empty():
		return _reversed_bits

	var table: PackedByteArray = PackedByteArray()
	table.resize(256)
	for value: int in 256:
		var flipped: int = 0
		for bit: int in 8:
			if value & (1 << bit):
				flipped |= 1 << (7 - bit)
		table[value] = flipped
	_reversed_bits = table
	return _reversed_bits
