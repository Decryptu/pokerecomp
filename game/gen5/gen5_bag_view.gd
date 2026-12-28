class_name Gen5BagView
extends RefCounted

## How Unova's bag looks (`bag_item_menu_display.c`): above, the item under the cursor; on the touch
## screen the bag itself with an opening for each pocket, and the list.

const ARCHIVE: StringName = &"bag_gra"
const ICONS: StringName = &"item_icon"
enum Text { NO_VALUE = 23, MACHINE = 69, HIDDEN = 71, MONEY = 81, SUM, GAIN = 84, PP = 90, POWER, ACCURACY, CLASS, TYPE = 102, COUNT = 131, EMPTY = 135 }
enum Row { NAMES, NAMES_LIT, NAMES_PRESSED, CURSOR, SORT, TABS = 6, TOUCH = 11, MARKS = 14 } ## Of the touch screen's sprites.
enum Mark { REGISTERED, REGISTRABLE, BALL = 3, MAIL, HELD, MACHINE, HIDDEN, NONE }
enum { BACK = 3, BAR = 2, TITLE = 1, MESSAGES = 0 } ## The touch screen's backgrounds.
const BAR_ROW: int = 8
const TITLE_ROW: int = 12
const FRAME_ROW: int = 3
const TYPE_ROW: int = 4
const LINES: int = 6
const LINE: int = 24
const PLATES: int = LINES + 2 ## One goes out of sight at either end.
const PLATE_X: int = 140
const MARK_X: int = 116
const BAG_MEMBERS: Array[Array] = [[3, 4, 5], [0, 1, 2]] ## Tiles, colours and map, for a boy and a girl.
const TAB_MEMBERS: Array[Array] = [[15, 14, 13, 16], [11, 10, 9, 12]]
const TABS: Array[Vector3i] = [ ## Open, closed, and the order, by pocket.
	Vector3i(9, 4, 14), Vector3i(8, 3, 12), Vector3i(6, 1, 10), Vector3i(7, 2, 12), Vector3i(5, 0, 16), Vector3i(11, 10, 16),
]
const TAB_FROM: int = -16
const TAB_Y: int = 80
const TAB_PACE: int = 4
const RAIL := Vector2i(26, 142)
const RAIL_X: int = 248
const TEXT_TILE: int = 24 ## Of a plate: its text begins there.
const TEXT_ROOM := Vector2i(12, 2)
const PAPER: int = 13
const INKS: Array[Vector2i] = [Vector2i(2, 1), Vector2i(6, 5), Vector2i(4, 3), Vector2i(8, 7)] ## Plain, violet, and both on the plates that are leaving.
const SORT_AT := Vector2i(146, 176)
const FILTER_AT := Vector2i(146, 168)
const FILTER_MEMBERS: Array[int] = [175, 174, 173]
const SORT_LOOKS: Array[int] = [0, 2, 4] ## Ready, pushed and dead.
const DIMMED: Array[int] = [0, 1, 2, 3, 6, 7, 8, 9, 10, 14] ## Rows of sprites that darken under a menu.
const HALF: int = 8
const ICON_AT := Vector2i(132, 80)
const TYPE_AT := Vector2i(82, 165)
const CLASS_AT := Vector2i(80, 184)
const SAID: Dictionary[StringName, Rect2i] = {
	&"name": Rect2i(7, 5, 18, 3), &"count": Rect2i(20, 8, 6, 3), &"text": Rect2i(2, 12, 29, 7), &"home": Rect2i(10, 1, 12, 2),
}
const LABELS: Array[Array] = [[Text.TYPE, 8, 4], [Text.CLASS, 8, 24], [Text.POWER, 112, 4], [Text.ACCURACY, 112, 24], [Text.PP, 208, 4]]
const FIRST_TOP_MAP: int = 23

