class_name Gen4List
extends RefCounted

## `list_menu.c`: a column of rows in a window, more of them than it shows, with a cursor that
## stays near the middle while the rows move under it.

enum Pager { NONE, PAD, SHOULDERS }
const NOTHING: int = -1 ## `MENU_NOTHING_CHOSEN`.
const CANCEL: int = -2 ## `MENU_CANCEL`.
const HEADER: int = -3 ## A row's value when the cursor passes over it.
const CURSOR: String = "‣" ## The cursor is a character of the font.

var window: Gen4Window
var font: Gen4Font
var rows: Array = [] ## `[text, value]`; a third entry is text set against the window's right edge.
var shown: int = 0
var top: int = 0
var at: int = 0 ## The cursor's row on the screen.
var cursor: String = CURSOR ## None where the page marks the choice itself.
var text_x: int = 12
var header_x: int = 0
var cursor_x: int = 0
var first_y: int = 0
var line: int = Gen4Font.HEIGHT
var pager: Pager = Pager.NONE
var moved: bool = false ## The last [method step] changed the selection, which is heard.
var drawn: Callable ## Called with (value, y) as each row is drawn, for what a row shows besides its text.


func _init(target: Gen4Window, with_font: Gen4Font, entries: Array, visible: int, from: Vector2i = Vector2i.ZERO) -> void: ## [param from] is the first row shown and the cursor's place in it.
	window = target
	font = with_font
	rows = entries
	shown = mini(visible, entries.size())
	top = from.x
	at = from.y


func draw() -> void:
	window.fill(window.paper)
	for index: int in shown:
		var row: Array = rows[top + index]
		var y: int = first_y + index * line
		if drawn.is_valid():
			drawn.call(int(row[1]), y)
		window.write(font, row[0], header_x if int(row[1]) == HEADER else text_x, y)
		if row.size() > 2:
			window.write_right(font, String(row[2]), window.tiles.x * Nds2d.TILE - 4, y)
	if shown > 0:
		window.write(font, cursor, cursor_x, first_y + at * line)


func index() -> int:
	return top + at


func value() -> int:
	return int(rows[index()][1]) if index() < rows.size() else CANCEL


func step(pad: Gen4Pad) -> int: ## The chosen row's value, [constant CANCEL], or [constant NOTHING].
	moved = false
	if pad.hit(PokeButton.A):
		return value()
	if pad.hit(PokeButton.B):
		return CANCEL
	if pad.again(PokeButton.UP):
		move(-1)
	elif pad.again(PokeButton.DOWN):
		move(1)
	elif pager != Pager.NONE and pad.again(PokeButton.LEFT if pager == Pager.PAD else PokeButton.L):
		move(-shown)
	elif pager != Pager.NONE and pad.again(PokeButton.RIGHT if pager == Pager.PAD else PokeButton.R):
		move(shown)
	return NOTHING


func move(count: int) -> void: ## `UpdateSelectedRow`.
	var before := Vector2i(top, at)
	for turn: int in absi(count):
		while _move_one(signi(count)) and int(rows[index()][1]) == HEADER:
			pass
	if before != Vector2i(top, at):
		moved = true
		draw()


func _move_one(way: int) -> bool: ## `UpdateOffsetsForScroll`. True when the rows moved rather than the cursor.
	var middle: int = 0 if shown == 1 else (shown + 1) / 2 if way > 0 else shown - (shown + 1) / 2 - 1
	var end: bool = top == rows.size() - shown if way > 0 else top == 0
	var goal: int = (shown - 1 if way > 0 else 0) if end else middle
	var next: int = at
	while (next < goal) if way > 0 else (next > goal):
		next += way
		if int(rows[top + next][1]) != HEADER:
			at = next
			return false
	if end:
		return false
	at = middle
	top += way
	return true
