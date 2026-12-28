class_name Gen5FilmTheaterPage
extends Gen5StoryPage

## The eight screens of the theater, four at once (`pokestar_select_screen.c`): the film to watch, or the one that makes room. Answers `{slot}`, or nothing.

const ART: StringName = Gen5FilmTitlePage.ART
const MARKS: StringName = Gen5FilmBookPage.ART
const SEEN: int = 4 ## Screens of a page.
enum Ground { MESSAGES, BAR, WORDS, FRAMES } ## The lower screen's backgrounds,
enum Upper { WORDS, FRAME, POSTER } ## and the upper one's.
enum Text { WATCH_IT = 148, REMOVE_IT, SURE, YES, NO, DETAILS, WATCH, BACK, REMOVE, SCREENS, FEATURING = 165, GROSSES, SUMMARY, BILLIONS = 170,
	DATE = 173, TIME, RELEASED, UNKNOWN }
const EMPTY_POSTER := Vector3i(63, 78, 49) ## Members with the tiles, the map and the colours.
const POSTER_DOWN: int = 16
const EMPTY_ROW: int = 4
const LIT_ROWS: int = 5 ## From a frame's colours to those that it blinks to.
const STILL: int = 0x4400 ## Of a blink's turn.
const DARKEST: int = 0x8000
const BAR_ROW: int = 13
const TOUCH_ROW: int = 0
const NEW_ROW: int = 5
const BAR_AT: Dictionary = {
	Gen5TouchBar.Round.LEFT: Vector2i(168, 168), Gen5TouchBar.Round.RIGHT: Vector2i(200, 168), Gen5TouchBar.Round.RETURN: Vector2i(232, 168),
}
const HIGH: int = 40
const ROW_AREA := Rect2i(5, 0, 25, 5)
const ROW_LINES: Array[int] = [4, 20]
const NEW_AT := Vector2i(14, 20)
const INKS := Vector2i(1, 2)
const TOP_AREAS: Array[Rect2i] = [Rect2i(3, 13, 26, 3), Rect2i(3, 16, 26, 5), Rect2i(2, 22, 28, 2)] ## Title, line and date.
const TOP_ROW: int = 14
const TITLE_INKS := Vector2i(13, 12)
const DATE_INKS := Vector2i(15, 14)
const DATE_AT: Array[int] = [0, 96, 184]
const RANK_AT := Vector2i(240, 152)
const RANKS: Array[int] = [11, 10, 12] ## Sequences, by how the film ended.
const MESSAGE := Rect2i(2, 1, 28, 4)
const STORY := Rect2i(2, 2, 28, 16)
const PAPER: int = 15
const MENU_CORNER := Vector2i(32, 23)
const CAST_AT: Array[Vector2i] = [Vector2i(8, 16), Vector2i(72, 16), Vector2i(144, 16), Vector2i(8, 32), Vector2i(72, 32), Vector2i(144, 32)]
const GROSSES_Y: int = 56
const GROSS_RIGHT: int = 216
const SUMMARY_Y: int = 80
const MOVED: StringName = &"SEQ_SE_SELECT1"
const PICKED: StringName = &"SEQ_SE_DECIDE1"
const WIPE: int = 4 ## Steps.

var _state: Gen5State
var _replaces: bool
var _shown: Array = [] ## `[slot, film]`, those with a film first.
var _filled: int
var _texts: PackedStringArray
var _font: Gen4Font
var _first: int = 0 ## Of the page.
var _cursor: int = 0 ## -1 for none.
var _by_pen: bool = false
var _bar: Gen5TouchBar
var _blinks: Array[Gen5Blink] = []
var _rows: Array[Gen4Window] = []
var _new: Array[Gen4Sprite] = []
var _words: Array[Gen4Window] = []
var _rank: Gen4Sprite


func _init(game_data: GameData, state: Gen5State, shown: Array, replaces: bool) -> void:
	super(game_data)
	_state = state
	_replaces = replaces
	var slots: Array = range(shown.size())
	var full: Array = slots.filter(func(slot: int) -> bool: return shown[slot] != null)
	_filled = full.size()
	_shown = (full + slots.filter(func(slot: int) -> bool: return shown[slot] == null)).map(func(slot: int) -> Array: return [slot, shown[slot]])
	_texts = data.gen4_names(&"film_titles")
	_font = Gen5Font.of(data)


func _tell() -> void:
	_paint()
	_show_page()
	_show_film()
	fade(DARK, 0, WIPE)
	await shaded()
	var answer: Dictionary = {}
	while answer.is_empty() and await _pick():
		if await _ask():
			answer = {"slot": int(_shown[_first + _cursor][0])}
	leave(answer, DARK, WIPE)


