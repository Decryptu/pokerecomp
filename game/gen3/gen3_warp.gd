class_name Gen3Warp
extends RefCounted

const VIRIDIAN_FOREST := Vector2i(1, 0)
const ESCAPE: String = "escape"
const TELEPORT_MOVE: String = "teleport_move"
const MOSSDEEP_GYM: Array[String] = ["mossdeep_gym", "warpmossdeepgym"] # DoMossdeepGymWarp, by its tile and its script command.
const HEAL_LOCATIONS: Dictionary = { # heal_location.c::GetHealLocation: one-based rows of sHealLocations.
	&"ruby": [
		Vector4i(1, 1, 4, 2), Vector4i(1, 3, 4, 2), Vector4i(0, 0, 20, 17), Vector4i(0, 1, 19, 20),
		Vector4i(0, 2, 22, 6), Vector4i(0, 3, 16, 39), Vector4i(0, 4, 5, 7), Vector4i(0, 5, 24, 15),
		Vector4i(0, 6, 28, 17), Vector4i(0, 7, 43, 32), Vector4i(0, 8, 27, 49), Vector4i(0, 9, 5, 9),
		Vector4i(0, 9, 14, 9), Vector4i(0, 10, 6, 17), Vector4i(0, 11, 2, 11), Vector4i(0, 12, 9, 7),
		Vector4i(0, 13, 14, 8), Vector4i(0, 14, 16, 4), Vector4i(0, 15, 8, 16), Vector4i(0, 8, 18, 6),
		Vector4i(26, 4, 14, 9), Vector4i(26, 9, 15, 20),
	],
	&"emerald": [
		Vector4i(1, 1, 4, 2), Vector4i(1, 3, 4, 2), Vector4i(0, 0, 20, 17), Vector4i(0, 1, 19, 20),
		Vector4i(0, 2, 22, 6), Vector4i(0, 3, 16, 39), Vector4i(0, 4, 5, 7), Vector4i(0, 5, 24, 15),
		Vector4i(0, 6, 28, 17), Vector4i(0, 7, 43, 32), Vector4i(0, 8, 27, 49), Vector4i(0, 9, 5, 9),
		Vector4i(0, 9, 14, 9), Vector4i(0, 10, 6, 17), Vector4i(0, 11, 2, 11), Vector4i(0, 12, 9, 7),
		Vector4i(0, 13, 14, 8), Vector4i(0, 14, 16, 4), Vector4i(0, 15, 8, 16), Vector4i(0, 8, 18, 6),
		Vector4i(26, 9, 15, 20), Vector4i(26, 14, 3, 52),
	],
	&"firered": [
		Vector4i(3, 0, 6, 8), Vector4i(3, 1, 26, 27), Vector4i(3, 2, 17, 26), Vector4i(3, 3, 22, 20),
		Vector4i(3, 4, 6, 6), Vector4i(3, 5, 15, 7), Vector4i(3, 6, 48, 12), Vector4i(3, 7, 25, 32),
		Vector4i(3, 8, 14, 12), Vector4i(3, 9, 11, 7), Vector4i(3, 10, 24, 39), Vector4i(3, 22, 12, 6),
		Vector4i(3, 28, 13, 21), Vector4i(3, 12, 14, 6), Vector4i(3, 13, 21, 8), Vector4i(3, 14, 14, 28),
		Vector4i(3, 15, 18, 21), Vector4i(3, 16, 18, 7), Vector4i(3, 17, 12, 4), Vector4i(3, 18, 11, 12),
	],
}

var destination: Dictionary = {}
var location: Dictionary = {}
var last: Dictionary = {}
var dynamic: Dictionary = {}
var dive: Dictionary = {}
var hole: Dictionary = {}
var escape: Dictionary = {}


static func record(group: int, number: int, id: int, x: int = -1, y: int = -1) -> Dictionary:
	return {"group": _s8(group), "number": _s8(number), "warp_id": _s8(id), "x": _s8(x), "y": _s8(y)}


static func heal_location(game: StringName, id: int) -> Dictionary:
	var rows: Array = HEAL_LOCATIONS[Gen3FieldInput.ENGINES[game]]
	id &= 0xFF
	if id == 0 or id > rows.size():
		return {}
	var row: Vector4i = rows[id - 1]
	return record(row.x, row.y, -1, row.z, row.w)


