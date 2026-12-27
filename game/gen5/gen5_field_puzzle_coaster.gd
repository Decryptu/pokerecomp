class_name Gen5FieldPuzzleCoaster
extends Gen5FieldPuzzle
## The rides of Nimbasa City, which are the gym of Black and White: four cars that go round by themselves, each on the
## one of its two paths that its lever chose, and that take the player along from the squares where they stop.

const ARCHIVE: StringName = &"roller_coaster"
const CARS: int = 4
const FIRST_LEVER: int = 4 ## Things, then the pieces of track they turn.
const FIRST_TRACK: int = 8
const LEVER_SPOTS: Array[int] = [11, 13, 8, 4] ## In the table's places.
const CURVES: int = 16 ## Where they are in it: the members, the squares and the places.
const DOCKS: int = 48
const DOCK_COUNT: int = 9
const SPOTS: int = 120
const STOPS: int = 336
const NOWHERE: int = -1
const SWITCH_FRAMES: Array[int] = [13, 105, 93, 70] ## Up to here a lever still changes the path at once.
const WAITS: int = 90
const HALF_OPEN: int = 15
const LEVERS: String = "levers"
const SEEN: String = "seen"
const FRAMES: String = "frames"
const SCRIPTS: Dictionary[StringName, Array] = { ## Boarded, arrived, then the three of a car nobody may ride yet.
	Gen5Layout.FIRST: [13, 14, 15, 7, 8], Gen5Layout.SECOND: [10, 11, 12, 6, 7],
}
const LOCKED: Dictionary[int, int] = {1: 0, 2: 1} ## Cars, and their bit of [constant SEEN].
const ROLLS: StringName = &"SEQ_SE_FLD_25"
const RIDES: StringName = &"SEQ_SE_FLD_76"
const SOUND_BAR: StringName = &"SEQ_SE_FLD_22"
const SOUND_LEVER: StringName = &"SEQ_SE_FLD_24"
const HEARD: Dictionary[int, Dictionary] = { ## By path and frame: all goes quiet, and what is heard then.
	2: {191: &"SEQ_SE_FLD_26", 235: &"", 255: &"SEQ_SE_FLD_27"}, 3: {264: &"SEQ_SE_FLD_26", 305: &"", 328: &"SEQ_SE_FLD_27"},
	4: {177: &"SEQ_SE_FLD_67"}, 5: {182: &"SEQ_SE_FLD_67"},
}
const SOUND_OUT: StringName = &"SEQ_SE_FLD_27" ## Of those the one that silences nothing.
const NEAR: float = 96.0
const SPEEDS: Array[int] = [32, 24, 16, 8] ## Units a frame, and how loud a car is then for its rider and for others.
const LOUD_INSIDE: Array[int] = [127, 90, 60, 30]
const LOUD_OUTSIDE: Array[int] = [127, 120, 90, 60]

var _table: PackedByteArray
var _paths := PackedInt32Array([0, 0, 0, 0]) ## Of each car, two to a car.
var _parked := PackedInt32Array([NOWHERE, NOWHERE, NOWHERE, NOWHERE]) ## The square it waits at.
var _waits := PackedInt32Array([0, 0, 0, 0])
var _late := PackedByteArray([0, 0, 0, 0]) ## Its lever was moved too late for this round.
var _joints: Array[NdsModelJoints] = [] ## How each path goes.
var _held: int = NOWHERE ## The car that waits for the player.
var _taken: int = NOWHERE ## The one they ride, or look at.
var _riding: bool = false
var _curves: Dictionary[int, NdsCurve] = {}
var _volume: int = 0


func enter() -> void:
	_table = table(&"coaster")
	lay(ARCHIVE)
	var frames: Array = kept.get_or_add(FRAMES, [0, 0, 0, 0])
	for car: int in CARS:
		var on: int = int(bit(kept, LEVERS, car))
		_paths[car] = car * 2 + on
		place(car, spot(_table, SPOTS + car * 12)).motions[0].rest()
		_motion(car).start(true)
		_motion(car).at = float(frames[car])
		place(FIRST_LEVER + car, spot(_table, SPOTS + LEVER_SPOTS[car] * 12)).motions[on].finish()
		place(FIRST_TRACK + car, things[car].at).motions[on].finish()
	for path: int in CARS * 2:
		var file: Array = things[0].motions[path + 1].file
		_joints.append(NdsModelJoints.parse(field.files.member(file[0], file[1]), file[2]))


