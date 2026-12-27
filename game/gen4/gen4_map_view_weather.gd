class_name Gen4MapViewWeather
extends RefCounted

## The weather over the overworld (`ov5_021D5EB8.c`, HeartGold's `weather_manager.c`), drawn on the
## top screen under its windows and in the scene behind it. [method step] comes once a 30 Hz step,
## after [method Gen4MapView.follow]; the sounds are the caller's to play.

const LOADING: int = 9 ## Steps the cartridge reads a weather's files for, one kind a step.
const SNOWS: Array[int] = [5, 6, 7, 21] ## Among these the next begins before the last one ends (`ov5_021D6178`).

var id: int = 0 ## Asked for last, the cartridge's own number.
var _view: Gen4MapView
var _screen: Gen4Surface
var _now: Gen4MapViewStorm
var _next: Gen4MapViewStorm ## Begins while [member _now] sinks.
var _after: int = -1 ## Kind to change to, -1 for none.
var _loading: int = 0
var _sounds: Array[Dictionary] = []


func _init(view: Gen4MapView, screen: Gen4Surface) -> void:
	_view = view
	_screen = screen


func set_weather(number: int, at_once: bool = false) -> void: ## [param at_once] for a map just entered, `ov5_021D5F24`; else `ov5_021D5F7C`.
	id = number
	var kind: int = _kind_of(number)
	var stays: bool = kind == _kind() and not _is_other(kind) and _next == null and (_now == null or _now.phase != Gen4MapViewStorm.Phase.SINKING)
	if not at_once:
		_after = -1 if stays else kind
		return
	_after = -1
	if not stays:
		_clear()
		_now = _made(kind)
		if _now != null:
			_now.full()


func _kind_of(number: int) -> int:
	if _view.family != &"heartgold":
		return number
	return Gen4MapViewStorm.HEARTGOLD[number] if number < Gen4MapViewStorm.HEARTGOLD.size() else 0


func _kind() -> int:
	return _now.kind if _now != null else 0


func _made(kind: int) -> Gen4MapViewStorm:
	return Gen4MapViewStorm.new(_view, _screen, kind) if kind != 0 else null


func busy() -> bool: ## Changing from one to another.
	return _after >= 0 or _next != null or _now != null and _now.phase != Gen4MapViewStorm.Phase.HOLDING


func step() -> void:
	if _after >= 0:
		_change()
	for storm: Gen4MapViewStorm in [_now, _next]:
		if storm != null:
			storm.step()
			_sounds.append_array(storm.sounds)
			storm.sounds.clear()
	if _now != null and _now.phase == Gen4MapViewStorm.Phase.OVER:
		_now.drop()
		_lift_fog()
		_now = _next
		_next = null


func _change() -> void:
	if _next != null or _now != null and _now.phase == Gen4MapViewStorm.Phase.RISING:
		return
	if _loading == 0:
		_loading = LOADING
	var mixed: bool = _mixes(_kind(), _after)
	if _now != null and not mixed:
		if _now.phase == Gen4MapViewStorm.Phase.HOLDING:
			_now.leave(false)
		return
	_loading -= 1
	if _loading > 0:
		return
	var coming: Gen4MapViewStorm = _made(_after)
	_after = -1
	if coming == null:
		return
	if mixed:
		_now.leave(true)
		_next = coming
	else:
		_now = coming
	coming.begin(mixed and not _view.fog().is_empty())


func _is_other(_kind_now: int) -> bool: ## Whether a weather of the same number looks different here.
	return false


func _mixes(from: int, to: int) -> bool:
	return from in SNOWS and to in SNOWS


func take_sounds() -> Array[Dictionary]:
	var out: Array[Dictionary] = _sounds
	_sounds = []
	return out


func _clear() -> void:
	for storm: Gen4MapViewStorm in [_now, _next]:
		if storm != null:
			storm.drop()
			_sounds.append_array(storm.sounds)
	_now = null
	_next = null
	_loading = 0
	_lift_fog()


func _lift_fog() -> void:
	_view.set_fog({})


func close() -> void: ## Leaves the view and the screen as they were; its last sounds are still to take.
	_clear()
	_after = -1
