class_name Gen3Warp
extends RefCounted

const VIRIDIAN_FOREST := Vector2i(1, 0)
const ESCAPE: String = "escape"

var destination: Dictionary = {}
var location: Dictionary = {}
var last: Dictionary = {}
var dynamic: Dictionary = {}
var dive: Dictionary = {}
var hole: Dictionary = {}
var escape: Dictionary = {}


static func record(group: int, number: int, id: int, x: int = -1, y: int = -1) -> Dictionary:
	return {"group": _s8(group), "number": _s8(number), "warp_id": _s8(id), "x": _s8(x), "y": _s8(y)}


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
