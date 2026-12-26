class_name Gen4HeartGoldMartView
extends RefCounted

## The touch screen of Johto's clerks (`overlay_31.s`), on a surface of its own: six things a page, then how many
## of one of them and what is asked about it.

enum Layout { LIST = 17, AMOUNT = 19, CONFIRM = 20 } ## By the map of their background.
enum Spot { PAGE_LEFT = 6, PAGE_RIGHT, EXIT } ## Where the cursor can stand, after the page's things.
const ARCHIVE: StringName = &"shop_gra"
const PAGE: int = 6
const COLOURS: int = 15
const TILES: int = 16
const BUTTONS: int = 18
const MESSAGE_ROW: int = 11 ## The colours of the two fonts, by their member of `font`.
const TEXT_ROW: int = 12
const FONT_COLOURS: Dictionary[int, int] = {MESSAGE_ROW: 8, TEXT_ROW: 7}
const SPRITES: Array[int] = [23, 24, 25]
const SPRITE_COLOURS: int = 22
const PLAIN: int = 0 ## Rows of the sprites' colours.
const LIT: int = 1
const ICON_ROW: int = 2
const ICON_X: Array[int] = [22, 152]
const ICON_Y: Array[int] = [59, 100, 139]
const CHOSEN_ICON := Vector2(86, 76)
const CURSOR_SPEED: float = 3.0 ## It goes on by itself, and once more with the others.
const CHOSEN: int = 19 ## Sequences.
const LEAVING: int = 7
const EXIT: int = 6
const EXIT_AMOUNT: int = 26
const ACCEPT: int = 24
const UP: int = 12
const DOWN: int = 14
const PRESSED: int = 1 ## After either of them.
const LIST_BUTTONS: Array[Rect2i] = [ ## In pixels, by [enum Spot].
	Rect2i(0, 32, 128, 42), Rect2i(128, 32, 128, 42), Rect2i(0, 74, 128, 44), Rect2i(128, 74, 128, 44), Rect2i(0, 118, 128, 36), Rect2i(128, 118, 128, 36),
	Rect2i(0, 168, 40, 24), Rect2i(40, 168, 40, 24), Rect2i(192, 168, 64, 24),
]
const AMOUNT_BUTTONS: Array[Rect2i] = [ ## Ten more, one more, ten less, one less, BUY and CANCEL.
	Rect2i(120, 88, 32, 24), Rect2i(152, 88, 32, 24), Rect2i(120, 136, 32, 24), Rect2i(152, 136, 32, 24), Rect2i(96, 168, 78, 24), Rect2i(178, 168, 78, 24),
]
const BRIGHT: Array[int] = [15, 14, 0]
const DARK: Array[int] = [1, 2, 0]
const MESSAGE := Rect2i(2, 1, 27, 4)
const QUESTION := Rect2i(12, 1, 17, 4)
const PROMPT := Vector2i(26, 6)
const PROMPT_TILE: int = 0x60
const PROMPT_ROW: int = 8
enum Text { CANCEL = 17, PRICE, POINTS_PRICE, MONEY = 30, MONEY_AMOUNT, POINTS_AMOUNT, POINTS, HELD = 35, HELD_COUNT, TOTAL = 38, BUY = 42, PAGES, TENS, ONES } ## Of the shop's.

var surface := Gen4Surface.new()
var cursor: Gen4Sprite
var exit: Gen4Sprite
var accept: Gen4Sprite
var pages: Array[Gen4Sprite] = []
var _data: GameData
var _files: Gen4Files
var _goods: Gen4MartGoods
var _texts: PackedStringArray
var _font: Gen4Font
var _cells: Gen4Cells
var _arrows: Array[Gen4Sprite] = [] ## As in [constant AMOUNT_BUTTONS].
var _icons: Array[Gen4Sprite] = []
var _names: Array[Gen4Window] = []
var _money: Gen4Window
var _page: Gen4Window
var _exit_name: Gen4Window
var _chosen: Gen4Window
var _tens: Gen4Window
var _ones: Gen4Window
var _accept_name: Gen4Window
var _held: Gen4Window
var _total: Gen4Window
var _message: Gen4Window


func _init(stock: Gen4MartGoods, shop_texts: PackedStringArray) -> void:
	_goods = stock
	_data = stock.data
	_files = _data.gen4_files()
	_texts = shop_texts
	_font = Gen4Font.of(_data)
	surface.colours.load(_files, ARCHIVE, COLOURS)
	for row: int in FONT_COLOURS:
		surface.colours.load(_files, &"font", FONT_COLOURS[row], row, 1)
	for number: int in 3:
		surface.set_priority(number, number)
	for number: int in [1, 2]:
		surface.layer(number).load_tiles(_files, ARCHIVE, TILES)
	_make_sprites()
	_make_windows()


