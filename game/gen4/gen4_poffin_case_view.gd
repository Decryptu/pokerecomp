class_name Gen4PoffinCaseView
extends RefCounted

## The two screens of the Poffin Case: the list on the lid, and the six buttons that choose a flavour under it.

const ARCHIVE: StringName = &"poru_gra"
enum Member { COLOURS, SPRITE_COLOURS, TOP_TILES, BOTTOM_TILES, TOP_SPRITES, BOTTOM_SPRITES, TOP_CELLS, TOP_FRAMES, BOTTOM_CELLS, BOTTOM_FRAMES, TOP_MAP, BOTTOM_MAP }
const POFFIN_ARCHIVE: StringName = &"poruact"
const FIRST_POFFIN_COLOURS: int = 3
const POFFIN_ROW: int = 15
const TEXT_ROW: int = 13
const LIST_LAYER: int = 2
const LIST := Rect2i(2, 4, 22, 12)
const SMOOTHNESS := Rect2i(11, 20, 10, 2)
const HEADER := Rect2i(0, 0, 16, 2)
const DESCRIPTION := Rect2i(6, 0, 20, 3)
const ALL: int = 5
const BAR_AT := Vector2i(105, 40)
const BAR_ROWS: Array[int] = [0, 9] ## While the list has the cursor, and while a menu has it.
const ARROWS: Array[Vector2i] = [Vector2i(80, 18), Vector2i(80, 140)]
const POFFIN_AT := Vector2i(231, 76)
const ICONS: Array[Vector2i] = [Vector2i(40, 156), Vector2i(54, 165), Vector2i(49, 180), Vector2i(31, 180), Vector2i(26, 165)]
const FIRST_ICON: int = 3
const BUTTONS: Array[Vector2i] = [Vector2i(128, 48), Vector2i(192, 96), Vector2i(168, 162), Vector2i(88, 164), Vector2i(64, 96), Vector2i(128, 116)]
const BUTTON_ROW: int = 2
const LABELS: Array[Rect2i] = [Rect2i(12, 5, 8, 3), Rect2i(20, 10, 8, 3), Rect2i(17, 19, 8, 3), Rect2i(7, 19, 8, 3), Rect2i(4, 10, 8, 3), Rect2i(12, 13, 8, 3)]
const LABEL_ROW: int = 5
const LABEL_Y: Array[int] = [2, 10, 4, 6, 10, 6]
const SPOTS: Array[Rect2i] = [Rect2i(96, 34, 64, 28), Rect2i(160, 82, 64, 28), Rect2i(136, 148, 64, 28), Rect2i(56, 150, 64, 28), Rect2i(32, 82, 64, 28), Rect2i(96, 102, 64, 28)]
const LOOKS: int = 3 ## Sequences to a button: let go, chosen, and chosen but pressed again.
enum Push { LEAVE, PRESS, RELEASE, PRESS_AGAIN, STAY }
const PUSHES: Dictionary[Push, Vector2i] = { ## The look, and by how many pixels the label moves.
	Push.LEAVE: Vector2i(0, 2), Push.PRESS: Vector2i(0, -4), Push.RELEASE: Vector2i(1, 2), Push.PRESS_AGAIN: Vector2i(2, -2), Push.STAY: Vector2i(1, -2),
}

var list: Gen4Window
var _smoothness: Gen4Window
var _description: Gen4Window
var _labels: Array[Gen4Window] = []
var _bar: Gen4Sprite
var _arrows: Array[Gen4Sprite] = []
var _icons: Array[Gen4Sprite] = []
var _buttons: Array[Gen4Sprite] = []
var _poffin: Gen4Sprite
var _page: Gen4Page
var _texts: PackedStringArray


func _init(page: Gen4Page, texts: PackedStringArray) -> void:
	_page = page
	_texts = texts
	for screen: Gen4Surface in [page.top, page.bottom]:
		screen.colours.load(page.files, ARCHIVE, Member.COLOURS)
		screen.colours.put(Gen4Font.text_colours(page.data), TEXT_ROW * Gen4Palette.ROW)
		screen.sprite_colours.load(page.files, ARCHIVE, Member.SPRITE_COLOURS)
	_paint(page.top.layer(3), Member.TOP_TILES, Member.TOP_MAP)
	_paint(page.bottom.layer(1), Member.BOTTOM_TILES, Member.BOTTOM_MAP)
	page.top.set_priority(LIST_LAYER, 3)
	list = _window(page.top, LIST_LAYER, LIST)
	_smoothness = _window(page.top, LIST_LAYER, SMOOTHNESS)
	_window(page.top, 1, HEADER).write(Gen4Font.of(page.data), texts[Gen4PoffinCasePage.Entry.HEADER], 4)
	_description = _window(page.bottom, 0, DESCRIPTION)
	_open_top()
	_open_buttons()


