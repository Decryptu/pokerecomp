class_name Gen3Printer
extends RefCounted # `RenderText` onto a window's own [Image], for screens outside the field: speed, scrolling, prompts and the colour codes.

enum State { TEXT, WAIT, CLEAR, SCROLL_WAIT, SCROLL, PAUSE, DONE }

const ARROW_DELAY: int = 8
const AUTO_WAIT: int = 120
const ARROW_FRAMES: Array[int] = [0, 1, 2, 1]
const SPEEDS: Dictionary = {&"emerald": [8, 4, 1], &"firered": [8, 4, 1], &"ruby": [6, 3, 1]} # By the OPTION screen's TEXT SPEED.

var image: Image
var state: State = State.DONE
var auto: bool = false # `gTextFlags.autoScroll`: its prompts answer themselves after [constant AUTO_WAIT] frames.
var _font: Gen3Font
var _palette := PackedInt32Array()
var _base: Array = []
var _colors: Array = [] # Text, shadow and paper as palette indices; paper 0 is clear.
var style: StringName
var _line: int = 16
var _top := Vector2i.ZERO
var _text := PackedByteArray()
var _at: int = 0
var _pen := Vector2i.ZERO
var _delay: int = 0
var _speed: int = 0
var _scroll: int = 0
var _hurried: bool = false
var _arrow: Array[Image] = []
var _arrow_clock: int = 0
var _waited: int = 0


func _init(font: Gen3Font, size: Vector2i, palette: PackedInt32Array, colors: Array, options: Dictionary = {}) -> void: # Options: `style`, `line`, `top` (the first glyph's corner) and `arrow` ([method arrow_frames]).
	_font = font
	_palette = palette
	_base = colors
	_colors = colors.duplicate()
	style = options.get("style", Gen3Font.NORMAL)
	_line = int(options.get("line", 16))
	_top = options.get("top", Vector2i.ZERO)
	_arrow.assign(options.get("arrow", []))
	image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	clear()


static func arrow_frames(data: GameData, engine: StringName, palette: PackedInt32Array) -> Array[Image]: # The box's down arrow, by the field printer's own strip.
	var out: Array[Image] = []
	var bytes: PackedByteArray = data.world_text_box().get("arrow", PackedByteArray())
	if bytes.is_empty():
		return out
	var frlg: bool = engine == &"firered"
	var sheet: Image = Gen3Canvas.tiles(bytes, palette, 16 if frlg else 1)
	var size := Vector2i(10, 12) if frlg else Vector2i(8, 16)
	for pose: int in 3:
		var from := Vector2i(pose * 16, 0) if frlg else Vector2i(0, pose * (16 if engine == &"ruby" else 1))
		out.append(sheet.get_region(Rect2i(from, size)))
	return out


func start(text: Variant, speed: int = 0, keep: bool = false) -> void: # [param speed] is a frame count from [constant SPEEDS]; 0 prints everything up to the first prompt at once.
	_text = text if text is PackedByteArray else Gen3Text.encode(String(text))
	_at = 0
	_colors = _base.duplicate()
	_speed = maxi(speed - 1, 0) if speed > 0 else -1
	_delay = 0
	_hurried = false
	_pen = _top
	state = State.TEXT
	if not keep:
		clear()
	if _speed < 0:
		_run_text()


func clear() -> void:
	image.fill(Color(0, 0, 0, 0))
	if int(_colors[2]) != 0:
		image.blend_rect(Gen3Canvas.solid(image.get_size(), _palette[_colors[2]]), Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO)


func done() -> bool:
	return state == State.DONE


func waiting() -> bool: # On a prompt the player must answer.
	return state in [State.WAIT, State.CLEAR, State.SCROLL_WAIT] and not auto


func frame(held: bool, pressed: bool) -> bool: # A or B; true on a frame a prompt was answered, which sounds `select`.
	match state:
		State.TEXT: _step_text(held, pressed)
		State.PAUSE:
			_delay -= 1
			if _delay <= 0:
				state = State.TEXT
				_delay = 0
		State.WAIT, State.CLEAR, State.SCROLL_WAIT: return _prompt(pressed)
		State.SCROLL: _scroll_step()
	return false


