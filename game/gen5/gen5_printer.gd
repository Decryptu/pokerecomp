class_name Gen5Printer
extends Gen4Printer

## Generation 5's print stream: [member speed] is the option's number, a negative wait draws that
## many characters a step, and a break either scrolls one line or empties the window.

const WAITS: Array[int] = [3, 1, -2, -4, 6] ## Slow, mid and fast, then what a text itself can ask for.
const FAST: int = 2
const FASTER: Array[int] = [1, 2, 3, 3, 4]
const SLOWER: Array[int] = [4, 0, 1, 3, 4]
const ARROW_PACE: int = 4
const CURSOR_PACE: int = 8
const ARROW_PLACES: int = 3
const AUTO_WAITS: Dictionary[State, int] = {State.WAIT_SCROLL: 8, State.WAIT_CLEAR: 50}

var ticks: int = 1: ## In a step: two on a screen that the games move at every vertical blank.
	set(value):
		ticks = value
		paged = value > 1
var paged: bool = false ## The arrow is that of the pages outside the field.
var patience: int = 0 ## At a break, the ticks after which the text goes on without a press; no arrow asks for one then.
var bare: bool = false ## No arrow at all.
var _own_wait: int = 0 ## Negative for characters a step, as in [constant WAITS].
var _begun: bool = false
var _first_colours := Vector3i.ZERO ## Ink, shadow and paper.
var _default_colours := Vector3i.ZERO


func finish() -> void: ## Without its breaks, which only a text in the making has.
	_begin()
	_parts = _parts.filter(func(part: Variant) -> bool: return part is Array or String(part) not in ["\r", "\f"])
	super()


func step(pad: Gen4Pad) -> void:
	pressed = false
	call = -1
	_begin()
	for tick: int in ticks:
		if not done and call < 0:
			_tick(pad)


func _begin() -> void:
	if not _begun:
		_begun = true
		_own_wait = WAITS[speed]
		_first_colours = Vector3i(window.ink, window.shadow, window.paper)
		_default_colours = _first_colours


func _print(pad: Gen4Pad) -> void:
	if hurry and not auto and _presses(pad):
		_hurried = true
	var pace: int = WAITS[FAST] if _hurried and not auto and _holds(pad) else _own_wait
	if _delay > 0:
		_delay -= 1
		return
	var left: int = maxi(-pace, 1)
	while left > 0 and not done:
		if _at >= _parts.size():
			done = true
		elif _next():
			continue
		elif _state != State.PRINT or call >= 0 or _delay > 0:
			return
		elif not _new_line():
			_delay = maxi(pace, 0)
		left -= 1
	done = done or _at >= _parts.size()


func _new_line() -> bool: ## Is what comes next.
	return _at < _parts.size() and _parts[_at] is String and String(_parts[_at]) == "\n"


func _holds(pad: Gen4Pad) -> bool:
	return pad.down(PokeButton.A) or pad.down(PokeButton.B) or by_touch and pad.touch != Gen4Pad.NO_TOUCH


func _stop(state: State) -> bool:
	if _new_line():
		_at += 1
	_pen = Vector2i(_home.x, _home.y + (Gen4Font.HEIGHT if state == State.WAIT_SCROLL else 0))
	return super(state)


func _passed(pad: Gen4Pad) -> bool:
	_arrow_delay += 1
	if auto:
		return _arrow_delay >= AUTO_WAITS[_state]
	if patience > 0:
		pressed = _presses(pad) or _arrow_delay > patience
		return pressed
	if paged and window is Gen5Window:
		(window as Gen5Window).cursor(_arrow_delay / CURSOR_PACE % ARROW_PLACES)
	elif not bare:
		window.arrow(_arrow_delay / ARROW_PACE % ARROW_PLACES)
	pressed = _presses(pad)
	return pressed


func _control(name: String, values: Array) -> bool:
	var value: int = int(values[0]) if not values.is_empty() else 0
	match name:
		"PAUSE":
			_delay = value
			return value == 0
		"DELAY":
			_own_wait = value
		"DELAY_BACK":
			_own_wait = WAITS[speed]
		"SPEED":
			_own_wait = WAITS[speed if value == 0 or value > 2 else FASTER[speed] if value == 1 else SLOWER[speed]]
		"EMPTY":
			window.empty()
		"CURSOR_BY":
			_pen.x += value if value < 0x8000 else value - 0x10000
		"ALN_CENTER":
			_pen.x = _home.x + maxi(_room() - _line_width(), 0) / 2
		"ALN_RIGHT":
			_pen.x = _home.x + _room() - _line_width() - 1 - value
		"INKS":
			if values.size() > 2:
				_default_colours = Vector3i(values[0], values[1], values[2])
				_use(_default_colours)
		"INKS_BACK":
			_use(_first_colours)
		_:
			return super(name, values)
	return true


func _room() -> int:
	return window.tiles.x * Nds2d.TILE - _home.x


func _use(colours: Vector3i) -> void:
	window.colours(colours.x, colours.y, colours.z)


func _colour(value: int) -> void:
	if value != 0xFF:
		_default_colours = Vector3i(value * 2 + 1, value * 2 + 2, window.paper)
	_use(_default_colours)
