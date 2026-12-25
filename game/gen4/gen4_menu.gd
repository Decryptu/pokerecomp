class_name Gen4Menu
extends RefCounted

## `menu.c`: a small grid of choices in a window of its own, all of them on show.

const NOTHING: int = Gen4List.NOTHING
const CANCEL: int = Gen4List.CANCEL
const TEXT_X: int = 12 ## A choice's text from the cursor's column.

var window: Gen4Window
var font: Gen4Font
var rows: Array = [] ## `[text, value]`, column after column.
var columns: int = 1
var at: int = 0
var corner := Vector2i(8, 0) ## Where the first cursor is drawn.
var column_width: int = 0
var loop: bool = false
var cancel: Array[int] = [PokeButton.B] ## Buttons that leave; empty where a choice has to be made.
var heard: bool = false ## The last [method step] is one the player hears.


func _init(target: Gen4Window, with_font: Gen4Font, choices: Array, across: int = 1) -> void:
	window = target
	font = with_font
	rows = choices
	columns = across
	column_width = target.tiles.x * Nds2d.TILE / across


static func open(surface: Gen4Surface, data: GameData, layer: int, choices: Array, corner_tile: Vector2i, wide: int, across: int = 1) -> Gen4Menu: ## In the system frame, as scripts and most pages show one.
	var down: int = ceili(float(choices.size()) / across)
	var box: Gen4Window = surface.window(layer, Rect2i(corner_tile, Vector2i(wide, down * 2)))
	box.palette.put(Gen4Font.text_colours(data))
	box.frame(data, Gen4Window.Frame.SYSTEM)
	var out := Gen4Menu.new(box, Gen4Font.of(data), choices, across)
	out.draw()
	return out


static func yes_no(surface: Gen4Surface, data: GameData, layer: int, corner_tile: Vector2i = Vector2i(25, 13)) -> Gen4Menu: ## `Menu_MakeYesNoChoice`: 1 for yes and 0 for no.
	var texts: Array = Gen4Records.YES_NO[Gen4Layout.family(data.id)]
	var bank: PackedStringArray = data.gen4_text(texts[0])
	return open(surface, data, layer, [[bank[texts[1]], 1], [bank[texts[1] + 1], 0]], corner_tile, 6)


func draw() -> void:
	window.fill(window.paper)
	var down: int = ceili(float(rows.size()) / columns)
	for index: int in rows.size():
		window.write(font, rows[index][0], corner.x + TEXT_X + index / down * column_width, corner.y + index % down * Gen4Font.HEIGHT)
	if not rows.is_empty():
		window.write(font, Gen4List.CURSOR, corner.x + at / down * column_width, corner.y + at % down * Gen4Font.HEIGHT)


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
