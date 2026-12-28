class_name Gen5FieldPuzzleShauntal
extends Gen5FieldPuzzleLeague
## Shauntal's room: blue flames light the way up to her, and once she is met the dark lifts from her books.

const ARCHIVE: StringName = &"gimmick_league_shauntal"
enum Part { ROOM, FIRST_FLAMES, FLAMES, LAMP = 6, WAY, RING, BOOKS }
const PAIRS: int = 4
const NEXT_PAIR := Vector3(0, 40, -40)
const FIRST_PAIR := Vector3(0, 0, -8)
const KINDLES: Array[int] = [0, 1, 2, 3, 4]
const BURNS: Array[int] = [5, 6, 7, 8]
const TURNS: int = 0x21 ## `ACTION_COMMAND_STAY_WALK_8F_DOWN`
const DARK_FRAMES: int = 15
const SOUND: String = "SEQ_SE_SW_SHIKIMI_0%d"


func enter() -> void:
	furnish(ARCHIVE)
	for pair: int in PAIRS:
		things[Part.FLAMES + pair].at = MIDDLE + FIRST_PAIR + NEXT_PAIR * pair
	haze = clear_air() # Once the room has changed its fog is on, but the last of its models takes it off all that is seen.
	if kept.get("changed", false):
		things[Part.ROOM].shown = true
		things[Part.ROOM].motions[5].finish()
		_clear()
		return
	things[Part.WAY].shown = true
	only(Part.ROOM, [0, 1, 2], true)
	only(Part.LAMP, [0, 1], true)
	if not kept.get("opened", false):
		only(Part.RING, [0, 1, 2], true)
		return
	for index: int in PAIRS + 1:
		only(Part.FIRST_FLAMES + index, BURNS, true)


func _sound(which: int) -> void:
	field.sound(StringName(SOUND % which))


func _clear() -> void:
	only(Part.LAMP, [4, 5], true)
	only(Part.BOOKS, [2, 3], true)


func league_call_shauntal_model8_event(_values: PackedInt32Array) -> void:
	kept["opened"] = true
	await come_round(things[Part.RING], 2)
	only(Part.RING, [3, 4, 5])
	_sound(1)


func league_play_shauntal_model(values: PackedInt32Array) -> void:
	_kindle(values[0])


func _kindle(index: int) -> void:
	var flames: Gen5Thing = only(Part.FIRST_FLAMES + index, KINDLES)
	if index == 0:
		only(Part.WAY, [0, 1])
	_sound(4 if index == 0 else 2)
	await played(flames)
	only(Part.FIRST_FLAMES + index, BURNS, true)


func league_call_shauntal_room_change_event(values: PackedInt32Array) -> void:
	await act(BUBBLE, who_waits())
	only(Part.ROOM, [3, 4])
	_sound(3)
	await played(things[Part.ROOM], 3)
	act(TURNS, who_waits())
	only(Part.ROOM, [5, 6, 7])
	_sound(6)
	await field.go_on(values[0])
	await wipe(true)
	await field.go_on(DARK_FRAMES)
	things[Part.BOOKS].shown = true
	kept["changed"] = true
	await wipe(false)


func league_call_shauntal_models6_and9_event(_values: PackedInt32Array) -> void:
	only(Part.LAMP, [2, 3])
	only(Part.BOOKS, [0, 1])
	_sound(5)
	await played(things[Part.LAMP], 2)
	await played(things[Part.BOOKS])
	_clear()
