class_name Gen5SummaryMon
extends RefCounted

## The Pokémon on Unova's summary, with its shadow (`p_sta_sub.c`). It turns round when it is touched;
## stroked from side to side it sways, up and down it hops, and a pen that circles over it makes it rise.

enum State { FRONT, TO_BACK, BACK, TO_FRONT }
enum Motion { NONE, SWAY, HOP, RISE }
enum Way { NONE, RIGHT, DOWN, LEFT, UP }
const AREA := Rect2i(160, 0, 95, 120)
const HELD_AREA := Rect2i(120, 0, 135, 120) ## Where a pen that came down in the first may go.
const PLACE := Vector2(216, 72) ## In the scene, which has its origin at the bottom left.
const SHADE_PLACE := Vector3(4.7, 0, -32) ## From there.
const EYE := Vector2(-41, 101) ## The camera's place along and before the scene; it looks at its origin's front.
const BACK_EYE: float = -66.0
const TURNING_EYES: Array[float] = [-57.0, -60.0]
const SHADE := Vector2(1, 2.2)
const BACK_SHADE := Vector2(1.8, 2.5)
const TURNING_SHADES: Array[Vector2] = [Vector2(1.2, 2.2), Vector2(1.4, 2.3)]
const FLOOR: float = deg_to_rad(300.0)
const TO_FRONT_FRAMES: int = 10
const SHOWN_AT: int = 5 ## The frame of those after which it is the front.
const HOP: float = 32.0
const SWAY_HOP: float = 16.0
const SWAY_FRAMES: int = 15
const SWAY_WIDE: int = 16
const HOP_FRAMES: int = 20
const FAR: int = 16 ## Pixels a stroke has at least,
const LATE: int = 20 ## and the frames it may take.
const STROKES: int = 10
const TURNS: int = 20
const PATIENCE: int = 24
const LAPS: int = 5
const SIZES: Dictionary[int, Vector2] = { ## In sixteenths, of those that are drawn a little out of size.
	5: Vector2(16, 15.3), 37: Vector2(16, 15.7), 86: Vector2(16.4, 16.4), 155: Vector2(15.9, 15.7), 179: Vector2(16.2, 16.2), 225: Vector2(15.8, 15.8),
	248: Vector2(15.8, 15.8), 310: Vector2(15.5, 15.5), 311: Vector2(15.7, 15.7), 391: Vector2(15.7, 15.6),
}
const ORDER: int = 40 ## Behind the sprites that are before every background.


class Stroke: ## `PokemonStatusSubGesture`
	var count: int = 0
	var way: Way = Way.NONE
	var frames: int = 0
	var from := Vector2i.ZERO

	func reset(at: Vector2i) -> void:
		count = 0
		way = Way.NONE
		frames = 0
		from = at

	func add(at: Vector2i, to: Way) -> void:
		count += 1
		way = to
		frames = 0
		from = at


var front: bool = true ## Which side it shows.
var _data: GameData
var _surface: Gen4Surface
var _sides: Array[Gen5Sprite] = []
var _shades: Array[Gen5Shade] = []
var _size := Vector2.ONE
var _still: bool = false ## It keeps to the ground.
var _egg: bool = false
var _friendship: int = 0
var _state := State.FRONT
var _timer: int = 0
var _motion := Motion.NONE
var _ending: bool = false
var _frame: int = 0
var _part: int = 0
var _waited: int = 0
var _speed: int = 0
var _stroked: bool = false
var _pen_down: bool = false
var _across := Stroke.new()
var _along := Stroke.new()
var _circle := Stroke.new()
var _clockwise: int = 0
var _laps: Array[int] = [0, 0, 0, 0, 0]
var _lap: int = 0
var _lap_frames: int = 0


func _init(data: GameData, surface: Gen4Surface) -> void:
	_data = data
	_surface = surface


