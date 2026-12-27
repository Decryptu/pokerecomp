class_name Gen4BagView
extends RefCounted

## The upper screen of Sinnoh's bag (`applications/bag/windows.c` and `sprites.c`): the player's bag, the
## pocket's name and items, and every box that opens over them.

const ARCHIVE: StringName = &"bag_gra"
const MEMBERS: Dictionary = { ## Pictures by what they are; a sprite is its characters, cells, animation and colours.
	&"platinum": {
		"bag": [2, 1, 0, 3], "bag_female": [6, 1, 0, 7], "arrows": [10, 9, 8], "tiles": 11, "colours": 12, "border": 13, "map": 14, "sprites": 20, "icons": 21, "icon_colours": 22,
		"pocket": [25, 24, 23], "highlight": [28, 27, 26], "bar": [31, 30, 29], "marks": 38,
	},
	&"diamond": {
		"bag": [2, 1, 0, 3], "bag_female": [34, 1, 0, 35], "arrows": [6, 5, 4], "tiles": 7, "colours": 8, "border": 9, "map": 10, "sprites": 16, "icons": 17, "icon_colours": 18,
		"pocket": [21, 20, 19], "highlight": [24, 23, 22], "bar": [27, 26, 25], "marks": 38,
	},
}
const SHOP: StringName = &"shop_gra"
const SHOP_COLOURS: int = 10
const COUNT_ARROWS: Array[int] = [4, 5, 6]
const ICONS: StringName = &"item_icon"
const ICON_AT := Vector2i(22, 172)
const ICON_CELLS: int = 1
const ICON_MOTION: int = 0
enum Row { BAG, INTERFACE, ITEM = 3, SHOP, TYPES = 6 } ## The sprites' colours.
const ICON_ROW: int = 13
const TEXT_ROW: int = 3
const VISIBLE: int = 9
const LINE: int = 16
const NUMBER_ROOM: int = 35 ## Before the names of machines and berries.
const NAME_CENTRE: int = 50
const NAME_STEP: int = 12
const NAME_APART: int = 96
const SLIDE: int = 8
const EASE: Array[int] = [0, 40, 25, 15, 10, 7, 3, 0] ## Hundredths of the way the pocket's frame goes on each step.
const BOX_TILES: Array = [ ## The square behind the item's picture, and what is there without it.
	[0x1077, 0x1078, 0x1078, 0x1079, 0x1026], [0x1010, 0x1011, 0x1011, 0x1012, 0x1013], [0x1014, 0x1001, 0x1001, 0x1001, 0x1034], [0x1014, 0x1001, 0x1001, 0x1001, 0x1034],
	[0x1030, 0x1031, 0x1031, 0x1032, 0x1033],
]
const NO_BOX: Array = [0x1026, 0x1002, 0x1002, 0x1002, 0x1002]
const BOX_AT := Vector2i(0, 18)
const DESCRIPTION := Rect2i(0, 18, 32, 6)
const DESCRIPTION_X: int = 40
const LIST := Rect2i(14, 0, 17, 18)
const SHORT := Rect2i(6, 19, 14, 4)
const NARROW := Rect2i(6, 19, 13, 4)
const WIDE := Rect2i(2, 19, 27, 4)
const TRASH_COUNT := Rect2i(24, 19, 7, 4)
const SELL_COUNT := Rect2i(19, 13, 12, 4)
const MONEY := Rect2i(1, 1, 10, 4)
const POFFINS := Rect2i(1, 12, 11, 4)
const TRASH_ARROWS: Array[Vector2i] = [Vector2i(220, 156), Vector2i(220, 180)]
const SELL_ARROWS: Array[Vector2i] = [Vector2i(162, 108), Vector2i(162, 132)]
const NO_MOVE_VALUE: int = 24 ## Entries of the bag's texts.
const CLOSE_BAG: int = 41
const CLOSE_DESCRIPTION: int = 94
const HEART: Array[int] = [1, 2, 0] ## Ink, shadow and paper of the list.
const MOVED: Array[int] = [8, 9, 0]

