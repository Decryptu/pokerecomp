class_name Gen4HeartGoldPhotoNote
extends RefCounted
## The card that goes with a photo in HeartGold's album: its small picture and what is written under it. The album has it
## on the upper screen (`overlay_109`), the photo's own page on the lower one (`view_photo.c`).

enum Member { SPRITE_COLOURS, SPRITE_TILES, CELLS, ANIMS, COLOURS, TILES, BOOK, LEAVES, ICONS, NOTE_TILES, NOTE_MAP, VIEW_TILES, VIEW_MAP }

const ARCHIVE: StringName = &"a/1/7/1"
const TEXT: int = 0 ## The backgrounds: what is written, the exit's name,
const NAMES: int = 1
const PICTURE: int = 2 ## the small picture,
const PAPER: int = 3 ## and what they are on.
const ICON: int = 5 ## Tiles, across and down.
const ICONS_ACROSS: int = 6
const ICON_ASIDE := Vector2i(-4, 0)
const ICON_AT: Array[Vector2i] = [Vector2i(13, 8), Vector2i(13, 2)] ## On the album's, and on the photo's page.
const BOX: Array[Rect2i] = [Rect2i(1, 15, 28, 8), Rect2i(1, 8, 28, 8)]
const ROW: int = 10 ## Of colours.
const INKS := Vector2i(3, 2)
const EXIT_NAME := Rect2i(24, 21, 8, 2)
const EXIT_ROW: int = 1
const EXIT_INKS := Vector2i(1, 5)
const EXIT_FONT: int = 4

var _data: GameData
var _state: Gen4State
var _surface: Gen4Surface
var _icons: Dictionary
var _at: Vector2i
var _window: Gen4Window


func _init(data: GameData, state: Gen4State, surface: Gen4Surface, viewing: bool) -> void:
	_data = data
	_state = state
	_surface = surface
	_at = ICON_AT[int(viewing)]
	var files: Gen4Files = data.gen4_files()
	_icons = icons(files)
	surface.colours.load(files, ARCHIVE, Member.COLOURS)
	surface.layer(PAPER).load_tiles(files, ARCHIVE, Member.VIEW_TILES if viewing else Member.NOTE_TILES)
	surface.layer(PAPER).load_map(files, ARCHIVE, Member.VIEW_MAP if viewing else Member.NOTE_MAP)
	surface.layer(PICTURE).load_tiles(files, ARCHIVE, Member.TILES)
	surface.layer(PICTURE).scroll = ICON_ASIDE
	_window = surface.window(TEXT, BOX[int(viewing)], ROW)


func tell(photo: Dictionary) -> void: ## An empty [param photo] is none.
	_surface.layer(PICTURE).clear()
	_window.fill(0)
	if not photo.is_empty():
		_window.colours(INKS.x, INKS.y, 0)
		_window.write(Gen4Font.of(_data), Gen4Photos.told(_data, _state, photo))
		put_icon(_icons, _surface.layer(PICTURE), _at, photo)


static func icons(files: Gen4Files) -> Dictionary:
	return Nds2d.screen(files.unpacked(ARCHIVE, Member.ICONS))


static func put_icon(from: Dictionary, onto: Gen4Layer, at: Vector2i, photo: Dictionary) -> void: ## Of an empty [param photo], the place for one.
	var icon: int = int(photo["icon"]) + 1 if not photo.is_empty() else 0
	onto.copy_map(from["entries"], int(from["width"]), Rect2i(Vector2i(icon % ICONS_ACROSS, icon / ICONS_ACROSS) * ICON, Vector2i(ICON, ICON)), at)


static func cells(files: Gen4Files, surface: Gen4Surface) -> Gen4Cells: ## The arrows', the exit's and the cursor's, whose colours are [param surface]'s from here on.
	surface.sprite_colours.load(files, ARCHIVE, Member.SPRITE_COLOURS)
	return Gen4Cells.open(files, ARCHIVE, Member.SPRITE_TILES, Member.CELLS, Member.ANIMS)


static func name_exit(data: GameData, surface: Gen4Surface) -> void:
	var name: Gen4Window = surface.window(NAMES, EXIT_NAME, EXIT_ROW)
	name.fill(0)
	name.colours(EXIT_INKS.x, EXIT_INKS.y, 0)
	name.write_centred(Gen4Font.of(data, EXIT_FONT), data.gen4_text(Gen4Photos.TEXTS)[0])
