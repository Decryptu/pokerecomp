class_name Gen3RegionMap
extends RefCounted # region_map.c's sections: the cells each covers, its name, whether it was visited and which one the player stands on.

enum Kind { NONE, ROUTE, VISITED, UNVISITED, FRONTIER } # `MAPSECTYPE_*`.

const ENGINES: Dictionary = { # `none` is `MAPSEC_NONE`, `origin` the map's first cell on screen and `flags` where the system flags start.
	&"ruby": {"none": 88, "size": Vector2i(28, 15), "origin": Vector2i(1, 2), "flags": 0x800, "dynamic": 87},
	&"emerald": {"none": 213, "size": Vector2i(28, 15), "origin": Vector2i(1, 2), "flags": 0x860, "dynamic": 87},
	&"firered": {"none": 197, "size": Vector2i(22, 15), "origin": Vector2i(4, 4), "flags": 0x800, "dynamic": 196},
}
const FLAG_RUNS: Dictionary = { # `[first section, last, the first one's flag after the system flags]`, for the sections with a visited flag.
	&"ruby": [[0, 15, 0x0F]], &"emerald": [[0, 15, 0x0F]],
	&"firered": [[88, 98, 0x90], [143, 149, 0x9B], [99, 100, 0xA2]],
}
const DUNGEON_FLAG_RUNS: Array[Array] = [[126, 142, 0xA4], [174, 187, 0xB5]]
const FRONTIER: int = 58 # Battle Tower or Frontier, whose landmark flag shows it.
const FRONTIER_FLAG: int = 0x48
const SOUTHERN_ISLAND: int = 73
const SOUTHERN_ISLAND_FLAG: int = 0x49
const EVER_GRANDE: int = 15
const LEAGUE_FLAG: int = 0x54
const NAVEL_ROCK: int = 174
const BIRTH_ISLAND: int = 187
const NAVEL_ROCK_FLAG: int = 0xB5
const CERULEAN_CAVE: int = 141
const LINK_WITH_RUBY_FLAG: int = 0x44
const SEVII_FIRST: int = 143
const SEVII: Array[Array] = [ # `sSeviiMapsecs`.
	[143, 144, 145, 150, 151, 152, 153, 154, 175, 176, 185, 195],
	[146, 147, 155, 156, 157, 158, 159, 160, 161, 162, 174, 177, 178, 181],
	[148, 149, 163, 164, 165, 166, 167, 168, 169, 170, 171, 172, 173, 179, 180, 182, 183, 184, 186, 187, 188, 189, 190, 191, 192, 193, 194],
]
const UNDERGROUND_TYPES: Array[int] = [4, 7] # `MAP_TYPE_UNDERGROUND` and `MAP_TYPE_UNKNOWN`.
const INDOOR: int = 8
const SECRET_BASE: int = 9
const CORRECTED: Dictionary = { # `CorrectSpecialMapSecId_Internal`.
	&"ruby": {50: 39, 51: 41, 52: 42, 53: 43, 54: 14, 69: 43, 66: 12, 79: 49, 59: 19, 76: 27, 65: 37, 85: 46},
	&"emerald": {
		206: 20, 50: 39, 207: 44, 51: 41, 52: 42, 53: 43, 208: 44, 54: 14, 69: 43, 197: 12, 66: 12, 198: 27, 79: 49, 59: 19, 76: 27, 65: 37,
		85: 46, 199: 26, 212: 26, 209: 29, 210: 18, 202: 18, 61: 23,
	},
	&"firered": {},
}
const WEATHER_CAVES: Array[int] = [203, 204]
const WEATHER_LOCATION: int = 0x4037 # `VAR_ABNORMAL_WEATHER_LOCATION`.
const WEATHER_SECTIONS: Array[int] = [29, 29, 30, 30, 31, 31, 33, 33, 20, 20, 40, 40, 42, 42, 44, 44]
const MARINE_CAVE_CELLS: Array[Vector2i] = [
	Vector2i(0, 10), Vector2i(0, 12), Vector2i(24, 3), Vector2i(25, 4), Vector2i(25, 6), Vector2i(25, 7), Vector2i(24, 10), Vector2i(24, 10),
]
const PLACED: Dictionary = { # `GetPlayerPositionOnRegionMap_HandleOverrides`: a section's cell whatever the map.
	136: Vector2i(12, 12), 134: Vector2i(14, 6), 135: Vector2i(4, 14), 140: Vector2i(18, 6), 142: Vector2i(18, 4), 128: Vector2i(14, 9),
	137: Vector2i(2, 3), 133: Vector2i(11, 6), 129: Vector2i(14, 7), 130: Vector2i(12, 6), 187: Vector2i(18, 13), 174: Vector2i(10, 8),
	179: Vector2i(5, 6), 175: Vector2i(2, 3), 176: Vector2i(14, 12), 182: Vector2i(17, 3), 178: Vector2i(17, 11), 184: Vector2i(9, 12),
	188: Vector2i(9, 12), 189: Vector2i(9, 12), 190: Vector2i(9, 12), 191: Vector2i(9, 12), 192: Vector2i(9, 12), 193: Vector2i(9, 12),
	194: Vector2i(9, 12), 180: Vector2i(16, 8), 126: Vector2i(4, 6),
}
const PLACED_MAPS: Dictionary = { # The same by map number, for the gates and entrances of one section.
	129: {30: Vector2i(14, 5)}, 130: {35: Vector2i(15, 6)}, 102: {0: Vector2i(4, 7), 3: Vector2i(4, 5)}, 121: {39: Vector2i(4, 12), 40: Vector2i(4, 13)},
	105: {1: Vector2i(14, 5)}, 106: {0: Vector2i(14, 7)}, 107: {0: Vector2i(13, 6)}, 108: {0: Vector2i(15, 6)},
}
const HEAL_SOUTHERN_ISLAND: int = 21
const HEAL_FRONTIER: int = 22
const HEAL_HOMES: Array[int] = [12, 13] # Littleroot's two houses, by the player's gender.
const HEAL_LEAGUE: int = 20
const HEAL_EVER_GRANDE: int = 11

