class_name Gen4HeartGoldBagButtons
extends RefCounted

## The touch screen of HeartGold's bag (`bag_app_sprite.c` and the layouts of `bag_app_main.c`): the tabs of
## the pockets, six items a page, the menu of the one chosen, and the buttons of an amount.

enum Layout { ITEMS, MOVE, MENU, TRASH, SELL }
enum Spot { TABS = 0, ITEMS = 8, PAGE_LEFT = 14, PAGE_RIGHT, CANCEL, MENU, AMOUNT = 21 } ## Where the cursor can stand.
const ARCHIVE: StringName = &"bag_gra"
const PAGE: int = 6
const TILES: int = 46
const COLOURS: int = 38
const FRAME_COLOURS: int = 8
const FRAME_ROW: int = 8
const POCKET_COLOURS: int = 41
const POCKET_ROWS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 2), Vector2i(3, 1)] ## Each a first row of the screen's and how many, all copied from the pocket's own.
const MAPS: Array[Vector2i] = [Vector2i(43, 39), Vector2i(44, 42), Vector2i(-1, 45), Vector2i(-1, 52), Vector2i(-1, 53)] ## Buttons and background by layout; -1 leaves the buttons.
const CLOSED: Array = [ ## `sTilemapCommands_ItemButtons` by the number of items: rows copied (from, to, both as tiles) and parts emptied.
	[[], [Rect2i(0, 4, 32, 16)]],
	[[[Vector2i(0, 19), Vector2i(0, 9)]], [Rect2i(0, 10, 16, 10), Rect2i(16, 4, 16, 16)]],
	[[[Vector2i(0, 19), Vector2i(0, 9)], [Vector2i(16, 19), Vector2i(16, 9)]], [Rect2i(0, 10, 32, 10)]],
	[[[Vector2i(0, 19), Vector2i(0, 14)], [Vector2i(16, 19), Vector2i(16, 9)]], [Rect2i(0, 15, 16, 5), Rect2i(16, 10, 16, 10)]],
	[[[Vector2i(0, 19), Vector2i(0, 14)], [Vector2i(16, 19), Vector2i(16, 14)]], [Rect2i(0, 15, 32, 5)]],
	[[[Vector2i(16, 19), Vector2i(16, 14)]], [Rect2i(16, 15, 16, 5)]],
]
const CLOSED_MOVING: Array = [ ## `sMoveModeFillBgParam`
	[], [Rect2i(0, 11, 16, 9), Rect2i(16, 6, 16, 16)], [Rect2i(0, 11, 32, 9)], [Rect2i(0, 16, 16, 4), Rect2i(16, 11, 16, 9)], [Rect2i(0, 16, 32, 4)], [Rect2i(16, 16, 16, 4)], [],
]
const LIFTED: Array[int] = [0x300, 0x360] ## Entries of the map below the screen, the button of the item that is moved: for the first two places, and for the others.
const LIFTED_SIZE := Vector2i(16, 6)
const SPRITES: Array[int] = [51, 49, 50]
const SPRITE_COLOURS: int = 47
const TAB_COLOURS: int = 48 ## A row a pocket for its open tab, then the closed ones'.
const ICON_ROW: int = 10
const ICON_X: Array[int] = [22, 152]
const ICON_Y: Array[int] = [59, 100, 139]
const CHOSEN_ICON := Vector2(86, 76)
const COMMON: int = 8 ## Rows of the sprites' colours.
const LIT: int = 9
const CHOOSE: int = 41 ## Sequences.
const DROP: int = 42
const OVER_OTHER: int = 20
const OVER_ITSELF: int = 10
const OVER_NOTHING: int = 40
const UP: int = 25
const DOWN: int = 27
const PRESSED: int = 1 ## After either of them.
const EXIT: int = 16
const EXIT_AMOUNT: int = 39
const ACCEPT_AMOUNT: int = 37
const TEXT_ROW: int = 11
const MARKS: int = 37
const MARKS_WIDE: int = 13
const REGISTERED: Array[int] = [24, 64]
const PAPERLESS: Array[int] = [1, 2, 0]
const BRIGHT: Array[int] = [15, 14, 0]
const MESSAGE := Rect2i(2, 1, 27, 4)
const NOTE := Rect2i(2, 1, 27, 2)
const SALE_MESSAGE := Rect2i(11, 1, 18, 4)
const OPTIONS: Array[Vector2i] = [Vector2i(1, 17), Vector2i(13, 17), Vector2i(1, 21), Vector2i(13, 21)]
const QUESTION := Vector2i(25, 6)
const QUESTION_TILE: int = 0x81
const QUESTION_ROW: int = 9
enum Text { CANCEL = 8, PAGES = 22, MONEY = 80, AMOUNT, TOTAL = 83, COUNT = 87 } ## Of the bag's.

