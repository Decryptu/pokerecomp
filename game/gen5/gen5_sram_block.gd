class_name Gen5SramBlock
extends Gen4SramBlock
## [Gen4SramBlock] with Unova's letters.


func _said(codes: PackedByteArray) -> String:
	return Gen5Text.name_from(codes)


func _spelled(words: String, length: int) -> PackedByteArray:
	return Gen5Text.name_bytes(words, length)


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


func large(at: int) -> int: ## Of 64 bits.
	return bytes.decode_s64(at)


func raw(from: int, size: int) -> PackedByteArray:
	return bytes.slice(from, from + size)


func put_raw(at: int, what: PackedByteArray) -> void:
	for index: int in what.size():
		bytes[at + index] = what[index]