func _paint(layer: Gen4Layer, tiles: Member, map: Member) -> void:
	layer.load_tiles(_page.files, ARCHIVE, tiles)
	layer.load_map(_page.files, ARCHIVE, map)


func _window(screen: Gen4Surface, layer: int, area: Rect2i, row: int = TEXT_ROW) -> Gen4Window:
	var out: Gen4Window = screen.window(layer, area, row)
	out.colours(1, 2, 0)
	return out


func _open_top() -> void:
	var cells: Gen4Cells = Gen4Cells.open(_page.files, ARCHIVE, Member.TOP_SPRITES, Member.TOP_CELLS, Member.TOP_FRAMES).one_row()
	_bar = _page.top.sprite(cells, 0, BAR_AT, 3, 1)
	for index: int in ARROWS.size():
		_arrows.append(_page.top.sprite(cells, 1 + index, ARROWS[index], 3, 2))
	for flavor: int in ICONS.size():
		_icons.append(_page.top.sprite(cells, FIRST_ICON + flavor, ICONS[flavor], 3, 3))
		_icons[flavor].row = 1
	_poffin = _page.top.sprite(Gen4Cells.open(_page.files, POFFIN_ARCHIVE, 0, 1, 2).one_row(), 0, POFFIN_AT, 1)
	_poffin.row = POFFIN_ROW
	hold(false)


func _open_buttons() -> void:
	var cells: Gen4Cells = Gen4Cells.open(_page.files, ARCHIVE, Member.BOTTOM_SPRITES, Member.BOTTOM_CELLS, Member.BOTTOM_FRAMES).one_row()
	var font: Gen4Font = Gen4Font.of(_page.data, Gen4Font.SUBSCREEN)
	for index: int in BUTTONS.size():
		_buttons.append(_page.bottom.sprite(cells, index * LOOKS, BUTTONS[index], 1, 1))
		_buttons[index].row = BUTTON_ROW + index
		_labels.append(_window(_page.bottom, 0, LABELS[index], LABEL_ROW + index))
		_labels[index].colours(2, 3, 1)
		_labels[index].write_centred(font, _texts[Gen4PoffinCasePage.Entry.FLAVOR + index], LABEL_Y[index])


func hold(held: bool) -> void: ## `PoffinCaseApp_UpdateListSprites`: a menu is open.
	_bar.row = BAR_ROWS[int(held)]
	for arrow: Gen4Sprite in _arrows:
		arrow.speed = 0.0 if held else Gen4Sprite.SPEED


func show_row(at: int, more: Array[bool]) -> void: ## The cursor's, and whether there are rows above and below.
	_bar.position.y = BAR_AT.y + at * Gen4Font.HEIGHT
	for index: int in _arrows.size():
		_arrows[index].visible = more[index]


func show_poffin(poffin: Dictionary) -> void: ## Nothing where [param poffin] is empty.
	_smoothness.fill(0)
	_poffin.visible = not poffin.is_empty()
	for flavor: int in _icons.size():
		_icons[flavor].visible = not poffin.is_empty() and int(poffin["flavors"][flavor]) > 0
	if poffin.is_empty():
		return
	_page.top.sprite_colours.load(_page.files, POFFIN_ARCHIVE, FIRST_POFFIN_COLOURS + int(poffin["type"]), POFFIN_ROW, 1)
	var smooth: String = str(mini(int(poffin["smoothness"]), Gen4Poffins.MOST_LEVEL))
	_smoothness.write(Gen4Font.of(_page.data), Gen4Text.filled(_texts[Gen4PoffinCasePage.Entry.SMOOTH], {0: smooth}), 8)


func describe(flavor: int) -> void:
	_description.fill(0)
	if flavor != ALL:
		_description.write_centred(Gen4Font.of(_page.data), _texts[Gen4PoffinCasePage.Entry.RAISES + flavor], 3)


func push(button: int, how: Push) -> void: ## `PoffinManager_UpdateFilterButton`
	_buttons[button].play(button * LOOKS + PUSHES[how].x, true)
	_buttons[button].speed = 0.0 if how == Push.LEAVE else Gen4Sprite.SPEED
	_scroll(_labels[button], PUSHES[how].y)


static func _scroll(window: Gen4Window, by: int) -> void:
	var moved: Image = Image.create_empty(window.pixels.get_width(), window.pixels.get_height(), false, Image.FORMAT_R8)
	moved.blit_rect(window.pixels, Rect2i(Vector2i.ZERO, moved.get_size()), Vector2i(0, by))
	window.show_pixels(moved)