var data: GameData
var state: Gen4State
var surface: Gen4Surface
var texts: PackedStringArray
var cursor: Gen4Sprite
var exit: Gen4Sprite
var accept: Gen4Sprite
var pages: Array[Gen4Sprite] = []
var options: Array[Gen4Sprite] = []
var amounts: Array[Gen4Sprite] = [] ## Three up, then three down.
var _pockets: Array
var _cells: Gen4Cells
var _tabs: Array[Gen4Sprite] = []
var _buttons: Array[Gen4Sprite] = []
var _icons: Array[Gen4Sprite] = []
var _shown_icons: PackedInt32Array = [0, 0, 0, 0, 0, 0]
var _names: Array[Gen4Window] = []
var _option_names: Array[Gen4Window] = []
var _digits: Array[Gen4Window] = []
var _chosen: Gen4Window
var _pages: Gen4Window
var _exit_name: Gen4Window
var _accept_name: Gen4Window
var _money: Gen4Window
var _total: Gen4Window
var _message: Gen4Window
var _marks: Image
var _font: Gen4Font


func _init(game_data: GameData, game_state: Gen4State, screen: Gen4Surface, pockets: Array) -> void:
	data = game_data
	state = game_state
	surface = screen
	texts = Gen4ItemUse.bag_texts(data)
	_font = Gen4Font.of(data)
	var files: Gen4Files = data.gen4_files()
	surface.colours.load(files, ARCHIVE, COLOURS)
	surface.colours.load(files, ARCHIVE, FRAME_COLOURS, FRAME_ROW, 4)
	for number: int in [1, 2]:
		surface.layer(number).load_tiles(files, ARCHIVE, TILES)
		surface.set_priority(number, number + 1)
	_marks = Nds2d.tiles_to_image(Nds2d.characters(files.unpacked(ARCHIVE, MARKS))["pixels"], MARKS_WIDE)
	_pockets = pockets
	_make_sprites()
	_make_windows()


func _make_windows() -> void:
	for place: int in PAGE:
		_names.append(_window(Rect2i(4 + place % 2 * 16, 5 + place / 2 * 5, 11, 4), PAPERLESS))
	for at: Vector2i in OPTIONS:
		_option_names.append(_window(Rect2i(at, Vector2i(10, 2)), BRIGHT))
	for place: int in 3:
		_digits.append(_window(Rect2i(16 + 4 * place, 14, 2, 3), PAPERLESS))
	_chosen = _window(Rect2i(12, 7, 11, 4), PAPERLESS)
	_pages = _window(Rect2i(10, 21, 7, 2), [15, 1, 0])
	_exit_name = _window(Rect2i(24, 21, 7, 2), BRIGHT)
	_accept_name = _window(Rect2i(14, 21, 7, 2), BRIGHT)
	_money = _window(Rect2i(0, 0, 9, 4), PAPERLESS)
	_total = _window(Rect2i(24, 14, 8, 3), PAPERLESS)


func _window(area: Rect2i, ink: Array) -> Gen4Window:
	var out: Gen4Window = surface.window(0, area, TEXT_ROW)
	out.fill(0)
	out.colours(ink[0], ink[1], ink[2])
	return out


