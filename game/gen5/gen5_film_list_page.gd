class_name Gen5FilmListPage
extends Gen5StoryPage

## What the book of films and the monitor of their records share: the list below, its bar and its marks.

const ART: StringName = &"pkwd"
enum Ground { WORDS, BAR, ROWS, WALL } ## The lower screen's backgrounds.
enum Text { PLOTS = 0, TITLES = 42, MISSIONS = 83, TITLE = 124, PLOT, MISSION, FILM_IT = 144, FILM, DETAILS, QUIT, HIGHEST = 168, RECORD, BILLIONS,
	FEATURING, PLAYER }
enum Colours { LIST = 0, PLAYER, MARKS, MONITOR, WALL = 5, SERIES, TOP = 9, WORDS = 15, SERIES_WORDS, POSTERS = 44 }
enum Row { LIST, CURSOR, PUSHED, WALL = 6, BAR = 8, QUESTION = 10, WORDS = 13 } ## Of the lower screen's colours,
enum SpriteRow { ICONS = 0, BAR = 4, TYPES = 8, TRAINER = 11, TEXT, MARKS } ## and of its sprites'.
enum Look { KNOB, NEW, STRIP, RECORD, BEST, CROWN, FAMOUS, COVER, HIT = 10 }
const SERIES_ENDS: Array[int] = [7, 18, 28, 39] ## The last film of all is of the first series again.
const LIST_TILES: int = 20
const LIST_MAPS: int = 29
const WALL_TILES: int = 24
const WALL_MAP: int = 37
const LIST_WALL := Vector2i(0, 192)
const ROW_INKS := Vector2i(15, 14)
const ROW_MIDDLE := Vector2i(107, 4)
const ROWS: int = 7
const WIDE: int = 28
const ARROWS: Array[Gen5TouchBar.Round] = [Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT]
const BAR_AT: Dictionary = {
	Gen5TouchBar.Round.LEFT: Vector2i(136, 168), Gen5TouchBar.Round.RIGHT: Vector2i(168, 168), Gen5TouchBar.Round.RETURN: Vector2i(232, 168),
}
const MARK_AT := Vector2i(16, 12)
const KNOB_AT := Vector2i(248, 8)
const KNOB_LOWEST: int = 160
const RAIL := Rect2i(232, 4, 23, 160)
const WIPE: int = 3 ## Steps.
const NO_LOOK: int = -1

var by_pen: bool = false
var films: Array
var texts: PackedStringArray
var bar: Gen5TouchBar
var marks: Gen4Cells
var _state: Gen5State
var _list: Gen5FrameList
var _knob: Gen4Sprite
var _rows: Array[Image] = [] ## Of the list, by series.
var _moved: bool = false ## The rows have not come to rest since.


func _init(game_data: GameData, state: Gen5State, listed: Array) -> void:
	super(game_data)
	_state = state
	films = listed
	texts = data.gen4_names(&"film_titles")
	marks = Gen4Cells.open(files, ART, 21, 27, 39)


static func series(film: int) -> int:
	return SERIES_ENDS.filter(func(end: int) -> bool: return film >= end).size() % SERIES_ENDS.size()


func film() -> int: ## Under the cursor.
	return int(films[_list.item()])


func _show_film() -> void:
	pass


func _reveal(_on: bool) -> void: ## Whether what is told of the film stays in sight.
	pass


func _mark_of(_film: int) -> int: ## The look beside its row, or none.
	return NO_LOOK


