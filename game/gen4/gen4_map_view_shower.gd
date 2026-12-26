class_name Gen4MapViewShower
extends Gen4MapViewWeatherPart

## What falls in a weather, and how much of it: `ov5_021D7244` makes a few sprites every few steps,
## more and more often until it falls as it should, then less and less.

const WIDTH: float = 256.0
const LINES: float = 190.55 ## `ov5_021D7028`: 0xBE8D0 in 20.12, what it takes for the height of the screen.
const POUR_STEPS: int = 300
const STEADY_SAND: Array[int] = [3, 5, 5, 3, 5, 6, 10, 6] ## Sideways, by the clock; from 6 on twice as much falls.

var drops: Gen4MapViewDrops
var _view: Gen4MapView
var _kind: Gen4MapViewDrops.Kind
var _curves: Array[PackedInt32Array] ## On the way up, at its height, on the way down, and what is there already at once.
var _gusty: bool = false ## Blows harder at times.
var _count: int = 0
var _left: int = 0
var _interval: int = 0
var _rounds: int = 0
var _goal := Vector4i.ZERO ## Count, interval, then the steps towards the interval and the count.
var _every: int = 1 ## Rounds between two steps of the count.
var _from := Vector3.ZERO


## [param curves] are the arguments of `ov5_021D7210`, twice, of `ov5_021D7238` and of `ov5_021D7568`.
func _init(view: Gen4MapView, screen: Gen4Surface, kind: Gen4MapViewDrops.Kind, line: int, curves: Array[PackedInt32Array], gusty: bool) -> void:
	_view = view
	_kind = kind
	_curves = curves
	_gusty = gusty
	drops = Gen4MapViewDrops.new(view.files, view.family, kind, line)
	drops.z_index = -1
	screen.add_child(drops)
	_from = view.camera.target


func begin(_fogged: bool) -> void:
	_follow(_curves[0])


func full() -> void:
	_follow(_curves[1])
	var early: PackedInt32Array = _curves[3]
	drops.scatter(early[0], early[1], early[2])


func _follow(curve: PackedInt32Array) -> void:
	_count = curve[0]
	_interval = curve[1]
	_goal = Vector4i(curve[2], curve[3], curve[4], curve[6])
	_every = curve[5]
	_left = 0
	_rounds = 0


func rise() -> bool:
	return _go_on()


func hold() -> void:
	if _kind == Gen4MapViewDrops.Kind.POUR:
		drops.clock = (drops.clock + 1) % POUR_STEPS
	_left -= 1
	if _left < 0:
		drops.spawn(_count * 2 if _gusty and _blows() else _count)
		_left = _interval


func _blows() -> bool:
	if _kind == Gen4MapViewDrops.Kind.SAND:
		return STEADY_SAND[drops.clock / 40] >= 6
	return Gen4MapViewDrops.GUSTS[drops.clock / 512] <= -8


func leave(_keep_fog: bool) -> void:
	var curve: PackedInt32Array = _curves[2]
	_goal = Vector4i(curve[0], curve[1], curve[2], curve[3])
	drops.ending = _kind == Gen4MapViewDrops.Kind.ASH


func sink() -> bool:
	return _go_on()


func finished() -> bool:
	drops.ending = true
	return drops.is_empty()


func _go_on() -> bool: ## `ov5_021D7244`: true at both goals.
	var steady: bool = _goal.z == 0 or (_interval >= _goal.y if _goal.z > 0 else _interval <= _goal.y)
	if steady and _goal.z != 0:
		_interval = _goal.y
	var enough: bool = _goal.w == 0 or (_count >= _goal.x if _goal.w > 0 else _count <= _goal.x)
	if enough and _goal.w != 0:
		_count = _goal.x
	_left -= 1
	if _left <= 0:
		drops.spawn(_count)
		_left = _interval
		if not steady:
			_interval += _goal.z
		_rounds += 0 if enough else 1
		if _rounds >= _every:
			_rounds = 0
			_count += _goal.w
	return steady and enough


func pass_step() -> void:
	drops.step()
	if _kind != Gen4MapViewDrops.Kind.BLIZZARD:
		drops.scroll(moved(_view, _from))
		_from = _view.camera.target


static func moved(view: Gen4MapView, from: Vector3) -> Vector2: ## How far the picture of the ground went since the camera looked at [param from], in pixels.
	var high: float = 2.0 * view.camera.distance * tan(view.camera.half_view)
	var by: Vector3 = view.camera.target - from
	return Vector2(by.x * WIDTH / (high * Gen4MapViewCamera.ASPECT), by.z * LINES / high)


func drop() -> void:
	drops.queue_free()
