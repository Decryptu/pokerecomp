class_name Gen4FieldPuzzleEterna
extends Gen4FieldPuzzle
## Platinum's Eterna Gym (`gym_features.c`, `ov5_021F4018.c`): each trainer who is beaten turns the flower clock, whose
## hands are bridges, and two of them stop a fountain. A variable of the story holds how far it is.

const STATE: int = 0x404B ## `VAR_ETERNA_GYM_FLOWER_CLOCK_STATE`
enum { START, FIRST, SECOND, THIRD, LEADER } ## Its values, by who was beaten last.
const HOUR: int = 0 ## Tags.
const MINUTE: int = 1
const LEFT: int = 2
const RIGHT: int = 3
const HANDS: Array[int] = [537, 536]
const HEIGHTS: Array[float] = [12.0, 13.0]
const MIDDLE := Vector2i(11, 13)
const TIMES: Array[Vector2i] = [Vector2i(7, 25), Vector2i(6, 15), Vector2i(9, 15), Vector2i(0, 45), Vector2i(0, 30)]
const CLOCK := Rect2i(5, 7, 13, 13)
const FOUNTAINS := Rect2i(1, 19, 21, 1)
const LEAPS: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(11, 18), Vector2i(6, 13), Vector2i(11, 8), Vector2i(11, 8)] ## Over the hour hand.
const TURN: int = 0x10000
const ONE_MINUTE: int = 1093 ## Of a turn, rounded up as `DEG_TO_IDX(6) + 1`.
const QUARTER: int = 15 ## Minutes, where the angle is exact.
const WATER: int = 111 ## In `fldeff`, with how it runs and how it stops.
const WATER_MOVES: Array[int] = [166, 167]
const WATER_FROM: Dictionary[int, int] = {LEFT: 1, RIGHT: 18}
const WATER_WIDTH: int = 4
const FOUNTAIN_SOUND: StringName = &"SEQ_SE_DP_T_AME"
const DROPPED: int = 12 ## `EternaGym_Text_FountainWaterLevelDropped`
const HANDS_SOUND: StringName = &"SEQ_SE_PL_TOKEI21"

var _shut: PackedByteArray ## For each state the clock's squares.
var _wet: PackedByteArray ## And the fountains' row.
var _time := Vector2i.ZERO
var _hour_creeps: bool = false ## The hour hand goes on with the minutes.
var _drying: int = -1


func enter() -> void:
	_shut = Gen4Tables.of(field.data.gen4_files(), &"eterna_clock_walls")
	_wet = Gen4Tables.of(field.data.gen4_files(), &"eterna_fountain_walls")
	kept["clock"] = _state()
	_time = TIMES[_state()]
	for hand: int in [HOUR, MINUTE]:
		field.props.add(hand, HANDS[hand], Vector3(MIDDLE.x * 16 + 8, HEIGHTS[hand], MIDDLE.y * 16 + 8))
	_set_hands()
	if _state() < THIRD:
		_run_water(LEFT)
	if _state() < SECOND:
		_run_water(RIGHT)


func _state() -> int:
	return field.state.variable(STATE)


func _run_water(side: int) -> void: ## `ov5_021F4098`
	for x: int in range(WATER_FROM[side], WATER_FROM[side] + WATER_WIDTH):
		var y: int = field.ground.height(0, Gen4FieldGround.centre(x), Gen4FieldGround.centre(FOUNTAINS.position.y))
		field.props.add_effect(side, WATER, PackedInt32Array(WATER_MOVES), Vector3(x * 16 + 8, y / float(Gen4Object.UNIT), FOUNTAINS.position.y * 16 + 8))
	field.props.play(side, 0, &"", 0)


func stops(x: int, z: int, _height: int) -> int:
	var at := Vector2i(x, z)
	var shut: bool = CLOCK.has_point(at) and _shut[(_state() * CLOCK.size.y + z - CLOCK.position.y) * CLOCK.size.x + x - CLOCK.position.x] != 0
	shut = shut or FOUNTAINS.has_point(at) and _wet[_state() * FOUNTAINS.size.x + x - FOUNTAINS.position.x] != 0
	return SHUT if shut else UNSAID


func jumps(x: int, z: int, way: int) -> bool: ## `EternaGym_IsHourHandJumpTile`
	var across: bool = way == Gen4Object.Way.WEST or way == Gen4Object.Way.EAST
	return LEAPS[_state()] == Vector2i(x, z) and across == (_state() == SECOND)