func _paint() -> void:
	top.colours.load(files, ART, 7, 0, 15)
	paint(top, Upper.FRAME, ART, 16, 31)
	top.layer(Upper.POSTER).scroll = Vector2i(0, POSTER_DOWN)
	for area: Rect2i in TOP_AREAS:
		_words.append(top.window(Upper.WORDS, area, TOP_ROW))
	top.sprite_colours.load(files, MARKS, 2, 0, 3)
	var marks: Gen4Cells = Gen4Cells.open(files, MARKS, 21, 27, 39)
	_rank = top.sprite(marks, RANKS[0], RANK_AT, Upper.FRAME)
	_rank.speed = Gen4Sprite.SPEED
	bottom.colours.load(files, ART, 6, 0, 11)
	paint(bottom, Ground.FRAMES, ART, 15, 29)
	Gen5Common.load_bar(bottom, data, Ground.BAR, BAR_ROW)
	_bar = Gen5TouchBar.new(bottom, data, TOUCH_ROW, BAR_AT, Ground.BAR)
	bottom.sprite_colours.load(files, MARKS, 2, NEW_ROW, 1)
	for index: int in SEEN:
		_rows.append(bottom.window(Ground.WORDS, Rect2i(ROW_AREA.position + Vector2i(0, index * ROW_AREA.size.y), ROW_AREA.size), BAR_ROW))
		_rows[index].colours(INKS.x, INKS.y, 0)
		_new.append(bottom.sprite(marks, Gen5FilmBookPage.Look.NEW, NEW_AT + Vector2i(0, index * HIGH), Ground.WORDS))
		_new[index].row = NEW_ROW
		_new[index].speed = Gen4Sprite.SPEED


func _film(index: int) -> Variant: ## On a row of the page, or null.
	return _shown[_first + index][1] if index >= 0 else null


func _show_page() -> void:
	var own := Gen4Palette.new()
	own.load(files, ART, 6)
	var wide: int = Gen4Palette.ROW * 4
	_blinks.clear()
	for index: int in SEEN:
		var made: Variant = _film(index)
		var row: int = Gen5FilmBookPage.series(int(made.film)) if made != null else EMPTY_ROW
		var lit: int = row + LIT_ROWS
		_blinks.append(Gen5Blink.new(bottom.colours, index * Gen4Palette.ROW, own.bytes.slice(row * wide, (row + 1) * wide),
			own.bytes.slice(lit * wide, (lit + 1) * wide)))
		_rows[index].fill(0)
		_new[index].visible = made != null and not bool(made.seen)
		if made != null:
			_rows[index].write(_font, _texts[Text.SCREENS + _first + index], 0, ROW_LINES[0])
			_rows[index].write(_font, _texts[Gen5FilmBookPage.Text.TITLES + int(made.film)], 0, ROW_LINES[1])
	_light()
	_show_arrows(true)


func _show_arrows(on: bool) -> void:
	for button: Gen5TouchBar.Round in [Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT]:
		_bar.show(button, on and _filled > SEEN)


func _light() -> void:
	for index: int in SEEN:
		_blinks[index].turn = 0 if index == _cursor else STILL
		_blinks[index].step(0)


func _show_film() -> void:
	var made: Variant = _film(_cursor)
	var look: int = Gen5FilmTitlePage.LOOKS[int(made.film)] if made != null else -1
	var poster := Vector3i(Gen5FilmTitlePage.LOOK_TILES + look, Gen5FilmTitlePage.LOOK_MAPS[look], Gen5FilmTitlePage.LOOK_COLOURS + look)
	if made == null:
		poster = EMPTY_POSTER
	paint(top, Upper.POSTER, ART, poster.x, poster.y)
	top.colours.load(files, ART, poster.z, 0, 1)
	_rank.visible = made != null and bool(made.seen)
	for window: Gen4Window in _words:
		window.fill(0)
	if made == null:
		return
	_rank.play(RANKS[int(made.ending)])
	for window: Gen4Window in [_words[0], _words[1]] as Array[Gen4Window]:
		window.colours(TITLE_INKS.x, TITLE_INKS.y, 0)
	_words[0].write_centred(_font, _texts[Gen5FilmBookPage.Text.TITLES + int(made.film)], 8)
	var star: String = Gen4Records.species_name(data, int(made.cast[0].species))
	_words[1].write_centred(_font, Gen5FilmTitlePage.line(_texts, int(made.film), _state.gender == 1, star), 6)
	_words[2].colours(DATE_INKS.x, DATE_INKS.y, 0)
	var date: Dictionary = made.date
	var words: Array[String] = [_texts[Text.RELEASED], _filled_in(Text.DATE, [str(int(date.year)), "%02d" % date.month, "%02d" % date.day]),
		_filled_in(Text.TIME, ["%02d" % date.hour, "%02d" % date.minute])]
	for index: int in words.size():
		_words[2].write(_font, words[index], DATE_AT[index])


func _filled_in(entry: Text, words: Array) -> String:
	var slots: Dictionary = {}
	for index: int in words.size():
		slots[index] = words[index]
	return Gen4Text.filled(_texts[entry], slots)


