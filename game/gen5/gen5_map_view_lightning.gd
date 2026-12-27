class_name Gen5MapViewLightning
extends Gen4MapViewWeatherPart
## The lightning of a thunderstorm (`weather_rain.c`): one strike before it begins, then the light goes down and comes
## back all at once, with thunder after it.

const DIM: int = 0x28C6 ## Before the first,
const DIM_AT: int = 93
const FIRST: int = 0x23DE
const FIRST_AT: int = 110
const DARK: int = 0x3129 ## and before all the others.
const DARK_STEPS: int = 10
const QUICK: int = 4 ## Steps from there to the brightest.
const NEAR: StringName = &"SEQ_SE_FLD_33"
const FAR: StringName = &"SEQ_SE_FLD_34"
const LASTING: Array[int] = [20, 20, 30, 30, 35, 35, 35, 40, 40] ## Steps back to the light of the weather, by brightness from 23 on.
const BLUE: int = 0x2000

var _view: Gen5MapView
var _sounds: Array[Dictionary]
var _time: int = 0
var _wait: int = 0
var _strikes: Array[PackedInt32Array] = [] ## Those to come: `[brightness, steps back, steps after it, steps to the thunder, whether it is near]`.
var _thunder: int = 0
var _is_near: bool = false
var _struck: bool = false


func _init(view: Gen5MapView, sounds: Array[Dictionary]) -> void:
	_view = view
	_sounds = sounds
	_wait = randi() % 3


func rise() -> bool:
	_time += 1
	if _time == DIM_AT:
		_view.field_light().strike(DIM, 8)
	elif _time == FIRST_AT:
		_view.field_light().strike(FIRST, QUICK, 60)
		_say(NEAR)
	return _time >= FIRST_AT


func _say(id: StringName) -> void:
	_sounds.append({"kind": "ambience", "id": id})


func hold() -> void:
	if _thunder > 0:
		_thunder -= 1
		if _thunder == 0:
			_say(NEAR if _is_near else FAR)
	if _struck:
		_struck = _view.field_light().is_struck()
		return
	_wait -= 1
	if _wait >= 0:
		return
	if _strikes.is_empty():
		_plan()
		_view.field_light().strike(DARK, QUICK)
		_wait = DARK_STEPS
		return
	var next: PackedInt32Array = _strikes.pop_front()
	_view.field_light().strike(next[0] | next[0] << 5 | BLUE, QUICK, next[1])
	_struck = true
	_wait = next[2] / 3 if _strikes.is_empty() else next[2]
	_thunder = next[3]
	_is_near = next[4] != 0


func _plan() -> void: ## One, or for one of four after a few that are weaker.
	var bright: int = 24 + randi() % 3
	var delay: int = 13
	if randi() % 100 > 75:
		for number: int in 1 + randi() % 2:
			_strikes.append(PackedInt32Array([18 + randi() % 3, 8, randi() % 4, 10, 0]))
		bright = 30
		delay = 10
	_strikes.append(PackedInt32Array([bright, LASTING[bright - 23], 240 + randi() % 300, delay, 1]))
