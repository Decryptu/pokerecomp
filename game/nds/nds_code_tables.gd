class_name NdsCodeTables
extends RefCounted

## Constant tables that lie in a cartridge's code. A set is `{table: {game: [module, RAM address,
## bytes, first word]}}`: the word is what [method verify] finds there on the right dump.

const PREFIX: String = "table/" ## The import copies each into the pack as `table/<name>`.


static func of(files: Gen4Files, name: StringName) -> PackedByteArray: ## An imported table.
	return files.member(StringName(PREFIX + String(name)))


static func has(rows: Dictionary, id: StringName, name: StringName) -> bool:
	return rows.has(name) and (rows[name] as Dictionary).has(id)


static func read(rows: Dictionary, rom: NdsRom, name: StringName) -> PackedByteArray:
	var row: Array = rows[name][rom.rom.id]
	return rom.at(int(row[0]), int(row[1]), int(row[2]))


static func verify(rows: Dictionary, rom: NdsRom) -> String: ## The first table that is not where its row says, or "".
	for name: StringName in rows:
		if not has(rows, rom.rom.id, name):
			continue
		var bytes: PackedByteArray = read(rows, rom, name)
		bytes.resize(maxi(bytes.size(), 4))
		if bytes.decode_u32(0) != int(rows[name][rom.rom.id][3]):
			return String(name)
	return ""


static func pack(rows: Dictionary, rom: NdsRom, writer: Gen4Files.Writer) -> void:
	for name: StringName in rows:
		if has(rows, rom.rom.id, name):
			writer.add(StringName(PREFIX + String(name)), [read(rows, rom, name)])