var bar: Gen5TouchBar
var cursor: int = Row.NAMES ## The row of the plate under the cursor.
var _data: GameData
var _top: Gen4Surface
var _bottom: Gen4Surface
var _texts: PackedStringArray
var _font: Gen4Font
var _plate: Gen4Cells
var _plate_text: Vector2i
var _plates: Array[Gen4Sprite] = []
var _marks: Array[Gen4Sprite] = []
var _pointer: Gen4Sprite
var _rail: Gen4Sprite
var _tabs: Array[Gen4Sprite] = []
var _sorter: Gen4Sprite
var _filter: Gen4Sprite
var _title: Gen4Window
var _empty: Gen4Window
var _said: Dictionary[StringName, Gen4Window] = {}
var _machine: Gen4Window
var _shown: Array[Gen4Sprite] = [] ## The item's picture, its type and its class.
var _blink: Gen5Blink
var _dark: bool = false
var _plain: PackedByteArray
var _plain_back: PackedByteArray


func _init(page: Gen5BagPage) -> void:
	_data = page.data
	_top = page.top
	_bottom = page.bottom
	_texts = page.texts
	_font = Gen5Font.of(_data)
	_open_top(int(page.state.gender == Gen4Mon.GENDER_FEMALE))
	_open_bottom(int(page.state.gender == Gen4Mon.GENDER_FEMALE), page.pockets)


func _files() -> Gen4Files:
	return _data.gen4_files()


func _open_top(girl: int) -> void:
	_top.colours.load(_files(), ARCHIVE, 8)
	_top.colours.load(_files(), ARCHIVE, 8, 0, 1, 1 - girl)
	_top.layer(3).load_tiles(_files(), ARCHIVE, 6)
	_top.layer(3).load_map(_files(), ARCHIVE, 7)
	_top.layer(2).load_tiles(_files(), ARCHIVE, 17)
	Gen5Common.load_colours(_data, _top.sprite_colours, Gen5Common.Icons.TYPE, TYPE_ROW)
	for name: StringName in SAID:
		_said[name] = _above(SAID[name])
	_machine = _above(Rect2i(0, 19, 32, 5))
	for label: Array in LABELS:
		_machine.write(_font, _texts[label[0]], label[1], label[2])


func _above(area: Rect2i) -> Gen4Window:
	var out: Gen4Window = _top.window(0, area, 0)
	out.colours(15, 14, 0)
	return out


func _open_bottom(girl: int, pockets: Array) -> void:
	var bag: Array = BAG_MEMBERS[girl]
	_bottom.colours.load(_files(), ARCHIVE, bag[1], 0, 1)
	_bottom.layer(BACK).load_tiles(_files(), ARCHIVE, bag[0])
	_bottom.layer(BACK).load_map(_files(), ARCHIVE, bag[2])
	_bottom.colours.load(_files(), ARCHIVE, 34, FRAME_ROW, 1)
	Gen5Common.load_bar(_bottom, _data, BAR, BAR_ROW)
	_plain_back = _bottom.colours.bytes.duplicate()
	_open_tabs(girl, pockets)
	_open_list()
	bar = Gen5TouchBar.new(_bottom, _data, Row.TOUCH, {
		Gen5TouchBar.Round.LEFT: Vector2i(0, 168), Gen5TouchBar.Round.RIGHT: Vector2i(120, 168), Gen5TouchBar.Round.CHECK: Vector2i(173, 172),
		Gen5TouchBar.Round.CLOSE: Vector2i(192, 168), Gen5TouchBar.Round.RETURN: Vector2i(224, 168),
	}, TITLE)
	_bottom.sprite_colours.load(_files(), ARCHIVE, 39, Row.SORT, 2)
	_sorter = _sprite([38, 37, 36], 0, SORT_AT, TITLE, 10, Row.SORT)
	if pockets.has(Gen5Bag.Pocket.FREE_SPACE):
		var cells: Gen4Cells = Gen4Cells.open(_files(), Gen5Common.ARCHIVE, FILTER_MEMBERS[0], FILTER_MEMBERS[1], FILTER_MEMBERS[2])
		_filter = _bottom.sprite(cells, 0, FILTER_AT, TITLE, 10)
		_filter.row = Row.TOUCH
	_title = Gen5Window.open(_bottom, _data, TITLE, Rect2i(1, 21, 18, 3))
	_empty = _bottom.window(MESSAGES, Rect2i(18, 9, 12, 3), FRAME_ROW)
	_empty.colours(15, 14, 0)
	_plain = _bottom.sprite_colours.bytes.duplicate()


