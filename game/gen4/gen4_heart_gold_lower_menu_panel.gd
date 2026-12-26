class_name Gen4HeartGoldLowerMenuPanel
extends RefCounted

## The green board of HeartGold's lower screen (`overlay_27`): the title, the menu's icons with their
## names, and, while the menu is open, a second board on the right for the rows of this project.

const ARCHIVE: StringName = &"a/0/1/4"
const TEXTS: int = 196
const COLOURS: int = 7
const TILES: int = 8
const MAP: int = 9
const ICONS: Dictionary = { ## Each picture's member; those of the last line stand for what the cartridge has no icon for.
	&"pokedex": 18, &"pokemon": 21, &"bag": 24, &"pokegear": 30, &"trainer": 33, &"save": 36, &"options": 39, &"retire": 42,
	&"chat": 45, &"log": 48,
}
const GIRLS_BAG: int = 27
const ICON_COLOURS: int = 14
const ICON_CELLS := Vector2i(16, 17) ## And their animations.
const LABELS: Dictionary = {&"pokedex": 0, &"pokemon": 1, &"bag": 2, &"trainer": 3, &"save": 4, &"options": 5, &"retire": 8, &"pokegear": 14}
const TITLE: int = 12
const TITLE_AREA := Rect2i(9, 0, 10, 2) ## In tiles.
const TITLE_TOUCH := Rect2i(8, 0, 152, 16)
const MARK_CELLS := Vector3i(70, 68, 69) ## The picture, cells and animations of everything but the icons.
const MARK: int = 12 ## The X before the title.
const MARK_AT := Vector2i(0x36, 0)
const MARK_ROW: int = 2 ## Of the sprites' colours: the icons have the first two.
const COLUMNS: Array[int] = [0x18, 0x68, 0xC0]
const LABEL_COLUMNS: Array[int] = [1, 11, 22]
const TOP: int = 0x16
const PITCH: int = 0x28
const TOUCHED := Rect2i(-8, 0, 60, 32) ## About an icon's own place.
const TEXT_ROW: int = 4
const INKS := Vector3i(14, 2, 0)
const TITLE_INKS := Vector3i(15, 1, 0)
const GREYED := Vector2i(6, 9) ## Sixteenths of a sprite and of what is behind it.
const OWN_COLUMNS: Array[int] = [0, 1, 10, 10, 10, 10, 10, 10, 10, 19, 20] ## The columns of the first board the second is made of.
const OWN_LEFT: int = 21
const HEIGHT: int = 24
const RINGING: int = 5 ## The Pokégear's look.
const CALLER := Vector2i(11, 19) ## Where the name is, in tiles, with a bubble around it.
const CALLER_INKS := Vector3i(5, 4, 3)
const WIDEST: int = 9
const BUBBLE_ROW: int = 2
const BARE: int = 7 ## The board's own green.
const BUBBLE: Array[Array] = [[0xA9, 0xAC, 0xAD], [0x64, 0, 0x68], [0x84, 0, 0x88], [0xA4, 0xA7, 0xA8]] ## By line: the first of three tiles before the name, the one along it, and the last.

enum Look { STILL, ASIDE, CHOSEN, ALONG }

var menu: Array[StringName] = []
var _page_ref: WeakRef
var _own: Dictionary = {} ## The rows that are not the cartridge's, by action.
var _icons: Dictionary[int, Gen4Sprite] = {} ## By place.
var _names: Dictionary[int, Gen4Window] = {}
var _title: Gen4Window
var _mark: Gen4Sprite
var _count: Gen4Window ## Which page of the second board is shown, where it has more than one.
var _name: Gen4Window ## Of whoever calls.
var _caller: String = ""
var _first: int = Gen4HeartGoldStartMenuRules.OWN ## The first of this project's rows shown.
var _map := PackedInt32Array()