func _pick() -> bool: ## Whether a film was chosen; false for the way back.
	while true:
		await stepped
		var before: int = _cursor
		var picked: bool = not _bar.pushing() and (_touch() or _press())
		if _cursor != before:
			_show_film()
			_light()
		if picked:
			sound(PICKED)
			await _flash()
			return true
		if _cursor >= 0:
			_blinks[_cursor].step()
		match _step_bar():
			Gen5TouchBar.Round.RETURN:
				return false
			Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT:
				_first = SEEN - _first
				while _cursor >= 0 and _film(_cursor) == null:
					_cursor -= 1
				_show_page()
				_show_film()
	return false


func _step_bar() -> Gen5TouchBar.Round:
	var done: Gen5TouchBar.Round = _bar.step(pad)
	if _bar.heard != &"":
		sound(_bar.heard)
	return done


func _touch() -> bool:
	for index: int in SEEN:
		if pad.touched_in(Rect2i(0, index * HIGH, Gen4Surface.SIZE.x, HIGH)) and _film(index) != null:
			_by_pen = true
			_cursor = index
			return true
	return false


func _press() -> bool: ## A press after the pen only brings the cursor back, to the first row.
	if _by_pen:
		if not pad.pressed.is_empty():
			_by_pen = false
			_cursor = 0
		return false
	for way: int in [-1, 1]:
		var to: int = _cursor + way
		if pad.hit(PokeButton.UP if way < 0 else PokeButton.DOWN) and to >= 0 and to < SEEN and _film(to) != null:
			sound(MOVED)
			_cursor = to
			return false
	return pad.hit(PokeButton.A) and _film(_cursor) != null


func _flash() -> void:
	for tick: int in Gen5FilmBookPage.BLINK * Gen5FilmBookPage.BLINKS / FRAMES:
		_blinks[_cursor].turn = DARKEST if tick * FRAMES / Gen5FilmBookPage.BLINK % 2 == 1 else 0
		_blinks[_cursor].step(0)
		await stepped


func _ask() -> bool: ## Whether it is the one.
	var chosen: int = await _question(Text.REMOVE_IT if _replaces else Text.WATCH_IT, [Text.REMOVE if _replaces else Text.WATCH, Text.DETAILS, Text.BACK],
		14 if _replaces else 12)
	if chosen == Text.DETAILS:
		await _show_details()
	elif chosen == Text.REMOVE:
		chosen = await _question(Text.SURE, [Text.YES, Text.NO], 8)
	_light()
	return chosen in [Text.WATCH, Text.YES]


func _question(entry: Text, answers: Array, wide: int) -> int:
	var window: Gen5Window = _open(MESSAGE)
	await read_out(window, _texts[entry], int(_state.options["text_speed"]))
	var rows: Array = answers.map(func(answer: Text) -> Array: return [_texts[answer], answer, Gen5Buttons.INK, answer == Text.BACK])
	var menu := Gen5Buttons.new(bottom, data, Ground.MESSAGES, rows, MENU_CORNER, wide)
	menu.by_pen = _by_pen
	menu.point(0)
	var chosen: int = Gen5Buttons.NOTHING
	while chosen == Gen5Buttons.NOTHING:
		await stepped
		chosen = menu.step(pad)
		if menu.heard != &"":
			sound(menu.heard)
	menu.close()
	window.queue_free()
	return chosen


func _open(area: Rect2i) -> Gen5Window:
	var out: Gen5Window = Gen5Window.open(bottom, data, Ground.MESSAGES, area)
	out.dress_up(data, Gen5Window.Edge.SYSTEM)
	out.colours(INKS.x, INKS.y, PAPER)
	out.fill(PAPER)
	return out


func _show_details() -> void:
	var made: Dictionary = _film(_cursor)
	var window: Gen5Window = _open(STORY)
	window.write(_font, _texts[Text.FEATURING], 4, 0)
	window.write(_font, _texts[Text.GROSSES], 4, GROSSES_Y)
	window.write(_font, _texts[Text.SUMMARY], 4, SUMMARY_Y)
	window.write(_font, _texts[Gen5FilmBookPage.Text.PLOTS + int(made.film)], 8, SUMMARY_Y + 16)
	var score: int = int(made.score)
	var gross: String = Gen4Text.filled(_texts[Text.BILLIONS], {3: str(score / 10), 4: str(absi(score) % 10)}) if made.seen else _texts[Text.UNKNOWN]
	window.write_right(_font, gross, GROSS_RIGHT, GROSSES_Y)
	for index: int in made.cast.size():
		window.write(_font, Gen4Records.species_name(data, int(made.cast[index].species)), CAST_AT[index].x, CAST_AT[index].y)
	_show_arrows(false)
	while _step_bar() != Gen5TouchBar.Round.RETURN:
		await stepped
	window.queue_free()
	_show_arrows(true)
