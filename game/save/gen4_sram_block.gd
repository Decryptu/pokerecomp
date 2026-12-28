class_name Gen4SramBlock
extends Gen3SramBlock
## [Gen3SramBlock] with the sixteen-bit letters of a Nintendo DS game.

const EPOCH: int = 946684800 ## The year 2000, from which its clock counts.


func text(row: Dictionary, name: String, at: int, length: int) -> void: ## A name of [param length] codes, its end marker among them. One that has not changed keeps what follows its end.
	var written: String = _said(bytes.slice(at, at + length * 2))
	if not writing:
		row[name] = written
	elif String(row.get(name, written)) != written:
		var codes: PackedByteArray = _spelled(String(row[name]), length)
		for index: int in codes.size():
			bytes[at + index] = codes[index]


func _said(codes: PackedByteArray) -> String:
	return Gen4Text.decode(codes)


func _spelled(words: String, length: int) -> PackedByteArray:
	var codes: PackedByteArray = Gen4Text.encode(words)
	var out := PackedByteArray()
	out.resize(length * 2)
	for index: int in length:
		out.encode_u16(index * 2, codes.decode_u16(index * 2) if index * 2 < codes.size() and index < length - 1 else Gen4Text.EOS)
	return out


func fields(row: Dictionary, table: Dictionary, base: int) -> void: ## `{name: [offset, size]}`; a name the row lacks leaves its bytes.
	for name: String in table:
		if not writing or row.has(name):
			number(row, name, base + int(table[name][0]), table[name][1])


func packed(row: Dictionary, table: Dictionary, base: int) -> void: ## `{name: [shift, width]}` in one 16-bit word.
	for name: String in table:
		if not writing or row.has(name):
			bits(row, name, base, table[name][0], table[name][1], 2)


func day(row: Dictionary, name: String, at: int, parts: int, before: int = 0) -> void: ## `[year - before, month, day, hour, minute]`, or [param parts] of them; the same keeps its seconds.
	var seconds: int = bytes.decode_s64(at)
	var date: Dictionary = Time.get_datetime_dict_from_unix_time(seconds + EPOCH)
	var known: Array = [int(date["year"]) - before, date["month"], date["day"], date["hour"], date["minute"]].slice(0, parts) if seconds > 0 else []
	if not writing:
		if not known.is_empty():
			row[name] = known
		return
	var wanted: Array = row.get(name, known).map(func(part: float) -> int: return int(part))
	if wanted.is_empty():
		bytes.encode_s64(at, 0)
	elif wanted != known.slice(0, wanted.size()):
		var clock: Array = wanted + [0, 0]
		bytes.encode_s64(at, Time.get_unix_time_from_datetime_dict(
			{"year": before + clock[0], "month": clock[1], "day": clock[2], "hour": clock[3], "minute": clock[4], "second": 0}) - EPOCH)


func drawing(row: Dictionary, name: String, at: int, size: int) -> void: ## A picture, in the letters of base 64.
	if not writing:
		row[name] = Marshalls.raw_to_base64(bytes.slice(at, at + size))
		return
	var drawn: PackedByteArray = Marshalls.base64_to_raw(String(row.get(name, "")))
	for index: int in size if drawn.size() == size else 0:
		bytes[at + index] = drawn[index]


func letters(extra: Dictionary, game: StringName, from: int) -> void: ## Those of the PC's mailbox.
	var kept: Array = extra.get("mailbox", []) if writing else []
	for slot: int in Gen4Mail.SLOTS:
		var at: int = from + slot * Gen4Mail.SIZE
		if not writing:
			kept.append(Gen4Mail.keep(game, bytes.slice(at, at + Gen4Mail.SIZE)))
		elif slot < kept.size():
			var raw: PackedByteArray = Gen4Mail.raw_of(game, String(kept[slot]))
			for index: int in raw.size():
				bytes[at + index] = raw[index]
	if not writing:
		extra["mailbox"] = kept
