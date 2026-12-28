class_name Gen5EntreeListPage
extends Gen5EntreeScreen
## What the Entree's lists of missions and of Pass Powers share (`monolith_mission_select.c`): rows that the pad steps through and the pen drags or flicks.

const ROW: int = 32 ## Dots.
const FIRST_SCROLL: int = 8
const UNIT: int = 256 ## To a dot.
const FRICTION: int = 0xC0 ## Of those, at each vertical blank.
const SEEN: int = 192
const NOBODY: int = 0 ## The first row and the last are empty.
const NAME_AT: int = 32
const NAME_TILES: int = 23
const PAINTED := Vector2i(3, 25) ## The columns with a row's colours.
const CHOSEN_ROW: int = 3
const ABOVE: int = 24 ## Rows show between these,
const BELOW: int = 168
const SIDES := Vector2i(24, 224) ## and the pen takes hold of them between those.
const TAP: int = 4 ## Dots that the pen may stray by.
const START_AT := Vector2i(64, 180)
const START_AREA := Rect2i(16, 172, 97, 17)
const BAR_LINES := Vector2i(21, 24)
const TITLE := Rect2i(0, 0, 32, 3)
const TITLE_AT := Vector2i(24, 4)

var cursor: int = NOBODY
var _count: int = 0 ## Both empty rows included.
var _scroll: int = FIRST_SCROLL * UNIT
var _speed: int = 0
var _dragging: bool = false
var _pen: int = 0
var _tapped: int = -1 ## Where the pen came down, for as long as it stays there.
var _plain: int = 0 ## The colours of the rows without the cursor.
var _rows: Gen4Layer
var _names: Array[Gen4Sprite] = []
var _start: Array[Gen4Sprite]
var _more: Array[Gen4Sprite] = []


func _init(game_data: GameData, game_state: Gen5State, title: Line, start: Line, with_pen: bool) -> void:
	super(game_data, game_state)
	by_pen = with_pen
	_rows = _over_back(bottom, Member.LOWER_TILES, Member.ROWS)
	_open_frame()
	_window(bottom, TITLE).write(Gen5Font.of(data), texts[title], TITLE_AT.x, TITLE_AT.y)
	_start = _button(Look.NARROW, START_AT, start, true, 0)
	_more = [_object(Look.MORE_ABOVE, Vector2i(128, 28), 1, 0), _object(Look.MORE_BELOW, Vector2i(128, 164), 1, 0)]


func _open_frame() -> void: ## Its last tiles are empty, and make room for the bar's.
	var frame: Gen4Layer = bottom.layer(Layer.FRAME)
	var tiles: PackedByteArray = frame.tiles.duplicate()
	var bar: PackedInt32Array = frame.entries.slice(BAR_LINES.x * 32, BAR_LINES.y * 32)
	frame.load_tiles(files, ARCHIVE, Member.LOWER_TILES)
	var first: int = (frame.tiles.size() - tiles.size()) / (Nds2d.TILE * Nds2d.TILE)
	frame.put_tiles(tiles, first)
	frame.load_map(files, ARCHIVE, Member.FRAME)
	for index: int in bar.size():
		frame.put_entry(index % 32, BAR_LINES.x + index / 32, bar[index] + first)


func _list(names: Array, inks: Array) -> void: ## Fills it, with [param inks] for each.
	_count = names.size() + 2
	for index: int in names.size():
		_names.append(_caption(names[index], NAME_TILES, Vector2i.ZERO, inks[index], 3, 0))
	if names.size() < SEEN / ROW + 1:
		var end: int = (_count - 1) * ROW / Nds2d.TILE
		_rows.fill(Rect2i(0, end, 32, 32 - end), 0)
	_place()


func _place() -> void:
	var from: int = _scroll / UNIT
	_rows.scroll.y = from % (ROW * 2)
	for index: int in _names.size():
		var y: int = (index + 1) * ROW - from + FIRST_SCROLL
		_names[index].position = Vector2(NAME_AT + NAME_TILES * Nds2d.TILE / 2, y + Nds2d.TILE)
		_names[index].visible = y > -Nds2d.TILE * 2 and y < SEEN
	_more[0].visible = _scroll > FIRST_SCROLL * UNIT
	_more[1].visible = from < _last_scroll()
	_paint()


func _last_scroll() -> int: ## In dots.
	return maxi(_count * ROW - FIRST_SCROLL - SEEN, FIRST_SCROLL)


func _paint() -> void: ## The cursor's row is the only one with other colours.
	_rows.repaint(Rect2i(PAINTED.x, 0, PAINTED.y, 32), _plain)
	var from: int = _scroll / UNIT
	if cursor != NOBODY and cursor - from / ROW in range(SEEN / ROW + 1):
		var y: int = ((cursor - from / ROW) * ROW + from % (ROW * 2) - from % ROW) % 256
		_rows.repaint(Rect2i(PAINTED.x, y / Nds2d.TILE, PAINTED.y, ROW / Nds2d.TILE), CHOSEN_ROW)


