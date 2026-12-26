class_name Gen4Menu
extends RefCounted

## `menu.c`: a small grid of choices in a window of its own, all of them on show.

const NOTHING: int = Gen4List.NOTHING
const CANCEL: int = Gen4List.CANCEL
const LETTER: int = 11 ## `FONTATTR_MAX_LETTER_WIDTH`, which columns are spaced by.

var window: Gen4Window
var font: Gen4Font
var rows: Array = [] ## `[text, value]`, column after column.
var columns: int = 1
var at: int = 0
var text_x: int = LETTER ## A choice's text from the cursor before it.
var first_y: int = 0
var column_width: int = 0
var loop: bool = false
var cancel: Array[int] = [PokeButton.B] ## Buttons that leave; empty where a choice has to be made.
var heard: bool = false ## The last [method step] is one the player hears.


func _init(target: Gen4Window, with_font: Gen4Font, choices: Array, across: int = 1) -> void:
	window = target
	font = with_font
	rows = choices
	columns = across
	for row: Array in choices:
		column_width = maxi(column_width, with_font.text_width(row[0]))
	column_width += LETTER * 2


static func open(surface: Gen4Surface, data: GameData, layer: int, choices: Array, corner_tile: Vector2i, wide: int, across: int = 1) -> Gen4Menu: ## In the system frame, as scripts and most pages show one.
	var down: int = ceili(float(choices.size()) / across)
	var box: Gen4Window = surface.window(layer, Rect2i(corner_tile, Vector2i(wide, down * 2)))
	box.palette.put(Gen4Font.text_colours(data))
	box.frame(data, Gen4Window.Frame.SYSTEM)
	var out := Gen4Menu.new(box, Gen4Font.of(data), choices, across)
	out.draw()
	return out


static func yes_no(surface: Gen4Surface, data: GameData, layer: int, corner_tile: Vector2i = Vector2i(25, 13), wide: int = 6) -> Gen4Menu: ## `Menu_MakeYesNoChoice`: 1 for yes and 0 for no.
	var texts: Array = Gen4Records.YES_NO[Gen4Layout.family(data.id)]
	var bank: PackedStringArray = data.gen4_text(texts[0])
	var out: Gen4Menu = open(surface, data, layer, [[bank[texts[1]], 1], [bank[texts[1] + 1], 0]], corner_tile, wide)
	out.text_x = 8
	out.draw()
	return out


func colour_from(surface: Gen4Surface, row: int) -> void: ## Its letters in a row of the screen's own, where the page has it so.
	window.palette.put(surface.colours.bytes, 0, Gen4Palette.ROW, row * Gen4Palette.ROW)


func draw() -> void:
	window.fill(window.paper)
	var down: int = ceili(float(rows.size()) / columns)
	for index: int in rows.size():
		window.write(font, rows[index][0], text_x + index / down * column_width, first_y + index % down * Gen4Font.HEIGHT)
	if not rows.is_empty():
		window.write(font, Gen4List.CURSOR, at / down * column_width, first_y + at % down * Gen4Font.HEIGHT)


func value() -> int:
	return int(rows[at][1])


func step(pad: Gen4Pad) -> int:
	heard = true
	if pad.hit(PokeButton.A):
		return value()
	for button: int in cancel:
		if pad.hit(button):
			return CANCEL
	heard = false
	for button: int in PokeButton.DIRECTIONS:
		if pad.hit(button):
			_move(PokeButton.vector(button))
			break
	return NOTHING


func _move(way: Vector2i) -> void: ## `TryMovingCursor`.
	var down: int = ceili(float(rows.size()) / columns)
	var next := Vector2i(at / down, at % down) + way
	if loop:
		next = Vector2i(posmod(next.x, columns), posmod(next.y, down))
	var index: int = next.x * down + next.y
	if next.x < 0 or next.y < 0 or next.x >= columns or next.y >= down or index >= rows.size() or index == at:
		return
	at = index
	heard = true
	draw()


func close() -> void:
	if is_instance_valid(window):
		window.get_parent().remove_child(window)
		window.free()