var data: GameData
var state: Gen4State
var surface: Gen4Surface
var texts: PackedStringArray
var pockets: Array ## [enum Gen4Bag.Pocket]s, from left to right.
var bag: Gen4Sprite
var arrows: Array[Gen4Sprite] = []
var highlight: Gen4Sprite ## Around an item, and around a pocket's icon.
var pocket_frame: Gen4Sprite
var bar: Gen4Sprite
var icon: Gen4Sprite
var description: Gen4Window
var list_window: Gen4Window
var moving: int = -1 ## The index of the item being moved.
var _members: Dictionary
var _font: Gen4Font
var _names: PackedStringArray
var _names_window: Gen4Window
var _icons_window: Gen4Window
var _icons: Image
var _marks: Image
var _types: Array[Gen4Sprite] = []
var _count_arrows: Array[Gen4Sprite] = []
var _spacing: int
var _first: int
var _from: float = 0.0
var _way: float = 0.0
var _eased: int = SLIDE
var _pocket_type: int = 0


func _init(game_data: GameData, game_state: Gen4State, screen: Gen4Surface, shown: Array) -> void:
	data = game_data
	state = game_state
	surface = screen
	pockets = shown
	texts = Gen4ItemUse.bag_texts(data)
	_members = MEMBERS[Gen4Layout.family(data.id)]
	_font = Gen4Font.of(data)
	_names = data.gen4_names(&"pocket_names")
	_first = 6 + (90 - 10 * pockets.size()) / (pockets.size() + 1)
	_spacing = 4 + _first
	_backgrounds()
	_windows()
	_sprites()


func _backgrounds() -> void:
	var files: Gen4Files = data.gen4_files()
	surface.colours.load(files, ARCHIVE, _members["colours"])
	surface.colours.load(files, ARCHIVE, _members["icon_colours"], ICON_ROW, 1)
	for row: Array in [[1, "map"], [3, "border"]]:
		surface.layer(row[0]).load_tiles(files, ARCHIVE, _members["tiles"])
		surface.layer(row[0]).load_map(files, ARCHIVE, _members[row[1]])
	_icons = _picture("icons", 32)
	_marks = _picture("marks", 8)


func _picture(name: String, wide: int) -> Image:
	return Nds2d.tiles_to_image(Nds2d.characters(data.gen4_files().unpacked(ARCHIVE, _members[name]))["pixels"], wide)


func _windows() -> void:
	list_window = surface.window(2, LIST, TEXT_ROW)
	_names_window = surface.window(2, Rect2i(0, 13, 12, 2), TEXT_ROW)
	_icons_window = surface.window(0, Rect2i(0, 11, 12, 2), ICON_ROW)
	description = surface.window(0, DESCRIPTION, TEXT_ROW)
	list_window.fill(0)


func _sprites() -> void:
	var files: Gen4Files = data.gen4_files()
	var own: Array = _members["bag_female" if state.gender == 1 else "bag"]
	surface.sprite_colours.load(files, ARCHIVE, own[3], Row.BAG, 1)
	surface.sprite_colours.load(files, ARCHIVE, _members["sprites"], Row.INTERFACE, 2)
	surface.sprite_colours.load(files, SHOP, SHOP_COLOURS, Row.SHOP, 2)
	Gen4TypeIcons.load_colours(surface.sprite_colours, data, Row.TYPES)
	bag = _sprite(own, 0, Vector2i(48, 50), 1, Row.BAG, 1)
	pocket_frame = _sprite(_members["pocket"], 0, Vector2i(0, 97), 0, Row.INTERFACE)
	arrows.append(_sprite(_members["arrows"], 1, Vector2i(2, 96), 0, Row.INTERFACE))
	arrows.append(_sprite(_members["arrows"], 0, Vector2i(98, 96), 0, Row.INTERFACE))
	for arrow: Gen4Sprite in arrows:
		arrow.visible = pockets.size() > 1
	highlight = _sprite(_members["highlight"], 0, Vector2i(177, 24), 1, Row.INTERFACE)
	bar = _sprite(_members["bar"], 0, Vector2i(177, 16), 1, Row.INTERFACE)
	bar.visible = false
	for sequence: int in 2:
		_count_arrows.append(_sprite(COUNT_ARROWS, sequence, Vector2i.ZERO, 0, Row.SHOP, 0, SHOP))
		_count_arrows[sequence].visible = false


