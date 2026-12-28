class_name Gen5FilmBookPage
extends Gen5StoryPage

## The book of the films that can be shot (`pokestar_book.c`): a list below, the poster and the plot of the one under the cursor above.
## Answers `{film}`, or nothing.

const ART: StringName = &"pkwd"
enum Ground { WORDS, BAR, ROWS, WALL } ## The lower screen's backgrounds.
enum Text { PLOTS = 0, TITLES = 42, MISSIONS = 83, TITLE = 124, PLOT, MISSION, FILM_IT = 144, FILM, DETAILS, QUIT }
enum Choice { FILM, DETAILS, QUIT }
enum Colours { LIST = 0, MARKS = 2, WALL = 5, SERIES, TOP = 9, WORDS = 15, SERIES_WORDS, POSTERS = 44 }
enum Row { LIST, CURSOR, PUSHED, WALL = 6, BAR = 8, QUESTION = 10, WORDS = 13 } ## Of the lower screen's colours,
enum SpriteRow { ICONS = 0, BAR = 4, TYPES = 8, TRAINER = 11, TEXT, MARKS } ## and of its sprites'.
const LIST_TILES: int = 20
const LIST_MAPS: int = 29
const WALL_TILES: int = 24
const WALL_MAP: int = 37
const LIST_WALL := Vector2i(0, 192)
const POSTER_TILES: int = 45
const POSTER_MAPS: int = 58
const POSTER_ROW: int = 9
const POSTER_SHARE := Vector2i(3, 15)
const SERIES_ENDS: Array[int] = [7, 18, 28, 39] ## The last film of all is of the first series again.
const AREAS: Array[Rect2i] = [ ## Three headings, and what they are about.
	Rect2i(2, 1, 28, 2), Rect2i(2, 5, 28, 2), Rect2i(2, 12, 28, 2), Rect2i(2, 3, 28, 2), Rect2i(3, 7, 28, 4), Rect2i(3, 14, 28, 4),
]
const AREA_ROWS: Array[int] = [5, 6, 6, 7, 7, 7]
const INKS := Vector2i(1, 2)
const PAPER: int = 15
const TITLE_INKS := Vector2i(1, 3)
const ROW_INKS := Vector2i(15, 14)
const ROW_MIDDLE := Vector2i(107, 4)
const ROWS: int = 7
const WIDE: int = 28
const ARROWS: Array[Gen5TouchBar.Round] = [Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT]
const BAR_AT: Dictionary = {
	Gen5TouchBar.Round.LEFT: Vector2i(136, 168), Gen5TouchBar.Round.RIGHT: Vector2i(168, 168), Gen5TouchBar.Round.RETURN: Vector2i(232, 168),
}
const NEW_AT := Vector2i(16, 12)
const KNOB_AT := Vector2i(248, 8)
const KNOB_LOWEST: int = 160
const RAIL := Rect2i(232, 4, 23, 160)
enum Look { KNOB, NEW, STRIP }
const QUESTION := Rect2i(2, 1, 28, 4)
const PICKED: StringName = &"SEQ_SE_DECIDE1"
const WIPE: int = 3 ## Steps.
const BLINK: int = 5 ## Vertical blanks,
const BLINKS: int = 4 ## as often.

var by_pen: bool = false
var films: Array
var texts: PackedStringArray
var bar: Gen5TouchBar
var marks: Gen4Cells
var _shot: Array
var _state: Gen5State
var _list: Gen5FrameList
var _knob: Gen4Sprite
var _rows: Array[Image] = [] ## Of the list, by series.
var _words: Array[Gen4Window] = []


func _init(game_data: GameData, state: Gen5State, open_films: Array, shot: Array) -> void:
	super(game_data)
	_state = state
	films = open_films
	_shot = shot
	texts = data.gen4_names(&"film_titles")