func _tell() -> void:
	_point(NOBODY)
	Gen4Talk.drop(await _said(_help(), true))
	_point(NOBODY if by_pen else 1)
	while pad.touch != Gen4Pad.NO_TOUCH or pad.down(PokeButton.A) or pad.down(PokeButton.B):
		await stepped
	var answer: Dictionary = {}
	while answer.is_empty():
		await stepped
		if _wants_back():
			await _go_back()
			break
		if _heed():
			answer = await _choose()
	finish(answer)


func _help() -> String:
	return ""


func _said(text: String, waits: bool = false) -> Gen5Window:
	var out: Gen5Window = await _say(text)
	if waits:
		await _answered()
	return out


func _choose() -> Dictionary: ## What the page is left with, if anything.
	return {}


func _alive(_row: int) -> bool: ## Whether it can be chosen.
	return true


func _show(_row: int) -> void: ## On the upper screen, and next to the button.
	pass


func _sideways(_by: int) -> void:
	pass


func _point(row: int) -> void:
	cursor = row
	_paint()
	_rows_glow.mode = Gen5EntreeGlow.Mode.STILL if row == NOBODY else Gen5EntreeGlow.Mode.PULSE
	_buttons_glow.mode = Gen5EntreeGlow.Mode.STILL
	_start[0].row = 0
	for part: Gen4Sprite in _start:
		part.visible = row != NOBODY and _alive(row)
	_show(row)


func _heed() -> bool: ## Whether the cursor's row was chosen.
	var chosen: bool = _by_keys() if _uses_keys() else _by_pen()
	if _speed != 0 and not _dragging:
		_drift()
	return chosen


func _uses_keys() -> bool:
	return [PokeButton.A, PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT].any(pad.down)


func _by_keys() -> bool:
	_speed = 0
	_dragging = false
	by_pen = false
	var from: int = _scroll / UNIT + ABOVE
	if cursor == NOBODY:
		_point(clampi(ceili(float(from) / ROW), 1, _count - 2))
		sound(&"SEQ_SE_SELECT1")
	elif pad.hit(PokeButton.A):
		return _pressed(_rows_glow)
	elif pad.again(PokeButton.UP):
		_go(cursor - 1)
		if cursor < ceili(float(from) / ROW):
			_move(-ROW * UNIT)
	elif pad.again(PokeButton.DOWN):
		_go(cursor + 1)
		if cursor >= (_scroll / UNIT + BELOW) / ROW:
			_move(ROW * UNIT)
	elif pad.again(PokeButton.LEFT) or pad.again(PokeButton.RIGHT):
		_sideways(1 if pad.again(PokeButton.RIGHT) else -1)
	return false


func _go(row: int) -> void:
	if row >= 1 and row < _count - 1:
		_point(row)
		sound(&"SEQ_SE_SELECT1")


func _pressed(light: Gen5EntreeGlow) -> bool:
	if not _alive(cursor):
		sound(&"SEQ_SE_BEEP")
		return false
	sound(&"SEQ_SE_DECIDE1")
	light.mode = Gen5EntreeGlow.Mode.FLASH
	return true


func _by_pen() -> bool:
	if _dragging:
		_drag()
	elif pad.touch == Gen4Pad.NO_TOUCH or pad.touch.x < SIDES.x or pad.touch.x > SIDES.y:
		return false
	elif pad.touch.y > ABOVE and pad.touch.y < BELOW:
		if _row_at(pad.touch.y) != NOBODY:
			_dragging = true
			_pen = pad.touch.y
			_tapped = _pen
			_speed = 0
			_point(NOBODY)
	elif pad.touched_in(START_AREA) and cursor != NOBODY and _alive(cursor):
		by_pen = true
		_start[0].row = LIT
		return _pressed(_buttons_glow)
	elif pad.touched:
		_touch()
	return false


func _touch() -> void: ## Below the rows.
	pass


func _row_at(y: int) -> int:
	var row: int = (_scroll / UNIT + y) / ROW
	return row if row < _count - 1 else NOBODY


func _drag() -> void:
	if pad.touch != Gen4Pad.NO_TOUCH:
		_speed = (_pen - pad.touch.y) * UNIT / FRAMES
		_move(_speed * FRAMES)
		_pen = pad.touch.y
		if absi(_pen - _tapped) > TAP:
			_tapped = -1
		return
	_dragging = false
	if _tapped >= 0 and _row_at(_pen) != NOBODY:
		_speed = 0
		by_pen = true
		_point(_row_at(_pen))
		sound(&"SEQ_SE_SELECT1" if _alive(cursor) else &"SEQ_SE_BEEP")


func _drift() -> void: ## After a flick.
	for frame: int in FRAMES:
		_speed = signi(_speed) * maxi(absi(_speed) - FRICTION, 0)
		_move(_speed)


func _move(by: int) -> void:
	var to: int = clampi(_scroll + by, FIRST_SCROLL * UNIT, _last_scroll() * UNIT)
	if to != _scroll:
		_scroll = to
		_place()