func show_mon(mon: Dictionary, seen_from_front: bool) -> void:
	for old: Node2D in _sides + _shades:
		_surface.remove_child(old)
		old.free()
	_sides.clear()
	_shades.clear()
	front = seen_from_front
	_egg = bool(mon["egg"])
	_friendship = int(mon["friendship"]) >> 6
	_still = bool(Gen4Mon.record(_data, int(mon["species"]), int(mon["form"])).get("no_bounce", false))
	_size = SIZES.get(int(mon["species"]), Vector2(FAR, FAR)) / FAR
	for back: bool in [false, true]:
		_sides.append(Gen5Sprite.on(_surface, Gen5Pics.rig(_data, mon, back), Vector2i.ZERO, 0, ORDER))
		_shades.append(Gen5Shade.under(_sides[int(back)], 0, ORDER + 1))
		_sides[int(back)].enlarged = _size
	_state = State.FRONT if front else State.BACK
	_motion = Motion.NONE
	_pen_down = false
	_circle.reset(Vector2i.ZERO)
	_settle()


func _settle() -> void:
	_put(EYE.x if front else BACK_EYE, SHADE if front else BACK_SHADE, 0.0)


func _put(eye: float, shade: Vector2, hop: float, aside: float = 0.0) -> void:
	var gaze := Vector2(EYE.y + 1.0, -eye).normalized()
	var place := Vector2(PLACE.x + aside, PLACE.y)
	var shown: int = int(not front)
	for side: int in 2:
		_sides[side].visible = side == shown
		_shades[side].visible = side == shown
	_sides[shown].position = Vector2(gaze.x * (place.x - eye) - gaze.y * EYE.y, Gen4Surface.SIZE.y - place.y - hop)
	var under := Vector3(place.x, place.y, 0) + SHADE_PLACE + Vector3(sin(FLOOR), cos(FLOOR), 0) * hop
	_shades[shown].position = Vector2(gaze.x * (under.x - eye) + gaze.y * (under.z - EYE.y), Gen4Surface.SIZE.y - under.y)
	var wide: Vector2 = shade * _size
	_shades[shown].lie = Transform2D(Vector2(gaze.x * wide.x, 0), Vector2(-gaze.y * sin(FLOOR), cos(FLOOR)) * wide.y, Vector2.ZERO)


func step(pad: Gen4Pad) -> void:
	for frame: int in 2:
		match _state:
			State.TO_BACK:
				_turn_to_back()
			State.TO_FRONT:
				_turn_to_front()
			_:
				if not _egg:
					_heed(pad, pad.touched and frame == 0)
				_move()


func _turn_to_back() -> void:
	_timer += 1
	if _timer <= TURNING_EYES.size():
		_put(TURNING_EYES[_timer - 1], TURNING_SHADES[_timer - 1], 0.0)
		return
	front = false
	_state = State.BACK
	_pen_down = false
	_settle()


func _turn_to_front() -> void:
	_timer += 1
	front = _timer > SHOWN_AT
	if _timer >= TO_FRONT_FRAMES:
		_state = State.FRONT
		_settle()
	else:
		var share: float = _timer / float(TO_FRONT_FRAMES)
		_put(lerpf(BACK_EYE, EYE.x, share), SHADE, 0.0 if _still else sin(share * PI) * HOP)


# --- The pen --------------------------------------------------------------------------------------------------

func _heed(pad: Gen4Pad, came_down: bool) -> void: ## `PokemonStatusSub_HandleTouch`
	var over: bool = pad.touch != Gen4Pad.NO_TOUCH and (AREA if came_down else HELD_AREA).has_point(pad.touch)
	if not over:
		if _pen_down and (_state == State.BACK or not _stroked and _motion == Motion.NONE):
			_state = State.TO_FRONT if _state == State.BACK else State.TO_BACK
			_timer = 0
		_pen_down = false
	elif came_down:
		_pen_down = true
		_stroked = false
		_clockwise = 0
		_laps.fill(0)
		_lap_frames = 0
		_lap = 0
	if not over or came_down:
		for stroke: Stroke in [_across, _along, _circle]:
			stroke.reset(pad.touch)
	elif _pen_down and _state == State.FRONT:
		_follow(pad.touch)


