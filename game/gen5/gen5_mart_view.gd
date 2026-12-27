class_name Gen5MartView
extends RefCounted

## What a counter of Unova shows on the upper screen beside its clerk: the purse, the goods with their
## prices, what the one under the cursor is, and the windows of a purchase.

const ARCHIVE: StringName = &"scrcmd_shop"
const TILES: int = 0
const COLOURS: int = 1
const MAP: int = 2
const MOVES_MAP: int = 4 ## The sequels' alone, and every member after it is one further there.
const ARROW_CELLS: Array[int] = [4, 5, 6]
const CURSOR_CELLS: Array[int] = [7, 8, 9]
const CELL_COLOURS: int = 10
const WORDS: int = 1 ## The backgrounds.
const BACK: int = 2
const LIST_ROW: int = 2 ## Of colours.
const LIST_INKS := Vector2i(12, 13)
const ITEM_ROW: int = 1
const TITLE := Rect2i(1, 1, 9, 2)
const PURSES: Dictionary[Gen4MartGoods.Kind, Rect2i] = {
	Gen4MartGoods.Kind.ITEMS: Rect2i(1, 3, 9, 2), Gen4MartGoods.Kind.POINTS: Rect2i(2, 2, 8, 2), Gen4MartGoods.Kind.MOVES: Rect2i(5, 2, 5, 2),
}
const LIST := Rect2i(12, 1, 19, 16)
const ABOUT_ITEM := Rect2i(5, 18, 27, 6)
const ABOUT_MOVE := Rect2i(1, 18, 30, 6)
const IN_BAG := Rect2i(1, 15, 15, 2)
const AMOUNT := Rect2i(18, 15, 13, 2)
const COST_X: Array[int] = [35, 29] ## For money and for points.
const MESSAGE := Rect2i(1, 19, 30, 4)
const ANSWERS := Vector2i(24, 13)
const CURSOR_AT := Vector2i(172, 22)
const ARROWS_AT := Vector2i(224, 128)
const ICON_AT := Vector2i(21, 172)
const SHARD_AT := Vector2i(22, 28)
const ARROWS: int = 2
const LINE: int = 16
const DIGITS: Dictionary[Gen4MartGoods.Kind, int] = {Gen4MartGoods.Kind.ITEMS: 7, Gen4MartGoods.Kind.POINTS: 4, Gen4MartGoods.Kind.MOVES: 3}
const COST_DIGITS: int = 7

enum Text {
	TOO_POOR = 3, HOW_MANY, CONFIRM, CONFIRM_POINTS, CONFIRM_MACHINE, CONFIRM_MACHINE_POINTS, THANKS, NO_ROOM, CANCEL, PRICE, PRICE_POINTS, OWNED, PREMIER, TOO_FEW_POINTS,
	MONEY = 20, PURSE, PURSE_POINTS, HELD, TIMES, COST, COST_POINTS, MOVE = 29, CONFIRM_MOVE, PRICE_SHARDS, TOO_FEW_SHARDS, WHO_LEARNS, PURSE_SHARDS,
}
const BANKS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 423, Gen5Layout.SECOND: 613} ## Of the scripts.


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


var goods: Gen5MartGoods
var list: Goods
var _screen: Gen4Surface
var _data: GameData
var _font: Gen4Font
var _texts: PackedStringArray
var _purse: Gen5Window
var _about: Gen5Window
var _cursor: Gen4Sprite
var _icon: Gen4Sprite
var _icon_colours := Gen4Palette.new(Gen4Palette.ROW)
var _arrows: Gen4Sprite
var _held: Gen5Window
var _amount: Gen5Window
var _message: Gen5Window


func _init(page: Gen4Page, stock: Gen5MartGoods) -> void:
	goods = stock
	_screen = page.top
	_data = page.data
	_font = Gen5Font.of(_data)
	var family: StringName = Gen5Layout.family(_data.id)
	_texts = _data.gen4_text(GameData.GEN5_SCRIPT_TEXTS + BANKS[family])
	var files: Gen4Files = page.files
	var later: int = int(family == Gen5Layout.SECOND)
	_screen.colours.load(files, ARCHIVE, COLOURS, 0, 3)
	_screen.layer(BACK).load_tiles(files, ARCHIVE, TILES)
	_screen.layer(BACK).load_map(files, ARCHIVE, MOVES_MAP if goods.kind == Gen4MartGoods.Kind.MOVES else MAP)
	_screen.set_priority(WORDS, 0)
	_screen.set_priority(BACK, 1)
	_screen.sprite_colours.load(files, ARCHIVE, CELL_COLOURS + later)
	_cursor = _sprite(CURSOR_CELLS, later, CURSOR_AT, 0, 1)
	_arrows = _sprite(ARROW_CELLS, later, ARROWS_AT, ARROWS, 0)
	_arrows.visible = false
	_show_words()
	_lay_rows()
	point()


func _sprite(cells: Array[int], later: int, at: Vector2i, sequence: int, priority: int) -> Gen4Sprite:
	var out: Gen4Sprite = _screen.sprite(Gen4Cells.open(_data.gen4_files(), ARCHIVE, cells[0] + later, cells[1] + later, cells[2] + later), sequence, at, priority)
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


