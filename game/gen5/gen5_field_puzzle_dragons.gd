class_name Gen5FieldPuzzleDragons
extends Gen5FieldPuzzle
## Opelucid's Gym in Black 2 and White 2: two dragons whose heads carry the player up, down and across a floor at a time,
## and with the player the trainers who wait on the other one. Beating a floor's trainers opens the way up.

enum Side { LEFT, RIGHT, MIDDLE }
const HEAD: int = 0 ## Of the things: the dragon that the player rides.
const MOVE: int = 4 ## Of its animations: the one for its ways, still outside a move,
const STAND: int = 5 ## and the one with a picture for each state of those.
const PLACES: Array[Vector3] = [Vector3(256, 0, 768), Vector3(256, 0, 256), Vector3(256, 0, 256), Vector3(256, 0, 256), Vector3(256, 0, 256)]
const CURVE_FILES: int = 0x15
const CURVE_ROW: int = 12
const MOVE_ROW: int = 24
const PLATE_ROW: int = 8
const OPEN: Array[int] = [0, 15, 14, 3, 12, 4, 8, 2, 1] ## By state, the ways that it leaves open: a bit each, as [enum Gen4Object.Way] counts them.
const STATES: Array[Array] = [ ## By floor, side and whether its trainers are beaten.
	[[0, 0], [0, 0], [0, 8]], [[6, 6], [5, 5], [2, 1]], [[6, 6], [5, 5], [2, 1]], [[0, 0], [0, 0], [7, 7]],
]
const TRAINERS: Array[Array] = [[381], [382, 383], [384, 385], []]
const BUTTONS: Array[int] = [0x40CF, 0x40D0, 0x40D1] ## Variables of each floor: 1 when its button is to go down, 2 when it has.
const FIRST_OPEN: int = 0x4000 ## Variables that the triggers read.
const FOG := Vector2i(0x7F5F, 7)
const TOP: int = 2 ## The floor below the leader's.
const TOP_CAMERA: int = 0x2A
const SOUND: String = "SEQ_SE_SW_DRGGYM_0%d"


func enter() -> void:
	lay(&"gym_opelucid")
	var frames: Array = kept.get_or_add("frames", [0, 0, 0, 0, 0])
	for index: int in PLACES.size():
		_pose(place(index, PLACES[index]), int(frames[index]))
	var plates: PackedByteArray = table(&"opelucid_plates")
	for at: int in range(0, plates.size(), PLATE_ROW):
		var area := Rect2i(plates[at], plates[at + 1], plates[at + 2], plates[at + 3])
		field.ground.slabs.append({"on": true, "area": area, "height": plates.decode_u32(at + 4), "square": HARD})
	haze = {"offset": FOG.x, "slope": FOG.y, "table": table(&"opelucid_fog")}
	_stand()


func gimmick_reset_opelucid(_values: PackedInt32Array) -> void:
	kept.clear()


func opelucid_gym_refresh_vars(_values: PackedInt32Array) -> void:
	for way: int in 4:
		field.state.set_variable(FIRST_OPEN + way, OPEN[_state()] >> way & 1)


func opelucid_gym_free_heap(_values: PackedInt32Array) -> void:
	pass


func opelucid_gym_create_heap(_values: PackedInt32Array) -> void:
	pass


func _floor() -> int:
	return int(kept.get("floor", 0))


func _side() -> int:
	return int(kept.get("side", Side.MIDDLE))


func _state() -> int:
	var level: int = _floor()
	var beaten: bool = TRAINERS[level].any(func(trainer: int) -> bool: return field.state.trainer_beaten(trainer))
	return STATES[level][_side()][int(beaten and field.state.variable(BUTTONS[level]) == 2)]


func _pose(thing: Gen5Thing, frame: int) -> void:
	for motion: Gen5Thing.Motion in thing.motions:
		motion.rest(frame)


func _stand() -> void:
	things[HEAD].motions[MOVE].on = false
	things[HEAD].motions[STAND].rest(_state())


func opelucid_gym_call_button(values: PackedInt32Array) -> void: ## That floor's goes down.
	field.sound(StringName(SOUND % 7))
	var press: Gen5Thing.Motion = things[HEAD].motions[STAND]
	things[HEAD].motions[MOVE].on = false
	press.start()
	press.at = 9 if values[0] == 0 else 29
	await field.go_on(16 if values[0] == 0 else 20)
	field.state.set_variable(BUTTONS[values[0]], 2)
	_stand()


