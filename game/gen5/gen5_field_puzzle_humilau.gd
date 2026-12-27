class_name Gen5FieldPuzzleHumilau
extends Gen5FieldPuzzle
## Humilau's Gym: eleven lily pads, crosses of five squares, that carry the player along their lanes over the water and
## push on the one that they meet. Where they are is kept, and they wait elsewhere once the last lane has been ridden.

const PADS: int = 11
const FLOATS: int = 0 ## Of a pad's animations,
const TILTS: int = 1 ## when somebody steps on it or off.
const STOPS: int = 11 ## Things, the splashes that hide again when they are over: of a pad that stops,
const IS_HIT: int = 12
const WAKES: Array[int] = [13, 14, 15, 16, 17, 18]
const LEAVES: int = 19
const MEETS: int = 20
const LEADER_SPLASH: int = 21
const LEADER_WAVES: int = 22
const RIDE_ROW: int = 4
const LAST_LANE: int = 3 ## Of the rides.
const AT_FIRST: Array[Vector2i] = [
	Vector2i(10, 64), Vector2i(7, 58), Vector2i(16, 58), Vector2i(16, 49), Vector2i(22, 49), Vector2i(6, 31), Vector2i(12, 37), Vector2i(22, 22),
	Vector2i(7, 19), Vector2i(10, 13), Vector2i(19, 13),
]
const AFTERWARDS: Array[Vector2i] = [
	Vector2i(10, 64), Vector2i(13, 58), Vector2i(25, 58), Vector2i(19, 52), Vector2i(25, 49), Vector2i(9, 37), Vector2i(25, 37), Vector2i(10, 25),
	Vector2i(7, 10), Vector2i(16, 61), Vector2i(25, 13),
]
const LOW: float = -4.0
const SIZE: int = 3 ## Of a pad, in squares.
const FRAMES_A_TILE: int = 6
const JUMP_FAR: int = 0x38 ## `ACTION_COMMAND_JUMP_2`, up.
const TILT_TURNS: Array[float] = [270.0, 270.0, 0.0, 180.0] ## By the player's way.
const WAKE_TURNS: Array[float] = [90.0, 270.0, 180.0, 0.0]
const WAKE_EVERY: int = 12
const SOUND_RIDE: StringName = &"SEQ_SE_SW_MIZUGYM_01"
const SOUND_STEP: StringName = &"SEQ_SE_SW_MIZUGYM_02"
const SOUND_HIT: StringName = &"SEQ_SE_WALL_HIT"

var _rides: PackedByteArray
var _afloat: Array[int] = [] ## The pads that can be walked on: the last one ridden and those that touch it.
var _on: int = -1 ## Which of them the player is on.


func enter() -> void:
	lay(&"gym_humilau")
	_rides = table(&"humilau_rides")
	var places: Array = kept.get_or_add("pads", (AFTERWARDS if lasting.has("ridden") else AT_FIRST).map(func(at: Vector2i) -> Array: return [at.x, at.y]))
	for index: int in PADS:
		place(index, _middle(Vector2i(int(places[index][0]), int(places[index][1])))).play(FLOATS, true)
	for index: int in range(PADS, things.size()):
		things[index].shown = false
	_bear(kept.get("afloat", []))
	_on = _under()


func _middle(square: Vector2i) -> Vector3:
	return Vector3(square.x + 0.5, 0, square.y + 0.5) * TILE + Vector3(0, LOW, 0)


func _square(pad: int) -> Vector2i:
	return Vector2i(floori(things[pad].at.x / TILE), floori(things[pad].at.z / TILE))


func _pad_at(square: Vector2i) -> int:
	for pad: int in PADS:
		if _square(pad) == square:
			return pad
	return -1


func _bear(pads: Array) -> void: ## Only those can be walked on.
	_afloat.assign(pads)
	kept["afloat"] = pads
	field.ground.slabs.clear()
	for pad: int in _afloat:
		var at: Vector2i = _square(pad)
		for area: Rect2i in [Rect2i(at.x, at.y - 1, 1, SIZE), Rect2i(at.x - 1, at.y, SIZE, 1)]:
			field.ground.slabs.append({"on": true, "area": area, "height": int(LOW * Gen4Object.UNIT), "square": HARD})


func _under() -> int: ## The pad that the player is on.
	var at := Vector2i(body().tile.x, body().tile.z)
	for pad: int in _afloat:
		var away: Vector2i = (at - _square(pad)).abs()
		if away.x + away.y <= 1:
			return pad
	return -1


func step() -> void:
	super()
	for index: int in range(STOPS, LEADER_SPLASH):
		if things[index].shown and not things[index].going():
			things[index].shown = false
	for pad: int in PADS:
		if things[pad].motions[TILTS].ended:
			things[pad].motions[TILTS].on = false
			things[pad].motions[TILTS].ended = false
			things[pad].motions[FLOATS].on = true
	if _on < 0 or not field.idle():
		return
	var now: int = _under()
	if now == _on:
		return
	field.sound(SOUND_STEP)
	_tilt(now if now >= 0 else _on)
	_on = now
	if now < 0:
		_bear([])


func _tilt(pad: int) -> void:
	things[pad].turn = _turned(TILT_TURNS[body().facing])
	things[pad].motions[FLOATS].on = false
	things[pad].play(TILTS)


