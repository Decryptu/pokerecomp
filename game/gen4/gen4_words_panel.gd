class_name Gen4WordsPanel
extends RefCounted
## The touch screen of Sinnoh's easy chat: a button for each way to look a word up, and two that turn the page (`ov20_021D4728.c`).

enum Press { NONE = -1, KINDS, LETTERS, UP, DOWN } ## The first two are [enum Gen4WordsGroups.Mode].
enum Member { MAP = 11, BUTTONS = 12, TILES = 20, COLOURS = 21, CELLS = 22, SEQUENCES = 23, SPRITES = 24, SPRITE_COLOURS = 25 }

const AREAS: Array[Rect2i] = [Rect2i(24, 24, 88, 56), Rect2i(24, 112, 88, 56), Rect2i(176, 40, 32, 32), Rect2i(176, 120, 32, 32)]
const AT: Array[Vector2i] = [Vector2i(3, 3), Vector2i(3, 14)]
const SIZE := Vector2i(11, 7)
const PRESSES: Array = [[1, 2, 3], [5, 6, 7]] ## Pictures of a button on its way down,
const RAISED: Array[int] = [0, 4] ## and up again.
const PRESS_AT: Array[int] = [0, 2, 6] ## Steps.
const PRESSED_IN: int = 8
const SHEETS: int = 28 ## Rows of tiles for each button.
const NAMES_Y: Array[int] = [22, 77, 132, 189]
const PAGE_AT: Array[Vector2i] = [Vector2i(192, 56), Vector2i(192, 136)]

var held: int = Press.NONE
var _layer: Gen4Layer
var _maps: Array[PackedInt32Array] = []
var _pages: Array[Gen4Sprite] = []
var _pressing: int = -1
var _mode: int = 0


func _init(data: GameData, surface: Gen4Surface, texts: PackedStringArray) -> void:
	var files: Gen4Files = data.gen4_files()
	var archive: StringName = Gen4WordsPage.ARCHIVES[Gen4Layout.family(data.id)]
	surface.colours.load(files, archive, Member.COLOURS, 0, 2)
	surface.sprite_colours.load(files, archive, Member.SPRITE_COLOURS)
	_layer = surface.layer(0)
	_layer.load_tiles(files, archive, Member.TILES)
	_layer.load_map(files, archive, Member.MAP)
	for picture: int in Member.TILES - Member.BUTTONS:
		_maps.append(Nds2d.screen(files.unpacked(archive, Member.BUTTONS + picture))["entries"])
	_draw_names(Gen4Font.of(data, Gen4Font.SUBSCREEN), texts)
	_put(Press.KINDS, PRESSES[0][-1])
	_put(Press.LETTERS, RAISED[1])
	var cells: Gen4Cells = Gen4Cells.open(files, archive, Member.SPRITES, Member.CELLS, Member.SEQUENCES)
	for way: int in PAGE_AT.size():
		_pages.append(surface.sprite(cells, way * 2, PAGE_AT[way]))
	show_pages(false, false)


func _draw_names(font: Gen4Font, texts: PackedStringArray) -> void: ## On the buttons' own tiles.
	var sheet := Gen4Window.new(Vector2i(SIZE.x, SHEETS * 2))
	sheet.show_pixels(Nds2d.tiles_to_image(_layer.tiles.slice(0, SIZE.x * SHEETS * 2 * Nds2d.TILE_PIXELS), SIZE.x))
	sheet.colours(1, 2, 3)
	for mode: int in 2:
		var lines: PackedStringArray = _name_of(mode, texts)
		for line: int in lines.size():
			for y: int in NAMES_Y:
				sheet.write_centred(font, lines[line], mode * SHEETS * Nds2d.TILE + y + (2 - lines.size()) * 8 + line * 16)
	_layer.put_tiles(Nds2d.image_to_tiles(sheet.pixels))
	sheet.free()


static func _name_of(mode: int, texts: PackedStringArray) -> PackedStringArray: ## Diamond has a text for every line.
	var first: int = Gen4WordsEntry.Text.MODES
	return texts[first + mode].split("\n") if texts.size() == first + 2 else texts.slice(first + mode * 2, first + mode * 2 + 2)


func _put(button: Press, picture: int) -> void:
	_layer.copy_map(_maps[picture], SIZE.x, Rect2i(Vector2i.ZERO, SIZE), AT[button])


func press(mode: int) -> void: ## `ov20_021D4BA4`
	_mode = mode
	_pressing = 0


func step(pad: Gen4Pad) -> void:
	if pad.touched:
		held = AREAS.find_custom(func(area: Rect2i) -> bool: return area.has_point(pad.touch))
	elif held != Press.NONE and not AREAS[held].has_point(pad.touch):
		held = Press.NONE
	for way: int in _pages.size():
		_pages[way].play(way * 2 + int(held == Press.UP + way))
	if _pressing < 0:
		return
	var picture: int = PRESS_AT.find(_pressing)
	if picture >= 0:
		_put(_mode as Press, PRESSES[_mode][picture])
		_put((1 - _mode) as Press, RAISED[1 - _mode])
	_pressing = _pressing + 1 if _pressing < PRESSED_IN else -1


func pressing() -> bool:
	return _pressing >= 0


func show_pages(up: bool, down: bool) -> void:
	_pages[0].visible = up
	_pages[1].visible = down
