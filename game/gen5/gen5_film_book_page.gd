class_name Gen5FilmBookPage
extends Gen5FilmListPage

## The book of the films that can be shot (`pokestar_book.c`): a list below, the poster and the plot of the one under the cursor above.
## Answers `{film}`, or nothing.

enum Choice { FILM, DETAILS, QUIT }
const POSTER_TILES: int = 45
const POSTER_MAPS: int = 58
const POSTER_ROW: int = 9
const POSTER_SHARE := Vector2i(3, 15)
const AREAS: Array[Rect2i] = [ ## Three headings, and what they are about.
	Rect2i(2, 1, 28, 2), Rect2i(2, 5, 28, 2), Rect2i(2, 12, 28, 2), Rect2i(2, 3, 28, 2), Rect2i(3, 7, 28, 4), Rect2i(3, 14, 28, 4),
]
const AREA_ROWS: Array[int] = [5, 6, 6, 7, 7, 7]
const INKS := Vector2i(1, 2)
const PAPER: int = 15
const TITLE_INKS := Vector2i(1, 3)
const QUESTION := Rect2i(2, 1, 28, 4)
const PICKED: StringName = &"SEQ_SE_DECIDE1"
const BLINK: int = 5 ## Vertical blanks,
const BLINKS: int = 4 ## as often.

var _shot: Array
var _words: Array[Gen4Window] = []


func _init(game_data: GameData, state: Gen5State, open_films: Array, shot: Array) -> void:
	super(game_data, state, open_films)
	_shot = shot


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
			answer = {"film": film()}
		elif choice == Choice.DETAILS:
			_put_list(false)
			await Gen5FilmBookCast.new(self, _state, film()).tell()
			_put_list(true)
			_reveal(not by_pen)
	leave(answer, DARK, WIPE)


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
	bottom.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.SYSTEM), Row.QUESTION * Gen4Palette.ROW)
	bottom.colours.load(files, ART, Colours.WORDS, Row.WORDS, 1)
	bottom.sprite_colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.SYSTEM), SpriteRow.TEXT * Gen4Palette.ROW)


func _mark_of(of: int) -> int:
	return NO_LOOK if of in _shot else int(Look.NEW)


func _show_film() -> void:
	var own: int = film()
	top.colours.load(files, ART, Colours.SERIES + series(own), 0, 5)
	top.colours.load(files, ART, Colours.SERIES_WORDS + series(own), 5, 3)
	var look: int = Gen5FilmTitlePage.LOOKS[own]
	paint(top, 2, ART, POSTER_TILES + look, POSTER_MAPS + look).repaint(Rect2i(0, 0, 32, 24), POSTER_ROW)
	_write(3, texts[Text.TITLES + own], TITLE_INKS)
	_write(4, texts[Text.PLOTS + own], INKS)
	_write(5, texts[Text.MISSIONS + own], INKS)


func _write(index: int, text: String, inks: Vector2i) -> void: ## The first heading and the title stand in the middle.
	_words[index].fill(0)
	_words[index].colours(inks.x, inks.y, 0)
	var font: Gen4Font = Gen5Font.of(data)
	_words[index].write(font, text, AREAS[index].size.x * Nds2d.TILE / 2 - font.text_width(text) / 2 if index % 3 == 0 else 0, 0)


func _reveal(on: bool) -> void: ## With the pen, nothing is told of a film before it is touched.
	top.layer(1).visible = on
	top.layer(2).visible = on


func _pick() -> bool: ## Whether a film was chosen; false for the way back.
	while true:
		await stepped
		if _step_list():
			_show_film()
			sound(PICKED)
			_reveal(true)
			await _blink()
			return true
		if heed(_at_rest()) == Gen5TouchBar.Round.RETURN:
			return false
	return false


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
	question.write(Gen5Font.of(data), Gen4Text.filled(texts[Text.FILM_IT], {0: texts[Text.TITLES + film()]}), 0, 0)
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