var engine: StringName
var none: int
var size: Vector2i
var origin: Vector2i # In 8-pixel cells of the screen.
var _data: GameData
var _assets: Gen3Assets
var _names: Array[PackedByteArray] = []


func _init(data: GameData) -> void:
	_data = data
	_assets = data.gen3_assets(&"region_map")
	engine = Gen3FieldInput.ENGINES[data.id]
	var row: Dictionary = ENGINES[engine]
	none = row["none"]
	size = row["size"]
	origin = row["origin"]
	var names: PackedByteArray = _assets.bytes("names")
	var from: int = 0
	while from < names.size():
		var end: int = names.find(Gen3Text.EOS, from) + 1
		if end == 0:
			break
		_names.append(names.slice(from, end))
		from = end


func title(section: int) -> PackedByteArray: # `GetMapName`, empty where there is none.
	return _names[section] if section >= 0 and section < _names.size() else PackedByteArray([Gen3Text.EOS])


func area(section: int) -> Rect2i: # The section's cells, from the map's first.
	if section < 0 or section >= none:
		return Rect2i()
	if engine != &"firered":
		var entries: PackedByteArray = _assets.bytes("entries")
		var at: int = section * 8
		return Rect2i(entries[at], entries[at + 1], entries[at + 2], entries[at + 3]) if at + 8 <= entries.size() else Rect2i()
	var row: int = (section - 88) * 4
	var corners: PackedByteArray = _assets.bytes("corners")
	var sides: PackedByteArray = _assets.bytes("dimensions")
	if row < 0 or row + 4 > corners.size():
		return Rect2i()
	return Rect2i(corners.decode_u16(row), corners.decode_u16(row + 2), sides.decode_u16(row), sides.decode_u16(row + 2))


func section_at(cell: Vector2i, region: int = 0, dungeons: bool = false) -> int: # `GetSelectedMapSection`: Kanto and the Sevii maps keep dungeons on a second layer.
	if not Rect2i(Vector2i.ZERO, size).has_point(cell):
		return none
	var layout: PackedByteArray = _assets.bytes("layout" if region == 0 else "layout_%d" % region)
	var at: int = ((size.y if dungeons else 0) + cell.y) * size.x + cell.x
	return layout[at] if at < layout.size() else none


func part_of(cell: Vector2i) -> int: # `GetPositionOfCursorWithinMapSec`: how many of the section's cells come before this one.
	var section: int = section_at(cell)
	var count: int = 0
	for at: int in cell.y * size.x + cell.x:
		if section_at(Vector2i(at % size.x, at / size.x)) == section:
			count += 1
	return count


func kind(events: Gen3EventData, section: int, dungeon: bool = false) -> int:
	if section == none:
		return Kind.NONE
	for run: Array in DUNGEON_FLAG_RUNS if dungeon else FLAG_RUNS[engine]:
		if section >= int(run[0]) and section <= int(run[1]):
			return Kind.VISITED if _flag(events, int(run[2]) + section - int(run[0])) else Kind.UNVISITED
	if engine != &"firered" and section == FRONTIER:
		return Kind.FRONTIER if _flag(events, FRONTIER_FLAG) else Kind.NONE
	if engine != &"firered" and section == SOUTHERN_ISLAND:
		return Kind.ROUTE if _flag(events, SOUTHERN_ISLAND_FLAG) else Kind.NONE
	return Kind.ROUTE


func hidden(events: Gen3EventData, section: int) -> bool: # The event islands and Cerulean Cave before their flags.
	if engine != &"firered":
		return false
	return (section in [NAVEL_ROCK, BIRTH_ISLAND] and not _flag(events, NAVEL_ROCK_FLAG)) or (section == CERULEAN_CAVE and not _flag(events, LINK_WITH_RUBY_FLAG))


func league_open(events: Gen3EventData) -> bool:
	return _flag(events, LEAGUE_FLAG)