func _sprite(members: Array, sequence: int, at: Vector2i, priority: int, row: int, order: int = 0, archive: StringName = ARCHIVE) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(Gen4Cells.open(data.gen4_files(), archive, members[0], members[1], members[2]), sequence, at, priority, order)
	out.row = row
	out.speed = 1.0 # `BagUI_TickSpriteAnimations`
	return out


func pocket_icon(index: int, current: bool) -> void: ## `BagUI_DrawPocketSelectorIcon`
	_icons_window.put_image(_icons.get_region(Rect2i(int(pockets[index]) * 32 + (16 if current else 0), 0, 10, 10)), Vector2i(_first + _spacing * index, 3))


func pocket_names(from: int, to: int, frame: int, left: bool) -> void: ## `BagUI_PrintPocketNames`, [param frame] steps of [constant SLIDE] into the slide.
	_names_window.fill(0)
	var way: int = 1 if left else -1
	_names_window.colours(1, 2, 0)
	var centre: int = NAME_CENTRE + way * NAME_STEP * frame
	for row: Vector2i in [Vector2i(from, centre), Vector2i(to, centre - way * NAME_APART)]:
		var text: String = _names[int(pockets[row.x])]
		_names_window.write(_font, text, row.y - _font.text_width(text) / 2, 2)


func show_pocket(index: int) -> void: ## All that stands still while a pocket is open, but for its list.
	bag.play(int(pockets[index]), true)
	_icons_window.fill(0)
	for each: int in pockets.size():
		pocket_icon(each, each == index)
	pocket_names(index, index, 0, true)


func frame_pocket(index: int) -> void: ## Its frame, in place.
	pocket_frame.position.x = _first + _spacing * index + 6
	_eased = SLIDE


func slide_pocket(index: int) -> void: ## `BagUI_StartMovingPocketHighlight`
	_from = pocket_frame.position.x
	_way = _first + _spacing * index + 6 - _from
	_eased = 0


func step_slide() -> bool: ## `BagUI_StepPocketHighlightMovement`. True once it is there.
	if _eased < SLIDE:
		pocket_frame.position.x += _way * EASE[_eased] / 100.0
		_eased += 1
		if _eased == SLIDE:
			pocket_frame.position.x = _from + _way
	return _eased == SLIDE


func light(chosen: bool) -> void: ## `BagUI_SetHighlightSpritesPalette`
	highlight.row = Row.INTERFACE + 1 if chosen else Row.INTERFACE
	pocket_frame.row = highlight.row


func list(pocket: int, from: Vector2i, closing: bool) -> Gen4List: ## The items of a pocket, between two empty rows. [param closing] adds CLOSE BAG.
	_pocket_type = pocket
	var numbered: bool = pocket in [Gen4Bag.Pocket.MACHINES, Gen4Bag.Pocket.BERRIES]
	var rows: Array = [["", Gen4List.HEADER]]
	for row: Array in Gen4Bag.contents(state, pocket):
		var item: int = row[0]
		var name: String = data.move(Gen4BagRules.machine_move(data, item))["name"] if pocket == Gen4Bag.Pocket.MACHINES else data.item(item)["name"]
		rows.append([name, rows.size() - 1])
	if closing:
		rows.append(["" if numbered else texts[CLOSE_BAG], Gen4List.CANCEL])
	rows.append(["", Gen4List.HEADER])
	var out := Gen4List.new(list_window, _font, rows, VISIBLE, limited(from, rows.size()))
	out.text_x = NUMBER_ROOM if numbered else 0
	out.cursor_x = -LINE
	out.drawn = _draw_row
	list_window.colours(HEART[0], HEART[1], HEART[2])
	out.draw()
	return out


static func limited(from: Vector2i, rows: int) -> Vector2i: ## `LimitItemListScroll` and `RestrictItemListCursor`: a scroll and a place on the screen that fit what is left.
	var last: int = rows - 2
	var room: int = VISIBLE - 2 if rows - 1 > VISIBLE - 1 else last
	if from.x != 0 and from.x + room > last:
		from.x = last - room
	if from.x + from.y >= last:
		from.y = last - from.x
	while from.y >= VISIBLE / 2 + 2 and from.x + room != last:
		from += Vector2i(1, -1)
	return from