func opelucid_gym_call_move(values: PackedInt32Array) -> void: ## That way.
	var way: int = values[0]
	var moves: PackedByteArray = table(&"opelucid_moves")
	var row: int = ((_floor() * 3 + _side()) * 4 + way) * MOVE_ROW
	var number: Callable = func(index: int) -> int: return moves.decode_u16(row + index * 2)
	var rides: Array[Ride] = [Ride.new(self, HEAD, number.call(0), body())]
	for index: int in 2:
		if number.call(6 + index * 2) == 1:
			rides.append(Ride.new(self, number.call(1), number.call(2 + index * 2), field.crowd.find(number.call(3 + index * 2)) as Gen5Actor))
	things[HEAD].motions[STAND].on = false
	await _carry(rides, way, number.call(10) == 1)
	var waiting: int = BUTTONS.find_custom(func(button: int) -> bool: return field.state.variable(button) == 1, 1)
	if waiting < 0:
		field.sound(StringName(SOUND % 7))
	else:
		await opelucid_gym_call_button([waiting])
	_arrive(way)
	kept["frames"] = things.map(func(thing: Gen5Thing) -> int: return int(thing.motions[0].at))
	opelucid_gym_refresh_vars([])
	_stand()


func _arrive(way: int) -> void:
	match way:
		Gen4Object.Way.NORTH:
			kept["floor"] = _floor() + 1
		Gen4Object.Way.SOUTH:
			kept["floor"] = _floor() - 1
		_:
			kept["side"] = (Side.LEFT if way == Gen4Object.Way.WEST else Side.RIGHT) if _side() == Side.MIDDLE else Side.MIDDLE


func _carry(rides: Array[Ride], way: int, lands: bool) -> void:
	var climbs: bool = way == Gen4Object.Way.NORTH and _floor() == TOP
	var length: int = rides[0].length()
	var frame: int = 0
	while rides.any(func(ride: Ride) -> bool: return not ride.over()):
		frame += 1
		_sound(frame, length - frame, climbs, lands)
		for ride: Ride in rides:
			ride.go()
		if climbs:
			_look(length - frame)
		elif lands and length - frame == 15:
			shake(2.0, 2)
		await field.passed
	for ride: Ride in rides:
		ride.land()
	while field.sounds(&"effect"):
		await field.passed


func _sound(frame: int, left: int, climbs: bool, lands: bool) -> void:
	var started: Dictionary = {5: 1, 10: 2}
	if started.has(frame):
		field.sound(StringName(SOUND % started[frame]))
	var ends: Dictionary = {12: 5} if lands else {5: 3}
	if climbs:
		ends.merge({90: 3, 70: 4})
	if ends.has(left):
		if ends[left] != 4:
			field.put({"kind": "stop_sounds"})
		field.sound(StringName(SOUND % ends[left]))


func _look(left: int) -> void: ## The last way up is seen from elsewhere.
	if left == 80:
		field.camera.set_setup(TOP_CAMERA)
	elif left == 30:
		field.camera.set_late(true)
		field.camera.set_setup(field.header.camera)


class Ride extends RefCounted: ## Of somebody along a path, with the dragon that goes at its pace.
	var _thing: Gen5Thing
	var _who: Gen5Actor
	var _curve: NdsCurve
	var _from: Vector3
	var _frame: int
	var _first: int
	var _last: int


	func _init(puzzle: Gen5FieldPuzzleDragons, dragon: int, path: int, who: Gen5Actor) -> void:
		var curves: PackedByteArray = puzzle.table(&"opelucid_curves")
		_thing = puzzle.things[dragon]
		_from = PLACES[dragon]
		_who = who
		_curve = NdsCurve.new(puzzle.field.files.member(&"gym_opelucid", CURVE_FILES + curves[path * CURVE_ROW]))
		_first = curves.decode_u32(path * CURVE_ROW + 4)
		_last = curves.decode_u32(path * CURVE_ROW + 8)
		_frame = _first
		if _who != null:
			_who.flies = true


	func length() -> int:
		return absi(_last - _first)


	func over() -> bool:
		return _frame == _last


	func go() -> void:
		if over():
			return
		_frame += signi(_last - _first)
		for index: int in _thing.motions.size():
			if _thing.motions.size() <= STAND or index != STAND:
				_thing.motions[index].rest(_frame)
		if _who != null:
			_who.stand_at(Vector3i((_curve.place_at(_frame) + _from) * Gen4Object.UNIT), false)


	func land() -> void:
		if _who != null:
			_who.flies = false
