class_name Gen4Printer
extends RefCounted

## `render_text.c`'s printer: a text into a [Gen4Window], a character at a time, stopping for a
## press where the text asks for one.

enum State { PRINT, WAIT_CLEAR, WAIT_SCROLL, SCROLL, PAUSE }
const TICKS: int = 2 ## The print queue runs twice in each pass of the main loop.
const SPEEDS: Array[int] = [8, 4, 1] ## `Options_TextFrameDelay` for slow, mid and fast.
const ARROW_DELAY: int = 8
const AUTO_WAIT: int = 100

var window: Gen4Window
var font: Gen4Font
var done: bool = false
var pressed: bool = false ## A button took it past a stop on this step, which is heard.
var call: int = -1 ## The number of a `{WAIT n}` the text just passed.
var speed: int = 1
var hurry: bool = true ## `canABSpeedUpPrint`.
var by_touch: bool = true ## `canTouchSpeedUpPrint`: a touch counts as a button.
var auto: bool = false ## `autoScroll`: stops go by on their own.
var hasty: bool = false ## `speedUpAutoScroll`: and a button takes it past them before that.
var _parts: Array = [] ## Characters, and controls as `[name, arguments]`.
var _at: int = 0
var _home: Vector2i
var _pen: Vector2i
var _spacing: int
var _state: State = State.PRINT
var _delay: int = 0
var _hurried: bool = false
var _scroll: int = 0
var _arrow: int = 0
var _arrow_delay: int = 0
var _double: bool = false
var _kept: int = 0xFF ## `cacheColor`.


func _init(target: Gen4Window, with_font: Gen4Font, text: String, at: Vector2i = Vector2i.ZERO, spacing: int = 0) -> void:
	window = target
	font = with_font
	_home = at
	_pen = at
	_spacing = spacing
	_parts = split(text)


static func split(text: String) -> Array:
	var out: Array = []
	var at: int = 0
	while at < text.length():
		var close: int = text.find("}", at) if text[at] == "{" else -1
		if close < 0:
			out.append(text[at])
			at += 1
			continue
		var inside: PackedStringArray = text.substr(at + 1, close - at - 1).split(" ", false, 1)
		var values: Array = []
		for value: String in (inside[1].split(",") if inside.size() > 1 else PackedStringArray()):
			values.append(value.to_int())
		out.append([inside[0] if not inside.is_empty() else "", values])
		at = close + 1
	return out


func finish() -> void: ## Everything at once, through the stops.
	while _at < _parts.size():
		if not _next():
			_state = State.PRINT
	done = true


func step(pad: Gen4Pad) -> void:
	pressed = false
	call = -1
	for tick: int in TICKS:
		if not done and call < 0:
			_tick(pad)


func waiting() -> bool: ## Stopped for a press.
	return _state == State.WAIT_CLEAR or _state == State.WAIT_SCROLL


func _tick(pad: Gen4Pad) -> void:
	match _state:
		State.PRINT:
			_print(pad)
		State.WAIT_CLEAR, State.WAIT_SCROLL:
			if _passed(pad):
				window.arrow(-1)
				if _state == State.WAIT_CLEAR:
					window.empty()
					_pen = _home
					_state = State.PRINT
				else:
					_scroll = Gen4Font.HEIGHT
					_pen.x = _home.x
					_state = State.SCROLL
		State.SCROLL:
			if _scroll > 0:
				window.scroll(mini(_scroll, 4))
				_scroll -= mini(_scroll, 4)
			else:
				_state = State.PRINT
		State.PAUSE:
			if _delay > 0:
				_delay -= 1
			else:
				_state = State.PRINT


func _print(pad: Gen4Pad) -> void: ## `RenderText`'s first state, which goes round again for a control: a slow text waits after a new line too.
	while true:
		if _hurried and (pad.down(PokeButton.A) or pad.down(PokeButton.B) or by_touch and pad.touch != Gen4Pad.NO_TOUCH):
			_delay = 0
		if _delay > 0:
			_delay -= 1
			if hurry and (pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or by_touch and pad.touched):
				_hurried = true
				_delay = 0
			return
		_delay = speed - 1
		if _at >= _parts.size():
			done = true
			return
		if not _next():
			return


func _next() -> bool: ## One part of the text. False once something was drawn or has to be waited for.
	var part: Variant = _parts[_at]
	_at += 1
	if part is Array:
		return _control(part[0], part[1])
	match part as String:
		"\n":
			_pen = Vector2i(_home.x, _pen.y + Gen4Font.HEIGHT)
			return true
		"\r":
			return _stop(State.WAIT_CLEAR)
		"\f":
			return _stop(State.WAIT_SCROLL)
	_pen.x += window.put_glyph(font, part, _pen, _double) + _spacing
	return false


func _stop(state: State) -> bool:
	_state = state
	_arrow = 0
	_arrow_delay = 0
	return false


func _control(name: String, values: Array) -> bool:
	var value: int = int(values[0]) if not values.is_empty() else 0
	match name:
		"COLOR":
			_colour(value)
		"PAUSE":
			_delay = value
			_state = State.PAUSE
			return false
		"WAIT":
			call = value
			return false
		"CURSOR_X":
			_pen.x = value
		"CURSOR_Y":
			_pen.y = value
		"ALN_CENTER", "ALN_RIGHT":
			var room: int = maxi(window.tiles.x * Nds2d.TILE - _line_width(), 0)
			_pen.x = _home.x if room == 0 else _home.x + room / 2 if name == "ALN_CENTER" else room
		"YESNO":
			window.indicator(value)
		"SIZE":
			_double = value == 200
	return true


func _line_width() -> int: ## `FontID_FlatArray_GetWidthFirstLine`, from the pen on.
	var out: int = 0
	for index: int in range(_at, _parts.size()):
		var part: Variant = _parts[index]
		if part is Array:
			continue
		if part as String in Gen4Text.BREAKS.values():
			break
		out += font.width(part) + _spacing
	return maxi(out - _spacing, 0)


func _colour(value: int) -> void: ## A colour is a pair, ink then shadow; 255 swaps with the one put aside.
	var chosen: int = value
	if value == 0xFF:
		chosen = _kept - 100
		_kept = (window.ink - 1) / 2 + 100
		if chosen < 0 or chosen > 6:
			return
	elif value >= 100:
		_kept = value
		return
	window.ink = chosen * 2 + 1
	window.shadow = chosen * 2 + 2


func _passed(pad: Gen4Pad) -> bool:
	if auto:
		_arrow_delay += 1
		pressed = hasty and _presses(pad)
		return pressed or _arrow_delay > AUTO_WAIT
	if _arrow_delay > 0:
		_arrow_delay -= 1
	else:
		window.arrow(_arrow)
		_arrow += 1
		_arrow_delay = ARROW_DELAY
	pressed = _presses(pad)
	return pressed


func _presses(pad: Gen4Pad) -> bool:
	return pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or by_touch and pad.touched