static func _turned(degrees: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(degrees))


func on_push(way: int) -> bool:
	if not Gen5FieldTiles.shut(field.player.square_ahead(way)):
		return false
	var at: Vector3i = body().grid()
	for ride: int in _rides.size() / RIDE_ROW:
		var row: int = ride * RIDE_ROW
		if _rides[row] == at.x and _rides[row + 1] == at.z and _rides[row + 2] == way:
			var pad: int = _pad_at(Vector2i(at.x, at.z) + Gen4Object.STEPS[way] * 2)
			if pad >= 0:
				field.run_task(_ride.bind(ride, pad))
				return true
	return false


func _ride(ride: int, pad: int) -> void:
	var way: int = _rides[ride * RIDE_ROW + 2]
	var lane: int = _rides[ride * RIDE_ROW + 3]
	_bear([pad])
	await act(Gen4ObjectAction.towards(way, JUMP_FAR))
	var goes: int = range(1, lane).find_custom(func(far: int) -> bool: return _pad_at(_square(pad) + Gen4Object.STEPS[way] * far) >= 0) + 1
	var met: int = _pad_at(_square(pad) + Gen4Object.STEPS[way] * goes) if goes > 0 else -1
	goes = goes if goes > 0 else lane
	field.sound(SOUND_RIDE)
	body().flies = true
	if goes == SIZE:
		_splash(LEAVES, things[pad].at)
		_splash(STOPS, things[pad].at)
	else:
		_splash(LEAVES, things[pad].at + _along(way) * 6.0)
		await _sail(pad, way, goes - SIZE)
		await _land(pad, met, way, lane - goes - SIZE)
	body().flies = false
	var beside: Array = range(4).map(func(side: int) -> int: return _pad_at(_square(pad) + Gen4Object.STEPS[side] * SIZE))
	_bear([pad] + beside.filter(func(other: int) -> bool: return other >= 0))
	_on = pad
	kept["pads"] = range(PADS).map(func(each: int) -> Array: return [_square(each).x, _square(each).y])
	if ride == LAST_LANE:
		lasting["ridden"] = true


func _along(way: int) -> Vector3:
	return Vector3(Gen4Object.STEPS[way].x, 0, Gen4Object.STEPS[way].y)


func _sail(pad: int, way: int, tiles: int) -> void: ## With the player, and the camera ahead of the waves.
	var camera: Gen5FieldCamera = field.camera
	camera.take()
	camera.unbind()
	_wake(pad, way)
	var from: Vector3 = things[pad].at
	var seen: Vector3 = camera.target
	var frames: int = tiles * FRAMES_A_TILE
	for frame: int in range(1, frames + 1):
		await field.passed
		var gone: Vector3 = _along(way) * TILE * tiles * frame / frames
		camera.target = seen + gone
		things[pad].at = from + gone + Vector3(0, _bob(frame) if frame < frames else 0.0, 0)
		body().stand_at(Vector3i(things[pad].at * Gen4Object.UNIT), false)
		if frame % WAKE_EVERY == 0:
			_wake(pad, way)
	camera.give_back()
	camera.rebind()


static func _bob(frame: int) -> float: ## Deep at first, then quick and shallow.
	return -8.0 * sin(TAU * frame / 18.0) if frame <= 9 else -3.0 * sin(TAU * frame / 12.0)


func _land(pad: int, met: int, way: int, left: int) -> void: ## What is left of the lane is for the pad that it met.
	_splash(STOPS, things[pad].at)
	field.sound(SOUND_HIT)
	if met < 0:
		return
	_splash(MEETS, (things[pad].at + things[met].at) / 2.0)
	_splash(IS_HIT, things[met].at)
	if left <= 0:
		return
	var from: Vector3 = things[met].at
	var stood: Vector3 = things[pad].at
	var frames: int = left * FRAMES_A_TILE
	for frame: int in range(1, maxi(frames, 16) + 1):
		await field.passed
		var rocks: float = (2.0 if frame < 8 else 1.0) * sin(TAU * frame / 16.0) if frame < 16 else 0.0
		things[pad].at = stood + _along(way) * rocks
		body().stand_at(Vector3i(things[pad].at * Gen4Object.UNIT), false)
		if frame > frames:
			continue
		things[met].at = from + _along(way) * TILE * left * frame / frames
		if frame % WAKE_EVERY == 0:
			_wake(met, way)
		if frame == frames:
			_splash(STOPS, things[met].at)
			field.sound(SOUND_HIT)


func _splash(index: int, at: Vector3) -> void:
	place(index, Vector3(at.x, LOW, at.z)).play_all()


func _wake(pad: int, way: int) -> void:
	for index: int in WAKES:
		if not things[index].shown:
			_splash(index, things[pad].at)
			things[index].turn = _turned(WAKE_TURNS[way])
			return


func humilau_gym_play_leader_splash(_values: PackedInt32Array) -> void:
	_around_leader(LEADER_SPLASH)
	field.sound(&"SEQ_SE_SW_SHIZUI")


func humilau_gym_play_leader_waves(_values: PackedInt32Array) -> void:
	_around_leader(LEADER_WAVES)


func _around_leader(index: int) -> void:
	var at: Vector3 = where(field.crowd.find(0) as Gen5Actor)
	place(index, Vector3(at.x, 0, at.z)).play_all()