static func heal_id(game: StringName, target: Dictionary) -> int: # [method heal_location]'s id for [param target], 0 for none.
	for id: int in range(1, HEAL_LOCATIONS[Gen3FieldInput.ENGINES[game]].size() + 1):
		if heal_location(game, id) == target:
			return id
	return 0


static func _s8(value: int) -> int: # overworld.c::SetWarpData takes signed bytes, including script coordinates.
	return ((value & 0xFF) ^ 0x80) - 0x80


func from_event(data: GameData, group: int, number: int, id: int, at: Vector2i,
		facing: int = Gen3ObjectEvents.Direction.NONE) -> bool: # field_control_avatar.c::SetupWarp.
	var rows: Array = data.world_map_events(group, number).get("warps", [])
	if id < 0 or id >= rows.size():
		return false
	var row: Dictionary = rows[id]
	if int(row["number"]) == 0x7F:
		destination = dynamic.duplicate()
		return not destination.is_empty()
	var target: Dictionary = data.world_map_header(int(row["group"]), int(row["number"]))
	if target.is_empty():
		return false
	destination = record(int(row["group"]), int(row["number"]), int(row["warp_id"]))
	_update_escape(data, Vector2i(group, number), at, facing, target)
	var exits: Array = target.get("events", {}).get("warps", [])
	var target_id: int = int(row["warp_id"])
	if target_id >= 0 and target_id < exits.size() and int(exits[target_id]["number"]) == 0x7F:
		dynamic = record(group, number, id, at.x, at.y)
	return true


func _update_escape(data: GameData, source: Vector2i, at: Vector2i, facing: int, target: Dictionary) -> void:
	var from_type: int = int(data.world_map_header(source.x, source.y).get("map_type", 0))
	var to_type: int = int(target.get("map_type", 0))
	var outdoors: Array[int] = Gen3ObjectEvents.OUTDOOR_MAP_TYPES
	if from_type not in outdoors or to_type in outdoors:
		return
	var frlg: bool = data.id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN]
	if frlg and source == VIRIDIAN_FOREST: # FRLG's UpdateEscapeWarp keeps the route used to enter the forest.
		return
	var south := int(not frlg or facing != Gen3ObjectEvents.Direction.SOUTH)
	escape = record(source.x, source.y, -1, at.x, at.y + south)


static func allows_escape(game: StringName, header: Dictionary) -> bool:
	if game in [RomRegistry.RUBY, RomRegistry.SAPPHIRE]:
		return int(header.get("map_type", 0)) == Gen3FieldInput.MAP_TYPE_UNDERGROUND
	return bool(header.get("allow_escaping", false))


func has_escape_destination(data: GameData) -> bool:
	return not escape.is_empty() and not data.world_map_header(escape["group"], escape["number"]).is_empty()


func position(data: GameData) -> Vector2i: # overworld.c::SetPlayerCoordsFromWarp prefers a valid warp id to coordinates.
	var group: int = int(destination["group"])
	var number: int = int(destination["number"])
	var rows: Array = data.world_map_events(group, number).get("warps", [])
	var id: int = int(destination["warp_id"])
	if id >= 0 and id < rows.size():
		return Vector2i(int(rows[id]["x"]), int(rows[id]["y"]))
	if int(destination["x"]) >= 0 and int(destination["y"]) >= 0:
		return Vector2i(int(destination["x"]), int(destination["y"]))
	var header: Dictionary = data.world_map_header(group, number)
	return Vector2i(int(header["width"]) / 2, int(header["height"]) / 2)


func fall_destination(at: Vector2i) -> Dictionary: # overworld.c::SetWarpDestinationToFixedHoleWarp.
	if hole.is_empty() or hole == record(-1, -1, -1):
		return last.duplicate()
	return record(int(hole["group"]), int(hole["number"]), -1, at.x, at.y)


func commit() -> void: # overworld.c::ApplyCurrentWarp.
	last = location.duplicate()
	location = destination.duplicate()
	dive = {}
	hole = {}
