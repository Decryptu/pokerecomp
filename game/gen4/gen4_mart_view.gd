class_name Gen4MartView
extends Gen4MartBoard

## The top screen while Sinnoh's clerk shows what there is (`shop_menu.c`): over the field, the list with its
## prices, what the chosen thing is, and the player's money.

const CORNER_COLOURS: int = 11
const MAP_ALONE: int = 3 ## Without a place for an item's icon.
const ARROWS: Array[int] = [4, 5, 6]
const CURSOR: Array[int] = [7, 8, 9]
const SPRITE_COLOURS: int = 10
const LIST: Dictionary[StringName, Rect2i] = {&"diamond": Rect2i(13, 2, 18, 14), &"platinum": Rect2i(12, 2, 19, 14)}
const DESCRIPTION_ALONE := Rect2i(1, 18, 27, 6)
const MONEY: Dictionary[StringName, Rect2i] = {&"diamond": Rect2i(1, 1, 10, 4), &"platinum": Rect2i(1, 1, 9, 4)}
const POINTS := Rect2i(1, 1, 9, 2)
const TOTAL := Rect2i(19, 13, 12, 4)
const HELD := Rect2i(1, 15, 14, 2)
const LINES: int = 7
const MACHINE_ROOM: int = 35
const ARROWS_AT: Array[Vector2] = [Vector2(177, 8), Vector2(177, 132)]
const ARROWS_BY_AMOUNT: Array[Vector2] = [Vector2(162, 108), Vector2(162, 132)]
const CURSOR_AT: Dictionary[StringName, Vector2i] = {&"diamond": Vector2i(176, 24), &"platinum": Vector2i(172, 24)}
enum Text { CANCEL = 8, PRICE, MONEY = 18, MONEY_AMOUNT, HELD, AMOUNT, TOTAL, POINTS_PRICE = 32, POINTS_TOTAL = 34, POINTS_AMOUNT = 38 } ## Of the shop's.

var list: Gen4List
var _family: StringName
var _list_window: Gen4Window
var _money: Gen4Window
var _held: Gen4Window
var _total: Gen4Window
var _arrows: Array[Gen4Sprite] = []
var _cursor: Gen4Sprite


func _init(over: Gen4Page, stock: Gen4MartGoods, shop_texts: PackedStringArray) -> void:
	var points: bool = stock.kind == Gen4MartGoods.Kind.POINTS
	super(over, stock, shop_texts, CORNER_COLOURS if points else COLOURS, MAP if stock.pictured() else MAP_ALONE, DESCRIPTION if stock.pictured() else DESCRIPTION_ALONE)
	_family = Gen4Layout.family(page.data.id)
	_sprites()
	_list_window = page.text_window(_surface, 2, LIST[_family])
	_make_list()
	money(true)


func _sprites() -> void:
	_surface.sprite_colours.load(_files, ARCHIVE, SPRITE_COLOURS, 0, 2)
	for sequence: int in 2:
		_arrows.append(_surface.sprite(Gen4Cells.open(_files, ARCHIVE, ARROWS[0], ARROWS[1], ARROWS[2]), sequence, Vector2i(ARROWS_AT[sequence]), 0))
		_arrows[sequence].speed = 1.0
	_cursor = _surface.sprite(Gen4Cells.open(_files, ARCHIVE, CURSOR[0], CURSOR[1], CURSOR[2]).one_row(), 0, CURSOR_AT[_family], 1)


# The list.


func _make_list() -> void: ## `Shop_InitItemsList`
	var rows: Array = []
	var machines: bool = false
	for place: int in goods.items.size():
		var move: int = goods.move_of(goods.items[place])
		machines = machines or move != 0
		rows.append([String(page.data.move(move)["name"]) if move != 0 else goods.name_of(goods.items[place]), place])
	rows.append(["" if machines else texts[Text.CANCEL], Gen4List.CANCEL])
	list = Gen4List.new(_list_window, _font, rows, LINES)
	list.text_x = MACHINE_ROOM if goods.move_of(goods.items.back()) != 0 else 0
	list.cursor_x = -Gen4Font.HEIGHT
	list.drawn = _draw_row
	_list_window.colours(1, 2, 0)
	list.draw()
	point()