func _draw_row(index: int, y: int) -> void: ## `ItemListMenuPrintCB`
	var ink: Array[int] = MOVED if moving >= 0 and moving == index else HEART
	list_window.colours(ink[0], ink[1], ink[2])
	if index == Gen4List.CANCEL and _pocket_type in [Gen4Bag.Pocket.MACHINES, Gen4Bag.Pocket.BERRIES]:
		list_window.write(_font, texts[CLOSE_BAG], 0, y)
	if index < 0:
		return
	var row: Array = Gen4Bag.contents(state, _pocket_type)[index]
	match _pocket_type:
		Gen4Bag.Pocket.KEY_ITEMS:
			if row[0] in state.registered:
				list_window.put_image(_marks.get_region(Rect2i(0, 0, 40, 16)), Vector2i(96, y))
			return
		Gen4Bag.Pocket.MACHINES:
			put_machine_number(list_window, data, row[0], _marks.get_region(Rect2i(40, 0, 24, 16)), y)
		Gen4Bag.Pocket.BERRIES:
			put_number(list_window, data, int(row[0]) - Gen4BagRules.FIRST_BERRY + 1, y)
	if _pocket_type != Gen4Bag.Pocket.MACHINES or not Gen4BagRules.is_hidden_machine(row[0]):
		list_window.write(_font, texts[38], 115 if _pocket_type == Gen4Bag.Pocket.MACHINES else 109, y)
		list_window.write_right(_font, str(row[1]), 134, y)


static func put_number(window: Gen4Window, game_data: GameData, number: int, y: int) -> void: ## `No.` and two digits.
	Gen4Digits.mark(window, game_data, Gen4Digits.Mark.NUMBER, Vector2i(0, y + 5))
	for place: int in 2:
		Gen4Digits.number(window, game_data, number / [10, 1][place] % 10, Vector2i(16 + 8 * place, y + 5))


static func put_machine_number(window: Gen4Window, game_data: GameData, item: int, hidden_mark: Image, y: int) -> void: ## A TM's, or [param hidden_mark] and an HM's.
	if not Gen4BagRules.is_hidden_machine(item):
		put_number(window, game_data, item - Gen4Records.FIRST_TM + 1, y)
		return
	Gen4Digits.number(window, game_data, item - Gen4BagRules.FIRST_HM + 1, Vector2i(16, y + 5), 2)
	window.put_image(hidden_mark, Vector2i(0, y))


func describe(text: String) -> void:
	description.visible = true
	description.fill(0)
	description.colours(15, 14, 0)
	description.write(_font, text, DESCRIPTION_X, 0)


func describe_item(item: int) -> void: ## Its text and picture; 0 is CLOSE BAG.
	describe(texts[CLOSE_DESCRIPTION] if item == 0 else String(data.item(item)["description"]))
	show_icon(item)


func show_icon(item: int) -> void:
	var seen: bool = icon == null or icon.visible
	if icon != null:
		surface.remove_child(icon)
		icon.free()
	icon = picture_of(surface, data, item, Row.ITEM, ICON_AT)
	icon.visible = seen


static func picture_of(screen: Gen4Surface, game_data: GameData, item: int, row: int, at: Vector2i) -> Gen4Sprite: ## An item's icon, 0 being the arrow at the archive's end (`ITEM_RETURN_ID`); its colours go to [param row].
	var files: Gen4Files = game_data.gen4_files()
	var last: int = files.count(ICONS)
	var members: Array = [last - 2, last - 1] if item == 0 else [game_data.item(item)["icon"], game_data.item(item)["icon_palette"]]
	screen.sprite_colours.load(files, ICONS, members[1], row, 1)
	var out: Gen4Sprite = screen.sprite(Gen4Cells.open(files, ICONS, members[0], ICON_CELLS, ICON_MOTION), 0, at, 1)
	out.row = row
	return out


func show_item(on: bool) -> void: ## `ToggleHideItemSprite`: the picture and the square behind it.
	icon.visible = on
	var layer: Gen4Layer = surface.layer(1)
	for y: int in BOX_TILES.size():
		for x: int in NO_BOX.size():
			layer.put_entry(BOX_AT.x + x, BOX_AT.y + y, BOX_TILES[y][x] if on else NO_BOX[x])