func _init(page: Gen4Page) -> void:
	_page_ref = weakref(page)
	var surface: Gen4Surface = page.bottom
	surface.colours.load(page.files, ARCHIVE, COLOURS)
	surface.sprite_colours.load(page.files, ARCHIVE, ICON_COLOURS, 0, 2)
	surface.sprite_colours.load(page.files, ARCHIVE, COLOURS, MARK_ROW, 4)
	surface.layer(0).load_tiles(page.files, ARCHIVE, TILES)
	surface.layer(0).load_map(page.files, ARCHIVE, MAP)
	surface.set_priority(0, 2)
	surface.set_priority(1, 0)
	_map = surface.layer(0).entries.duplicate()
	_title = _text(TITLE_AREA, page.data.gen4_text(TEXTS)[TITLE], TITLE_INKS)
	_mark = surface.sprite(Gen4Cells.open(page.files, ARCHIVE, MARK_CELLS.x, MARK_CELLS.y, MARK_CELLS.z), MARK, MARK_AT, 1)
	_mark.row = MARK_ROW


func _page() -> Gen4Page:
	return _page_ref.get_ref()


func _text(area: Rect2i, text: String, inks: Vector3i, centred: bool = false) -> Gen4Window:
	var page: Gen4Page = _page()
	var out: Gen4Window = page.bottom.window(1, area, TEXT_ROW)
	out.fill(0)
	out.colours(inks.x, inks.y, inks.z)
	if centred:
		out.write_centred(Gen4Font.of(page.data, 0), text)
	else:
		out.write(Gen4Font.of(page.data, 0), text)
	return out


## [param shown] by place (see [Gen4HeartGoldStartMenuRules]), with [param more] `{action, label, icon}` rows past the cartridge's.
func fill(state: Gen4State, shown: Array[StringName], more: Array = []) -> void:
	empty()
	menu = shown.duplicate()
	for row: Dictionary in more:
		menu.append(row["action"])
		_own[row["action"]] = row
	for at: int in Gen4HeartGoldStartMenuRules.OWN:
		if menu[at] != &"":
			var number: int = LABELS[menu[at]]
			_put(at, at, Gen4Text.filled(_page().data.gen4_text(TEXTS)[number], {0: state.player_name}), GIRLS_BAG if menu[at] == &"bag" and state.gender == 1 else int(ICONS[menu[at]]))
	_title.visible = is_filled()
	_mark.visible = is_filled()
	_board(not more.is_empty())
	_own_rows(Gen4HeartGoldStartMenuRules.OWN)


func is_filled() -> bool:
	return menu.any(func(action: StringName) -> bool: return action != &"")


func _put(at: int, place: int, label: String, picture: int) -> void: ## [param place] on the screen, which own rows further down take over.
	var page: Gen4Page = _page()
	var icon: Gen4Sprite = page.bottom.sprite(Gen4Cells.open(page.files, ARCHIVE, picture, ICON_CELLS.x, ICON_CELLS.y), Look.STILL, _spot(place), 1)
	icon.speed = Gen4Sprite.SPEED
	_icons[at] = icon
	_names[at] = _text(Rect2i(LABEL_COLUMNS[place / Gen4HeartGoldStartMenuRules.ROWS], 6 + 5 * (place % Gen4HeartGoldStartMenuRules.ROWS), 9, 2), label, INKS, true)


static func _spot(place: int) -> Vector2i:
	return Vector2i(COLUMNS[place / Gen4HeartGoldStartMenuRules.ROWS], TOP + PITCH * (place % Gen4HeartGoldStartMenuRules.ROWS))


func _board(shown: bool) -> void: ## The second board, cut out of the first.
	var layer: Gen4Layer = _page().bottom.layer(0)
	for index: int in OWN_COLUMNS.size():
		layer.copy_map(_map, 32, Rect2i(OWN_COLUMNS[index] if shown else OWN_LEFT + index, 0, 1, HEIGHT), Vector2i(OWN_LEFT + index, 0))


func _own_rows(first: int) -> void:
	for at: int in _icons.keys():
		if at >= Gen4HeartGoldStartMenuRules.OWN:
			drop([_icons[at], _names[at]])
			_icons.erase(at)
			_names.erase(at)
	_first = first
	for at: int in range(first, mini(first + Gen4HeartGoldStartMenuRules.ROWS, menu.size())):
		var row: Dictionary = _own[menu[at]]
		_put(at, Gen4HeartGoldStartMenuRules.OWN + at - first, row["label"], ICONS[row.get("icon", &"log")])
	_count_pages()


