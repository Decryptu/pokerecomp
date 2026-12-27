class_name Gen5FieldFade
extends RefCounted
## How dark or bright both screens are (`graphics_fade.c`): from -16, black, to 16, white. A page draws
## [member main] and [member sub] over its screens.

const MAIN_BLACK: int = 1
const SUB_BLACK: int = 2
const MAIN_WHITE: int = 4
const SUB_WHITE: int = 8
const BLACK: int = MAIN_BLACK | SUB_BLACK
const FULL: int = 16
const PACE: int = 2 ## The field counts two of the screen's frames at once.
const SLOW: int = 4
const QUICK: int = -1
const LAND_OUT: int = 4
const LAND_IN: int = 3

var main: int = 0
var sub: int = 0
var land_only: bool = false ## What is said stays lit over it.
var _mode: int = 0
var _level: int = 0
var _end: int = 0
var _step: int = 0
var _wait: int = 0
var _pause: int = 0


func start(mode: int, from: int, to: int, slowness: int) -> void: ## A negative slowness takes bigger steps instead of waiting between them.
	land_only = false
	_mode = mode
	_level = from
	_end = to
	_pause = maxi(slowness, 0)
	_wait = _pause / PACE
	_step = (1 - mini(slowness, 0)) * PACE * (-1 if from > to else 1)
	_show()


func screens(out: bool, white: bool, quick: bool) -> void: ## `FieldFadeTCB_Start`
	start(MAIN_WHITE | SUB_WHITE if white else MAIN_BLACK | SUB_BLACK, 0 if out else FULL, FULL if out else 0, QUICK if quick else SLOW)


func land(out: bool, white: bool, whole: bool) -> void: ## An event's (`FieldFadeEvent_Callback`), slower and, on its way in, over all when it is [param whole].
	var from: int = 0 if out else FULL
	start(MAIN_WHITE | SUB_WHITE if white else BLACK, from, FULL - from, 1)
	land_only = out or not whole
	if not whole:
		_pause = 0
		_wait = 0
		_step = LAND_OUT if out else -LAND_IN


func clear() -> void: ## At once.
	hold(0)


func hold(level: int, over_land: bool = false) -> void: ## Both screens, until the next fade.
	_mode = 0
	land_only = over_land
	main = level
	sub = level


func running() -> bool:
	return _mode != 0


func step() -> void:
	if _mode == 0:
		return
	if _wait > 0:
		_wait -= 1
		return
	_wait = _pause
	_level = mini(_level + _step, _end) if _step > 0 else maxi(_level + _step, _end)
	_show()
	if _level == _end:
		_mode = 0


func _show() -> void:
	if _mode & (MAIN_BLACK | MAIN_WHITE):
		main = _level if _mode & MAIN_WHITE else -_level
	if _mode & (SUB_BLACK | SUB_WHITE):
		sub = _level if _mode & SUB_WHITE else -_level
