class_name Gen4FieldPuzzleSunyshore
extends Gen4FieldPuzzle
## The Sunyshore Gym (`gym_features.c`): each button turns all the gears of its room, whose arms are bridges.

const GEAR: int = 8 ## Bytes of a row: the model, the square, how it stands.
const QUARTER: int = 0x4000 ## Of a turn, in 65536ths.
const STEP: int = 0x400 ## A frame.
const TURNS: Array[int] = [1, -1, 2] ## Quarters, by button.
const DOORS: Array[int] = [14, 21, 25] ## The row of each room's lower door: coming in there finds the gears at 0.
const BEGINS: Array[int] = [2, 1, 0]
const NOISE: StringName = &"SEQ_SE_DP_GAGAGA"
## Where each state's list of walls begins in the room's table, and how long they are.
const LISTS: Dictionary[StringName, Array] = {
	&"platinum": [[8, 24, 16, 0], [24, 0, 12, 36], [0, 16, 32, 48]],
	&"diamond": [[24, 16, 0, 8], [24, 36, 0, 12], [16, 32, 0, 48]],
}
const LENGTHS: Array[int] = [6, 11, 14]

var _gears: PackedByteArray
var _shut: Dictionary[Vector2i, bool] = {}


func begin(how: int) -> void:
	kept["room"] = how
	kept["turned"] = 0 if field.features.entrance.y == DOORS[how] else BEGINS[how]


func enter() -> void:
	_gears = _table("sunyshore_gears_%d")
	for gear: int in _gears.size() / GEAR:
		var row: int = gear * GEAR
		var upright: bool = _is_upright(gear)
		var at := Vector3(_gears[row + 4] * 16 + 8, _gears[row + 5] * 16 + (8 if upright else 0), _gears[row + 6] * 16 + 8)
		field.props.add(gear, _gears.decode_u32(row), at, _angles(gear, int(kept["turned"]) * QUARTER))
	_shut_squares()


func _table(name: String) -> PackedByteArray:
	return Gen4Tables.of(field.data.gen4_files(), StringName(name % (int(kept["room"]) + 1)))


func _is_upright(gear: int) -> bool:
	return _gears[gear * GEAR + 7] & 8 != 0


func _angles(gear: int, turned: int) -> Vector3: ## `SunyshoreGym_SetGearRotation`
	var how: int = _gears[gear * GEAR + 7]
	var angle: int = (how & 3) * QUARTER + (-turned if how & 4 != 0 else turned)
	return Vector3(angle, 0, 0) if _is_upright(gear) else Vector3(0, angle, 0)


func _shut_squares() -> void:
	_shut.clear()
	var room: int = int(kept["room"])
	var walls: PackedByteArray = _table("sunyshore_walls_%d")
	var list: PackedByteArray = _table("sunyshore_shut_%d")
	var from: int = LISTS[field.family][room][int(kept["turned"])]
	for index: int in list.slice(from, from + LENGTHS[room]):
		for x: int in walls[index * 4 + 2]:
			for z: int in walls[index * 4 + 3]:
				_shut[Vector2i(walls[index * 4] + x, walls[index * 4 + 1] + z)] = true


func stops(x: int, z: int, _height: int) -> int:
	return SHUT if _shut.has(Vector2i(x, z)) else UNSAID


func work(which: int = 0) -> void: ## `SunyshoreGym_PressButton`
	var from: int = int(kept["turned"]) * QUARTER
	kept["turned"] = posmod(int(kept["turned"]) + TURNS[which], 4)
	_shut_squares()
	field.sound(NOISE)
	for turned: int in range(STEP, absi(TURNS[which]) * QUARTER + 1, STEP):
		await field.ticked
		for gear: int in _gears.size() / GEAR:
			field.props.turn(gear, _angles(gear, from + turned * signi(TURNS[which])))
	await field.ticked