func _sprite(members: Array, sequence: int, at: Vector2i, priority: int, order: int, row: int) -> Gen4Sprite:
	var cells: Gen4Cells = Gen4Cells.open(_files(), ARCHIVE, members[0], members[1], members[2])
	var out: Gen4Sprite = _bottom.sprite(cells, sequence, at, priority, order)
	out.row = row
	out.speed = Gen4Sprite.SPEED
	return out


func _open_tabs(girl: int, pockets: Array) -> void:
	var members: Array = TAB_MEMBERS[girl]
	_bottom.sprite_colours.load(_files(), ARCHIVE, members[3], Row.TABS, 5)
	for pocket: int in pockets:
		_tabs.append(_sprite(members, TABS[pocket].y, Vector2i(TAB_FROM, TAB_Y), TITLE, TABS[pocket].z, Row.TABS))


func _open_list() -> void:
	_bottom.sprite_colours.load(_files(), ARCHIVE, 21, Row.NAMES, 3)
	_bottom.sprite_colours.load(_files(), ARCHIVE, 28, Row.CURSOR, 1)
	_bottom.sprite_colours.load(_files(), ARCHIVE, 32, Row.MARKS, 1)
	var rows: PackedByteArray = _bottom.sprite_colours.bytes
	var wide: int = Gen4Palette.ROW * 4
	_blink = Gen5Blink.new(_bottom.sprite_colours, Row.NAMES_LIT * Gen4Palette.ROW, rows.slice(wide, wide * 2), rows.slice(wide * 2, wide * 3))
	_plate = Gen4Cells.open(_files(), ARCHIVE, 20, 19, 18)
	_plate_text = _plate.places(0)[TEXT_TILE]
	for index: int in PLATES:
		_plates.append(_bottom.sprite(_plate, 0, Vector2i(PLATE_X, index * LINE), BACK, 10))
		_marks.append(_sprite([31, 30, 29], Mark.REGISTRABLE, Vector2i(MARK_X, index * LINE), BACK, 10, Row.MARKS))
	_rail = _sprite([27, 26, 25], 0, Vector2i(RAIL_X, RAIL.x), BAR, 1, Row.CURSOR)
	_pointer = _sprite([27, 26, 25], 1, Vector2i(PLATE_X, LINE), BAR, 1, Row.CURSOR)


# --- The list -----------------------------------------------------------------------------------------------

func show_pocket(pocket: int, pocket_name: String) -> void:
	show_arrows(true)
	for index: int in _tabs.size():
		_tabs[index].play(TABS[index].x if index == pocket else TABS[index].y)
	_title.fill(0)
	_title.colours(15, 2, 0)
	_title.write(_font, pocket_name, 16 + (96 - _font.text_width(pocket_name)) / 2, 4)
	_top.layer(2).load_map(_files(), ARCHIVE, FIRST_TOP_MAP + int(pocket == Gen5Bag.Pocket.FREE_SPACE))


func show_arrows(on: bool) -> void:
	bar.show(Gen5TouchBar.Round.LEFT, on)
	bar.show(Gen5TouchBar.Round.RIGHT, on)


func show_money(sum: int) -> void: ## In the place of the pocket's name and its arrows.
	show_arrows(false)
	_title.fill(0)
	_title.colours(15, 2, 0)
	_title.write(_font, _texts[Text.MONEY], 0, 4)
	_title.write(_font, Gen4Text.filled(_texts[Text.SUM], {0: str(sum).lpad(7)}), 64, 4)