func _show_words() -> void:
	if goods.kind == Gen4MartGoods.Kind.ITEMS:
		_window(TITLE).write(_font, _texts[Text.MONEY])
	_purse = _window(PURSES[goods.kind])
	_about = _window(ABOUT_ITEM if goods.pictured() else ABOUT_MOVE)
	show_purse()
	_icon = Gen4Sprite.new()
	_icon.palette = _icon_colours
	_icon.position = ICON_AT if goods.pictured() else SHARD_AT
	_icon.z_index = Gen4Surface.depth(1, 0)
	_screen.add_child(_icon)
	if not goods.pictured():
		_picture(goods.shard)


func _picture(item: int) -> void:
	_icon.visible = item != 0
	if item != 0:
		_icon_colours.load(_data.gen4_files(), &"item_icon", int(_data.item(item)["icon_palette"]), 0, 1)
		_icon.show_cells(Gen5Common.item_icon(_data, item), 0)


func show_purse() -> void:
	var entry: Text = {Gen4MartGoods.Kind.POINTS: Text.PURSE_POINTS, Gen4MartGoods.Kind.MOVES: Text.PURSE_SHARDS}.get(goods.kind, Text.PURSE)
	_purse.fill(0)
	_purse.write(_font, Gen4Text.filled(_texts[entry], {0: str(goods.balance()).lpad(DIGITS[goods.kind])}))


func _lay_rows() -> void:
	var window: Gen4Window = _screen.window(WORDS, LIST, LIST_ROW)
	window.paper = 0
	window.ink = LIST_INKS.x
	window.shadow = LIST_INKS.y
	list = Goods.new(window, _font, [])
	refresh()


func refresh() -> void: ## The prices, and which machines are there already.
	var rows: Array = []
	for place: int in goods.items.size():
		rows.append([_name(place), place, _price(goods.items[place])])
	rows.append([_texts[Text.CANCEL], Gen4List.CANCEL, ""])
	list.rows = rows
	list.shown = mini(Goods.SEVEN, rows.size())
	list.draw()


func _name(place: int) -> String:
	var item: int = goods.items[place]
	var move: int = item if goods.kind == Gen4MartGoods.Kind.MOVES else goods.move_of(item)
	return goods.name_of(item) if move == 0 else Gen4Text.filled(_texts[Text.MOVE], {1: String(_data.move(move)["name"])})


func _price(item: int) -> String:
	if goods.move_of(item) != 0 and goods.held(item) > 0:
		return _texts[Text.OWNED]
	var entry: Text = {Gen4MartGoods.Kind.POINTS: Text.PRICE_POINTS, Gen4MartGoods.Kind.MOVES: Text.PRICE_SHARDS}.get(goods.kind, Text.PRICE)
	return Gen4Text.filled(_texts[entry], {1: str(goods.price(item))})


func point() -> void: ## The cursor has moved.
	_cursor.position = CURSOR_AT + Vector2i(0, list.at * LINE)
	var place: int = list.value()
	_about.fill(0)
	if place != Gen4List.CANCEL:
		_about.write(_font, goods.description(goods.items[place]))
	if goods.pictured():
		_picture(goods.items[place] if place != Gen4List.CANCEL else 0)


func say(entry: Text, slots: Dictionary, options: Dictionary) -> Gen5Printer:
	Gen4MartFlow.drop(_message)
	_message = _window(MESSAGE, true)
	var out := Gen5Printer.new(_message, _font, Gen4Text.filled(_texts[entry], slots))
	out.ticks = 2
	out.bare = true
	out.speed = clampi(int(options.get("text_speed", 1)), 0, 2)
	return out


func close_message() -> void:
	Gen4MartFlow.drop(_message)
	_message = null


func show_held(item: int) -> void:
	Gen4MartFlow.drop(_held)
	_held = _window(IN_BAG, true)
	_held.write(_font, Gen4Text.filled(_texts[Text.HELD], {0: str(goods.held(item))}))


func show_amount(amount: int, price: int) -> void:
	var points: bool = goods.kind == Gen4MartGoods.Kind.POINTS
	if _amount == null:
		_amount = _window(AMOUNT, true)
		_arrows.play(ARROWS)
	_arrows.visible = true
	_amount.fill(_amount.paper)
	_amount.write(_font, Gen4Text.filled(_texts[Text.TIMES], {0: str(amount)}))
	_amount.write(_font, Gen4Text.filled(_texts[Text.COST_POINTS if points else Text.COST], {0: str(amount * price).lpad(COST_DIGITS)}), COST_X[int(points)])


func close_amount() -> void:
	Gen4MartFlow.drop(_held)
	Gen4MartFlow.drop(_amount)
	_held = null
	_amount = null
	_arrows.visible = false


func answers() -> Gen5List:
	var texts: PackedStringArray = _data.gen4_text(Gen5Talk.YES_NO[int(Gen5Layout.family(_data.id) == Gen5Layout.SECOND)])
	var out := Gen5List.new(_window(Rect2i(ANSWERS, Gen5List.YES_NO.size), true), _font, [[texts[0], 0], [texts[1], 1]])
	out.first_y = Gen5List.YES_NO_FIRST
	out.draw()
	return out


func close() -> void:
	for sprite: Gen4Sprite in [_cursor, _icon, _arrows]:
		Gen4MartFlow.drop(sprite)
	_screen.drop(WORDS)
	_screen.drop(BACK)