func _tell() -> void:
	_paint()
	_open_list()
	_show_film()
	_reveal(not by_pen)
	fade(DARK, 0, WIPE)
	await shaded()
	var answer: Dictionary = {}
	while answer.is_empty() and await _pick():
		var choice: Choice = await _ask()
		if choice == Choice.FILM:
			answer = {"film": int(films[_list.item()])}
		elif choice == Choice.DETAILS:
			_put_list(false)
			await Gen5FilmBookCast.new(self, _state, int(films[_list.item()])).tell()
			_put_list(true)
	leave(answer, DARK, WIPE)


static func series(film: int) -> int:
	return SERIES_ENDS.filter(func(end: int) -> bool: return film >= end).size() % SERIES_ENDS.size()


func _paint() -> void:
	top.colours.load(files, ART, Colours.TOP)
	top.colours.load(files, ART, Colours.POSTERS, POSTER_ROW, 1)
	top.layer(3).resize(64, 64)
	paint(top, 3, ART, 25, 38)
	top.layer(2).add_up(POSTER_SHARE.x, POSTER_SHARE.y)
	for index: int in AREAS.size():
		_words.append(top.window(1, AREAS[index], AREA_ROWS[index]))
		if index < 3:
			_write(index, texts[Text.TITLE + index], INKS)
	bottom.colours.load(files, ART, Colours.WALL, Row.WALL, 2)
	bottom.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.SYSTEM), Row.QUESTION * Gen4Palette.ROW)
	bottom.colours.load(files, ART, Colours.WORDS, Row.WORDS, 1)
	var wall: Gen4Layer = bottom.layer(Ground.WALL)
	wall.resize(64, 64)
	paint(bottom, Ground.WALL, ART, WALL_TILES, WALL_MAP)
	for at: int in wall.entries.size():
		wall.entries[at] += Row.WALL << 12
	wall.scroll = LIST_WALL
	Gen5Common.load_bar(bottom, data, Ground.BAR, Row.BAR)
	bar = Gen5TouchBar.new(bottom, data, SpriteRow.BAR, BAR_AT, 1)
	bottom.sprite_colours.load(files, ART, Colours.MARKS, SpriteRow.MARKS, 2)
	bottom.sprite_colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.SYSTEM), SpriteRow.TEXT * Gen4Palette.ROW)
	marks = Gen4Cells.open(files, ART, 21, 27, 39)


func _open_list() -> void:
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


func mark(look: Look, at: Vector2i, priority: int = Ground.BAR) -> Gen4Sprite:
	var out: Gen4Sprite = bottom.sprite(marks, look, at, priority)
	out.row = SpriteRow.MARKS
	out.speed = Gen4Sprite.SPEED
	return out


func _draw_row(number: int, row: Gen4Window) -> void:
	var film: int = int(films[number])
	var title: String = texts[Text.TITLES + film]
	row.put_image(_rows[series(film)], Vector2i.ZERO)
	row.colours(ROW_INKS.x, ROW_INKS.y, 0)
	row.write(Gen5Font.of(data), title, ROW_MIDDLE.x - Gen5Font.of(data).text_width(title) / 2, ROW_MIDDLE.y)


func _ride(number: int, _above: bool) -> Array[Gen4Sprite]:
	if films[number] in _shot:
		return []
	return [mark(Look.NEW, NEW_AT, Ground.ROWS)]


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
		_reveal(not by_pen)
	else:
		for number: int in _list.windows[0].keys():
			_list.drop(number, 0)


func place_arrow(button: Gen5TouchBar.Round, at: Vector2i) -> void:
	bar.sprite_of(button).position = at
	bar.cover(button, Rect2i(at, Gen5TouchBar.AREA))


func _show_arrows() -> void:
	bar.enable(ARROWS[0], _list.item() > 0)
	bar.enable(ARROWS[1], _list.item() < films.size() - 1)