func step() -> void:
	if _drying >= 0 and field.props.finished(_drying):
		field.props.take_away(_drying)
		_drying = -1


func work(_which: int = 0) -> void: ## `EternaGym_AdvanceClockState`
	if _state() >= LEADER:
		return
	field.state.set_variable(STATE, _state() + 1)
	kept["clock"] = _state()
	var home := Vector2i(field.player.body.tile.x, field.player.body.tile.z)
	var eye: Gen4Object = field.crowd.add_marker(home.x, home.y, field.map)
	eye.flies = true
	var across_first: bool = _across_first(home, MIDDLE)
	await _look_to(eye, MIDDLE, across_first)
	await field.wait(8)
	field.sound(HANDS_SOUND)
	while not _turn_hands():
		await field.ticked
	field.put({"kind": "stop_sound", "id": HANDS_SOUND})
	field.sound(&"SEQ_SE_DP_PIRORIRO2")
	await field.wait(8)
	if _state() == SECOND or _state() == THIRD:
		var fountain: Vector2i = await _stop_water(eye)
		across_first = _across_first(fountain, home)
	else:
		across_first = not across_first
	await field.ticked
	await _look_to(eye, home, across_first)
	await field.ticked
	field.crowd.drop_marker()


func _stop_water(eye: Gen4Object) -> Vector2i:
	var side: int = RIGHT if _state() == SECOND else LEFT
	var at := Vector2i(20 if side == RIGHT else 2, FOUNTAINS.position.y)
	await field.ticked
	await _look_to(eye, Vector2i(MIDDLE.x, at.y), false)
	await _look_to(eye, at, true)
	await field.wait(4)
	field.props.play(side, 1)
	_drying = side
	field.sound(FOUNTAIN_SOUND)
	await field.wait(60)
	field.put({"kind": "stop_sound", "id": FOUNTAIN_SOUND})
	await field.ask({"kind": "notice", "text": field.line(int(field.header["messages"]), DROPPED)})
	return at


static func _across_first(from: Vector2i, to: Vector2i) -> bool:
	return absi(to.x - from.x) < absi(to.y - from.y)


func _look_to(eye: Gen4Object, to: Vector2i, across_first: bool) -> void: ## `EternaGym_MoveCamera`
	while true:
		if eye.ready():
			var left := Vector2i(to.x - eye.tile.x, to.y - eye.tile.z)
			if left == Vector2i.ZERO:
				return
			var across: bool = left.x != 0 and (across_first or left.y == 0)
			var way: int = Gen4Object.STEPS.find(Vector2i(signi(left.x), 0) if across else Vector2i(0, signi(left.y)))
			eye.order(Gen4ObjectAction.WALK + way)
		await field.ticked


func _turn_hands() -> bool: ## Two minutes a frame; whether they are there.
	var to: Vector2i = TIMES[_state()]
	if _state() == LEADER and _time.x == to.x and _time.y > to.y:
		_time.x = 11
	var there: bool = _add_minutes(to)
	if _state() == LEADER:
		_time.x = to.x
	if _time.x != to.x:
		_hour_creeps = true
	elif _time.y <= to.y or _state() == LEADER:
		_hour_creeps = false
	_set_hands()
	return there


func _add_minutes(to: Vector2i) -> bool: ## `EternaGym_UpdateClockHandTimes`
	if _time == to:
		return true
	var before: int = _time.y
	_time.y += 2
	if _time.y >= 60:
		_time = Vector2i((_time.x + 1) % 12, _time.y - 60)
	if _time.x == to.x:
		var past_hour: bool = before > _time.y and before < to.y + 60 and _time.y > to.y
		if past_hour or before <= _time.y and before < to.y and _time.y > to.y:
			_time.y = to.y
	return _time == to


func _set_hands() -> void: ## `EternaGym_UpdateClockHandPositions`
	var minute: int = _angle(_time.y) - TURN / 4
	var hour: int = _angle(_time.x * 5) + TURN / 2
	if _hour_creeps:
		hour += 5 * ONE_MINUTE / 60 * _time.y
	field.props.turn(HOUR, Vector3(0, posmod(-hour, TURN), 0))
	field.props.turn(MINUTE, Vector3(0, posmod(-minute, TURN), 0))


static func _angle(minutes: int) -> int:
	return minutes / QUARTER * TURN / 4 if minutes % QUARTER == 0 else minutes * ONE_MINUTE
