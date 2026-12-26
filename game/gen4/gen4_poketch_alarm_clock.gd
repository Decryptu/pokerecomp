class_name Gen4PoketchAlarmClock
extends Gen4PoketchApp
## `alarm_clock`: a Loudred that cries through the minute it is set for, as long as it is the application shown.

enum Stage { EDITING, SET, RINGING }
enum { SET, EDIT, HOUR_UP, HOUR_DOWN, MINUTE_UP, MINUTE_DOWN }
enum Ear { REST, RINGING }
enum Eye { OPEN = 4, SHUT }
const LOUDRED: int = 294
const EDITING_BUTTON: int = 2 ## The button's two sequences.
const SET_BUTTON: int = 3
const ARROW: int = 6
const ARROWS: Array[Vector2i] = [Vector2i(72, 120), Vector2i(72, 164), Vector2i(120, 120), Vector2i(120, 164)]
const REPEAT: int = 4
const BLINK: int = 15

var _stage: Stage
var _alarm := Vector2i.ZERO ## Hour and minute.
var _time := Vector2i.ZERO ## The same, as they are shown.
var _button: Gen4Sprite
var _ears: Array[Gen4Sprite] = []
var _eyes: Array[Gen4Sprite] = []
var _arrows: Array[Gen4Sprite] = []
var _hours: Array[Gen4Sprite]
var _minutes: Array[Gen4Sprite]
var _blink: int = 0


func open() -> void:
	paper(76, 75)
	var look: Gen4Cells = cells(79, 77, 78)
	_button = add(look, SET_BUTTON, Vector2i(192, 104))
	for side: int in 2:
		_ears.append(add(look, Ear.REST, Vector2i(48 + side * 96, 48)))
		_ears[side].flip_x = side == 1
		_eyes.append(add(look, Eye.OPEN, Vector2i(56 + side * 80, 80)))
		_eyes[side].flip_x = side == 1
	for index: int in ARROWS.size():
		_arrows.append(add(look, ARROW, ARROWS[index]))
		_arrows[index].flip_y = index % 2 == 1
	_hours = add_row(digits(), 2, Vector2i(64, 144))
	_minutes = add_row(digits(), 2, Vector2i(112, 144))
	buttons.add(176, 72, 208, 104)
	buttons.add(176, 104, 208, 136)
	for left: int in [64, 112]:
		buttons.add(left, 112, left + 16, 128).repeat = REPEAT
		buttons.add(left, 160, left + 16, 176).repeat = REPEAT
	var kept: Array = record.alarm()
	_alarm = Vector2i(int(kept[1]), int(kept[2]))
	_look(Stage.SET if bool(kept[0]) else Stage.EDITING)


func _look(stage: Stage) -> void:
	_stage = stage
	var editing: bool = stage == Stage.EDITING
	_button.play(EDITING_BUTTON if editing else SET_BUTTON)
	_eyes[0].play(Eye.SHUT)
	_eyes[1].play(Eye.OPEN if editing else Eye.SHUT)
	for ear: Gen4Sprite in _ears:
		ear.play(Ear.REST)
	for arrow: Gen4Sprite in _arrows:
		arrow.visible = editing
	_show_digits(true)
	_time = _now()
	_write(_alarm if editing else _time)


func _now() -> Vector2i:
	var now: Dictionary = watch.now()
	return Vector2i(int(now.hour), int(now.minute))


func _write(time: Vector2i) -> void:
	write(_hours, time.x)
	write(_minutes, time.y)


func _show_digits(on: bool) -> void:
	for digit: Gen4Sprite in _hours + _minutes:
		digit.visible = on


func step() -> void:
	match _stage:
		Stage.EDITING: _edit()
		Stage.SET: _wait()
		Stage.RINGING: _ring()


func _edit() -> void:
	if buttons.event not in [Gen4PoketchButtons.Event.TOUCH, Gen4PoketchButtons.Event.REPEAT]:
		return
	buttons.take()
	match buttons.button:
		SET:
			record.set_alarm(_alarm.x, _alarm.y)
			sound(PRESSED)
			_look(Stage.SET)
			return
		EDIT:
			sound(REFUSED)
		HOUR_UP: _alarm.x = posmod(_alarm.x + 1, 24)
		HOUR_DOWN: _alarm.x = posmod(_alarm.x - 1, 24)
		MINUTE_UP: _alarm.y = posmod(_alarm.y + 1, 60)
		MINUTE_DOWN: _alarm.y = posmod(_alarm.y - 1, 60)
	_write(_alarm)


func _wait() -> void:
	if _time == _alarm:
		_begin_to_ring()
	elif _asked_to_edit():
		return
	elif buttons.event == Gen4PoketchButtons.Event.TOUCH and buttons.button == SET:
		sound(REFUSED) # The cartridge never forgets this touch: it beeps on every step until the pen leaves.
	else:
		_follow_clock()


func _asked_to_edit() -> bool: ## The alarm is only taken out of the save by setting another.
	if buttons.button != EDIT or not buttons.took(Gen4PoketchButtons.Event.TOUCH):
		return false
	sound(PRESSED)
	_look(Stage.EDITING)
	return true


func _follow_clock() -> void:
	var now: Vector2i = _now()
	if now.y != _time.y:
		_time = now
		_write(_time)


func _begin_to_ring() -> void: ## `Task_SoundAlarm`
	_stage = Stage.RINGING
	for side: int in 2:
		_eyes[side].play(Eye.OPEN)
		_ears[side].play(Ear.RINGING)
	sound(PRESSED)
	cry(LOUDRED)
	_blink = 0


func _ring() -> void:
	if _time != _alarm:
		sound(PRESSED)
		_look(Stage.SET)
		return
	if _asked_to_edit():
		return
	if not watch.crying():
		cry(LOUDRED)
	_blink += 1
	if _blink % BLINK == 0:
		_show_digits(_blink / BLINK % 2 == 0)
	_follow_clock()