func close_machine() -> void:
	for sprite: Gen4Sprite in _types:
		surface.remove_child(sprite)
		sprite.free()
	_types.clear()


func machine(item: int) -> void: ## `BagUI_PrintTMHMMoveStats`, in place of the description and the picture.
	show_item(false)
	var move: Dictionary = data.move(Gen4BagRules.machine_move(data, item))
	description.visible = true
	description.fill(0)
	description.colours(15, 14, 0)
	for row: Array in [[98, 0, 0], [86, 0, 16], [89, 96, 0], [87, 96, 16], [88, 96, 32]]:
		description.write(_font, texts[row[0]], row[1], row[2])
	description.write(_font, Gen4Text.filled(texts[90], {0: Gen4SummaryText.padded(int(move["pp"]), 2)}), 48, 16)
	_move_value(int(move["power"]), 1, 16)
	_move_value(int(move["accuracy"]), 0, 32)
	_types.append(surface.sprite(Gen4TypeIcons.type(data, move["type"]), 0, Vector2i(64, 152)))
	_types.append(surface.sprite(Gen4TypeIcons.class_of_move(data, move["class"]), 0, Vector2i(168, 152)))
	_types[0].row = Row.TYPES + Gen4TypeIcons.row_of(data, move["type"])
	_types[1].row = Row.TYPES + Gen4TypeIcons.CLASS_ROWS[move["class"]]


func _move_value(value: int, none: int, y: int) -> void:
	description.write(_font, texts[NO_MOVE_VALUE] if value <= none else Gen4Text.filled(texts[91], {0: Gen4SummaryText.padded(value, 3)}), 160, y)


func box(area: Rect2i, message: bool = true) -> Gen4Window: ## In the frame the player chose for messages, or the system's. Its tiles take the place of the description's.
	var out: Gen4Window = surface.window(0, area) if message else surface.window(0, area, TEXT_ROW)
	if message:
		out.palette.put(Gen4Font.battle_colours(data))
	out.frame(data, Gen4Window.Frame.MESSAGE if message else Gen4Window.Frame.SYSTEM, int(state.options.get("frame", 0)) if message else 0)
	out.fill(out.paper)
	if area.position.y >= DESCRIPTION.position.y:
		description.visible = false
	return out


func close_box(window: Gen4Window) -> void:
	if window != null:
		surface.layer(0).remove_child(window)
		window.free()


func say(area: Rect2i, text: String) -> Gen4Window: ## A message that is there at once.
	var out: Gen4Window = box(area)
	out.write(Gen4Font.of(data, Gen4Font.MESSAGE), text, 0, 0)
	return out


func count_arrows(at: Array) -> void: ## Above and under an amount; none hides them.
	for index: int in 2:
		_count_arrows[index].visible = not at.is_empty()
		if not at.is_empty():
			_count_arrows[index].position = at[index]


func trash_count(window: Gen4Window, count: int) -> void:
	window.fill(window.paper)
	window.write(_font, Gen4Text.filled(texts[84], {0: "%03d" % count}), 16, 8)


func sell_count(window: Gen4Window, count: int, price: int) -> void: ## `BagUI_PrintSellCountAndValue`
	window.fill(window.paper)
	window.write(_font, Gen4Text.filled(texts[80], {0: "%02d" % count}), 0, 8)
	window.write_right(_font, Gen4Text.filled(texts[81], {0: Gen4SummaryText.padded(count * price, 6)}), window.tiles.x * Nds2d.TILE, 8)


func money(window: Gen4Window) -> void:
	_labelled(window, texts[78], Gen4Text.filled(texts[79], {0: Gen4SummaryText.padded(state.money, 6)}))


func poffins(window: Gen4Window, count: int) -> void:
	_labelled(window, texts[108], Gen4Text.filled(texts[109], {0: str(count), 52: str(count)}))


func _labelled(window: Gen4Window, label: String, value: String) -> void:
	window.fill(window.paper)
	window.write(_font, label, 0, 0)
	window.write_right(_font, value, window.tiles.x * Nds2d.TILE, LINE)
