class_name Gen5SramBlock
extends Gen4SramBlock
## [Gen4SramBlock] with Unova's letters.


func _said(codes: PackedByteArray) -> String:
	return Gen5Text.name_from(codes)


func _spelled(words: String, length: int) -> PackedByteArray:
	return Gen5Text.name_bytes(words, length)


func read(at: int, length: int) -> String:
	return _said(bytes.slice(at, at + length * 2))


func listed(row: Dictionary, name: String, at: int, count: int, size: int = 1) -> void: ## [method numbers] of a row with a text key for each that is not 0.
	var kept: Dictionary = row.get_or_add(name, {})
	for index: int in count:
		if writing:
			put(at + index * size, size, int(kept.get(str(index), 0)))
		elif peek(at + index * size, size) != 0:
			kept[str(index)] = peek(at + index * size, size)


func marks(row: Dictionary, name: String, at: int, count: int) -> void: ## A list of the numbers whose bit is set.
	var kept: Array = row.get_or_add(name, [])
	for index: int in count:
		var here: int = at + (index >> 3)
		var mask: int = 1 << (index & 7)
		if writing:
			bytes[here] = bytes[here] & ~mask | (mask if index in kept else 0)
		elif bytes[here] & mask != 0:
			kept.append(index)


func truth(row: Dictionary, name: String, at: int, shift: int = 0, width: int = 8) -> void: ## Of a field with room for more than one bit, which keeps its number while it stays true.
	var held: bool = peek(at, 4) >> shift & (1 << width) - 1 != 0
	if not writing:
		row[name] = held
	elif bool(row.get(name, false)) != held:
		bits({name: int(not held)}, name, at, shift, width)


func opened(size: int, hidden_from: int = 0) -> Gen5SramBlock: ## The first [param size] bytes, which a sum and a number behind them hide; empty when they do not hold.
	var out := Gen5SramBlock.new(data, bytes.slice(0, size), writing)
	Gen4MonCodec.crypt(out.bytes, hidden_from, size, _key(size))
	if _sum(out.bytes, hidden_from) != peek(size, 2):
		out.bytes.fill(0)
	return out


func hide(plain: Gen5SramBlock, hidden_from: int = 0) -> void:
	var size: int = plain.bytes.size()
	put(size, 2, _sum(plain.bytes, hidden_from))
	put(size + 2, 2, maxi(peek(size + 2, 2), 1))
	var out: PackedByteArray = plain.bytes.duplicate()
	Gen4MonCodec.crypt(out, hidden_from, size, _key(size))
	put_raw(0, out)


func _key(at: int) -> int:
	return peek(at, 2) + (peek(at + 2, 2) << 16) & 0xFFFFFFFF


static func _sum(from: PackedByteArray, at: int) -> int:
	var out: int = 0
	for index: int in range(at, from.size()):
		out += from[index]
	return out & 0xFFFF


func large(at: int) -> int: ## Of 64 bits.
	return bytes.decode_s64(at)


func put_large(at: int, value: int) -> void:
	bytes.encode_s64(at, value)


func raw(from: int, size: int) -> PackedByteArray:
	return bytes.slice(from, from + size)


func put_raw(at: int, what: PackedByteArray) -> void:
	for index: int in what.size():
		bytes[at + index] = what[index]
