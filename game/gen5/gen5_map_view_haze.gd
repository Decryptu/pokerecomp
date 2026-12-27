class_name Gen5MapViewHaze
extends Gen4MapViewWeatherPart
## The fog of a weather and its light (`WeatherTask_ChangeFog`, `WeatherTask_FadeLight`): slope and offset go evenly
## from what they are to what they should be.

const WHITE: int = 0x7FDF ## Where the fog of one snow goes before that of the next comes.

var _view: Gen5MapView
var _to: Vector2i ## Slope and offset.
var _away: Vector2i ## The same where there is no fog yet, nor any more.
var _timing: PackedInt32Array ## Steps to come, steps to wait before, then the same on the way out.
var _light: int = -1
var _light_wait: int = 0
var _now := Vector2.ZERO
var _from := Vector2.ZERO
var _goal := Vector2.ZERO
var _frames: int = 0
var _went: int = 0
var _wait: int = 0
var _by_white: bool = false
var _kept: bool = false


func _init(view: Gen5MapView, to: Vector2i, away: int, timing: PackedInt32Array, light: int = -1, light_wait: int = -1) -> void:
	_view = view
	_to = to
	_away = Vector2i(to.x, away)
	_timing = timing
	_light = light
	_light_wait = light_wait if light_wait >= 0 else timing[1]


func begin(fogged: bool) -> void:
	_wait = maxi(_timing[1], 1)
	_light_wait = maxi(_light_wait, 1)
	if fogged:
		_wait = 1
		_by_white = true
		_now = _view.haze_now()
	else:
		_put(_away)


func full() -> void:
	_put(_to)
	_light_wait = 0
	_shine(1)


func _shine(frames: int) -> void:
	if _light >= 0:
		_view.field_light().become(_light, frames)


func go(to: Vector2i, frames: int) -> void:
	_from = _now
	_goal = to
	_frames = frames
	_went = 0


func _put(to: Vector2) -> void:
	_now = to
	_view.set_haze(to)


func rise() -> bool:
	if _light_wait > 0:
		_light_wait -= 1
		if _light_wait == 0:
			_shine(Gen5MapViewLight.BLEND)
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			go(Vector2i(roundi(_now.x), WHITE) if _by_white else _to, _timing[0] / (2 if _by_white else 1))
		return false
	if not _slide():
		return false
	if _by_white:
		_by_white = false
		_put(_away)
		go(_to, _timing[0] / 2)
		return false
	return true


func hold() -> void:
	_slide()


func _slide() -> bool:
	if _went >= _frames:
		return true
	_went += 1
	_put(_from.lerp(_goal, float(_went) / _frames))
	return _went >= _frames


func leave(keep_fog: bool) -> void:
	_kept = keep_fog
	_wait = maxi(_timing[3], 1)
	_frames = 0


func sink() -> bool:
	if _kept:
		return true
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			go(Vector2i(roundi(_now.x), _away.y), _timing[2])
		return false
	return _slide()


func drop() -> void:
	if _kept:
		return
	_view.set_haze(Vector2(-1.0, 0.0))
	if _light >= 0:
		_view.field_light().become(-1)
