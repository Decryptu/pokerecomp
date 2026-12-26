class_name Gen4MapHeader
extends RefCounted

## `sMapHeaders`, 24 bytes a map, in each family's own packing, as one record: which archive member
## holds the map's matrix, area, scripts, texts, events and wild Pokémon, and what it allows.

const SIZE: int = 24
const NO_ENCOUNTERS: int = 0xFFFF
const HEARTGOLD_NO_ENCOUNTERS: int = 0xFF
const SPEAR_PILLAR: Vector2i = Vector2i(22, 23) ## Its matrix in Diamond, and the one that Pearl's code takes for it.


static func parse(id: StringName, bytes: PackedByteArray, number: int) -> Dictionary:
	var row: PackedByteArray = bytes.slice(number * SIZE, (number + 1) * SIZE)
	match Gen4Layout.family(id):
		&"heartgold":
			return _heartgold(row)
		&"platinum":
			return _sinnoh(row, row[18], row[19], row.decode_u16(22) & 0x7F, row.decode_u16(22) >> 7 & 0x1F)
	var out: Dictionary = _sinnoh(row, row.decode_u16(18), 0, row[22], row[23] & 0xF)
	if id == RomRegistry.PEARL and out.matrix == SPEAR_PILLAR.x:
		out.matrix = SPEAR_PILLAR.y
	return out


static func _sinnoh(row: PackedByteArray, label: int, window: int, type: int, backdrop: int) -> Dictionary:
	var allowed: int = row[23] >> 4
	var wild: int = row.decode_u16(14)
	return {
		"area": row[0], "models": row[1], "matrix": row.decode_u16(2), "scripts": row.decode_u16(4), "init_scripts": row.decode_u16(6),
		"messages": row.decode_u16(8), "day_music": row.decode_u16(10), "night_music": row.decode_u16(12), "encounters": -1 if wild == NO_ENCOUNTERS else wild,
		"events": row.decode_u16(16), "label": label, "label_window": window, "weather": row[20], "camera": row[21], "type": type, "battle_bg": backdrop,
		"bike": allowed & 1 != 0, "running": allowed & 2 != 0, "escape_rope": allowed & 4 != 0, "fly": allowed & 8 != 0,
	}


static func _heartgold(row: PackedByteArray) -> Dictionary:
	var place: int = row.decode_u16(2)
	var word: int = row.decode_u32(20)
	return {
		"encounters": -1 if row[0] == HEARTGOLD_NO_ENCOUNTERS else row[0], "area": row[1], "models": place & 0xF, "world_x": place >> 4 & 0x3F, "world_y": place >> 10,
		"matrix": row.decode_u16(4), "scripts": row.decode_u16(6), "init_scripts": row.decode_u16(8), "messages": row.decode_u16(10),
		"day_music": row.decode_u16(12), "night_music": row.decode_u16(14), "events": row.decode_u16(16), "label": row[18], "label_window": row[19] & 0xF,
		"mom_call": row[19] >> 4, "kanto": word & 1 != 0, "weather": word >> 1 & 0x7F, "type": word >> 8 & 0xF, "camera": word >> 12 & 0x3F,
		"follow": word >> 18 & 3, "battle_bg": word >> 20 & 0x1F, "bike": word >> 25 & 1 != 0, "running": word >> 26 & 1 != 0,
		"escape_rope": word >> 27 & 1 != 0, "fly": word >> 28 & 1 != 0, "calls_out": word >> 29 & 1 != 0, "calls_in": word >> 30 & 1 != 0, "radio": word >> 31 & 1 != 0,
	}