func show_list(rows: Array, scroll: int, page: Gen5BagPage) -> void: ## [param scroll] is the first whole plate's.
	for index: int in PLATES:
		var at: int = scroll - 1 + index
		var there: bool = at >= 0 and at < rows.size()
		var item: int = int(rows[at][0]) if there else 0
		var mark: Mark = _mark_of(page.state, page.pocket, item) if there else Mark.NONE
		_plates[index].visible = there
		_marks[index].visible = mark != Mark.NONE
		_marks[index].play(mark)
		if there:
			_plates[index].change_cells(_with_name(item, index in [0, PLATES - 1]))
	_rail.visible = rows.size() > LINES
	if _rail.visible:
		_rail.position.y = RAIL.x + (RAIL.y - RAIL.x) * scroll / (rows.size() - LINES)


func show_empty(text: String) -> void: ## Nothing to hide it.
	_empty.fill(0)
	_empty.write(_font, text, 0, 4)


func _with_name(item: int, leaving: bool) -> Gen4Cells:
	var name := Gen4Window.new(TEXT_ROOM)
	var inks: Vector2i = INKS[int(Gen5Bag.is_violet(_data, item)) + 2 * int(leaving)]
	name.fill(PAPER)
	name.colours(inks.x, inks.y, PAPER)
	name.write(_font, Gen5Bag.name_of(_data, item))
	var picture: Image = _plate.image(0).duplicate()
	picture.blit_rect(name.pixels, Rect2i(Vector2i.ZERO, TEXT_ROOM * Nds2d.TILE), _plate_text)
	name.free()
	return _plate.with_picture(0, picture)


func _mark_of(state: Gen4State, pocket: int, item: int) -> Mark:
	var row: Dictionary = _data.item(item)
	if pocket in [Gen5Bag.Pocket.MEDICINE, Gen5Bag.Pocket.BERRIES]:
		return Mark.NONE
	if Gen5Bag.is_machine(_data, item):
		return Mark.HIDDEN if Gen5Bag.is_hidden(item) else Mark.MACHINE
	if int(row["registrability"]) != 0:
		return Mark.REGISTERED if Gen5Shortcuts.has(state, Gen5Shortcuts.of_item(item)) else Mark.REGISTRABLE
	return {Gen5Bag.BALL_KIND: Mark.BALL, Gen4Bag.MAIL_TYPE: Mark.MAIL, Gen5Bag.HELD_KIND: Mark.HELD}.get(int(row["type"]), Mark.NONE)


func point(line: int, look: int, moving: bool = false) -> void: ## The cursor on the plate [param line] from the first, in the colours of [param look].
	cursor = look
	for index: int in PLATES:
		_plates[index].row = look if index == line + 1 else Row.NAMES
	if _pointer.position.y != (line + 1) * LINE:
		_blink.turn = 0
	_pointer.position.y = (line + 1) * LINE
	_pointer.play(2 if moving else 1)


func show_pointer(on: bool) -> void:
	_pointer.visible = on


func rail_to(y: int) -> void: ## Under the pen.
	_rail.position.y = clampi(y, RAIL.x, RAIL.y)


func still(on: bool) -> void:
	_rail.playing = not on


# --- The item above -----------------------------------------------------------------------------------------

func describe(row: Array, pocket: int, home: String) -> void: ## [param row] as in the bag, empty for nothing; [param home] is its pocket's name.
	for sprite: Gen4Sprite in _shown:
		Gen4Talk.drop(sprite)
	_shown.clear()
	for layer: int in [0, 2]:
		_top.layer(layer).visible = not row.is_empty()
	for window: Gen4Window in _said.values() + [_machine]:
		window.visible = not row.is_empty()
	if row.is_empty():
		return
	var item: int = int(row[0])
	var move: int = Gen5Bag.machine_move(_data, item)
	for window: Gen4Window in _said.values():
		window.fill(0)
	_said[&"name"].write_centred(_font, _title_of(item, move), 4)
	if move == 0 and Gen5Bag.COUNTED[Gen4Bag.pocket_of(_data, item)]:
		_said[&"count"].write(_font, Gen4Text.filled(_texts[Text.COUNT], {0: str(int(row[1]))}), 0, 4)
	_said[&"text"].write(_font, String(_data.item(item)["description"]), 0, 4)
	if pocket == Gen5Bag.Pocket.FREE_SPACE:
		_said[&"home"].write_centred(_font, home)
	_machine.visible = move > 0
	if move > 0:
		_describe_move(_data.move(move))
	_top.sprite_colours.load(_files(), ICONS, int(_data.item(item)["icon_palette"]), 0, 1)
	_shown.append(_top.sprite(Gen5Common.item_icon(_data, item), 0, ICON_AT))