func _make_sprites() -> void: ## The templates of `sSpriteTemplates`; of two alike the earlier one is in front.
	surface.sprite_colours.load(data.gen4_files(), ARCHIVE, SPRITE_COLOURS)
	_cells = Gen4Cells.open(data.gen4_files(), ARCHIVE, SPRITES[0], SPRITES[1], SPRITES[2]).one_row()
	for tab: int in Gen4BagRules.ALL_POCKETS.size():
		_tabs.append(_sprite(tab, Vector2i(16 + 32 * tab, 16), 1, 2, tab))
	show_tabs(true)
	for place: int in 2:
		pages.append(_sprite(12 + place, Vector2i(24 + 40 * place, 176), 0, 2))
	exit = _sprite(EXIT, Vector2i(224, 176), 1, 2)
	for place: int in PAGE:
		_buttons.append(_sprite(19, Vector2i(16 + place % 2 * 128, 48 + place / 2 * 40), 1, 2, LIT))
	for place: int in 4:
		options.append(_sprite(22, Vector2i(48 + place % 2 * 96, 144 + place / 2 * 32), 1, 1))
	for place: int in 6:
		amounts.append(_sprite(UP if place < 3 else DOWN, Vector2i(136 + 32 * (place % 3), 104 if place < 3 else 152), 0, 1))
	accept = _sprite(31, Vector2i(136, 176), 1, 1)
	cursor = _sprite(8, Vector2i(16, 16), 1, 1, LIT)
	_icons.resize(PAGE)
	for sprite: Gen4Sprite in _buttons + options + amounts + [accept]:
		sprite.visible = false


func _sprite(sequence: int, at: Vector2i, priority: int, order: int, row: int = COMMON) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(_cells, sequence, at, priority, order)
	out.row = row
	out.speed = 1.0
	return out


# The screen's layouts.


func colour(pocket: int) -> void: ## `BagApp_LoadBgPaletteByPocket` and `BagApp_LoadObjPaletteByPocket`
	var files: Gen4Files = data.gen4_files()
	for rows: Vector2i in POCKET_ROWS:
		surface.colours.load(files, ARCHIVE, POCKET_COLOURS, rows.x, rows.y, pocket)
	surface.sprite_colours.load(files, ARCHIVE, TAB_COLOURS, 0, 8, 8)
	surface.sprite_colours.load(files, ARCHIVE, TAB_COLOURS, pocket, 1, pocket)


func lay_out(layout: Layout, shown: int = 0, lifted: int = -1) -> void: ## `BagApp_DrawScreenLayout`: [param shown] items on the page, [param lifted] the place of the one that is moved.
	var files: Gen4Files = data.gen4_files()
	var buttons: Gen4Layer = surface.layer(1)
	if MAPS[layout].x >= 0:
		buttons.load_map(files, ARCHIVE, MAPS[layout].x)
	surface.layer(2).load_map(files, ARCHIVE, MAPS[layout].y)
	match layout:
		Layout.ITEMS, Layout.MENU, Layout.SELL:
			_close_items(shown)
		Layout.MOVE:
			_close_moving(shown, lifted)
	if layout == Layout.ITEMS or layout == Layout.MOVE:
		for place: int in PAGE:
			_buttons[place].visible = layout == Layout.MOVE and place < shown and place != lifted


func _close_items(shown: int) -> void: ## `BagApp_DrawItemBgButtons_NormalMode`
	if shown >= CLOSED.size():
		return
	var buttons: Gen4Layer = surface.layer(1)
	for copied: Array in CLOSED[shown][0]:
		buttons.copy_map(buttons.entries.duplicate(), buttons.size.x, Rect2i(copied[0], Vector2i(16, 1)), copied[1])
	for area: Rect2i in CLOSED[shown][1]:
		buttons.fill(area, 0)


func _close_moving(shown: int, lifted: int) -> void: ## `BagApp_DrawItemBgButtons_MoveMode`
	var buttons: Gen4Layer = surface.layer(1)
	for area: Rect2i in CLOSED_MOVING[shown]:
		buttons.fill(area, 0)
	if lifted >= 0:
		var from: int = LIFTED[0 if lifted < 2 else 1]
		buttons.copy_map(buttons.entries.slice(from, from + LIFTED_SIZE.x * LIFTED_SIZE.y), LIFTED_SIZE.x, Rect2i(Vector2i.ZERO, LIFTED_SIZE), Vector2i(lifted % 2 * 16, 4 + lifted / 2 * 5))


# The items.


