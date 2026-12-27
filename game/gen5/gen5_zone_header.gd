class_name Gen5ZoneHeader
extends RefCounted

## `ZoneHeader`, 48 bytes a zone: what a zone is made of and what it allows, under the names
## [Gen4MapHeader] gives the same things.

const SIZE: int = 0x30
const NO_ENCOUNTERS: int = 0x1FFF
const NO_BOUNDARY: int = 0xFFFF


static func parse(bytes: PackedByteArray, number: int) -> Dictionary:
	var row: PackedByteArray = bytes.slice(number * SIZE, (number + 1) * SIZE)
	var music: Array[int] = [row.decode_u16(12), row.decode_u16(14), row.decode_u16(16), row.decode_u16(18)] # By season, spring first.
	var wild: int = row.decode_u16(20)
	var place: int = row.decode_u16(26)
	var weather: int = row.decode_u16(28)
	var allowed: int = row.decode_u16(30)
	var boundary: int = row.decode_u16(32)
	return {
		"type": row[0], "actors": row[1], "area": row.decode_u16(2), "matrix": row.decode_u16(4), "scripts": row.decode_u16(6),
		"init_scripts": row.decode_u16(8), "messages": row.decode_u16(10), "music": music, "day_music": music[0], "night_music": music[0],
		"encounters": -1 if wild & NO_ENCOUNTERS == NO_ENCOUNTERS else wild & NO_ENCOUNTERS, "wild_slot": wild >> 13,
		"events": row.decode_u16(22), "parent": row.decode_u16(24), "label": place & 0x3FF, "label_window": place >> 10,
		"weather": weather & 0x3F, "projection": weather >> 6 & 7, "camera": weather >> 9, "transition": allowed & 0x1F, "battle_bg": allowed >> 5 & 0x1F,
		"bike": allowed >> 10 & 1 != 0, "running": allowed >> 11 & 1 != 0, "escape_rope": allowed >> 12 & 1 != 0, "fly": allowed >> 13 & 1 != 0,
		"ride_music": allowed >> 14 & 1 != 0, "entralink": allowed >> 15 & 1 != 0, "boundary": -1 if boundary == NO_BOUNDARY else boundary,
		"icon": row.decode_u16(34) & 0x1FFF, "level_adjust": row.decode_u16(34) >> 13, "fly_to": [row.decode_s32(36), row.decode_s32(40), row.decode_s32(44)],
	}