func leave() -> void:
	hush(ROLLS)


func _motion(car: int) -> Gen5Thing.Motion:
	return things[car].motions[_paths[car] + 1]


func _stop_of(path: int, frame: int) -> int: ## The square where a car on that path waits at that frame.
	for end: int in 2:
		if _table.decode_s32(STOPS + (path * 2 + end) * 4) == frame * Gen4Object.UNIT:
			return _table.decode_s8(path * 2 + end)
	return NOWHERE


func _dock(index: int) -> Vector2i:
	return Vector2i(_table.decode_u16(DOCKS + index * 4), _table.decode_u16(DOCKS + index * 4 + 2))


func step() -> void:
	for car: int in CARS:
		if _late[car] != 0 and int(_motion(car).at) == 0:
			_change_path(car)
			_late[car] = 0
		_run(car)
	if _riding:
		_carry()
	else:
		_tell_near()
	super()
	for car: int in CARS:
		kept[FRAMES][car] = int(_motion(car).at)


func _run(car: int) -> void:
	if _waits[car] != 0:
		_waits[car] -= int(_held != car)
		if _waits[car] == 0:
			_set_off(car)
			if car == _taken:
				_hear_ride()
		return
	var stop: int = _stop_of(_paths[car], int(_motion(car).at))
	if stop == NOWHERE:
		return
	_motion(car).paused = true
	if car == _taken:
		_be_quiet()
	_waits[car] = WAITS
	_parked[car] = stop


func _set_off(car: int) -> void:
	_motion(car).paused = false
	_waits[car] = 0
	_parked[car] = NOWHERE


func _let_go() -> void: ## The car sets off with the next step, or it would still find itself at its stop.
	_waits[_taken] = 1
	_parked[_taken] = NOWHERE
	_held = NOWHERE


func _hear_ride() -> void:
	field.sound(RIDES)
	hum(ROLLS, 127)


func _be_quiet() -> void:
	hush(ROLLS)
	field.put({"kind": "stop_sounds"})


func _change_path(car: int) -> void: ## To the one its lever shows, at the same point of it.
	var old: Gen5Thing.Motion = _motion(car)
	_paths[car] = car * 2 + int(bit(kept, LEVERS, car))
	var new: Gen5Thing.Motion = _motion(car)
	if new == old:
		return
	new.start(true)
	new.at = old.at
	new.paused = old.paused
	old.on = false


func _speed(car: int) -> float: ## Units that it goes in this frame.
	var motion: Gen5Thing.Motion = _motion(car)
	var next: int = int(motion.at) + 1
	return _joints[_paths[car]].shift(0, int(motion.at)).distance_to(_joints[_paths[car]].shift(0, 0 if next >= motion.frames - 1 else next))


static func _loudness(speed: float, levels: Array[int]) -> int:
	for index: int in SPEEDS.size():
		if speed >= SPEEDS[index]:
			return levels[index]
	return 0


func _tell_near() -> void: ## The nearest car is heard.
	var at: Vector3 = where(body())
	var nearest: int = 0
	var least: float = INF
	for car: int in CARS:
		var away: float = at.distance_to(things[car].at + _joints[_paths[car]].shift(0, int(_motion(car).at)))
		if away < least:
			least = away
			nearest = car
	var volume: int = _loudness(_speed(nearest), LOUD_OUTSIDE) if least < NEAR else 0
	if volume != _volume:
		_volume = volume
		swell(ROLLS, volume)