func names(rows: Array, first: int, pocket: int, moving: int = -1) -> void: ## `BagApp_RedrawItemNameWindows`: while one is [param moving] the others show nothing but their names.
	for place: int in PAGE:
		_names[place].fill(0)
		var index: int = first + place
		if index >= rows.size():
			continue
		if moving >= 0 and index != moving:
			_names[place].write(_font, _name(rows[index][0], pocket), 0, 16)
		else:
			_entry(_names[place], rows[index], pocket)


func _name(item: int, pocket: int) -> String:
	return data.move(Gen4BagRules.machine_move(data, item))["name"] if pocket == Gen4Bag.Pocket.MACHINES else data.item(item)["name"]


func _entry(window: Gen4Window, row: Array, pocket: int) -> void: ## `BagApp_PrintItemNameAndMaybeQuantityOnWindow`
	window.fill(0)
	window.write(_font, _name(row[0], pocket), 0, 0)
	if pocket == Gen4Bag.Pocket.KEY_ITEMS:
		for button: int in 2:
			if state.registered[button] == row[0]:
				window.put_image(_marks.get_region(Rect2i(REGISTERED[button], 0, 40, 16)), Vector2i(0, 16))
		return
	if pocket == Gen4Bag.Pocket.MACHINES:
		Gen4BagView.put_machine_number(window, data, row[0], _marks.get_region(Rect2i(0, 0, 24, 16)), 16)
		if Gen4BagRules.is_hidden_machine(row[0]):
			return
	window.write(_font, Gen4Text.filled(texts[Text.COUNT], {0: str(row[1])}), 48, 16)


func page_number(count: int, first: int) -> void: ## `BagApp_PrintPageCounter`
	_pages.fill(0)
	_pages.write(_font, Gen4Text.filled(texts[Text.PAGES], {0: Gen4SummaryText.padded(first / PAGE + 1, 3), 1: Gen4SummaryText.padded(maxi((count + PAGE - 1) / PAGE, 1), 3)}), 0, 0)


func icons(rows: Array, first: int, only: int = -1) -> void: ## `BagApp_UpdateItemIconsVisibility`, or with [param only] `BagApp_ShowOnlySelectedItemIcon`: that one of the pocket's.
	for place: int in PAGE:
		var index: int = first + place
		var item: int = rows[index][0] if index < rows.size() else 0
		if item != _shown_icons[place]:
			_make_icon(place, item)
		if _icons[place] != null:
			_icons[place].position = Vector2(ICON_X[place % 2], ICON_Y[place / 2])
			_icons[place].visible = only < 0 or index == only
	for button: Gen4Sprite in pages:
		button.visible = rows.size() > PAGE


func _make_icon(place: int, item: int) -> void:
	if _icons[place] != null:
		surface.remove_child(_icons[place])
		_icons[place].free()
		_icons[place] = null
	_shown_icons[place] = item
	if item == 0:
		return
	_icons[place] = Gen4BagView.picture_of(surface, data, item, ICON_ROW + place, Vector2i.ZERO)


func choose(place: int, row: Array, pocket: int) -> void: ## `BagApp_SwitchItemButtonWindowsToContextMenuMode`: the item at [param place] alone, in the middle.
	for window: Gen4Window in _names + [_pages]:
		window.fill(0)
	_entry(_chosen, row, pocket)
	for each: int in PAGE:
		if _icons[each] != null:
			_icons[each].visible = each == place
	_icons[place].position = CHOSEN_ICON
	for button: Gen4Sprite in pages:
		button.visible = false


func close_choice() -> void: ## All that stood there for one item.
	for window: Gen4Window in _option_names + _digits + [_chosen, _accept_name, _money, _total]:
		window.fill(0)
	for sprite: Gen4Sprite in options + amounts + [accept]:
		sprite.visible = false
	show_tabs(true)


func show_options(entries: Array) -> void: ## Four texts, "" where there is no button.
	for place: int in 4:
		options[place].visible = entries[place] != ""
		_option_names[place].fill(0)
		_option_names[place].write_centred(_font, entries[place], 0)


func hide_options() -> void:
	show_options(["", "", "", ""])


func show_tabs(on: bool) -> void:
	for tab: int in _tabs.size():
		_tabs[tab].visible = on and tab in _pockets


