class_name Gen4PoketchKitchenTimer
extends Gen4PoketchApp
## `kitchen_timer`: a Snorlax that beats its belly once the time is up. It counts on while the watch is not seen, but
## is forgotten when another application is shown.

enum Stage { SETTING, RUNNING, PAUSED, SOUNDING, HUSHED }
enum { START, STOP, RESET, FIRST_UP, FIRST_DOWN = 7 }
const DIGITS: Array[int] = [80, 96, 128, 144]
const MOST: Array[int] = [9, 9, 5, 9]
const REPEAT: int = 4
const HANDS: Array[Array] = [[2, 3], [0, 1]] ## The sequences of each: up, down.
const ARROW: int = 4
const FIRST_BUTTON: int = 5 ## Two sequences each: up, down.
const BEAT: int = 8
const BEATS: StringName = &"SEQ_SE_DP_DENSI11"
const KEPT: Array[StringName] = [&"_stage", &"_value", &"_since", &"_paused", &"_set_for", &"_beat"]

var _stage: Stage = Stage.SETTING
var _value: Array[int] = [0, 0, 0, 0]
var _since: int = 0 ## [member Gen4Poketch.ticks] at the start, later by every pause.
var _paused: int = 0
var _set_for: int = 0 ## Seconds.
var _beat: bool = false
var _elapsed: int = 0
var _beat_time: int = 0
var _held: int = -1
var _hands: Array[Gen4Sprite] = []
var _buttons: Array[Gen4Sprite] = []
var _arrows: Array[Gen4Sprite] = []
var _digits: Array[Gen4Sprite] = []


func open() -> void:
	paper(91, 90)
	var look: Gen4Cells = cells(94, 92, 93)
	for side: int in 2:
		_hands.append(add(look, HANDS[side][0], Vector2i(48 + side * 128, 56), 1))
	for which: int in [START, STOP, RESET]:
		_buttons.append(add(look, FIRST_BUTTON + which * 2, Vector2i(48 + which * 64, 160)))
		buttons.add(16 + which * 64, 144, 80 + which * 64, 176)
	for top: int in [80, 128]:
		for x: int in DIGITS:
			_arrows.append(add(look, ARROW, Vector2i(x, top + 8)))
			_arrows.back().flip_y = top == 128
			buttons.add(x - 8, top, x + 8, top + 16).repeat = REPEAT
	var numbers: Gen4Cells = digits()
	for x: int in DIGITS:
		_digits.append(add(numbers, 0, Vector2i(x, 112)))
	for key: StringName in KEPT:
		if watch.memory.has(key):
			set(key, watch.memory[key])
	if _stage == Stage.RUNNING:
		_count_down()
	_turn(_stage)
	_write()


func close() -> void:
	for key: StringName in KEPT:
		watch.memory[key] = get(key)


func _turn(to: Stage) -> void:
	if to == Stage.SOUNDING:
		_beat_time = 0
	if to != Stage.HUSHED:
		var down: bool = to in [Stage.RUNNING, Stage.PAUSED]
		_put_hands(down, down)
	elif _stage == to:
		_put_hands(not _beat, _beat)
	_stage = to
	for arrow: Gen4Sprite in _arrows:
		arrow.visible = to == Stage.SETTING
	_draw_buttons()


func _put_hands(left_down: bool, right_down: bool) -> void:
	_hands[0].play(HANDS[0][int(left_down)])
	_hands[1].play(HANDS[1][int(right_down)])


func _stays_down(which: int) -> bool:
	match which:
		START: return _stage in [Stage.RUNNING, Stage.SOUNDING]
		STOP: return _stage in [Stage.SETTING, Stage.PAUSED, Stage.HUSHED]
	return false


func _draw_buttons() -> void:
	for which: int in _buttons.size():
		_buttons[which].play(FIRST_BUTTON + which * 2 + int(which == _held or _stays_down(which)))


func _write() -> void:
	for index: int in _digits.size():
		_digits[index].play(_value[index])


func step() -> void:
	if _stage == Stage.RUNNING:
		_count_down()
	elif _stage == Stage.SOUNDING:
		_beat_belly()
	match buttons.event:
		Gen4PoketchButtons.Event.TOUCH:
			_press(buttons.button)
			buttons.take()
		Gen4PoketchButtons.Event.REPEAT:
			_change(buttons.button)
			buttons.take()
		_:
			if _held >= 0 and buttons.event != Gen4PoketchButtons.Event.NONE:
				_held = -1
				_draw_buttons()


func _press(which: int) -> void:
	if which >= FIRST_UP:
		_change(which)
		return
	_held = which
	sound(REFUSED if _stays_down(which) else PRESSED)
	if which == RESET:
		_value.fill(0)
		_write()
		_turn(Stage.SETTING)
	elif not _stays_down(which):
		_turn(_start() if which == START else _stop())
	_draw_buttons()


func _start() -> Stage:
	match _stage:
		Stage.PAUSED:
			_since += int(watch.ticks.call()) - _paused
		Stage.HUSHED:
			return Stage.SOUNDING
		_:
			_set_for = (_value[0] * 10 + _value[1]) * 60 + _value[2] * 10 + _value[3]
			if _set_for == 0:
				return _stage
			_since = watch.ticks.call()
			_elapsed = 0
	return Stage.RUNNING


func _stop() -> Stage:
	if _stage == Stage.SOUNDING:
		return Stage.HUSHED
	_paused = watch.ticks.call()
	return Stage.PAUSED


func _change(which: int) -> void:
	if _stage != Stage.SETTING or which < FIRST_UP:
		return
	var digit: int = (which - FIRST_UP) % DIGITS.size()
	_value[digit] = posmod(_value[digit] + (1 if which < FIRST_DOWN else -1), MOST[digit] + 1)
	_write()


func _count_down() -> void: ## `UpdateElapsedTime`
	var elapsed: int = (int(watch.ticks.call()) - _since) / 1000
	if elapsed == _elapsed:
		return
	_elapsed = elapsed
	var left: int = maxi(_set_for - elapsed, 0)
	_value.assign([left / 600, left / 60 % 10, left % 60 / 10, left % 10])
	_write()
	if left == 0:
		_turn(Stage.SOUNDING)


func _beat_belly() -> void: ## `Task_BeatSnorlaxHands`
	_beat_time += 1
	if _beat_time == BEAT:
		_beat_time = 0
		_beat = not _beat
		_put_hands(not _beat, _beat)
		sound(BEATS)
