class_name Gen5CounterView
extends RefCounted

## What stands beside a clerk on the upper screen (`scrcmd_shop`): a list, what the row under the cursor is, and the windows of a talk about it.

const ARCHIVE: StringName = &"scrcmd_shop"
const TILES: int = 0
const COLOURS: int = 1
const MAP: int = 2
const ARROW_CELLS: Array[int] = [4, 5, 6] ## One further in the sequels, as every member after the fourth.
const CURSOR_CELLS: Array[int] = [7, 8, 9]
const CELL_COLOURS: int = 10
const WORDS: int = 1 ## The backgrounds.
const BACK: int = 2
const LIST_ROW: int = 2 ## Of colours.
const LIST_INKS := Vector2i(12, 13)
const TITLE := Rect2i(1, 1, 9, 2)
const PURSE := Rect2i(1, 3, 9, 2)
const PURSE_DIGITS: int = 7
const LIST := Rect2i(12, 1, 19, 16)
const ABOUT := Rect2i(5, 18, 27, 6)
const IN_BAG := Rect2i(1, 15, 15, 2)
const MESSAGE := Rect2i(1, 19, 30, 4)
const ANSWERS := Vector2i(24, 13)
const CURSOR_AT := Vector2i(172, 22)
const ARROWS_AT := Vector2i(224, 128)
const ICON_AT := Vector2i(21, 172)
const ARROWS: int = 2
const LINE: int = 16


class Goods: ## Half a row shows above and below the seven, where there are more.
	extends Gen4List

	const SEVEN: int = 7

	func _init(target: Gen4Window, with_font: Gen4Font, entries: Array) -> void:
		super(target, with_font, entries, SEVEN)
		pager = Pager.PAD
		line = LINE
		first_y = 8

	func draw() -> void:
		window.fill(window.paper)
		for number: int in range(maxi(top - 1, 0), mini(top + shown + 1, rows.size())):
			var y: int = first_y + (number - top) * line
			window.write(font, rows[number][0], 0, y)
			window.write_right(font, rows[number][2], window.tiles.x * Nds2d.TILE, y)


var list: Goods
var _screen: Gen4Surface
var _data: GameData
var _font: Gen4Font
var _texts: PackedStringArray
var _purse: Gen5Window
var _about: Gen5Window
var _cursor: Gen4Sprite
var _icon := Gen4Sprite.new()
var _icon_colours := Gen4Palette.new(Gen4Palette.ROW)
var _held: Gen5Window
var _message: Gen5Window


func _init(page: Gen4Page, bank: int, map: int = MAP) -> void: ## [param bank] is one of the scripts'.
	_screen = page.top
	_data = page.data
	_font = Gen5Font.of(_data)
	_texts = _data.gen4_text(GameData.GEN5_SCRIPT_TEXTS + bank)
	_screen.colours.load(page.files, ARCHIVE, COLOURS, 0, 3)
	_screen.layer(BACK).load_tiles(page.files, ARCHIVE, TILES)
	_screen.layer(BACK).load_map(page.files, ARCHIVE, map)
	_screen.set_priority(WORDS, 0)
	_screen.set_priority(BACK, 1)
	_screen.sprite_colours.load(page.files, ARCHIVE, CELL_COLOURS + _later())
	_cursor = _sprite(CURSOR_CELLS, CURSOR_AT, 0, 1)
	_icon.palette = _icon_colours
	_icon.position = ICON_AT
	_icon.z_index = Gen4Surface.depth(1, 0)
	_screen.add_child(_icon)


func _later() -> int:
	return int(Gen5Layout.family(_data.id) == Gen5Layout.SECOND)


func _sprite(cells: Array[int], at: Vector2i, sequence: int, priority: int) -> Gen4Sprite:
	var later: int = _later()
	var out: Gen4Sprite = _screen.sprite(Gen4Cells.open(_data.gen4_files(), ARCHIVE, cells[0] + later, cells[1] + later, cells[2] + later), sequence, at,
		priority)
	out.speed = Gen4Sprite.SPEED
	return out


func _window(area: Rect2i, edged: bool = false) -> Gen5Window:
	var out: Gen5Window = Gen5Window.open(_screen, _data, WORDS, area)
	if edged:
		out.dress_up(_data, Gen5Window.Edge.SYSTEM)
	else:
		out.paper = 0
		out.ink = 15
		out.shadow = 2
	out.fill(out.paper)
	return out


func text(entry: int, slots: Dictionary = {}) -> String:
	return Gen4Text.filled(_texts[entry], slots)


func _lay_rows() -> void:
	var window: Gen4Window = _screen.window(WORDS, LIST, LIST_ROW)
	window.paper = 0
	window.ink = LIST_INKS.x
	window.shadow = LIST_INKS.y
	list = Goods.new(window, _font, [])
	refresh()
	point()


func refresh() -> void:
	list.rows = _rows()
	list.shown = mini(Goods.SEVEN, list.rows.size())
	list.draw()


func _rows() -> Array: ## `[name, value, what stands at the right]`, the way out too.
	return []


func point() -> void: ## The cursor has moved.
	_cursor.position = CURSOR_AT + Vector2i(0, list.at * LINE)
	var place: int = list.value()
	_about.fill(0)
	if place != Gen4List.CANCEL:
		_about.write(_font, _description(place))
	_depict(place)


func _description(_place: int) -> String:
	return ""


func _depict(_place: int) -> void: ## Its icon.
	pass


func _picture(item: int) -> void:
	_icon.visible = item != 0
	if item != 0:
		_icon_colours.load(_data.gen4_files(), &"item_icon", int(_data.item(item)["icon_palette"]), 0, 1)
		_icon.show_cells(Gen5Common.item_icon(_data, item), 0)


func tell(words: String, options: Dictionary) -> Gen5Printer:
	Gen4MartFlow.drop(_message)
	_message = _window(MESSAGE, true)
	var out := Gen5Printer.new(_message, _font, words)
	out.ticks = 2
	out.bare = true
	out.speed = clampi(int(options.get("text_speed", 1)), 0, 2)
	return out


func close_message() -> void:
	Gen4MartFlow.drop(_message)
	_message = null


func _tell_held(words: String) -> void:
	Gen4MartFlow.drop(_held)
	_held = _window(IN_BAG, true)
	_held.write(_font, words)


func close_amount() -> void:
	Gen4MartFlow.drop(_held)
	_held = null


func answers() -> Gen5List:
	var texts: PackedStringArray = _data.gen4_text(Gen5Talk.YES_NO[_later()])
	var out := Gen5List.new(_window(Rect2i(ANSWERS, Gen5List.YES_NO.size), true), _font, [[texts[0], 0], [texts[1], 1]])
	out.first_y = Gen5List.YES_NO_FIRST
	out.draw()
	return out


func close() -> void:
	Gen4MartFlow.drop(_cursor)
	Gen4MartFlow.drop(_icon)
	_screen.drop(WORDS)
	_screen.drop(BACK)
