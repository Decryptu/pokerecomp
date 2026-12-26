class_name Gen4PoketchRoulette
extends Gen4PoketchSheet
## `roulette`: an arrow that turns over whatever was drawn around it. A stop pressed early waits for its full speed.

enum Stage { STILL, STARTING, FULL, SLIPPING, SLOWING, CLEARING }
enum { START, STOP, CLEAR }
const DOTS := Vector2i(78, 75)
const SIZE := Vector2i(155, 149) ## Pixels.
const ARROW := Vector2i(96, 96)
const BUTTONS: Array[Vector2i] = [Vector2i(187, 50), Vector2i(187, 96), Vector2i(187, 142)]
const QUICKEN: int = 336 ## 65536ths of a turn.
const FASTEST: int = 12288
const STOPPING: int = 6656
const SLOW: int = 80
const SLIP: int = 8 ## Once in so many the arrow goes on for a step.
const STOPPED: StringName = &"SEQ_SE_DP_POKETCH_011"

var _arrow: Gen4Sprite
var _buttons: Array[Gen4Sprite] = []
var _stage: Stage = Stage.STILL
var _speed: int = 0
var _angle: int = 0
var _stops: bool = false
var _taken := PackedByteArray() ## Dots no stroke starts on: all those of steep strokes, but of flat ones only the first.


func open() -> void:
	paper(86, 85)
	_open_sheet()
	var look: Gen4Cells = cells(89, 87, 88)
	_arrow = add(look, 0, ARROW)
	for which: int in BUTTONS.size():
		_buttons.append(add(look, 1 + which * 2, BUTTONS[which]))
		var top: int = BUTTONS[which].y - 16
		buttons.add(167, top, 207, top + 32)
	_press(false, true, false)
	_taken.resize(DOTS.x * DOTS.y)


func _press(start: bool, stop: bool, clear: bool) -> void: ## Which of the buttons are down.
	var down: Array[bool] = [start, stop, clear]
	for which: int in down.size():
		_buttons[which].play(1 + which * 2 + int(down[which]))


func step() -> void:
	_turn()
	match _stage:
		Stage.STILL:
			if watch.calm():
				_choose()
		Stage.CLEARING:
			_clear()
		_:
			if buttons.took(Gen4PoketchButtons.Event.TOUCH):
				_interrupt()


func _choose() -> void:
	if not buttons.took(Gen4PoketchButtons.Event.TOUCH):
		_draw()
		return
	sound(REFUSED if buttons.button == STOP else PRESSED)
	if buttons.button == START:
		_press(true, false, true)
		_stage = Stage.STARTING
		_stops = false
		_speed = 0
	elif buttons.button == CLEAR:
		_press(false, true, true)
		_stage = Stage.CLEARING


func _interrupt() -> void:
	if buttons.button == STOP and not _stops:
		_press(true, true, true)
		_stops = true
		sound(PRESSED)
	elif not _stops:
		sound(REFUSED)


func _clear() -> void:
	var event: Gen4PoketchButtons.Event = buttons.take()
	if event not in [Gen4PoketchButtons.Event.DRAG, Gen4PoketchButtons.Event.TAP]:
		return
	_press(false, true, false)
	_stage = Stage.STILL
	if event == Gen4PoketchButtons.Event.TAP:
		_taken.fill(0)
		_sheet.fill(PAPER)


func _draw() -> void:
	var from: Vector2i = _at
	var on: bool = _under_pen(SIZE)
	if on and _drawing:
		var steep: bool = absi(_at.x - from.x) <= absi(_at.y - from.y)
		for dot: Vector2i in between(from, _at):
			_blacken(dot)
			if steep and dot != _at:
				_taken[dot.y * DOTS.x + dot.x] = 1
	elif on and _taken[_at.y * DOTS.x + _at.x] == 0:
		_taken[_at.y * DOTS.x + _at.x] = 1
		_blacken(_at)
	else:
		on = false
	_drawing = on


func _turn() -> void: ## `Task_RunSpinner`
	match _stage:
		Stage.STARTING:
			_speed = mini(_speed + QUICKEN, FASTEST)
			if _speed == FASTEST:
				_stage = Stage.FULL
		Stage.FULL:
			if _stops:
				_stage = Stage.SLIPPING
		Stage.SLIPPING:
			_speed = STOPPING
			if randi() % SLIP != 0:
				_stage = Stage.SLOWING
		Stage.SLOWING:
			_speed -= SLOW
			if _speed <= 0:
				_stage = Stage.STILL
				_press(false, true, false)
				sound(STOPPED)
				return
		_:
			return
	_angle = _angle + _speed & 0xFFFF
	_arrow.tilt = _angle