func _open_list() -> void:
	bottom.colours.load(files, ART, Colours.WALL, Row.WALL, 2)
	var wall: Gen4Layer = bottom.layer(Ground.WALL)
	wall.resize(64, 64)
	paint(bottom, Ground.WALL, ART, WALL_TILES, WALL_MAP)
	for at: int in wall.entries.size():
		wall.entries[at] += Row.WALL << 12
	wall.scroll = LIST_WALL
	Gen5Common.load_bar(bottom, data, Ground.BAR, Row.BAR)
	bar = Gen5TouchBar.new(bottom, data, SpriteRow.BAR, BAR_AT, 1)
	bottom.sprite_colours.load(files, ART, Colours.MARKS, SpriteRow.MARKS, 2)
	bottom.colours.load(files, ART, Colours.LIST, Row.LIST, 2)
	var own := Gen4Palette.new()
	own.load(files, ART, Colours.LIST)
	var wide: int = Gen4Palette.ROW * 4
	bottom.colours.put(own.bytes.slice(wide, wide * 2), Row.PUSHED * Gen4Palette.ROW)
	var tiles: PackedByteArray = Nds2d.characters(files.unpacked(ART, LIST_TILES))["pixels"]
	for index: int in SERIES_ENDS.size():
		_rows.append(Gen5Window.tiled(tiles, Nds2d.screen(files.unpacked(ART, LIST_MAPS + index))["entries"], Vector2i(WIDE, 3)))
	_knob = mark(Look.KNOB, KNOB_AT)
	_list = Gen5FrameList.new(self, {
		"count": films.size(), "visible": ROWS, "at": Vector2i(2, 0), "height": 3, "wide": WIDE, "plane": Ground.ROWS, "lit": Row.CURSOR,
		"pushed": Row.PUSHED, "across": Vector2i(16, 231), "bar": RAIL, "at_once": true, "up": Rect2i(136, 168, 24, 24),
		"down": Rect2i(168, 168, 24, 24), "draw": _draw_row, "moved": func(_item: int) -> void: pass, "riders": _ride,
	})
	_list.blink = Gen5Blink.new(bottom.colours, Row.CURSOR * Gen4Palette.ROW, own.bytes.slice(0, wide), own.bytes.slice(wide, wide * 2))
	_list.by_pen = by_pen
	_put_list(true)


func mark(look: int, at: Vector2i, priority: int = Ground.BAR) -> Gen4Sprite:
	var out: Gen4Sprite = bottom.sprite(marks, look, at, priority)
	out.row = SpriteRow.MARKS
	out.speed = Gen4Sprite.SPEED
	return out


func _draw_row(number: int, row: Gen4Window) -> void:
	var title: String = texts[Text.TITLES + int(films[number])]
	row.put_image(_rows[series(int(films[number]))], Vector2i.ZERO)
	row.colours(ROW_INKS.x, ROW_INKS.y, 0)
	row.write(Gen5Font.of(data), title, ROW_MIDDLE.x - Gen5Font.of(data).text_width(title) / 2, ROW_MIDDLE.y)


func _ride(number: int, _above: bool) -> Array[Gen4Sprite]:
	var look: int = _mark_of(int(films[number]))
	if look == NO_LOOK:
		return []
	return [mark(look, MARK_AT, Ground.ROWS)]


func _put_list(on: bool) -> void:
	_knob.visible = on and films.size() > ROWS
	bottom.layer(Ground.WALL).scroll = LIST_WALL
	bar.apart.clear()
	if on:
		bar.apart.append_array(ARROWS)
		for button: Gen5TouchBar.Round in ARROWS:
			place_arrow(button, BAR_AT[button])
		_list.refresh()
		_show_arrows()
	else:
		for number: int in _list.windows[0].keys():
			_list.drop(number, 0)


func place_arrow(button: Gen5TouchBar.Round, at: Vector2i) -> void:
	bar.sprite_of(button).position = at
	bar.cover(button, Rect2i(at, Gen5TouchBar.AREA))


func _show_arrows() -> void:
	bar.enable(ARROWS[0], _list.item() > 0)
	bar.enable(ARROWS[1], _list.item() < films.size() - 1)


func _step_list() -> bool: ## Whether a row was chosen.
	if bar.pushing():
		return false
	var told: Gen5FrameList.Told = _list.step(pad)
	by_pen = _list.by_pen
	if _knob.visible:
		_knob.position.y = clampi(_list.knob(int(_knob.position.y)), KNOB_AT.y, KNOB_LOWEST)
	if told == Gen5FrameList.Told.CHOSEN:
		_show_arrows()
		return true
	if told in [Gen5FrameList.Told.PAGED_UP, Gen5FrameList.Told.TOP]:
		_flash(ARROWS[0])
	elif told in [Gen5FrameList.Told.PAGED_DOWN, Gen5FrameList.Told.BOTTOM]:
		_flash(ARROWS[1])
	if told != Gen5FrameList.Told.NONE:
		_moved = true
		_reveal(not by_pen)
	elif _moved and not _list.moving():
		_moved = false
		_show_film()
		_show_arrows()
	return false


func _at_rest() -> bool:
	return _list.idle and not _moved


func _flash(arrow: Gen5TouchBar.Round) -> void:
	bar.enable(arrow, true)
	bar.flash(arrow)


func heed(live: bool = true) -> Gen5TouchBar.Round: ## The bar's button that has just been pushed.
	var done: Gen5TouchBar.Round = bar.step(pad if live else Gen4Pad.new())
	if bar.heard != &"":
		sound(bar.heard)
		by_pen = bar.by_pen
		_list.show_cursor(not by_pen)
	return done