func _make_sprites() -> void:
	surface.sprite_colours.load(_files, ARCHIVE, SPRITE_COLOURS, 0, 2)
	_cells = Gen4Cells.open(_files, ARCHIVE, SPRITES[0], SPRITES[1], SPRITES[2]).one_row()
	cursor = _sprite(0, Vector2i(48, 56), LIT, 0)
	cursor.speed = CURSOR_SPEED
	pages = [_sprite(2, Vector2i(24, 176)), _sprite(3, Vector2i(64, 176))]
	exit = _sprite(EXIT, Vector2i(224, 176))
	for index: int in 4:
		_arrows.append(_sprite(UP if index < 2 else DOWN, Vector2i(136 + index % 2 * 32, 104 if index < 2 else 152)))
	accept = _sprite(ACCEPT, Vector2i(136, 176))
	_icons.resize(PAGE)


func _sprite(sequence: int, at: Vector2i, row: int = PLAIN, order: int = 1) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(_cells, sequence, at, 1, order)
	out.row = row
	out.speed = 1.0
	return out


func _make_windows() -> void:
	for place: int in PAGE:
		_names.append(_window(Rect2i(4 + place % 2 * 16, 5 + place / 2 * 5, 11, 4), DARK))
	_money = _window(Rect2i(1, 0, 9, 4), BRIGHT, MESSAGE_ROW)
	_page = _window(Rect2i(10, 21, 7, 2), BRIGHT)
	_exit_name = _window(Rect2i(24, 21, 7, 2), BRIGHT)
	_chosen = _window(Rect2i(12, 7, 11, 4), DARK)
	_tens = _window(Rect2i(16, 14, 2, 3), DARK)
	_ones = _window(Rect2i(20, 14, 2, 3), DARK)
	_accept_name = _window(Rect2i(14, 21, 7, 2), BRIGHT)
	_held = _window(Rect2i(1, 13, 8, 5), DARK, MESSAGE_ROW)
	_total = _window(Rect2i(23, 14, 8, 3), DARK)


func _window(area: Rect2i, ink: Array[int], row: int = TEXT_ROW) -> Gen4Window:
	var out: Gen4Window = surface.window(0, area, row)
	out.fill(0)
	out.colours(ink[0], ink[1], ink[2])
	return out


func _lay_out(layout: Layout) -> void:
	surface.layer(1).clear()
	surface.layer(2).load_map(_files, ARCHIVE, layout)
	for window: Gen4Window in _names + ([_page, _exit_name, _chosen, _tens, _ones, _accept_name, _held, _total] as Array[Gen4Window]):
		window.fill(0)
	for sprite: Gen4Sprite in _arrows + pages + ([cursor, exit, accept] as Array[Gen4Sprite]):
		sprite.visible = false


# The things on sale.


func show_list(first: int) -> void: ## The page that starts with the thing at [param first].
	close_message()
	_lay_out(Layout.LIST)
	var count: int = _goods.items.size()
	var shown: int = clampi(count - first, 0, PAGE)
	_show_buttons(shown)
	for place: int in PAGE:
		Gen4MartFlow.drop(_icons[place])
		_icons[place] = null
		if place < shown:
			_entry(_names[place], first + place)
			_icons[place] = Gen4BagView.picture_of(surface, _data, _goods.items[first + place], ICON_ROW + place, Vector2i(ICON_X[place % 2], ICON_Y[place / 2]))
	_page.write(_font, Gen4Text.filled(_texts[Text.PAGES], {0: Gen4SummaryText.padded(first / PAGE + 1, 2), 1: Gen4SummaryText.padded(ceili(float(count) / PAGE), 2)}))
	_exit_name.write(_font, _texts[Text.CANCEL], 8 + (48 - _font.text_width(_texts[Text.CANCEL])) / 2)
	pages[0].visible = first > 0
	pages[1].visible = first + PAGE < count
	cursor.visible = true
	exit.visible = true
	exit.play(EXIT, true)
	_show_money()


func _show_buttons(shown: int) -> void: ## Only as many as there are things.
	var buttons: Gen4Layer = surface.layer(1)
	buttons.load_map(_files, ARCHIVE, BUTTONS)
	if shown == PAGE:
		return
	for copied: Array in Gen4HeartGoldBagButtons.CLOSED[shown][0]:
		buttons.copy_map(buttons.entries.duplicate(), buttons.size.x, Rect2i(copied[0], Vector2i(16, 1)), copied[1])
	for area: Rect2i in Gen4HeartGoldBagButtons.CLOSED[shown][1]:
		buttons.fill(area, 0)