func show_exit(on: bool, beside: bool = false) -> void: ## `BagApp_SetCancelButtonDrawFlag`; [param beside] the button that accepts an amount.
	exit.visible = on
	_exit_name.fill(0)
	if on:
		exit.play(EXIT_AMOUNT if beside else EXIT, true)
		_exit_name.write(_font, texts[Text.CANCEL], 5 if beside else (48 - _font.text_width(texts[Text.CANCEL])) / 2 + 8, 0)


# The cursor.


func point(spot: int) -> void: ## `BagApp_SetCursorSpritePos_PocketsItemsContext`
	var at := Vector2i(16 + 32 * spot, 16)
	var sequence: int = 8
	if spot >= Spot.MENU:
		at = Vector2i(48 + (spot - Spot.MENU) % 2 * 96, 144 + (spot - Spot.MENU) / 2 * 32)
		sequence = 23
	elif spot >= Spot.PAGE_LEFT:
		at = Vector2i([24, 64, 224][spot - Spot.PAGE_LEFT], 176)
		sequence = 17 if spot == Spot.CANCEL else 14
	elif spot >= Spot.ITEMS:
		at = Vector2i(48 + (spot - Spot.ITEMS) % 2 * 128, 56 + (spot - Spot.ITEMS) / 2 * 40)
		sequence = OVER_ITSELF
	cursor.position = at
	cursor.play(sequence)
	cursor.visible = true


func point_moving(spot: int, index: int, moving: int, count: int) -> void: ## `BagApp_SetCursorSpritePos_ItemsOnly`, over the item at [param index].
	point(spot)
	if spot != Spot.CANCEL:
		cursor.play(OVER_ITSELF if index == moving else (OVER_NOTHING if index >= count else OVER_OTHER))


# Amounts and money.


func show_amounts(places: int, most: int, accepting: String) -> void: ## `BagApp_ShowQuantitySelectSpritesUI`: a button up and one down for each digit [param most] has, of [param places].
	var digits: int = str(most).length()
	for index: int in amounts.size():
		var place: int = index % 3
		amounts[index].visible = place < places and place >= places - digits
		amounts[index].play(UP if index < 3 else DOWN, true)
	accept.visible = true
	accept.play(ACCEPT_AMOUNT, true)
	_accept_name.fill(0)
	_accept_name.write(_font, accepting, 5, 0)
	show_exit(true, true)


func hide_amounts() -> void:
	for sprite: Gen4Sprite in amounts + [accept]:
		sprite.visible = false
	_accept_name.fill(0)


func press_amount(index: int) -> void:
	amounts[index].play((UP if index < 3 else DOWN) + PRESSED, true)


func amount(count: int, places: int) -> void: ## `BagApp_PrintQuantityDigitWindows`
	var written: String = str(count).lpad(places, "0")
	for place: int in places:
		_digits[place].fill(0)
		_digits[place].write(_font, written[place], 0, 4)


func total(price: int) -> void:
	_total.fill(0)
	_total.write(_font, Gen4Text.filled(texts[Text.TOTAL], {0: Gen4SummaryText.padded(price, 6)}), 0, 4)


func money() -> void: ## `BagApp_PrintMoneyOnWindow`
	_money.fill(0)
	_money.write(_font, texts[Text.MONEY], 4, 0)
	_money.write_right(_font, Gen4Text.filled(texts[Text.AMOUNT], {0: Gen4SummaryText.padded(state.money, 6)}), 60, 16)


# Messages.


func message(area: Rect2i) -> Gen4Window: ## Its frame takes the place of the tiles of the names it reaches into.
	close_message()
	_message = surface.window(0, area, TEXT_ROW)
	_message.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	_message.fill(_message.paper)
	if area.end.y >= 5:
		for place: int in 2:
			_names[place].fill_rect(Rect2i(0, 0, _names[place].tiles.x * Nds2d.TILE, Nds2d.TILE), 0)
	return _message


func note(text: String) -> void: ## A line that is there at once.
	message(NOTE).write(Gen4Font.of(data, Gen4Font.MESSAGE), text, 0, 0)


func close_message() -> void:
	if _message != null:
		surface.layer(0).remove_child(_message)
		_message.free()
	_message = null


func question() -> Gen4YesNoPrompt:
	return Gen4YesNoPrompt.new(surface, data, 1, QUESTION, QUESTION_TILE, QUESTION_ROW)
