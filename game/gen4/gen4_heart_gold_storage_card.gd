class_name Gen4HeartGoldStorageCard
extends RefCounted

## Johto's upper screen while the boxes are open: who the hand is on, and a flap at its edge that comes
## out with the moves of the one chosen, or with the item it holds while items are moved.

const TILES: int = 6
const MAP: int = 5
const COLOURS: int = 7
const TEXT_ROW: int = 15
const PRIORITIES: Array[int] = [1, 2, 0]
const FLAPS: Array[Array] = [ ## Of the moves and of an item: the map, in tiles its size and where it is out and in.
	[86, Vector2i(12, 10), Vector2i(20, 12), Vector2i(32, 12)],
	[85, Vector2i(32, 9), Vector2i(0, 15), Vector2i(0, 24)],
]
const TITLE := Rect2i(1, 0, 30, 3)
const TITLE_Y: int = 8
const FIRST_TITLE: int = 50 ## Among the messages.
enum Pane { SPECIES, NICKNAME, LEVEL, GENDER, NUMBER, NATURE, ABILITY, ITEM }
const WINDOWS: Array[Rect2i] = [
	Rect2i(8, 5, 8, 2), Rect2i(1, 7, 8, 2), Rect2i(4, 9, 6, 2), Rect2i(16, 5, 2, 2), Rect2i(1, 5, 6, 2), Rect2i(1, 13, 8, 2), Rect2i(1, 17, 11, 2), Rect2i(1, 21, 12, 2),
]
const LABELS: Array[Vector2i] = [Vector2i(1, 11), Vector2i(1, 15), Vector2i(1, 19)]
const LABEL_WIDE: int = 12
enum Word { MALE = 82, FEMALE, NATURE = 87, NO_ITEM = 92, UNKNOWN }
const MARK_AT := Vector2i(0, 5)
const AFTER_MARK: int = 16
const MARKS_AT := Vector2i(15, 18)
const MARK_SET: int = 0x3A
const MARK_UNSET: int = 0x1A
const PICTURE := Vector2i(140, 100)
const TYPES: Array[Vector2i] = [Vector2i(160, 48), Vector2i(194, 48)]
const ICON_AT := Vector2i(18, 40) ## On the item's flap.
const ICON_ROW: int = 3
const FLAP_INK: int = 0x11
const FLAP_PAPER: int = 13
const FLAP_LINE: int = 14
const MOVE_SIZE := Vector2i(88, 16)

var data: GameData
var state: Gen4State
var surface: Gen4Surface
var clock: Gen4StorageClock
var _items: bool
var _mon: Dictionary = {}
var _words: PackedStringArray
var _font: Gen4Font
var _windows: Array[Gen4Window] = []
var _flap: Gen4Window
var _empty_flap: Image
var _sprites: Array[Gen4Sprite] = []
var _icon: Gen4Sprite


