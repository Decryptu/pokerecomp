class_name Gen4SceneChoice
extends RefCounted

## The two wide buttons HeartGold and SoulSilver ask on while a Pokémon evolves or has hatched, under the
## scene, and what is behind them.

const ARCHIVE: StringName = &"a/2/3/7"
enum Member { COLOURS = 0, TILES = 1, HATCHING = 9, BUTTONS = 10, CURSOR_COLOURS = 11, CURSOR = 12, CELLS = 13, ANIMATION = 14, BACK_COLOURS = 15, BACK_TILES = 16, EVOLVING = 17 }
const FONT: int = 4
const FONT_COLOURS: int = 9
const BACK_ROW: int = 9
const TEXT_ROW: int = 15
const BACK_LAYER: int = 0
const BUTTONS_LAYER: int = 1
const TEXT_LAYER: int = 2
const TEXTS: Array[Vector2i] = [Vector2i(3, 8), Vector2i(3, 14)] ## In tiles.
const TEXT_SIZE := Vector2i(26, 2)
const AREAS: Array[Rect2i] = [Rect2i(3, 50, 249, 43), Rect2i(3, 99, 249, 42)]
const CURSORS: Array[Vector2i] = [Vector2i(128, 72), Vector2i(128, 120)]
const WAITING: int = 1 ## The cursor's sequences.
const CHOSEN: int = 3
const HEARD: StringName = &"SEQ_SE_DP_SELECT"

var _page: WeakRef
var _surface: Gen4Surface
var _windows: Array[Gen4Window] = []
var _cursor: Gen4Sprite
var _at: int = 0


func _init(page: Gen4ScenePage, hatching: bool = false) -> void:
	_page = weakref(page)
	_surface = page.bottom
	var files: Gen4Files = page.files
	_surface.colours.load(files, ARCHIVE, Member.COLOURS, 0, 5)
	_surface.colours.load(files, ARCHIVE, Member.BACK_COLOURS, BACK_ROW, 1)
	_surface.colours.load(files, &"font", FONT_COLOURS, TEXT_ROW, 1)
	_surface.sprite_colours.load(files, ARCHIVE, Member.CURSOR_COLOURS)
	_paint(BACK_LAYER, files, Member.TILES if hatching else Member.BACK_TILES, Member.HATCHING if hatching else Member.EVOLVING, 2)
	_paint(BUTTONS_LAYER, files, Member.TILES, Member.BUTTONS, 1)
	var inwards := Vector2i(int(hatching), 0)
	for corner: Vector2i in TEXTS:
		_windows.append(_surface.window(TEXT_LAYER, Rect2i(corner + inwards, TEXT_SIZE - inwards * 2), TEXT_ROW))
	_surface.set_priority(TEXT_LAYER, 0)
	_cursor = _surface.sprite(Gen4Cells.open(files, ARCHIVE, Member.CURSOR, Member.CELLS, Member.ANIMATION), WAITING, CURSORS[0])
	_cursor.speed = Gen4Sprite.SPEED
	_show(false)


func _paint(layer: int, files: Gen4Files, tiles: Member, map: Member, priority: int) -> void:
	_surface.layer(layer).load_tiles(files, ARCHIVE, tiles)
	_surface.layer(layer).load_map(files, ARCHIVE, map)
	_surface.set_priority(layer, priority)


func _show(on: bool) -> void:
	_surface.layer(BUTTONS_LAYER).visible = on
	_surface.layer(TEXT_LAYER).visible = on
	_cursor.visible = on


func ask(first: String, second: String) -> bool: ## Whether the first was chosen.
	var page: Gen4ScenePage = _page.get_ref()
	for index: int in 2:
		_windows[index].fill(0)
		_windows[index].colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
		_windows[index].write(Gen4Font.of(page.data, FONT), [first, second][index])
	_point(0)
	_cursor.play(WAITING, true)
	_show(true)
	await page.stepped
	while not _listen(page):
		await page.stepped
	_cursor.play(CHOSEN, true)
	page.sound(HEARD)
	while not _cursor.finished():
		await page.stepped
	_show(false)
	return _at == 0


func _point(at: int) -> void:
	_at = at
	_cursor.position = CURSORS[at]


func _listen(page: Gen4ScenePage) -> bool: ## Whether one was chosen.
	for index: int in 2:
		if page.pad.touched_in(AREAS[index]):
			_point(index)
			return true
	var way: int = 0 if page.pad.hit(PokeButton.UP) else 1 if page.pad.hit(PokeButton.DOWN) else _at
	if way != _at:
		_point(way)
		page.sound(HEARD)
	elif page.pad.hit(PokeButton.B):
		_point(1)
	return page.pad.hit(PokeButton.A) or page.pad.hit(PokeButton.B)