func corrected(events: Gen3EventData, section: int) -> int: # `CorrectSpecialMapSecId`: where the map shows a section that has no cells of its own.
	if engine == &"emerald" and section in WEATHER_CAVES:
		var location: int = events.var_get(WEATHER_LOCATION) - 1
		return WEATHER_SECTIONS[location if location >= 0 and location < WEATHER_SECTIONS.size() else 0]
	return int((CORRECTED[engine] as Dictionary).get(section, section))


func region_of(section: int) -> int: # 0 for Kanto and Hoenn, 1 to 3 for the Sevii maps.
	if engine == &"firered" and section >= SEVII_FIRST:
		for index: int in SEVII.size():
			if section in SEVII[index]:
				return index + 1
	return 0


func place(events: Gen3EventData, map: Array, at: Vector2i, exit: Dictionary = {}) -> Dictionary: # `InitMapBasedOnPlayerLocation`: `section`, `cell`, `region` and `cave`. [param exit] is the escape or dynamic warp, `{map, at}`.
	if map.size() < 2:
		return {"section": none, "cell": Vector2i.ZERO, "region": 0, "cave": false}
	var header: Dictionary = _data.world_map_header(int(map[0]), int(map[1]))
	var section: int = int(header.get("region_map_section", none))
	var type: int = int(header.get("map_type", 0))
	var region: int = region_of(section)
	var fixed: Variant = _placed(section, int(map[1]))
	if fixed != null:
		return {"section": section_at(fixed, region), "cell": fixed, "region": region, "cave": false}
	if type in UNDERGROUND_TYPES or type in [INDOOR, SECRET_BASE]:
		var outside: Dictionary = _outside(exit)
		if outside.is_empty():
			header = {}
			at = Vector2i.ONE
		else:
			header = outside["header"]
			at = outside["at"]
			if type != INDOOR or section == int(ENGINES[engine]["dynamic"]):
				section = int(header.get("region_map_section", section))
	var cell: Vector2i = _cell(events, section, header, at)
	return {
		"section": corrected(events, section) if engine != &"firered" else section_at(cell, region),
		"cell": cell, "region": region, "cave": type in UNDERGROUND_TYPES or type == SECRET_BASE,
	}


func _outside(exit: Dictionary) -> Dictionary:
	var map: Array = exit.get("map", [])
	if map.size() < 2:
		return {}
	return {"header": _data.world_map_header(int(map[0]), int(map[1])), "at": exit.get("at", Vector2i.ZERO)}


func _placed(section: int, number: int) -> Variant:
	if engine != &"firered":
		return null
	return (PLACED_MAPS.get(section, {}) as Dictionary).get(number, PLACED.get(section))


func _cell(events: Gen3EventData, section: int, header: Dictionary, at: Vector2i) -> Vector2i:
	if engine == &"emerald" and section == WEATHER_CAVES[1]:
		var location: int = events.var_get(WEATHER_LOCATION) - 9
		return MARINE_CAVE_CELLS[location if location >= 0 and location < MARINE_CAVE_CELLS.size() else 0]
	var cells: Rect2i = area(section)
	if not cells.has_area():
		return cells.position
	var step := Vector2i(maxi(int(header.get("width", 1)) / cells.size.x, 1), maxi(int(header.get("height", 1)) / cells.size.y, 1))
	var inside: Vector2i = (at / step).clamp(Vector2i.ZERO, cells.size - Vector2i.ONE)
	if engine != &"firered":
		inside = _bent(section, inside, at)
	return cells.position + inside


static func _bent(section: int, inside: Vector2i, at: Vector2i) -> Vector2i: # The routes whose cells do not fill their rectangle.
	match section:
		29:
			return Vector2i(0 if inside.y != 0 else inside.x, inside.y)
		36:
			return Vector2i(int(at.x > 14) + int(at.x > 28) + int(at.x > 54), inside.y)
		41, 51:
			return Vector2i(int(at.x > 32) + int(at.x > 51), int(at.y > 37) + int(at.y > 56))
	return inside


func heal_location(events: Gen3EventData, section: int, part: int = 0) -> int: # `CB_ExitFlyMap`'s choice, 0 where the map has none.
	if engine != &"firered":
		match section:
			SOUTHERN_ISLAND:
				return HEAL_SOUTHERN_ISLAND
			FRONTIER:
				return HEAL_FRONTIER
			0:
				return HEAL_HOMES[clampi(events.gender, 0, 1)]
			EVER_GRANDE:
				return HEAL_LEAGUE if league_open(events) and part == 0 else HEAL_EVER_GRANDE
	var rows: PackedByteArray = _assets.bytes("heal_locations")
	var at: int = (section - (88 if engine == &"firered" else 0)) * 3
	return rows[at + 2] if at >= 0 and at + 2 < rows.size() else 0


func fly_map(section: int) -> Array: # The `[group, number]` Fly lands on where there is no heal location.
	var rows: PackedByteArray = _assets.bytes("heal_locations")
	var at: int = (section - (88 if engine == &"firered" else 0)) * 3
	return [rows[at], rows[at + 1]] if at >= 0 and at + 2 < rows.size() else []


func _flag(events: Gen3EventData, offset: int) -> bool:
	return events.flag_get(int(ENGINES[engine]["flags"]) + offset)