func _title_of(item: int, move: int) -> String:
	if move == 0:
		return String(_data.item(item)["name"])
	var line: String = _texts[Text.HIDDEN if Gen5Bag.is_hidden(item) else Text.MACHINE].replace("{ALN_CENTER}", "")
	return Gen4Text.filled(line, {0: "%02d" % Gen5Bag.machine_label(item), 1: String(_data.move(move)["name"])})


func _describe_move(move: Dictionary) -> void:
	_machine.fill_rect(Rect2i(176, 0, 32, 40), 0)
	_machine.fill_rect(Rect2i(232, 0, 24, 24), 0)
	var none: String = _texts[Text.NO_VALUE]
	_machine.write(_font, str(int(move["power"])) if int(move["power"]) > 1 else none, 176, 4)
	_machine.write(_font, str(int(move["accuracy"])) if int(move["accuracy"]) in range(1, 101) else none, 176, 24)
	_machine.write(_font, str(int(move["pp"])), 232, 4)
	_shown.append(_icon(int(move["type"]), Gen5Common.type_row(_data, int(move["type"])), TYPE_AT))
	_shown.append(_icon(Gen5Common.FIRST_CLASS + int(move["class"]), Gen5Common.CLASS_ROWS[int(move["class"])], CLASS_AT))


func _icon(number: int, row: int, at: Vector2i) -> Gen4Sprite:
	var out: Gen4Sprite = _top.sprite(Gen5Common.cells(_data, Gen5Common.Icons.TYPE, number), 0, at, 1, 1)
	out.row = TYPE_ROW + row
	return out


# --- The bar and the light ----------------------------------------------------------------------------------

func show_sorter(pocket: int, look: int) -> void: ## [param look] is one of [constant SORT_LOOKS]: ready, pushed or dead.
	var free: bool = pocket == Gen5Bag.Pocket.FREE_SPACE
	_sorter.visible = not free
	_sorter.play(SORT_LOOKS[look], true)
	if _filter != null:
		_filter.visible = free
		_filter.speed = Gen4Sprite.SPEED
		_filter.play(look, true)


func sorter_settled(pocket: int) -> bool:
	return (_filter if pocket == Gen5Bag.Pocket.FREE_SPACE else _sorter).finished()


func dim(on: bool, title_too: bool = true) -> void: ## What lies under a menu or a message.
	var sixteenths: int = HALF if on else 0
	_dark = on
	_blink.turn = 0
	for row: int in DIMMED:
		_bottom.sprite_colours.blend(row * Gen4Palette.ROW, Gen4Palette.ROW, Color.BLACK, sixteenths, _plain)
	_bottom.colours.blend(1, Gen4Palette.ROW - 1, Color.BLACK, sixteenths, _plain_back)
	_bottom.colours.dim(BAR_ROW * Gen4Palette.ROW, Gen4Palette.ROW, sixteenths, _plain_back)
	_title.dim(sixteenths if title_too else 0)


func step() -> void:
	if cursor == Row.NAMES_LIT and not _dark:
		_blink.step()


func slide_tabs() -> bool: ## Whether they are on their way still.
	for tab: Gen4Sprite in _tabs:
		tab.position.x = minf(tab.position.x + TAB_PACE * 2, 0.0)
	return _tabs[0].position.x < 0.0