func _show_film() -> void:
	var film: int = int(films[_list.item()])
	top.colours.load(files, ART, Colours.SERIES + series(film), 0, 5)
	top.colours.load(files, ART, Colours.SERIES_WORDS + series(film), 5, 3)
	var look: int = Gen5FilmTitlePage.LOOKS[film]
	paint(top, 2, ART, POSTER_TILES + look, POSTER_MAPS + look).repaint(Rect2i(0, 0, 32, 24), POSTER_ROW)
	_write(3, texts[Text.TITLES + film], TITLE_INKS)
	_write(4, texts[Text.PLOTS + film], INKS)
	_write(5, texts[Text.MISSIONS + film], INKS)


func _write(index: int, text: String, inks: Vector2i) -> void: ## The first heading and the title stand in the middle.
	_words[index].fill(0)
	_words[index].colours(inks.x, inks.y, 0)
	var font: Gen4Font = Gen5Font.of(data)
	_words[index].write(font, text, AREAS[index].size.x * Nds2d.TILE / 2 - font.text_width(text) / 2 if index % 3 == 0 else 0, 0)


func _reveal(on: bool) -> void: ## With the pen, nothing is told of a film before it is touched.
	top.layer(1).visible = on
	top.layer(2).visible = on


func _pick() -> bool: ## Whether a film was chosen; false for the way back.
	var moved: bool = false
	while true:
		await stepped
		if not bar.pushing():
			var told: Gen5FrameList.Told = _list.step(pad)
			by_pen = _list.by_pen
			if _knob.visible:
				_knob.position.y = clampi(_list.knob(int(_knob.position.y)), KNOB_AT.y, KNOB_LOWEST)
			if told == Gen5FrameList.Told.CHOSEN:
				_show_film()
				_show_arrows()
				sound(PICKED)
				_reveal(true)
				await _blink()
				return true
			if told in [Gen5FrameList.Told.PAGED_UP, Gen5FrameList.Told.TOP]:
				_flash(ARROWS[0])
			elif told in [Gen5FrameList.Told.PAGED_DOWN, Gen5FrameList.Told.BOTTOM]:
				_flash(ARROWS[1])
			if told != Gen5FrameList.Told.NONE:
				moved = true
				_reveal(not by_pen)
			elif moved and not _list.moving():
				moved = false
				_show_film()
				_show_arrows()
		if await heed(_list.idle and not moved) == Gen5TouchBar.Round.RETURN:
			return false
	return false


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


func _blink() -> void:
	for tick: int in BLINK * BLINKS / FRAMES:
		_list.light(tick * FRAMES / BLINK % 2 == 1)
		await stepped
	_list.light(true)


func _ask() -> Choice:
	var question: Gen5Window = Gen5Window.open(bottom, data, Ground.WORDS, QUESTION, Gen5Font.Colours.SYSTEM)
	question.dress_up(data, Gen5Window.Edge.SYSTEM)
	question.colours(INKS.x, INKS.y, PAPER)
	question.fill(PAPER)
	question.write(Gen5Font.of(data), Gen4Text.filled(texts[Text.FILM_IT], {0: texts[Text.TITLES + int(films[_list.item()])]}), 0, 0)
	var rows: Array = [Choice.FILM, Choice.DETAILS, Choice.QUIT].map(func(choice: Choice) -> Array:
		return [texts[Text.FILM + choice], choice, Gen5Buttons.INK, choice == Choice.QUIT])
	var menu := Gen5Buttons.new(bottom, data, Ground.WORDS, rows)
	menu.by_pen = by_pen
	menu.point(0)
	var chosen: int = Gen5Buttons.NOTHING
	while chosen == Gen5Buttons.NOTHING:
		await stepped
		chosen = menu.step(pad)
		if menu.heard != &"":
			sound(menu.heard)
	by_pen = menu.by_pen
	menu.close()
	question.queue_free()
	if chosen == Choice.QUIT:
		_list.show_cursor(not by_pen)
		_reveal(not by_pen)
	return chosen as Choice
