class_name Gen5MapViewGusts
extends Gen4MapViewWeatherPart
## The wind in a rain with gusts (`weather_rain.c`): it lulls, begins, blows and ends, and with it go the two pictures
## of rain before the scene, the fog and what is heard.

enum { OFF, LULL, BLOWING, BEGINS, ENDS }

const SOUND_RAIN: StringName = &"SEQ_SE_FLD_31"
const SOUND_POUR: StringName = &"SEQ_SE_FLD_32"
const SOUND_GUST: StringName = &"SEQ_SE_FLD_99"
const SOUND_RUMBLE: StringName = &"SEQ_SE_FLD_98"
const WINDS: Array[Vector2i] = [Vector2i(208, 24), Vector2i(288, 16), Vector2i(240, 24), Vector2i(304, 24), Vector2i(192, 24), Vector2i(256, 16)]
const SIZES: Array[int] = [0x11, 0x12, 0x13, 0x13, 0x13, 0x12, 0x11, 0x10, 0x10, 0x12, 0x13, 0x12, 0x12, 0x11] ## Of the second picture, in sixteenths.
const BREEZE := Vector2i(160, 16)
const CALM_FOG := Vector2i(9, 0x7F80)
const GUST_FOG := Vector2i(9, 0x7F70)
const FOG_STEPS: int = 10
const START_AT: int = 91
const FIRST_LULL: int = 120
const CHANGING: int = 16
const HEARD_BEFORE: int = 24

var wind := Vector2i.ZERO
var _storm: Gen5MapViewStorm
var _haze: Gen5MapViewHaze
var _near: Gen5MapViewVeil ## There all the time,
var _far: Gen5MapViewVeil ## and only when it blows.
var _mode: int = OFF
var _count: int = 0
var _limit: int = 0
var _time: int = 0
var _rumble: int = 0
var _leaving: bool = false


func _init(storm: Gen5MapViewStorm, haze: Gen5MapViewHaze, near: Gen5MapViewVeil, far: Gen5MapViewVeil) -> void:
	_storm = storm
	_haze = haze
	_near = near
	_far = far
	_rumble = 50 + randi() % 16


func full() -> void:
	_lull()
	_near.show()
	_far.show(false)


func rise() -> bool:
	_time += 1
	if _time == START_AT:
		_lull()
		_limit = FIRST_LULL
	elif _time == START_AT + 8:
		_storm.hum(SOUND_RAIN)
		_near.show()
	return _time > START_AT + 8


func leave(_keep_fog: bool) -> void:
	_leaving = true


func lets_fall() -> bool:
	return _mode != OFF and not (_mode == BLOWING and randi() % 2 == 1)


func way_of(chance: int) -> int: ## How a new drop goes.
	match _mode:
		LULL:
			return Gen5MapViewDrops.STREAK
		BLOWING:
			return Gen5MapViewDrops.DRIVEN if chance <= 50 else Gen5MapViewDrops.SLANT
	return Gen5MapViewDrops.STREAK if chance <= 80 else Gen5MapViewDrops.DRIVEN


func _lull() -> void:
	_become(LULL, 60 + randi() % 400)


func _become(mode: int, limit: int) -> void:
	_mode = mode
	_limit = limit
	_count = 0


func pass_step() -> void:
	if _mode == OFF:
		return
	_count += 1
	if _mode in [LULL, BLOWING] and _count == _limit - HEARD_BEFORE:
		_storm.sounds.append({"kind": "ambience", "id": SOUND_GUST})
	if _mode == BLOWING and _count <= _limit - 74:
		_rumble -= 1
		if _rumble <= 0:
			_storm.sounds.append({"kind": "ambience", "id": SOUND_RUMBLE, "volume": 100 + randi() % 27})
			_rumble = 50 + randi() % 16
	if _count >= _limit:
		_change()
	_blow()


func _change() -> void:
	match _mode:
		LULL:
			_become(BEGINS, CHANGING)
			_sound_and_fog(SOUND_POUR, GUST_FOG)
		BEGINS:
			_become(BLOWING, 60 + randi() % 400)
			_far.show(not _leaving)
		BLOWING:
			_become(ENDS, CHANGING)
			_far.show(false)
		ENDS:
			_lull()
			_sound_and_fog(SOUND_RAIN, CALM_FOG)


func _sound_and_fog(sound: StringName, fog: Vector2i) -> void:
	if not _leaving:
		_storm.hum(sound)
		_haze.go(fog, FOG_STEPS)


func _blow() -> void:
	var size: int = 8
	match _mode:
		LULL:
			wind = BREEZE if _limit - _count < 9 else Vector2i.ZERO
		BLOWING:
			wind = WINDS[_count % 72 * WINDS.size() / 72]
			size = SIZES[_count % 224 * SIZES.size() / 224]
		_:
			wind = BREEZE
	_near.by = Vector2i(9, 3) if wind != Vector2i.ZERO else Vector2i(3, 8)
	_far.by = Vector2i(9, 2) if wind != Vector2i.ZERO else Vector2i.ZERO
	_far.scale = size / 16.0