func _draw_row(value: int, y: int) -> void: ## `Shop_MenuPrintCallback`
	if value == Gen4List.CANCEL:
		if _family == &"platinum":
			_list_window.fill_rect(Rect2i(0, y, _list_window.tiles.x * Nds2d.TILE, Gen4Font.HEIGHT), Gen4Font.PAPER)
		_list_window.write(_font, texts[Text.CANCEL], 0, y)
		return
	var item: int = goods.items[value]
	if goods.move_of(item) != 0:
		Gen4BagView.put_number(_list_window, page.data, item - Gen4Records.FIRST_TM + 1, y - 1)
	var entry: Text = Text.POINTS_PRICE if goods.kind == Gen4MartGoods.Kind.POINTS else Text.PRICE
	_list_window.write_right(_font, Gen4Text.filled(texts[entry], {0: Gen4SummaryText.padded(goods.price(item), 4)}), _list_window.tiles.x * Nds2d.TILE, y)


func point() -> void: ## `Shop_MenuCursorCallback`: what goes with the thing under the cursor.
	_cursor.position = Vector2(CURSOR_AT[_family] + Vector2i(0, list.at * Gen4Font.HEIGHT))
	_arrows[0].visible = list.top > 0
	_arrows[1].visible = list.top + list.shown < list.rows.size()
	describe(list.value())


func choose(on: bool) -> void: ## The chosen thing stays marked while it is talked about.
	_cursor.row = int(on)
	_description.visible = not on
	if on:
		_arrows.map(func(arrow: Gen4Sprite) -> void: arrow.visible = false)
	else:
		for way: int in 2:
			_arrows[way].position = ARROWS_AT[way]
		_arrows[0].visible = list.top > 0
		_arrows[1].visible = list.top + list.shown < list.rows.size()


# The amounts.


func money(first: bool = false) -> void: ## `Shop_PrintCurrentMoney`
	var points: bool = goods.kind == Gen4MartGoods.Kind.POINTS
	if first:
		_money = page.text_window(_surface, 3, POINTS if points else MONEY[_family])
		_money.frame(page.data, Gen4Window.Frame.SYSTEM)
	_money.fill(Gen4Font.PAPER)
	var written: String = Gen4Text.filled(texts[Text.POINTS_AMOUNT if points else Text.MONEY_AMOUNT], {0: Gen4SummaryText.padded(goods.balance(), 6)})
	if points:
		_money.write_right(_font, written, _money.tiles.x * Nds2d.TILE - Nds2d.TILE)
		return
	_money.write(_font, texts[Text.MONEY])
	_money.write_right(_font, written, _money.tiles.x * Nds2d.TILE, Gen4Font.HEIGHT)


func ask_amount(item: int, amount: int) -> void: ## `Shop_ShowPurchaseMenu`
	_held = page.text_window(_surface, 3, HELD)
	_held.fill(Gen4Font.PAPER)
	_held.frame(page.data, Gen4Window.Frame.SYSTEM)
	_held.write(_font, Gen4Text.filled(texts[Text.HELD], {0: Gen4SummaryText.padded(goods.held(item), 3)}))
	_total = page.text_window(_surface, 3, TOTAL)
	_total.frame(page.data, Gen4Window.Frame.SYSTEM)
	for way: int in 2:
		_arrows[way].position = ARROWS_BY_AMOUNT[way]
		_arrows[way].visible = true
	total(item, amount)


func total(item: int, amount: int) -> void: ## `Shop_ShowQtyTotalItemPurchase`
	_total.fill(Gen4Font.PAPER)
	_total.write(_font, Gen4Text.filled(texts[Text.AMOUNT], {0: "%02d" % amount}), 0, 8)
	var entry: Text = Text.POINTS_TOTAL if goods.kind == Gen4MartGoods.Kind.POINTS else Text.TOTAL
	_total.write_right(_font, Gen4Text.filled(texts[entry], {0: Gen4SummaryText.padded(amount * goods.price(item), 6)}), TOTAL.size.x * Nds2d.TILE, 8)


func close_amount() -> void:
	Gen4MartFlow.drop(_held)
	Gen4MartFlow.drop(_total)
	_arrows.map(func(arrow: Gen4Sprite) -> void: arrow.visible = false)


func close() -> void:
	super()
	Gen4MartFlow.drop(_list_window)
	Gen4MartFlow.drop(_money)
	Gen4MartFlow.drop(_cursor)
	_arrows.map(Gen4MartFlow.drop)
