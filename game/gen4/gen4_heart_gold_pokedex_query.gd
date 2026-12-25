class_name Gen4HeartGoldPokedexQuery
extends Gen4HeartGoldPokedexView

## What the pages of Johto's search share: [Gen4HeartGoldPokedexBoard] above, and below a strip of two or
## three buttons and a cursor.

enum Strip { FORM = 69, PAGE = 70 } ## Members of their maps.
const STRIP_TILES: int = 4
const LINES_TILES: int = 3
const STRIP_AT: int = 20
const STRIP_LINES: int = 4
const STRIP_WORDS: Array[Array] = [[1, 1, 21, 8, 2, 4], [1, 12, 21, 8, 2, 4], [1, 23, 21, 8, 2, 4]]
const PARTS: Array[int] = [0, 11, 22] ## Where each button of a strip starts, in tiles.
const PART: int = 10
const PART_ROWS := Vector2i(5, 4) ## Rows of colours lit and at rest, for the strip and then for the page.
const FORM_ROWS := Vector2i(3, 2)
const LINES_ROW: int = 10 ## The map of a row of the empty grid.

var order: Gen4HeartGoldPokedexOrder
var board: Gen4HeartGoldPokedexBoard
var cursor: Gen4HeartGoldPokedexCursor
var pointer: Gen4Sprite
var from_item: int = 0 ## What of the first page led here.
var _words: Array[Gen4Window] = []
var _strip := Vector2i.ZERO ## How many lines under its place it is, and is to be.


func _init(page: Gen4HeartGoldPokedexPage) -> void:
	super(page)
	order = page.order


func set_up(line: int, strip: Strip, words: Array[int]) -> void: ## Both screens but for the page itself; an entry of the texts for each part of the strip, 0 for none.
	board = Gen4HeartGoldPokedexBoard.new(top)
	board.tell(line)
	bottom.surface.set_priority(1, 1)
	bottom.background(1, STRIP_TILES, -1, 1)
	bottom.strip(1, strip, STRIP_AT)
	for index: int in words.size():
		if words[index] != 0:
			_words.append(bottom.print_in(STRIP_WORDS[index], bottom.say(words[index]), PART * Nds2d.TILE / 2 - Nds2d.TILE, Vector2i(2, 1), true))
	bottom.background(3, LINES_TILES, -1, 3)
	var row: Dictionary = Nds2d.screen(files().unpacked(bottom.archive, LINES_ROW))
	for line_at: int in range(-1, 24, 5):
		bottom.surface.layer(3).copy_map(row["entries"], 32, Rect2i(0, maxi(-line_at, 0), 32, 5 - maxi(-line_at, 0)), Vector2i(0, maxi(line_at, 0)))
	pointer = bottom.button(0, Vector2i.ZERO, 10, 0, 0)


func files() -> Gen4Files:
	return data.gen4_files()


func point(shape: int, at: Vector2i) -> void:
	pointer.play(shape)
	pointer.position = at


func light_part(index: int, then: Callable) -> void: ## `ov18_021EDBDC`
	light(1, Rect2i(PARTS[index], STRIP_AT, PART, STRIP_LINES), PART_ROWS, then)


func slide_strip(away: bool) -> void:
	_strip.y = STRIP_LINES if away else 0


func strip_rests() -> bool:
	return _strip.x == _strip.y


func step_strip() -> void:
	if strip_rests():
		return
	_strip.x += signi(_strip.y - _strip.x)
	bottom.surface.layer(1).scroll.y = -_strip.x * Nds2d.TILE
	for index: int in _words.size():
		_words[index].position.y = (int(STRIP_WORDS[0][2]) + _strip.x) * Nds2d.TILE
