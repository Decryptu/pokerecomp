class_name Gen4PoketchStopwatch
extends Gen4PoketchApp
## `stopwatch`: a Voltorb that blows the time away when it is held for long. The button is part of the background, drawn
## again for each of its looks.

enum Stage { STOPPED, RUNNING, HELD, BURSTING }
enum Look { REST, DOWN, RUNNING, BLINKING, QUICK, BURSTING, BURST }
enum Tiles { REST, DOWN, BRIGHT, NORMAL, DARK, BURST_DOWN, BURST } ## Sets the button is drawn of.
const TILES_OF: Dictionary[Look, Tiles] = {
	Look.REST: Tiles.REST, Look.DOWN: Tiles.DOWN, Look.RUNNING: Tiles.REST, Look.BURSTING: Tiles.BURST_DOWN, Look.BURST: Tiles.BURST,
}
const BLINKS: Dictionary[Look, int] = {Look.BLINKING: 7, Look.QUICK: 4, Look.BURSTING: 3} ## Steps.
const BUTTON := Rect2i(9, 9, 5, 11) ## Its left half, in tiles.
const FIRST_TILE: int = 2
const ROW: int = 37
const MIRRORED: int = 1 << 10
const VOLTORB: int = 10
const DIGITS: Array[int] = [32, 80, 128, 176]
const HOLD: Array[int] = [15, 75]
const BURSTS_AFTER: int = 90
const BURSTS_FOR: int = 60
const SETTLES: int = 81
const BANG: StringName = &"SEQ_SE_DP_POKETCH_006"
const DAY: int = 24 * 3600000

var _stage: Stage = Stage.STOPPED
var _look: Look = Look.REST
var _voltorb: Gen4Sprite
var _paper: Gen4Layer
var _digits: Array[Array] = []
var _running: bool = false
var _pressed: bool = false
var _was: Stage = Stage.STOPPED ## The one the button was held in.
var _since: int = 0 ## [member Gen4Poketch.ticks] of a start with no pause.
var _spent: int = 0 ## Milliseconds.
var _time: int = 0 ## Steps into the stage and into a blink.
var _blink_time: int = 0
var _blink: int = 0


func open() -> void:
	_paper = paper(21, 20)
	var numbers: Gen4Cells = digits()
	for x: int in DIGITS:
		_digits.append(add_row(numbers, 2, Vector2i(x, 40)))
	var look: Gen4Cells = cells(22, 18, 19)
	look.pixels = numbers.pixels + look.pixels # Its cells count the digits' tiles, which lie before its own.
	_voltorb = add(look, VOLTORB, Vector2i(112, 96), 2)
	buttons.add_circle(Vector2i(112, 112), 39).timers.assign(HOLD)
	_running = watch.memory.get("running", false)
	_since = watch.memory.get("since", 0)
	_spent = watch.memory.get("spent", 0)
	_change(Stage.RUNNING if _running else Stage.STOPPED, Look.RUNNING if _running else Look.REST)
	_write()


func close() -> void:
	watch.memory = {"running": _running, "since": _since, "spent": _spent}


func step() -> void:
	if _running:
		_write()
	_animate()
	match _stage:
		Stage.HELD: _hold()
		Stage.BURSTING: _burst()
		_: _listen()


func _change(stage: Stage, look: Look) -> void:
	_stage = stage
	_time = 0
	_pressed = false
	_wear(look)


func _wear(look: Look) -> void:
	_look = look
	_blink = 0
	_blink_time = 0
	_voltorb.visible = look != Look.REST
	_voltorb.play(VOLTORB + look)
	if TILES_OF.has(look):
		_draw_button(TILES_OF[look])
	else:
		_blink_once()
	if look == Look.DOWN:
		sound(PUSHED)
	elif look == Look.BURSTING:
		sound(BANG)


func _draw_button(tiles: Tiles) -> void: ## `UpdateButtonTiles`
	var first: int = FIRST_TILE + tiles * BUTTON.size.x
	for y: int in BUTTON.size.y:
		for x: int in BUTTON.size.x:
			_paper.put_entry(BUTTON.position.x + x, BUTTON.position.y + y, first + y * ROW + x)
			_paper.put_entry(BUTTON.position.x + BUTTON.size.x * 2 - 1 - x, BUTTON.position.y + y, first + y * ROW + x | MIRRORED)


func _animate() -> void:
	if not BLINKS.has(_look):
		return
	_blink_time += 1
	if _blink_time == BLINKS[_look]:
		_blink_time = 0
		_blink_once()


func _blink_once() -> void:
	_blink += 1
	if _look == Look.BURSTING:
		_draw_button(Tiles.BURST_DOWN + _blink % 2 as Tiles)
	else:
		_draw_button(Tiles.BRIGHT + _blink % 3 as Tiles)
		sound(PUSHED)


func _listen() -> void:
	if not _pressed:
		if buttons.event == Gen4PoketchButtons.Event.TOUCH:
			_pause()
			_pressed = true
			_wear(Look.DOWN)
		return
	match buttons.event:
		Gen4PoketchButtons.Event.DRAG:
			_change(Stage.STOPPED, Look.REST)
		Gen4PoketchButtons.Event.TAP:
			_let_go(_stage)
		Gen4PoketchButtons.Event.TIMER:
			_was = _stage
			_change(Stage.HELD, Look.BLINKING)


func _let_go(was: Stage) -> void:
	if was == Stage.RUNNING:
		_change(Stage.STOPPED, Look.REST)
		return
	_running = true
	_since = int(watch.ticks.call()) - _spent
	_change(Stage.RUNNING, Look.RUNNING)


func _pause() -> void:
	if _running:
		_spent = int(watch.ticks.call()) - _since
		_running = false


func _hold() -> void:
	match buttons.event:
		Gen4PoketchButtons.Event.TAP:
			_let_go(_was)
		Gen4PoketchButtons.Event.DRAG:
			_change(Stage.STOPPED, Look.REST)
		Gen4PoketchButtons.Event.LATER_TIMER:
			_change(Stage.BURSTING, Look.QUICK)


func _burst() -> void: ## `State_ResetSequence`
	_time += 1
	if _time == BURSTS_AFTER:
		_wear(Look.BURSTING)
	elif _time == BURSTS_AFTER + BURSTS_FOR:
		_wear(Look.BURST)
		_spent = 0
		_write()
	elif _time == BURSTS_AFTER + BURSTS_FOR + SETTLES:
		_change(Stage.STOPPED, Look.REST)


func _write() -> void:
	var time: int = (int(watch.ticks.call()) - _since if _running else _spent) % DAY
	var values: Array[int] = [time / 3600000, time / 60000 % 60, time / 1000 % 60, time % 1000 / 10]
	for index: int in values.size():
		write(_digits[index], values[index])