func _follow(at: Vector2i) -> void: ## `PokemonStatusSub_TrackGestures`
	_follow_line(_across, at, Vector2i.AXIS_X, Way.RIGHT, Way.LEFT)
	_follow_line(_along, at, Vector2i.AXIS_Y, Way.DOWN, Way.UP)
	var by: Vector2i = at - _circle.from
	var way: Way = Way.RIGHT if by.x > FAR else Way.LEFT if by.x < -FAR else Way.DOWN if by.y > FAR else Way.UP if by.y < -FAR else Way.NONE
	var round_done: bool = false
	if _circle.way == Way.NONE:
		_circle.way = way
	elif way != Way.NONE and way != _circle.way:
		var turned: int = posmod(way - _circle.way, 4)
		if turned != 2:
			var sense: int = 1 if turned == 1 else -1
			if _clockwise in [0, sense]:
				_clockwise = sense
				_circle.add(at, way)
				round_done = way == Way.UP
			else:
				_clockwise = 0
				_circle.reset(at)
	if _circle.frames > LATE:
		_clockwise = 0
		_circle.reset(at)
	_circle.frames += 1
	if round_done:
		_laps[_lap] = _lap_frames
		_lap = (_lap + 1) % LAPS
		_lap_frames = 0
	_lap_frames += 1


func _follow_line(stroke: Stroke, at: Vector2i, axis: int, forth: Way, back: Way) -> void:
	var by: Vector2i = at - stroke.from
	if stroke.way != forth and by[axis] > FAR:
		stroke.add(at, forth)
	elif stroke.way != back and by[axis] < -FAR:
		stroke.add(at, back)
	if absi(by[1 - axis]) > FAR or stroke.frames > LATE:
		stroke.reset(at)
	stroke.frames += 1


# --- What strokes do ------------------------------------------------------------------------------------------

func _move() -> void: ## `PokemonStatusSub_UpdateAnim`
	if _motion == Motion.NONE:
		_motion = Motion.RISE if _circle.count > TURNS else Motion.HOP if _along.count > STROKES else Motion.SWAY if _across.count > STROKES else Motion.NONE
		if _motion != Motion.NONE:
			_stroked = true
			_ending = false
			for value: StringName in [&"_part", &"_frame", &"_speed", &"_waited"]:
				set(value, 0)
		return
	var done: bool = _sway() if _motion == Motion.SWAY else _hop() if _motion == Motion.HOP else _rise()
	if _ending and done:
		_motion = Motion.NONE
		_sides[0].speed = Gen4Sprite.SPEED
		_settle()
	var stroke: Stroke = {Motion.SWAY: _across, Motion.HOP: _along, Motion.RISE: _circle}.get(_motion, _circle)
	_waited = 0 if stroke.count >= STROKES else _waited + 1
	_ending = _ending or _waited > PATIENCE


func _sway() -> bool: ## Out to the right and back, then to the left.
	var wide: int = _friendship + SWAY_WIDE
	var out: int = _frame * wide / SWAY_FRAMES
	var aside: int = (out if _part % 2 == 0 else wide - out) * (1 if _part < 2 else -1)
	_put(EYE.x, SHADE, 0.0 if _still else sin(_frame * PI / SWAY_FRAMES) * SWAY_HOP + _friendship, aside)
	_frame += 1
	if _frame <= SWAY_FRAMES:
		return false
	_frame = 0
	_part = (_part + 1) % 4
	return _part == 0


func _hop() -> bool:
	_put(EYE.x, SHADE, 0.0 if _still else sin(_frame * PI / HOP_FRAMES) * HOP + _friendship)
	_frame = (_frame + 1) % (HOP_FRAMES + 1)
	return _frame == 0


func _rise() -> bool: ## Higher the longer, and the faster the pen goes round.
	if _still:
		return true
	var bob: float = 0.0
	var goal: int = 0
	if not _ending:
		var lap: int = clampi(_laps.reduce(func(sum: int, one: int) -> int: return sum + one, 0) / LAPS, 10, 20)
		goal = (20 - lap) * 0x1800 / 10 + 0x800
		bob = sin(_frame * 0x222 * TAU / 0x10000) * 4.0
		_frame = (_frame + 1) % 121
	_speed = _speed + 1 if _speed < goal else maxi(_speed - (32 if _ending else 1), 0) if _speed > goal else _speed
	_put(EYE.x, SHADE, bob + _speed / 16.0)
	_sides[0].speed = 0.0
	return _speed == 0
