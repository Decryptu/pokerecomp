class_name Gen4HeartGoldAlbumView
extends RefCounted
## What HeartGold's photo album shows (`overlay_109`): two leaves of six small pictures each on the screen under the pen,
## and what is written under the chosen photo on the other one.

enum Text { EXIT, VIEW, DELETE, MOVE, CANCEL, SELECT, SWITCH = 7, SWITCHED, OK }
enum Part { CURSOR, MARK, BACK, ON, EXIT }
enum Leaf { LEFT = 1, RIGHT = 2, BOTH = 3 }

const TALK: int = 0 ## The backgrounds of the album: what is asked,
const TURNING: int = 2 ## the leaf on its way,
const PAGES: int = 3 ## and all others.
const COLUMNS: int = 4
const ROWS: int = 3
const PLACES: int = COLUMNS * ROWS
const ORDER: Array[int] = [0, 1, 6, 7, 2, 3, 8, 9, 4, 5, 10, 11] ## The photo shown at each place, and the place of each photo.
const PLACE_OF: Array[int] = [0, 1, 4, 5, 8, 9, 2, 3, 6, 7, 10, 11]
const LEAF := Vector2i(16, 24)
const TURN: Array[Vector2i] = [Vector2i(256, 0), Vector2i(320, -8192), Vector2i(426, -21840), Vector2i(640, -49176), Vector2i(1280, -131112)] ## Ever less of the leaf's width (`ov109_021E78DC`): what the hardware goes on by in it with each dot of the screen, and where it starts, as cut down by `G2_SetBg2Affine`.
const DOT: float = 256.0
const MIDDLE: float = 0.5 ## The hardware asks for the leaf at the left edge of a dot, a renderer at the middle.
const NUMBERS_AT: Array[int] = [3, 28] ## The columns of the pages' numbers,
const NUMBERS_ROW: int = 15
const NUMBERS_FROM: int = 24 ## and the row they are taken from.
const EXIT_AT := Vector2i(192, 160) ## The cursor's, on it.
const SPOTS: Array[Vector2i] = [Vector2i(28, 8), Vector2i(28, 8), Vector2i(16, 64), Vector2i(240, 64), Vector2i(224, 176)] ## By [enum Part].
const SEQUENCES: Array[int] = [6, 7, 0, 3, 8]
const PRESSED: int = 1 ## Sequences on from each arrow's, and from the exit's.
const NOWHERE: int = 2 ## The same, for an arrow that leads to no page.

var note: Gen4HeartGoldPhotoNote
var _bottom: Gen4Surface
var _parts: Array[Gen4Sprite] = []
var _icons: Dictionary
var _leaves: Dictionary


func _init(data: GameData, state: Gen4State, top: Gen4Surface, bottom: Gen4Surface) -> void:
	var files: Gen4Files = data.gen4_files()
	var archive: StringName = Gen4HeartGoldPhotoNote.ARCHIVE
	note = Gen4HeartGoldPhotoNote.new(data, state, top, false)
	_bottom = bottom
	_icons = Gen4HeartGoldPhotoNote.icons(files)
	_leaves = Nds2d.screen(files.unpacked(archive, Gen4HeartGoldPhotoNote.Member.LEAVES))
	bottom.colours.load(files, archive, Gen4HeartGoldPhotoNote.Member.COLOURS)
	for number: int in [TURNING, PAGES]:
		bottom.layer(number).load_tiles(files, archive, Gen4HeartGoldPhotoNote.Member.TILES)
	bottom.layer(PAGES).load_map(files, archive, Gen4HeartGoldPhotoNote.Member.BOOK)
	bottom.layer(TURNING).visible = false
	Gen4HeartGoldPhotoNote.name_exit(data, bottom)
	var cells: Gen4Cells = Gen4HeartGoldPhotoNote.cells(files, bottom)
	for part: int in SPOTS.size():
		var sprite: Gen4Sprite = bottom.sprite(cells, SEQUENCES[part], SPOTS[part], 2 if part == Part.EXIT else 0, part)
		sprite.speed = 1.0 if part != Part.CURSOR else 0.0
		_parts.append(sprite)
	_parts[Part.MARK].visible = false