func _carry() -> void:
	var path: int = _paths[_taken]
	if not _curves.has(path):
		_curves[path] = NdsCurve.new(field.files.member(ARCHIVE, _table.decode_u32(CURVES + path * 4)))
	var frame: int = int(_motion(_taken).at)
	body().stand_at(Vector3i((things[_taken].at + _curves[path].place_at(frame)) * Gen4Object.UNIT), false)
	if _waits[_taken] == 0 and HEARD.has(path) and HEARD[path].has(frame):
		if HEARD[path][frame] != SOUND_OUT:
			_be_quiet()
		if HEARD[path][frame] != &"":
			field.sound(HEARD[path][frame])
	field.put({"kind": "adjust_sound", "id": RIDES, "volume": _loudness(_speed(_taken), LOUD_INSIDE)})


func gimmick_set_nimbasa_flags(values: PackedInt32Array) -> void: ## Which locked cars were opened on an earlier visit.
	for index: int in 2:
		if values[index] != 0:
			set_bit(kept, SEEN, index)


func roller_coaster_set_car_intro_seen(values: PackedInt32Array) -> void:
	if LOCKED.has(values[0]):
		set_bit(kept, SEEN, LOCKED[values[0]])


func roller_coaster_ambience_start(_values: PackedInt32Array) -> void:
	hum(ROLLS, _volume)


func roller_coaster_call_switch(values: PackedInt32Array) -> void:
	var car: int = values[0]
	var on: int = int(not bit(kept, LEVERS, car))
	for thing: Gen5Thing in [things[FIRST_LEVER + car], things[FIRST_TRACK + car]] as Array[Gen5Thing]:
		thing.motions[1 - on].on = false
		thing.play(on)
	field.sound(SOUND_LEVER)
	await played(things[FIRST_LEVER + car], on)
	await played(things[FIRST_TRACK + car], on)
	set_bit(kept, LEVERS, car, on == 1)
	if _motion(car).at <= SWITCH_FRAMES[car]:
		_change_path(car)
	else:
		_late[car] = 1 - _late[car]


func on_push(way: int) -> bool:
	if way != Gen4Object.Way.NORTH:
		return false
	var car: int = _parked.find(_dock_at(Vector2i(body().tile.x, body().tile.z)))
	if car < 0:
		return false
	_taken = car
	_held = car
	_motion(car).paused = true
	field.run_task(_be_refused if LOCKED.has(car) and not bit(kept, SEEN, LOCKED[car]) else _ride)
	return true


func _dock_at(square: Vector2i) -> int:
	for index: int in DOCK_COUNT:
		if _dock(index) == square:
			return index
	return DOCK_COUNT


func _script(which: int) -> int:
	return SCRIPTS[field.family][which]


## The bar goes up, a script brings the player in or out, and it comes down again.
func _open_bar(script: int, half_way: Callable = Callable()) -> void:
	var bar: Gen5Thing.Motion = things[_taken].motions[0]
	bar.start()
	field.sound(SOUND_BAR)
	while bar.at < HALF_OPEN:
		await field.passed
	bar.paused = true
	if half_way.is_valid():
		half_way.call()
	await field.host.within(_script(script))
	bar.paused = false
	field.sound(SOUND_BAR)
	while bar.going():
		await field.passed
	bar.paused = true


func _be_refused() -> void:
	await field.host.within(_script(2))
	await _open_bar(3)
	_let_go()
	_taken = NOWHERE
	await field.host.within(_script(4))


func _ride() -> void: ## Round and round, until the button down is held at a stop.
	await _open_bar(0)
	body().hidden = true
	_let_go()
	_riding = true
	while _parked[_taken] == NOWHERE or not field.pad.down(PokeButton.DOWN):
		await field.passed
	_held = _taken
	_motion(_taken).paused = true
	body().face(Gen4Object.Way.SOUTH)
	body().hidden = false
	await _open_bar(1, _get_out)
	_let_go()
	_taken = NOWHERE
	field.put({"kind": "stop_sound", "id": RIDES})


func _get_out() -> void:
	_riding = false
	_volume = 0
	var square: Vector2i = _dock(_parked[_taken]) - Vector2i(0, 2)
	body().put_on_grid(Vector3i(square.x, int(things[_taken].at.y / TILE), square.y), Gen4Object.Way.SOUTH)
	hum(ROLLS, 0)
