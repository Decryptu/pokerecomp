class_name Gen3FieldMenu
extends RefCounted # `script_menu.c`'s `yesnobox` and `multichoice` windows and input tasks, on [Gen3FieldMessage]'s BG0.

const NOTHING: int = -1
const B_RESULT: int = 127
const MAX_WIDTH: Dictionary = {&"ruby": 28, &"firered": 28, &"emerald": 28}
const ROW_HEIGHT: Dictionary = {&"ruby": 16, &"firered": 14, &"emerald": 16}
const ROW_TOP: Dictionary = {&"ruby": 0, &"firered": 2, &"emerald": 1}
const TEXT_LEFT: Dictionary = {&"ruby": 0, &"firered": 8, &"emerald": 8} # R/S put a box around the row instead of ▶ before it.
const FRLG_HEIGHTS: Array[int] = [1, 2, 4, 6, 7, 9, 11, 13, 14] # GetMCWindowHeight.
const YES_NO: Dictionary = {&"ruby": Rect2i(21, 9, 5, 4), &"firered": Rect2i(21, 9, 6, 4), &"emerald": Rect2i(21, 9, 5, 4)}
const LIST_RIGHT: int = 29
const YES_NO_DELAY: int = 5
const CHOICE_DELAY: Dictionary = {&"ruby": 2, &"firered": 0, &"emerald": 2}
const CURSOR: int = 0xEF # ▶.
const ARROWS_Y: Dictionary = {&"ruby": Vector2i(0, 0), &"firered": Vector2i(0, 2), &"emerald": Vector2i(0, 2)} # From the window's top and bottom.

var active: bool = false
var beside: Dictionary = {} # What the chosen row shows elsewhere: `notes`, and with `goods` they go in the message box.
var _message: Gen3FieldMessage
var _engine: StringName
var _area := Rect2i()
var _cursor: int = 0
var _count: int = 0
var _columns: int = 1
var _column_width: int = 0
var _yes_no: bool = false
var _ignore_b: bool = false
var _wrap: bool = false
var _delay: int = 0
var _lines: Array[PackedByteArray] = []
var _visible: int = 0 # The rows a list shows at once; it scrolls when there are more.
var _top: int = 0
var _first: int = 0 # The first row's pixel.
var _box := Vector2i.ZERO # R/S's cursor.
var _cancel: int = B_RESULT
var _then: Callable # Turns the row picked into what the script reads.


func _init(message: Gen3FieldMessage, engine: StringName) -> void:
	_message = message
	_engine = engine


func open(request: Dictionary) -> void: # ScriptMenu_YesNo, ScriptMenu_Multichoice and ScriptMenu_MultichoiceGrid.
	var choices: Array = request["choices"]
	_yes_no = request.get("yes_no", false)
	_ignore_b = request.get("ignore_b", false)
	_columns = maxi(int(request.get("columns", 1)), 1)
	_count = choices.size()
	_cursor = int(request.get("default", 0))
	_visible = mini(int(request.get("visible", _count)), _count)
	_top = clampi(_cursor - _visible + 1, 0, _count - _visible)
	_then = request.get("then", Callable())
	_first = int(request["first"]) if request.has("first") else 0 if _engine == &"firered" and request.has("visible") else int(ROW_TOP[_engine]) # FRLG's `ListMenu` rows start higher.
	_cancel = int(request.get("cancel", B_RESULT))
	_wrap = _count > 3 and _visible == _count
	_delay = YES_NO_DELAY if _yes_no else CHOICE_DELAY[_engine]
	var width: int = 0
	_lines = []
	for choice: String in choices:
		_lines.append(Gen3Text.encode(choice))
		width = maxi(width, _message.text_width(_lines.back()))
	var cells: int = (width + 7) / 8 if _engine == &"ruby" else mini((width + 9) / 8 + 1, MAX_WIDTH[_engine])
	_column_width = (cells + int(_engine == &"ruby")) * 8 # R/S leave a cell between columns.
	_area = _window(request, cells)
	_box = Vector2i(cells if _columns > 1 else _area.size.x, 2) * 8
	_message.draw_window(_area, Gen3FieldMessage.MENU_TILE)
	_draw_rows()
	active = true
	beside = request.get("beside", {})
	_describe()


func chosen() -> int:
	return _cursor


func _describe() -> void:
	if beside.has("goods"):
		_message.describe(beside["notes"][_cursor])


