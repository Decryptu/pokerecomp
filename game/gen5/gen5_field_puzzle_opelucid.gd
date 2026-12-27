class_name Gen5FieldPuzzleOpelucid
extends Gen5FieldPuzzle
## Black and White's Opelucid Gym (`field_gimmick_rotating_room`): three stone dragons whose two buttons turn them, so
## that their backs lead from one ledge to another.

const ARCHIVE: StringName = &"gym_opelucid"
const DRAGONS: int = 3
const PARTS: int = 5 ## Things of each: the body, two levers and two buttons.
const TAIL: int = 15
const BODIES: int = 36 ## Where they are in the table, after the levers.
const TAIL_PLACE: int = 72
const TURNS: int = 84 ## The animation from a pose to another, 5 more than it is.
const BUTTONS: int = 148
const POSES: Array[int] = [1, 5, 2, 0] ## The animation that ends as each of them stands.
const LEVEL: int = 1 ## The pose that leads nowhere.
const FIRST: Array[Vector3i] = [Vector3i(3, 0, 1), Vector3i(1, 1, 1), Vector3i(2, 1, 0)] ## The pose and levers of each.
const POSE_OF: Array[int] = [0, 2, 3, 1] ## By the levers, the second one's counting double.
const LINES: int = 6
const POSE: String = "poses"
const LEVERS: String = "levers"
const UPSTAIRS: Array[int] = [4, 5, 6, 9] ## People who are not seen from the cellar, no more than the last dragon.
const CELLAR := Vector3(256, 64, 480) ## Beyond, and below.
const RISES: Array[int] = [8, 16, 8, 0, -8, -16, -24, -32]
const SOUND_CLICK: StringName = &"SEQ_SE_FLD_68"

var _table: PackedByteArray
var _lines: PackedByteArray
var _below: bool = false


func enter() -> void:
	_table = table(&"opelucid_dragons")
	_lines = table(&"opelucid_lines")
	lay(ARCHIVE)
	if not kept.has(POSE):
		dragon_gym_reset([])
	for dragon: int in DRAGONS:
		var turned := Basis(Vector3.UP, PI if dragon == 0 else 0.0)
		var first: int = dragon * PARTS
		place(first, spot(_table, BODIES + dragon * 12)).turn = turned
		things[first].motions[POSES[_pose(dragon)]].finish()
		for side: int in 2:
			place(first + 1 + side, spot(_table, dragon * 12)).turn = turned
			things[first + 1 + side].motions[_lever(dragon, side)].finish()
			place(first + 3 + side, spot(_table, BUTTONS + (dragon * 2 + side) * 12))
		_open_lines(dragon)
	place(TAIL, spot(_table, TAIL_PLACE)).play(0, true)
	_below = _is_below()
	_show_upstairs()


func _pose(dragon: int) -> int:
	return int(kept[POSE][dragon])


func _lever(dragon: int, side: int) -> int:
	return int(bit(kept, LEVERS, dragon * 2 + side))


func _open_lines(dragon: int) -> void:
	for index: int in LINES:
		var line: int = _lines.decode_s32(((dragon * 4 + _pose(dragon)) * LINES + index) * 4)
		field.rails.set_open(line, _pose(dragon) != LEVEL and index < 2)


func _is_below() -> bool:
	var at: Vector3 = Vector3(body().position) / Gen4Object.UNIT
	return at.y <= CELLAR.y and at.x >= CELLAR.x and at.z >= CELLAR.z


func _show_upstairs() -> void:
	for index: int in range(TAIL - PARTS, TAIL + 1):
		things[index].shown = not _below
	for id: int in UPSTAIRS:
		var who: Gen4Object = field.crowd.find(id)
		if who != null:
			who.hidden = _below


func step() -> void:
	super()
	if _below != _is_below():
		_below = not _below
		_show_upstairs()


func _do(thing: Gen5Thing, motion: int, begins: StringName, ends: StringName = &"") -> void:
	for other: Gen5Thing.Motion in thing.motions:
		other.on = false
	thing.play(motion)
	field.sound(begins)
	await played(thing, motion)
	field.put({"kind": "stop_sounds"})
	if ends != &"":
		field.sound(ends)


func dragon_gym_reset(_values: PackedInt32Array) -> void: ## The zone's init script comes before [method enter].
	kept[POSE] = FIRST.map(func(row: Vector3i) -> int: return row.x)
	for dragon: int in DRAGONS:
		set_bit(kept, LEVERS, dragon * 2, FIRST[dragon].y == 1)
		set_bit(kept, LEVERS, dragon * 2 + 1, FIRST[dragon].z == 1)


func dragon_gym_button(values: PackedInt32Array) -> void: ## The dragon and its side.
	await _do(things[values[0] * PARTS + 3 + values[1]], 0, SOUND_CLICK)


func dragon_gym_lever(values: PackedInt32Array) -> void:
	var on: int = 1 - _lever(values[0], values[1])
	await _do(things[values[0] * PARTS + 1 + values[1]], on, &"SEQ_SE_FLD_96", &"SEQ_SE_FLD_97")
	set_bit(kept, LEVERS, values[0] * 2 + values[1], on == 1)


func dragon_gym_rotate(values: PackedInt32Array) -> void:
	var dragon: int = values[0]
	var pose: int = POSE_OF[_lever(dragon, 0) + _lever(dragon, 1) * 2]
	var motion: int = _table.decode_s32(TURNS + (_pose(dragon) * 4 + pose) * 4) - 5
	await _do(things[dragon * PARTS], motion, &"SEQ_SE_FLD_69", &"SEQ_SE_FLD_74")
	kept[POSE][dragon] = pose
	_open_lines(dragon)


func dragon_gym_hop(values: PackedInt32Array) -> void: ## Down onto a button, a square to that side.
	var from: Vector3i = body().position
	var step_x: int = 2 * Gen4Object.STEPS[values[0]].x
	field.sound(&"SEQ_SE_DANSA")
	body().flies = true
	for index: int in RISES.size():
		body().stand_at(from + Vector3i(step_x * (index + 1), RISES[index], 0) * Gen4Object.UNIT, false)
		await field.passed
	body().flies = false
	field.sound(SOUND_CLICK)