func _step_text(held: bool, pressed: bool) -> void:
	if held and _hurried:
		_delay = 0
	if _delay > 0 and _speed > 0:
		_delay -= 1
		if pressed:
			_hurried = true
			_delay = 0
		return
	_delay = _speed
	if _speed < 0:
		_run_text()
	else:
		while state == State.TEXT and not _unit():
			pass


func _run_text() -> void:
	while state == State.TEXT:
		_unit()


func _prompt(pressed: bool) -> bool:
	if state != State.WAIT and not auto:
		_draw_arrow()
	_waited += 1
	if _waited <= AUTO_WAIT if auto else not pressed:
		return false
	if state == State.CLEAR:
		clear()
		_pen = _top
	if state == State.SCROLL_WAIT:
		_clear_arrow()
		_scroll = _line
		state = State.SCROLL
	else:
		state = State.TEXT
		if _speed < 0:
			_run_text()
	return not auto


func _scroll_step() -> void:
	if _scroll <= 0:
		_pen.x = _top.x
		state = State.TEXT
		return
	var step: int = mini(4 if _speed <= 0 else (2 if _speed < 4 else 1), _scroll)
	var size: Vector2i = image.get_size()
	var kept: Image = image.get_region(Rect2i(0, step, size.x, size.y - step))
	clear()
	image.blit_rect(kept, Rect2i(Vector2i.ZERO, kept.get_size()), Vector2i.ZERO)
	_scroll -= step


func _next() -> int:
	_at += 1
	return _text[_at - 1] if _at <= _text.size() else Gen3Text.EOS


func _unit() -> bool: # One character or code; true where a printed glyph ends the frame's work.
	var code: int = _next()
	match code:
		Gen3Text.EOS: state = State.DONE
		Gen3Text.NEWLINE: _pen = Vector2i(_top.x, _pen.y + _line)
		Gen3Text.PLACEHOLDER: _at += 1
		Gen3Text.EXT_CTRL_CODE: _control(_next())
		0xFB: _wait(State.CLEAR)
		0xFA: _wait(State.SCROLL_WAIT)
		_:
			_glyph(code)
			return true
	return state != State.TEXT


func _wait(at: State) -> void:
	state = at
	_arrow_clock = 0
	_waited = 0


func _glyph(code: int) -> void:
	_pen.x = _font.draw(image, _pen, PackedByteArray([code]), PackedInt32Array([_palette[_colors[0]], _palette[_colors[1]]]), style)


func _control(code: int) -> void: # The codes menus and battles print with; [constant Gen3Text.EXT_CTRL_CODES] has every width.
	match code:
		1: _colors[0] = _next()
		2: _colors[2] = _next()
		3: _colors[1] = _next()
		4:
			var text: int = _next()
			var paper: int = _next()
			_colors = [text, _next(), paper]
		8:
			_delay = _next()
			state = State.PAUSE
		9: _wait(State.WAIT)
		13, 18: _pen.x = _top.x + _next()
		14: _pen.y = _top.y + _next()
		15:
			clear()
			_pen = _top
		17: _pen.x += _next()
		19: _pen.x = maxi(_pen.x, _top.x + _next())
		_: _at += int(Gen3Text.EXT_CTRL_CODES[code][1]) - 1 if code < Gen3Text.EXT_CTRL_CODES.size() else 0


func _draw_arrow() -> void:
	if _arrow.is_empty():
		return
	if _arrow_clock % ARROW_DELAY == 0:
		_clear_arrow()
		var picture: Image = _arrow[ARROW_FRAMES[_arrow_clock / ARROW_DELAY & 3]]
		image.blend_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), _pen)
	_arrow_clock += 1


func _clear_arrow() -> void:
	if not _arrow.is_empty():
		var area := Rect2i(_pen, _arrow[0].get_size()).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
		image.fill_rect(area, Color(0, 0, 0, 0))
		if int(_colors[2]) != 0:
			image.blend_rect(Gen3Canvas.solid(area.size, _palette[_colors[2]]), Rect2i(Vector2i.ZERO, area.size), area.position)