# The leaves.


static func place(photo: int) -> Vector2i: ## Column and row on its page.
	var at: int = PLACE_OF[photo % PLACES]
	return Vector2i(at % COLUMNS, at / COLUMNS)


static func photo_at(page: int, spot: Vector2i) -> int:
	return page * PLACES + ORDER[spot.y * COLUMNS + spot.x]


func draw(photos: Array, page: int, sides: Leaf = Leaf.BOTH, turning: bool = false) -> void: ## The leaves of [param page], on the book or on the leaf that is turned.
	var number: int = TURNING if turning else PAGES
	for spot: int in PLACES:
		var side: int = spot % COLUMNS / 2
		if sides & (1 << side) != 0:
			var photo: int = page * PLACES + ORDER[spot]
			_draw_icon(number, Vector2i(spot % COLUMNS, spot / COLUMNS), photos[photo] if photo < photos.size() else {})
	for side: int in 2:
		if sides & (1 << side) != 0:
			_bottom.layer(number).copy_map(_leaves["entries"], int(_leaves["width"]), Rect2i(page * 2 + side + 1, NUMBERS_FROM, 1, 2), Vector2i(NUMBERS_AT[side], NUMBERS_ROW))


func clear_place(spot: Vector2i) -> void:
	_draw_icon(PAGES, spot, {})


func _draw_icon(number: int, spot: Vector2i, photo: Dictionary) -> void:
	Gen4HeartGoldPhotoNote.put_icon(_icons, _bottom.layer(number), Vector2i(spot.x * 6 + 4 + (spot.x >> 1), spot.y * Gen4HeartGoldPhotoNote.ICON + 1), photo)


func lift_leaf(photos: Array, page: int, side: Leaf) -> void: ## The turned leaf, empty but for [param side] of [param page].
	_bottom.layer(TURNING).clear()
	var column: int = LEAF.x if side == Leaf.RIGHT else 0
	_bottom.layer(TURNING).copy_map(_leaves["entries"], int(_leaves["width"]), Rect2i(Vector2i(column, 0), LEAF), Vector2i(column, 0))
	_bottom.layer(TURNING).visible = true
	draw(photos, page, side, true)


func turn_leaf(stage: int) -> void:
	var by: Vector2i = TURN[stage]
	_bottom.layer(TURNING).transform = Transform2D(Vector2(DOT / by.x, 0.0), Vector2.DOWN, Vector2(MIDDLE - (by.y + MIDDLE) / by.x, 0.0))


func lay_leaf() -> void:
	_bottom.layer(TURNING).visible = false


# The rest.


func point(spot: Vector2i, shown: bool = true) -> void: ## The cursor; the row under the last is the exit.
	_parts[Part.CURSOR].visible = shown
	_parts[Part.CURSOR].set_frame(int(spot.y == ROWS))
	_parts[Part.CURSOR].position = EXIT_AT if spot.y == ROWS else _corner(spot)


func mark(spot: Vector2i, shown: bool) -> void: ## The photo chosen.
	_parts[Part.MARK].visible = shown
	_parts[Part.MARK].position = _corner(spot)


func _corner(spot: Vector2i) -> Vector2i:
	return SPOTS[Part.CURSOR] + Vector2i(spot.x * 48 + (spot.x >> 1) * 8, spot.y * 40)


func show_arrows(back: bool, on: bool) -> void: ## Whether there are pages that way.
	_parts[Part.BACK].play(SEQUENCES[Part.BACK] + (0 if back else NOWHERE))
	_parts[Part.ON].play(SEQUENCES[Part.ON] + (0 if on else NOWHERE))


func press(part: Part) -> void:
	_parts[part].play(SEQUENCES[part] + PRESSED, true)


func pressing_exit() -> bool:
	return not _parts[Part.EXIT].finished()


func release_exit() -> void:
	_parts[Part.EXIT].play(SEQUENCES[Part.EXIT])
