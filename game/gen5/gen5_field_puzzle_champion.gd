class_name Gen5FieldPuzzleChampion
extends Gen5FieldPuzzleLeague
## The Champion's room: the light in which it becomes another when the Champion speaks, and the way that opens behind
## when they are beaten.

const ARCHIVE: StringName = &"gimmick_league_champion"
const PLACE := Vector3(256, 0, 768)
const CAMERA: int = 43
enum Part { FLOOR, NEW_FLOOR, WALLS, NEW_WALLS, LIGHT }
const HIDES_AT: float = 8.0
const QUAKE_AFTER: int = 149
const QUAKE_TIMES: int = 22


func enter() -> void:
	furnish(ARCHIVE, PLACE)
	things[Part.FLOOR].shown = true
	only(Part.WALLS, [0], true)
	only(Part.NEW_WALLS, [0], true).shown = false
	if kept.get("changed", false):
		_swap()
		things[Part.LIGHT].shown = true
		things[Part.LIGHT].rest(true)
	if kept.get("open", false):
		only(Part.NEW_WALLS, [1, 2]).shown = kept.get("changed", false)
		things[Part.NEW_WALLS].motions[1].paused = true
		things[Part.NEW_WALLS].motions[2].paused = true


func _swap() -> void:
	for part: Part in [Part.FLOOR, Part.WALLS]:
		things[part].shown = false
		things[part + 1].shown = true
	field.camera.set_setup(CAMERA)


func league_call_champion_change_event(_values: PackedInt32Array) -> void:
	only(Part.LIGHT, [0, 1])
	while things[Part.LIGHT].motions[0].at < HIDES_AT:
		await field.passed
	things[Part.NEW_WALLS].motions[0].at = things[Part.WALLS].motions[0].at
	kept["changed"] = true
	_swap()


func league_call_champion_open_event(_values: PackedInt32Array) -> void:
	only(Part.NEW_WALLS, [1, 2])
	only(Part.NEW_FLOOR, [0, 1])
	quake(1, QUAKE_TIMES, QUAKE_AFTER)


func league_set_champion_room_open(_values: PackedInt32Array) -> void:
	kept["open"] = true


func league_hide_champion_actor_shadow(values: PackedInt32Array) -> void:
	_shade(values[0], false)


func league_show_champion_actor_shadow(values: PackedInt32Array) -> void:
	_shade(values[0], true)


func _shade(who: int, on: bool) -> void:
	var actor: Gen5Actor = field.crowd.find(who) as Gen5Actor
	actor.shadeless = not on
	actor.no_shadow = not on
