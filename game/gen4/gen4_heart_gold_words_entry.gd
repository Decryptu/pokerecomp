class_name Gen4HeartGoldWordsEntry
extends Gen4WordsEntry
## HeartGold's panel of what is being said, which moves up to the top screen while a word is looked up, and a slider for
## its hundred sentences (`ov102_021EA41C`).

enum Slide { THUMB = 18, PREVIOUS = 19, NEXT = 21, BAR = 23 } ## Sequences.

const KINDS_COLOURS: int = 16 ## The archive's member with a row for words and one for each list of sentences.
const NARROW := Rect2i(2, 21, 19, 2)
const PANEL_ROWS: int = 6 ## Tiles that move.
const TOP_ROWS: int = 24
const SLIDE_Y: int = 64
const THUMB_FROM: int = 28 ## Of the slider, the first sentence,
const THUMB_TO: int = 226 ## the last one,
const THUMB_APART: int = 2 ## and pixels between two.

var _above: Gen4Surface
var _map: Dictionary
var _twin: Gen4Window ## The panel on the top screen, and its cursor.
var _twin_cursor: Gen4Sprite
var _thumb: Gen4Sprite
var _raised: int = 0


func _init(data: GameData, surface: Gen4Surface, cells: Gen4Cells, how: Dictionary, frame: int, above: Gen4Surface) -> void:
	_above = above
	super(data, surface, cells, how, frame)
	_map = Nds2d.screen(data.gen4_files().unpacked(_archive(), Gen4WordsPage.Member.ENTRY))


func _panel_colours(files: Gen4Files) -> PackedByteArray:
	return Nds2d.palette(files.unpacked(_archive(), KINDS_COLOURS))


func _open_sprites(cells: Gen4Cells) -> void:
	_above.layer(0).load_tiles(_data.gen4_files(), _archive(), Gen4WordsPage.Member.ENTRY_TILES)
	_twin = _above.window(0, PANEL, 0)
	_twin.show_pixels(_panel.pixels)
	_twin.visible = false
	_cursor = _surface.sprite(cells, Cursor.WORDS, CURSOR_ALONE, 0, 0)
	_twin_cursor = _above.sprite(cells, Cursor.WORDS + 1, CURSOR_ALONE, 0, 0)
	_twin_cursor.visible = false
	if sentence == null:
		return
	_thumb = _surface.sprite(cells, Slide.THUMB, Vector2i(THUMB_FROM, SLIDE_Y), 0, 1)
	_arrows = [_surface.sprite(cells, Slide.PREVIOUS, Vector2i(8, SLIDE_Y), 0, 1), _surface.sprite(cells, Slide.NEXT, Vector2i(248, SLIDE_Y), 0, 1),
		_thumb, _surface.sprite(cells, Slide.BAR, Vector2i(128, SLIDE_Y), 0, 2)]


func draw() -> void:
	super()
	_above.colours.put(_surface.colours.bytes, 0, Gen4Palette.ROW)
	_twin.touch()
	if _thumb != null:
		_thumb.position.x = THUMB_FROM + number() * THUMB_APART


func set_slot(to: int) -> void:
	super(to)
	_twin_cursor.position = _cursor.position + Vector2(0, (TOP_ROWS - _raised) * Nds2d.TILE)


func widen(wide: bool) -> void: ## The box, which leaves room for a button while a word is looked up.
	_open_box(BOX if wide else NARROW)
	say(Text.CHOOSE)


func raise(rows: int) -> void: ## [param rows] of the panel's [constant PANEL_ROWS] are on the top screen.
	_raised = rows
	var here: Gen4Layer = _surface.layer(0)
	var above: Gen4Layer = _above.layer(0)
	here.fill(Rect2i(0, 0, 32, PANEL_ROWS), 0)
	here.copy_map(_map["entries"], _map["width"], Rect2i(0, rows, 32, PANEL_ROWS - rows), Vector2i.ZERO)
	above.fill(Rect2i(0, TOP_ROWS - PANEL_ROWS, 32, PANEL_ROWS), 0)
	above.copy_map(_map["entries"], _map["width"], Rect2i(0, 0, 32, rows), Vector2i(0, TOP_ROWS - rows))
	_panel.position.y = (PANEL.position.y - rows) * Nds2d.TILE
	_twin.position.y = _panel.position.y + TOP_ROWS * Nds2d.TILE
	_twin.visible = rows > 0
	_twin_cursor.visible = rows > 0
	set_slot(slot)
	_cursor.position.y -= rows * Nds2d.TILE
	stir(rows == 0)


# The pen.


func under(pen: Vector2i) -> int: ## The place for a word there, or -1.
	for index: int in places.size():
		if Rect2i(PANEL.position * Nds2d.TILE + places[index], PLACE).has_point(pen):
			return index
	return -1


func grabbed(pen: Vector2i) -> bool: ## The slider's thumb.
	return _thumb != null and absi(pen.x - int(_thumb.position.x)) <= 10 and absi(pen.y - SLIDE_Y) <= 12
