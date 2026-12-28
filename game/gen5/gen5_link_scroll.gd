class_name Gen5LinkScroll
extends Gen5LinkList
## [Gen5LinkList] for more rows than the screen has room for (`KeySystemScrollList`), with a mark on some of them.

const SHOWN: int = 4
const FIRST := Rect2i(3, 5, 26, 2)
const HIGH: int = 5 ## Tiles from one row to the next.
const PACE: int = 8 ## Dots a step.
const MARK_AT := Vector2i(200, 8) ## From a row's corner.
const MORE: Dictionary[Gen5LinkPage.Motion, Vector2i] = {Gen5LinkPage.Motion.MORE_ABOVE: Vector2i(248, 40), Gen5LinkPage.Motion.MORE_BELOW: Vector2i(248, 174)}

var _scroll: int = 0 ## The row at the top.
var _slip: int = 0 ## Dots that the rows have yet to go.
var _marks: Dictionary[int, Gen4Sprite] = {}
var _more: Array[Gen4Sprite] = []


func _init(page: Gen4Page, archive: StringName, number: int, texts: Array[String], first: int = 0) -> void:
	var areas: Array[Rect2i] = []
	for index: int in texts.size():
		areas.append(Rect2i(FIRST.position + Vector2i(0, index * HIGH), FIRST.size))
	super(page, archive, number, texts, areas, first)
	_scroll = maxi(first - SHOWN + 1, 0)
	_place()


func mark(cells: Gen4Cells, rows: Array[int]) -> void:
	for motion: Gen5LinkPage.Motion in MORE:
		_more.append(_page.top.sprite(cells, motion, MORE[motion], 0))
		_more.back().speed = Gen5View.FRAMES
	for row: int in rows:
		_marks[row] = _page.top.sprite(cells, Gen5LinkPage.Motion.CHECK, Vector2i.ZERO, 2)
	_place()


func step(pad: Gen4Pad) -> void:
	if _slip == 0:
		super(pad)
		return
	moved = false
	_slip = move_toward(_slip, 0, PACE)
	_place()


func _go(to: int) -> void:
	var before: int = _scroll
	_scroll = clampi(_scroll, to - SHOWN + 1, to)
	_slip = (_scroll - before) * HIGH * Nds2d.TILE
	super(to)
	_place()


func _place() -> void:
	for row: int in _windows.size():
		var y: int = (FIRST.position.y + (row - _scroll) * HIGH) * Nds2d.TILE + _slip
		_windows[row].position = Vector2i(FIRST.position.x * Nds2d.TILE, y)
		_windows[row].visible = _slip != 0 or row >= _scroll and row < _scroll + SHOWN
		if _marks.has(row):
			_marks[row].position = Vector2i(_windows[row].position) + MARK_AT
			_marks[row].visible = _windows[row].visible
	for index: int in _more.size():
		_more[index].visible = _scroll > 0 if index == 0 else _scroll + SHOWN < _windows.size()


func close() -> void:
	super()
	for sprite: Gen4Sprite in _more + _marks.values():
		Gen4Talk.drop(sprite)
