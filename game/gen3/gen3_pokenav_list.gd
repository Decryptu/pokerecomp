class_name Gen3PokenavList
extends RefCounted # The list the PokéNav's pages share: eight rows, a cursor that stays among them, and rows that scroll past it.

enum Moved { NO, CURSOR, ROWS }

const SHOWN: int = 8
const ROW: int = 16
const TOP: int = 8
const LOOKS: Dictionary = { # Pixels a frame over one row and over more, whether left and right reach the page's ends, and the marks' corners and bobbing.
	&"ruby": {"row": 4, "rows": 8, "ends": false, "cursor": 91, "arrows": 160, "wait": 5, "bob": 5},
	&"emerald": {"row": 16, "rows": 16, "ends": true, "cursor": 103, "arrows": 156, "wait": 4, "bob": 8},
}

var size: int = 0
var top: int = 0
var cursor: int = 0
var scroll: int = 0 # Pixels still to go, above 0 while later rows come up.
var _look: Dictionary
var _settled: int = 0 # `top` before the rows began to move, for the arrows.
var _speed: int = ROW
var _clock: int = 0


func _init(engine: StringName, count: int, start: int = 0) -> void:
	_look = LOOKS[engine]
	size = count
	select(start)


func select(index: int) -> void: # The row goes to the top of the page unless the list would end too early.
	top = clampi(index, 0, maxi(size - SHOWN, 0))
	cursor = index - top
	_settled = top


func selected() -> int:
	return top + cursor


func step(buttons: Array[int]) -> Moved:
	if PokeButton.UP in buttons:
		return _to(cursor - 1) if cursor > 0 else _by(-1)
	if PokeButton.DOWN in buttons:
		return _to(cursor + 1) if cursor < mini(SHOWN, size) - 1 else _by(1)
	if PokeButton.LEFT in buttons:
		return _by(-SHOWN) if top > 0 or not _look["ends"] else _to(0)
	if PokeButton.RIGHT in buttons:
		return _by(SHOWN) if top + SHOWN < size or not _look["ends"] else _to(mini(SHOWN, size) - 1)
	return Moved.NO


func _to(row: int) -> Moved:
	var moved: bool = row != cursor
	cursor = row
	return Moved.CURSOR if moved else Moved.NO


func _by(rows: int) -> Moved:
	var to: int = clampi(top + rows, 0, maxi(size - SHOWN, 0))
	scroll = (to - top) * ROW
	_speed = speed(to - top)
	top = to
	return Moved.ROWS if scroll != 0 else Moved.NO


func speed(rows: int) -> int: # Pixels a frame over [param rows].
	return _look["row"] if absi(rows) == 1 else _look["rows"]


func tick() -> bool: # True once the rows are still.
	_clock += 1
	scroll = move_toward(scroll, 0, _speed)
	if scroll == 0:
		_settled = top
	return scroll == 0


func seen() -> Array: # The rows in the picture, the ones on their way out among them.
	return range(maxi(top - maxi(scroll, 0) / ROW - 1, 0), mini(top + SHOWN + maxi(-scroll, 0) / ROW + 1, size))


func y_of(index: int) -> int:
	return TOP + (index - top) * ROW + scroll


func draw_marks(canvas: Gen3Canvas, art: Gen3PokenavArt) -> void:
	canvas.draw(art.list_mark("cursor"), Vector2i(_look["cursor"], TOP + cursor * ROW))
	var bob: int = _clock / int(_look["wait"]) % int(_look["bob"])
	if _settled > 0:
		canvas.draw(art.list_mark("up"), Vector2i(_look["arrows"], TOP - 4 - bob))
	if _settled + SHOWN < size:
		canvas.draw(art.list_mark("down"), Vector2i(_look["arrows"], TOP - 4 + SHOWN * ROW + bob))