func _entry(window: Gen4Window, place: int) -> void: ## What the player has already is without its price.
	window.write(_font, _goods.name_of(_goods.items[place]))
	if _goods.refusal(place) in [Gen4MartGoods.Refusal.NONE, Gen4MartGoods.Refusal.TOO_POOR]:
		window.write(_font, Gen4Text.filled(_texts[Text.POINTS_PRICE if _goods.for_athletes() else Text.PRICE], {0: str(_goods.price(_goods.items[place]))}), 36, 16)


func _show_money() -> void:
	var points: bool = _goods.for_athletes()
	_money.fill(0)
	_money.write(_font, _texts[Text.POINTS if points else Text.MONEY])
	_money.write_right(_font, Gen4Text.filled(_texts[Text.POINTS_AMOUNT if points else Text.MONEY_AMOUNT], {0: Gen4SummaryText.padded(_goods.balance(), 6)}), _money.tiles.x * Nds2d.TILE, 16)


func point(spot: int) -> void:
	match spot:
		Spot.EXIT:
			cursor.position = exit.position
			cursor.play(LEAVING, true)
		_:
			cursor.position = Vector2(48 + spot % 2 * 128, 56 + spot / 2 * 40)
			cursor.play(0, true)


# How many.


func ask(place: int, most: int) -> void: ## With [param most] 0 the thing is only asked about.
	_lay_out(Layout.AMOUNT if most > 0 else Layout.CONFIRM)
	for index: int in PAGE:
		if _icons[index] != null:
			_icons[index].visible = index == place % PAGE
			_icons[index].position = CHOSEN_ICON
	_entry(_chosen, place)
	_held.write(_font, _texts[Text.HELD], 0, 4)
	_held.write_right(_font, Gen4Text.filled(_texts[Text.HELD_COUNT], {0: Gen4SummaryText.padded(_goods.held(_goods.items[place]), 3)}), _held.tiles.x * Nds2d.TILE, 20)
	if most == 0:
		return
	for index: int in _arrows.size():
		_arrows[index].visible = most >= 10 if index % 2 == 0 else most > 1
		_arrows[index].play(UP if index < 2 else DOWN, true)
	accept.visible = true
	_accept_name.write(_font, _texts[Text.BUY], 4)
	exit.visible = true
	exit.play(EXIT_AMOUNT, true)
	_exit_name.write(_font, _texts[Text.CANCEL], 5)
	amount(1, _goods.price(_goods.items[place]))


func amount(count: int, cost: int) -> void:
	for window: Gen4Window in [_tens, _ones, _total] as Array[Gen4Window]:
		window.fill(0)
	_tens.write(_font, Gen4Text.filled(_texts[Text.TENS], {0: str(count / 10)}), 0, 4)
	_ones.write(_font, Gen4Text.filled(_texts[Text.ONES], {1: str(count % 10)}), 0, 4)
	_total.write_right(_font, Gen4Text.filled(_texts[Text.TOTAL], {0: Gen4SummaryText.padded(cost, 6)}), _total.tiles.x * Nds2d.TILE, 4)


func press_amount(index: int) -> void:
	_arrows[index].play((UP if index < 2 else DOWN) + PRESSED, true)


func settle_amount() -> void: ## Nothing is left to press; what was chosen stays.
	for sprite: Gen4Sprite in _arrows + ([exit, accept] as Array[Gen4Sprite]):
		sprite.visible = false
	_exit_name.fill(0)
	_accept_name.fill(0)


# Messages.


func message(area: Rect2i) -> Gen4Window: ## Its frame takes the place of the tiles of the names it reaches into.
	close_message()
	_message = surface.window(0, area, MESSAGE_ROW)
	_message.frame(_data, Gen4Window.Frame.MESSAGE, int(_goods.state.options.get("frame", 0)))
	_message.fill(_message.paper)
	if area == MESSAGE:
		_money.fill(0)
	for place: int in 2:
		_names[place].fill_rect(Rect2i(0, 0, _names[place].tiles.x * Nds2d.TILE, Nds2d.TILE), 0)
	return _message


func close_message() -> void:
	Gen4MartFlow.drop(_message)
	_message = null


func prompt() -> Gen4YesNoPrompt:
	surface.layer(1).clear()
	return Gen4YesNoPrompt.new(surface, _data, 1, PROMPT, PROMPT_TILE, PROMPT_ROW)