func _init(page: Gen4Page, game_state: Gen4State, mode: Gen4Storage.Mode, ticker: Gen4StorageClock) -> void:
	data = page.data
	state = game_state
	surface = page.top
	clock = ticker
	_items = mode == Gen4Storage.Mode.ITEMS
	_words = data.gen4_text(Gen4Storage.TEXTS[&"heartgold"])
	_font = Gen4Font.of(data)
	var files: Gen4Files = data.gen4_files()
	surface.colours.load(files, Gen4HeartGoldStoragePanels.ARCHIVE, COLOURS)
	surface.colours.put(Gen4Font.text_colours(data), TEXT_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
	Gen4TypeIcons.load_colours(surface.sprite_colours, data, 0)
	for layer: int in PRIORITIES.size():
		surface.set_priority(layer, PRIORITIES[layer])
	surface.layer(1).load_tiles(files, Gen4HeartGoldStoragePanels.ARCHIVE, TILES)
	surface.layer(1).load_map(files, Gen4HeartGoldStoragePanels.ARCHIVE, MAP)
	for area: Rect2i in WINDOWS:
		_windows.append(_text(area))
	_text(TITLE).write(_font, data.gen4_text(Gen4Storage.MESSAGES[&"heartgold"])[FIRST_TITLE + mode], 0, TITLE_Y)
	for index: int in LABELS.size():
		_text(Rect2i(LABELS[index], Vector2i(LABEL_WIDE, 2))).write(_font, _words[Word.NATURE + index])
	_make_flap(files)
	show({})


func _text(area: Rect2i) -> Gen4Window:
	var out: Gen4Window = surface.window(0, area, TEXT_ROW)
	out.fill(0)
	out.colours(1, 2, 0)
	return out


func _make_flap(files: Gen4Files) -> void:
	var row: Array = FLAPS[int(_items)]
	var tiles: PackedByteArray = Nds2d.characters(files.unpacked(Gen4HeartGoldStoragePanels.ARCHIVE, TILES))["pixels"]
	var layer := Gen4Layer.new()
	layer.put_tiles(tiles)
	layer.copy_map(Nds2d.screen(files.unpacked(Gen4HeartGoldStoragePanels.ARCHIVE, row[0]))["entries"], row[1].x, Rect2i(Vector2i.ZERO, row[1]), Vector2i.ZERO)
	_flap = surface.window(2, Rect2i(row[3], row[1]), 0)
	_empty_flap = Image.create_empty(row[1].x * Nds2d.TILE, row[1].y * Nds2d.TILE, false, Image.FORMAT_R8)
	for y: int in _empty_flap.get_height():
		for x: int in _empty_flap.get_width():
			_empty_flap.set_pixel(x, y, Color8(layer.pixel(Vector2i(x, y)), 0, 0))
	layer.free()


func show(mon: Dictionary) -> void: ## `{}` for nobody.
	_mon = mon
	for window: Gen4Window in _windows:
		window.fill(0)
	for sprite: Gen4Sprite in _sprites:
		sprite.free()
	_sprites = []
	if _icon != null:
		_icon.free()
		_icon = null
	_flap.position = FLAPS[int(_items)][3] * Nds2d.TILE
	draw_marks()
	if mon.is_empty():
		return
	_draw_picture()
	_windows[Pane.NICKNAME].write(_font, mon["nickname"])
	_windows[Pane.ITEM].write(_font, data.gen4_names(&"item_names")[mon["item"]] if int(mon["item"]) != 0 else _words[Word.NO_ITEM])
	_windows[Pane.NATURE].write(_font, _words[Word.UNKNOWN] if mon["egg"] else data.gen4_names(&"nature_names")[Gen4Mon.nature(mon)])
	_windows[Pane.ABILITY].write(_font, _words[Word.UNKNOWN] if mon["egg"] else data.gen4_names(&"ability_names")[Gen4Mon.ability(data, mon)])
	if not mon["egg"]:
		_draw_kind()
	_fill_flap()


func refresh(mon: Dictionary) -> void: ## The same one changed; the flap stays as it is.
	var at: Vector2 = _flap.position
	show(mon)
	_flap.position = at
	_move_icon()


func _draw_kind() -> void: ## What an egg does not tell.
	_windows[Pane.SPECIES].write(_font, data.gen4_names(&"species_names")[_mon["species"]])
	Gen4Digits.mark(_windows[Pane.LEVEL], data, Gen4Digits.Mark.LEVEL, MARK_AT)
	_windows[Pane.LEVEL].write(_font, str(int(_mon["level"])), AFTER_MARK)
	var gender: int = Gen4Mon.gender(data, _mon)
	if gender != Gen4Mon.GENDERLESS and (int(_mon["species"]) not in Gen4PartyPanels.NIDORAN or Gen4Mon.has_nickname(data, _mon)):
		var female: bool = gender == Gen4Pics.FEMALE
		_windows[Pane.GENDER].colours(3 if female else 7, 4 if female else 8, 0)
		_windows[Pane.GENDER].write(_font, _words[Word.FEMALE if female else Word.MALE])
	var number: int = Gen4SummaryRules.dex_number(data, state, _mon["species"])
	if number != 0:
		Gen4Digits.mark(_windows[Pane.NUMBER], data, Gen4Digits.Mark.NUMBER, MARK_AT)
		_windows[Pane.NUMBER].write(_font, "%03d" % number, AFTER_MARK)
	var types: Array = Gen4Mon.types(data, _mon)
	for index: int in 1 if types[0] == types[1] else 2:
		var plate: Gen4Sprite = surface.sprite(Gen4TypeIcons.type(data, types[index]), 0, TYPES[index], 1, 1)
		plate.row = Gen4TypeIcons.TYPE_ROWS[types[index]]
		_sprites.append(plate)


func _draw_picture() -> void:
	var drawn: Array = Gen4SummaryRules.picture(data, _mon)
	var picture: Gen4Sprite = surface.sprite(drawn[0], 0, PICTURE, 1, 2)
	picture.palette = Gen4Palette.new(Gen4Palette.ROW)
	picture.palette.put(drawn[1])
	_sprites.append(picture)


func draw_marks() -> void:
	var marks: int = int(_mon.get("markings", 0))
	for mark: int in Gen4StorageMenu.MARKINGS:
		surface.layer(1).put_entry(MARKS_AT.x + mark, MARKS_AT.y, mark + (MARK_SET if marks >> mark & 1 != 0 else MARK_UNSET))


func has_flap() -> bool:
	return not _mon.is_empty() and (int(_mon["item"]) != 0 if _items else not _mon["egg"])


func _fill_flap() -> void:
	if not has_flap():
		return
	_flap.put_image(_empty_flap, Vector2i.ZERO)
	_flap.colours(FLAP_INK, FLAP_INK + 1, 0)
	if _items:
		var item: int = _mon["item"]
		_flap.write(_font, data.gen4_names(&"item_names")[item], Nds2d.TILE, Nds2d.TILE)
		_flap.write(_font, data.gen4_names(&"item_descriptions")[item], 4 * Nds2d.TILE, 3 * Nds2d.TILE)
		_icon = Gen4HeartGoldStorageView.item_sprite(surface, data, item, ICON_ROW, Vector2i.ZERO, 0, 1)
		_move_icon()
		return
	for slot: int in Gen4Mon.MOVES:
		var area := Rect2i(Vector2i(1, 1 + slot * 2) * Nds2d.TILE, MOVE_SIZE)
		_flap.fill_rect(area, FLAP_LINE)
		_flap.fill_rect(area.grow_side(SIDE_BOTTOM, -1), FLAP_PAPER)
		var move: int = _mon["moves"][slot] if slot < (_mon["moves"] as Array).size() else 0
		_flap.write(_font, data.gen4_names(&"move_names")[move], Nds2d.TILE, (1 + slot * 2) * Nds2d.TILE)


func _move_icon() -> void:
	if _icon != null:
		_icon.position = _flap.position + Vector2(ICON_AT)


func slide_flap(out: bool) -> void:
	var row: Array = FLAPS[int(_items)]
	var from: Vector2i = Vector2i(_flap.position) / Nds2d.TILE
	var way: Vector2i = row[2 if out and has_flap() else 3] - from
	var ticks: int = maxi(absi(way.x), absi(way.y))
	if ticks > 0:
		clock.play(ticks, func(tick: int) -> void:
			_flap.position = (from + way * tick / ticks) * Nds2d.TILE
			_move_icon())