func step(pressed: Array[int], requests: Array) -> int: # The result the script reads, or [constant NOTHING].
	if not active:
		return NOTHING
	if _delay > 0:
		_delay -= 1
		return NOTHING
	if PokeButton.A in pressed:
		requests.append({"kind": "sound", "name": "select"})
		return _close(int(_cursor == 0) if _yes_no else _cursor)
	if PokeButton.B in pressed and not _ignore_b:
		requests.append({"kind": "sound", "name": "select"})
		return _close(0 if _yes_no else _cancel)
	for button: int in pressed:
		_move(button, requests)
	return NOTHING


func _close(result: int) -> int:
	active = false
	_message.erase_window(_area)
	return int(_then.call(result)) if _then.is_valid() else result


func _window(request: Dictionary, cells: int) -> Rect2i:
	if _yes_no:
		return YES_NO[_engine]
	var asked: Rect2i = request.get("window", Rect2i())
	if asked.size.y > 0: # A scripted list's own window, as wide as its text where it names no width.
		var across: int = asked.size.x if asked.size.x > 0 else cells
		return Rect2i(mini(asked.position.x, LIST_RIGHT - across), asked.position.y, across, asked.size.y)
	var rows: int = ceili(float(_visible) / _columns)
	var height: int = (FRLG_HEIGHTS[rows] if rows < FRLG_HEIGHTS.size() else 1) if _engine == &"firered" else rows * 2
	var width: int = _columns * _column_width / 8 - int(_engine == &"ruby")
	var left: int = int(request["left"])
	if left + width > MAX_WIDTH[_engine]:
		left = maxi(MAX_WIDTH[_engine] - width, 0)
	return Rect2i(left + 1, int(request["top"]) + 1, width, height) # Scripts name the corner of the frame.


func _cell(index: int) -> Vector2i:
	var row: int = (index - _top) / _columns
	return Vector2i(index % _columns * _column_width, row * int(ROW_HEIGHT[_engine]) + _first)


func _move(button: int, requests: Array) -> void:
	var delta: int = 0
	match button:
		PokeButton.UP: delta = -_columns
		PokeButton.DOWN: delta = _columns
		PokeButton.LEFT: delta = -1 if _columns > 1 else 0
		PokeButton.RIGHT: delta = 1 if _columns > 1 else 0
	if delta == 0:
		return
	var next: int = _cursor + delta
	if _wrap and _columns == 1:
		next = posmod(next, _count)
	next = clampi(next, 0, _count - 1)
	if next == _cursor:
		return
	requests.append({"kind": "sound", "name": "select"})
	var old: Vector2i = _cell(_cursor)
	_cursor = next
	_describe()
	var top: int = clampi(_top, _cursor - _visible + 1, _cursor) if _visible < _count else _top
	if top != _top:
		_top = top
		_message.clear_rect_on(Gen3FieldMessage.MENU_TILE, _area.size, Rect2i(Vector2i.ZERO, _area.size * 8))
		_draw_rows()
		return
	if _engine != &"ruby":
		_message.clear_rect_on(Gen3FieldMessage.MENU_TILE, _area.size, Rect2i(old, Vector2i(8, 14)))
	_draw_cursor()


func arrows() -> Array: # `AddScrollIndicatorArrowPair`: `[centre, points down]` over and under a list with more to show.
	if not active or _visible == _count:
		return []
	var middle: int = _area.position.x * 8 + (_area.size.x / 2 * 8 + 4 if _engine == &"emerald" else _area.size.x * 4)
	var ends: Vector2i = ARROWS_Y[_engine] + Vector2i(_area.position.y, _area.end.y) * 8
	var out: Array = []
	if _top > 0:
		out.append([Vector2i(middle, ends.x), false])
	if _top + _visible < _count:
		out.append([Vector2i(middle, ends.y), true])
	return out


func _draw_rows() -> void:
	for index: int in range(_top, _top + (_visible if _visible < _count else _count)):
		_message.print_on(Gen3FieldMessage.MENU_TILE, _area.size, _cell(index) + Vector2i(TEXT_LEFT[_engine], 0), _lines[index])
	_draw_cursor()


func _draw_cursor() -> void:
	if _engine == &"ruby":
		_message.put_box(_area, Rect2i(_cell(_cursor), _box))
		return
	_message.print_on(Gen3FieldMessage.MENU_TILE, _area.size, _cell(_cursor), PackedByteArray([CURSOR]))
