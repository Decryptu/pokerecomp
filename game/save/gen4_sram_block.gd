class_name Gen4SramBlock
extends Gen3SramBlock
## [Gen3SramBlock] with the sixteen-bit letters of a Nintendo DS game.


func text(row: Dictionary, name: String, at: int, length: int) -> void: ## A name of [param length] codes, its end marker among them. One that has not changed keeps what follows its end.
	var written: String = Gen4Text.decode(bytes.slice(at, at + length * 2))
	if not writing:
		row[name] = written
	elif String(row.get(name, written)) != written:
		var codes: PackedByteArray = Gen4Text.encode(String(row[name]))
		for index: int in length:
			put(at + index * 2, 2, codes.decode_u16(index * 2) if index * 2 < codes.size() and index < length - 1 else Gen4Text.EOS)


func fields(row: Dictionary, table: Dictionary, base: int) -> void: ## `{name: [offset, size]}`; a name the row lacks leaves its bytes.
	for name: String in table:
		if not writing or row.has(name):
			number(row, name, base + int(table[name][0]), table[name][1])


func packed(row: Dictionary, table: Dictionary, base: int) -> void: ## `{name: [shift, width]}` in one 16-bit word.
	for name: String in table:
		if not writing or row.has(name):
			bits(row, name, base, table[name][0], table[name][1], 2)