func _count_pages() -> void:
	drop([_count])
	_count = null
	var pages: int = ceili((menu.size() - Gen4HeartGoldStartMenuRules.OWN) / float(Gen4HeartGoldStartMenuRules.ROWS))
	if pages > 1:
		_count = _text(Rect2i(LABEL_COLUMNS[2], 0, 9, 2), "%d/%d" % [(_first - Gen4HeartGoldStartMenuRules.OWN) / Gen4HeartGoldStartMenuRules.ROWS + 1, pages], TITLE_INKS, true)


func choose(at: int, look: Look = Look.CHOSEN) -> void: ## The others are greyed.
	if at >= Gen4HeartGoldStartMenuRules.OWN and (at - Gen4HeartGoldStartMenuRules.OWN) / Gen4HeartGoldStartMenuRules.ROWS != (_first - Gen4HeartGoldStartMenuRules.OWN) / Gen4HeartGoldStartMenuRules.ROWS:
		_own_rows(Gen4HeartGoldStartMenuRules.OWN + (at - Gen4HeartGoldStartMenuRules.OWN) / Gen4HeartGoldStartMenuRules.ROWS * Gen4HeartGoldStartMenuRules.ROWS)
	for place: int in _icons:
		var icon: Gen4Sprite = _icons[place]
		icon.row = int(place == at)
		icon.parts = Gen4Palette.SOLID if place == at else GREYED
		icon.play(look if place == at else Look.STILL, place == at)


func rest(greyed: bool) -> void: ## Nothing chosen, as the board stands while the menu is closed.
	for icon: Gen4Sprite in _icons.values():
		icon.row = 0
		icon.parts = GREYED if greyed else Gen4Palette.SOLID


func ring(who: String) -> void: ## `ov27_0225BDFC`: [param who] calls beside a trembling Pokégear, or nobody does.
	if who == _caller:
		return
	var page: Gen4Page = _page()
	var wide: int = _name.tiles.x if _name != null else 0
	drop([_name])
	_name = null
	_caller = who
	var at: int = menu.find(&"pokegear")
	if at >= 0:
		_icons[at].play(RINGING if who != "" else int(Look.STILL), true)
	if who != "":
		wide = mini(Gen4Font.of(page.data, 0).text_width(who) / Nds2d.TILE + 2, WIDEST)
		_name = page.bottom.window(1, Rect2i(CALLER, Vector2i(wide, 2)), TEXT_ROW)
		_name.fill(CALLER_INKS.z)
		_name.colours(CALLER_INKS.x, CALLER_INKS.y, CALLER_INKS.z)
		_name.write(Gen4Font.of(page.data, 0), who, 3, 0)
		page.bottom.layer(1).load_tiles(page.files, ARCHIVE, TILES)
	for row: int in BUBBLE.size():
		var tiles: Array = BUBBLE[row]
		for x: int in 3:
			page.bottom.layer(0).put_entry(CALLER.x - 3 + x, CALLER.y - 1 + row, int(tiles[0]) + x | BUBBLE_ROW << 12 if who != "" else BARE)
		for x: int in wide + 1:
			var tile: int = tiles[2 if x == wide else 1]
			page.bottom.layer(1).put_entry(CALLER.x + x, CALLER.y - 1 + row, tile | BUBBLE_ROW << 12 if who != "" and tile != 0 else 0)


func touched(pad: Gen4Pad) -> int: ## The place whose icon the pen came down on, or -1.
	for at: int in _icons:
		var place: int = at if at < Gen4HeartGoldStartMenuRules.OWN else Gen4HeartGoldStartMenuRules.OWN + at - _first
		if pad.touched_in(Rect2i(_spot(place) + TOUCHED.position, TOUCHED.size)):
			return at
	return -1


func title_touched(pad: Gen4Pad) -> bool:
	return pad.touched_in(TITLE_TOUCH)


func empty() -> void:
	ring("")
	drop(_icons.values() + _names.values() + [_count])
	_icons.clear()
	_names.clear()
	_count = null
	_own.clear()
	menu.clear()


static func drop(nodes: Array) -> void:
	for node: Variant in nodes:
		if is_instance_valid(node):
			(node as Node).get_parent().remove_child(node)
			(node as Node).free()
