class_name Gen5BoxSearchPage
extends Gen4SequencePage
## Where a [Gen5BoxSearch] is made up and turned on or off (`box_search.c`).

const About := Gen5BoxSearch.About
const Round := Gen5TouchBar.Round
const Told := Gen5FrameList.Told
const ARCHIVE: StringName = &"box"
enum { WINDOWS, BAR, MIDDLE, BACK } ## The backgrounds of either screen, from the nearest.
enum Entry { CLEAR = 6, ON, OFF } ## After the six of [enum Gen5BoxSearch.About].
enum Word {
	TITLE = 112, FILTER = 114, ASK, SPECIES_LETTER, TWO_TYPES, ONE_TYPE, NATURE = 118, ABILITY_LETTER = 144, ABILITY, GENDER, ITEM, MARK,
	LABEL = 149, LETTER = 155, ANY = 199, HOLDING = 203, NOT_HOLDING,
}
const ASKING: Dictionary[About, Word] = {About.GENDER: Word.GENDER, About.ITEM: Word.ITEM, About.MARKS: Word.MARK}
const MENU_MAP: int = 79 ## Behind the entries,
const LIST_MAPS: Array[int] = [81, 80] ## a list with a bar and a short one.
const ROW_MAPS: Array[int] = [88, 87] ## Of an entry, and of a letter.
const TILES: Array[int] = [83, 85] ## Of the lower and the upper screen.
const COLOURS: int = 84
const TOP_COLOURS: int = 86
const TOP_MAPS: Array[int] = [89, 82]
const CELLS: Array[int] = [92, 90, 91]
const CELL_COLOURS: int = 93
const CELL_ROW: int = 3
const MARKS_ROW: int = 9
const MARKS_COLOURS: int = 94
const VALUE_ROW: int = 1
const LIT_ROW: int = 5
const BAR_ROW: int = 13
const TEXT_ROW: int = 14
const LABEL_INK := Vector2i(15, 2)
const VALUE_INK := Vector2i(15, 14)
const DEAD_INK := Vector2i(13, 12)
const TOP_INK := Vector2i(1, 2)
const ROW: int = 24 ## Pixels.
const VISIBLE: int = 7
const LIST_X: int = 14
const WIDE: int = 16
const CENTRE: int = 72
const CHOOSE := Vector2i(112, 184) ## The pen chooses a row there,
const PULL := Vector2i(184, 232) ## and pulls a long list here.
const KNOB_AT := Vector2i(244, 12)
const KNOB_LOW: int = 156
const KNOB_SIZE: int = 21
const CHECK_X: int = 127
const MARK_X: int = 176
const MARKS_AT: Array[Vector2i] = [Vector2i(136, 128), Vector2i(12, 92)] ## Those looked for, among the entries and beside the list.
const MARK_STEP: int = 16
const BUTTONS: Array[Array] = [[Vector2i(48, 154), 9], [Vector2i(128, 154), 12], [Vector2i(208, 154), 15]] ## Each with the first of its sequences: plain, under the cursor, pressed.
const ENTRY_AT := Vector2i(184, 12)
const ENTRY: int = 6
const LAMPS: Array[Vector2i] = [Vector2i(108, 154), Vector2i(188, 154)]
const LAMP: int = 4 ## Out; lit comes next.
const CHECKED: int = 5
const AREAS: Array[Rect2i] = [Rect2i(18, 142, 60, 24), Rect2i(92, 142, 72, 24), Rect2i(172, 142, 72, 24)]
const WAYS: Array[Array] = [ ## Up, down, left and right.
	[7, 1, 0, 0], [0, 2, 1, 1], [1, 3, 2, 2], [2, 4, 3, 3], [3, 5, 4, 4], [4, 7, 5, 5], [5, 0, 6, 7], [5, 0, 6, 8], [5, 0, 7, 8],
]
const FADE_STEPS: int = 6
const SELECT: StringName = &"SEQ_SE_SELECT1"
const DECIDE: StringName = &"SEQ_SE_DECIDE1"
const REFUSE: StringName = &"SEQ_SE_BEEP"

var search: Gen5BoxSearch
var bar: Gen5TouchBar
var _dex: Gen5Dex
var _words: PackedStringArray
var _font: Gen4Font
var _grid := Gen4HeartGoldStorageGrid.new(PackedByteArray())
var _cells: Gen4Cells
var _buttons: Array[Gen4Sprite] = []
var _lamps: Array[Gen4Sprite] = []
var _marks: Array[Gen4Sprite] = [] ## Those looked for.
var _info: Gen4Window
var _windows: Array[Gen4Window] = [] ## On the lower screen, for as long as its picture stays,
var _values: Array[Gen4Window] = [] ## and those that say what is looked for.
var _row_images: Array[Image] = []
var _about: About
var _rows: Array[Vector2i] = [] ## Of the open list: a [enum Kind] and its number.
enum Kind { VALUE, LETTER, DEAD }
var _list: Gen5FrameList
var _knob: Gen4Sprite


func _init(game_data: GameData, state: Gen5State, asked: Gen5BoxSearch, battle: bool = false) -> void:
	super(game_data)
	search = asked
	_dex = Gen5Dex.new(files, state)
	_words = Gen5Storage.words_of(data)
	_font = Gen5Font.of(data)
	for entry: int in WAYS.size():
		_grid.areas.append(Rect2i(120, entry * ROW, 136, ROW) if entry < Entry.CLEAR else AREAS[entry - Entry.CLEAR])
		_grid.spots.append(Vector2i.ZERO)
		_grid.ways.append(PackedByteArray(WAYS[entry]))
	_open_top(battle)
	_open_bottom()
	top.brightness = DARK
	bottom.brightness = DARK


func _open_top(battle: bool) -> void:
	top.colours.load(files, ARCHIVE, TOP_COLOURS, 0, 1)
	top.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), TEXT_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
	for number: int in [BAR, MIDDLE]:
		top.layer(number).load_tiles(files, ARCHIVE, TILES[1])
		top.layer(number).load_map(files, ARCHIVE, TOP_MAPS[number - BAR])
	_print(_window(top, Rect2i(1, 1, 20, 2), TOP_INK), _words[Word.TITLE + int(battle)])
	_print(_window(top, Rect2i(1, 10, 30, 2), TOP_INK), _words[Word.FILTER], Vector2i(1, 0))
	_info = _window(top, Rect2i(1, 13, 30, 10), TOP_INK)


func _open_bottom() -> void:
	bottom.colours.load(files, ARCHIVE, COLOURS, 0, 4)
	bottom.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), TEXT_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
	bottom.layer(BACK).load_tiles(files, ARCHIVE, TILES[0])
	Gen5Common.load_bar(bottom, data, BAR, BAR_ROW)
	bottom.sprite_colours.load(files, ARCHIVE, CELL_COLOURS, CELL_ROW, 6)
	bottom.sprite_colours.load(files, ARCHIVE, MARKS_COLOURS, MARKS_ROW, 1)
	_cells = Gen4Cells.open(files, ARCHIVE, CELLS[0], CELLS[1], CELLS[2])
	bar = Gen5TouchBar.new(bottom, data, 0, {Round.RETURN: Vector2i(232, 168), Round.LEFT: Vector2i(168, 168), Round.RIGHT: Vector2i(200, 168)})
	bar.apart = [Round.LEFT, Round.RIGHT]
	for entry: int in Entry.CLEAR:
		_buttons.append(_sprite(ENTRY, ENTRY_AT + Vector2i(0, entry * ROW), BAR))
	for button: Array in BUTTONS:
		_buttons.append(_sprite(button[1], button[0], BAR))
	for at: Vector2i in LAMPS:
		_lamps.append(_sprite(LAMP, at, WINDOWS))
	for mark: int in Gen5BoxFlow.MARKS:
		_marks.append(_mark(mark, Vector2i.ZERO))
	_knob = _sprite(0, KNOB_AT, WINDOWS)
	var tiles: PackedByteArray = Nds2d.characters(files.unpacked(ARCHIVE, TILES[0]))["pixels"]
	for map: int in ROW_MAPS:
		_row_images.append(Gen5Window.tiled(tiles, Nds2d.screen(files.unpacked(ARCHIVE, map))["entries"], Vector2i(WIDE, ROW / Nds2d.TILE)))


func _sprite(sequence: int, at: Vector2i, priority: int) -> Gen4Sprite:
	var out: Gen4Sprite = bottom.sprite(_cells, sequence, at, priority, 0)
	out.row = CELL_ROW
	out.speed = Gen4Sprite.SPEED
	return out


func _mark(mark: int, at: Vector2i) -> Gen4Sprite:
	var out: Gen4Sprite = bottom.sprite(Gen5Common.cells(data, Gen5Common.Icons.MARKS), mark * 2 + _wants(mark), at, WINDOWS, 0)
	out.row = MARKS_ROW
	return out


func _wants(mark: int) -> int:
	return search.wanted[About.MARKS] >> mark & 1


func _window(screen: Gen4Surface, area: Rect2i, inks: Vector2i, row: int = TEXT_ROW) -> Gen4Window:
	var out: Gen4Window = screen.window(WINDOWS, area, row)
	out.colours(inks.x, inks.y, 0)
	return out


func _print(window: Gen4Window, text: String, at := Vector2i.ZERO) -> void:
	Gen5Printer.new(window, _font, text, at).finish()


func _tell(text: String) -> void: ## On the upper screen.
	_info.colours(TOP_INK.x, TOP_INK.y, 0)
	_info.fill(0)
	_print(_info, text, Vector2i(1, 0))


func step(buttons: Gen4Pad) -> void:
	super(buttons)
	top.step_sprites()
	bottom.step_sprites()


func _live() -> void:
	_open_menu()
	fade(DARK, 0, FADE_STEPS, 1)
	await clock.until(_still)
	while await _choose():
		_open_menu()
	leave({}, DARK, FADE_STEPS, 1)


func _clear() -> void:
	for old: Gen4Window in _windows + _values:
		old.free()
	_windows.clear()
	_values.clear()


func _open_menu() -> void:
	_clear()
	_show_list(false)
	_tell(_words[Word.ASK])
	for about: int in Entry.CLEAR:
		_windows.append(_window(bottom, Rect2i(3, about * 3, 9, 3), LABEL_INK))
		_print(_windows[about], _words[Word.LABEL + about], Vector2i(0, 4))
	_show_values()
	_point()


func _show_list(shown: bool) -> void:
	var long: bool = shown and _rows.size() > VISIBLE
	bottom.layer(BACK).load_map(files, ARCHIVE, LIST_MAPS[int(not long)] if shown else MENU_MAP)
	for sprite: Gen4Sprite in _buttons + _lamps:
		sprite.visible = not shown
	for mark: int in _marks.size():
		_marks[mark].visible = not shown or _about == About.MARKS
		_marks[mark].position = MARKS_AT[int(shown)] + Vector2i(mark * MARK_STEP, 0)
	_knob.visible = long
	_knob.position = KNOB_AT
	for arrow: Round in bar.apart:
		bar.show(arrow, long)


func _show_values() -> void: ## Of everything among the entries, or of the open list.
	for old: Gen4Window in _values:
		old.free()
	_values.clear()
	for about: int in About.MARKS:
		if _list == null:
			_values.append(_window(bottom, Rect2i(16, about * 3, 14, 3), VALUE_INK, VALUE_ROW))
			_values[about].write_centred(_font, _value(about), 4)
	if _list != null and _about != About.MARKS:
		_values.append(_window(bottom, Rect2i(1, 11, 12, 2), LABEL_INK))
		_values[0].write_centred(_font, _value(_about))
	for mark: int in _marks.size():
		_marks[mark].play(mark * 2 + _wants(mark))
	for lamp: int in _lamps.size():
		_lamps[lamp].play(LAMP + int(search.active == (lamp == 0)))


func _value(about: int) -> String:
	return _words[Word.ANY] if search.wanted[about] == 0 else _name_of(about, search.wanted[about])


func _name_of(about: int, value: int) -> String:
	if value == 0:
		return _words[Word.ANY]
	match about:
		About.SPECIES: return String(data.species(value)["name"])
		About.NATURE: return data.gen4_names(&"nature_names")[value - 1]
		About.ABILITY: return data.gen4_names(&"ability_names")[value]
		About.GENDER: return _words[Word.ANY + value]
		About.ITEM: return _words[Word.HOLDING if value == Gen5BoxSearch.Held.WITH else Word.NOT_HOLDING]
	return ""


func _sequence(entry: int) -> int:
	return ENTRY if entry < Entry.CLEAR else int(BUTTONS[entry - Entry.CLEAR][1])


func _point() -> void:
	for entry: int in _buttons.size():
		_buttons[entry].play(_sequence(entry) + int(_grid.awake and _grid.at == entry))


func _hear_bar() -> Round:
	var done: Round = bar.step(pad)
	if bar.heard != &"":
		sound(bar.heard)
	return done


func _choose() -> bool: ## Among the entries; false once the page is left.
	while true:
		await clock.steps(1)
		if _hear_bar() == Round.RETURN:
			return false
		if bar.pushing():
			continue
		var said: int = _grid.step(pad)
		for key: int in [PokeButton.SELECT, PokeButton.START]:
			if pad.hit(key):
				said = Entry.CLEAR if key == PokeButton.SELECT else Entry.ON
				_grid.put(said)
				_grid.awake = true
		if said == Gen4HeartGoldStorageGrid.NOTHING:
			continue
		_point()
		if said < 0:
			sound(SELECT)
			continue
		sound(DECIDE)
		_buttons[said].play(_sequence(said) + 2, true)
		await clock.until(_buttons[said].finished)
		if said < Entry.CLEAR:
			_about = said as About
			await _look_through()
			return true
		if said == Entry.CLEAR:
			search.reset()
		else:
			search.active = said == Entry.ON
		_show_values()
		_point()
		if said != Entry.CLEAR:
			return false
	return false


func _look_through() -> void: ## The lists of [member _about].
	match _about:
		About.SPECIES:
			await _by_letter(Gen5BoxSearch.species(data, _dex))
		About.ABILITY:
			await _by_letter(Gen5BoxSearch.abilities(data))
		_:
			var count: int = Gen5BoxFlow.MARKS
			if _about != About.MARKS:
				count = [data.gen4_names(&"nature_names").size(), 3, 2][[About.NATURE, About.GENDER, About.ITEM].find(_about)] + 1
			await _pick(_values_of(range(count)))


static func _values_of(numbers: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for number: int in numbers:
		out.append(Vector2i(Kind.VALUE, number))
	return out


func _by_letter(groups: Array[Array]) -> void:
	var letters: Array[Vector2i] = _values_of([0])
	for letter: int in groups.size():
		letters.append(Vector2i(Kind.DEAD if groups[letter].is_empty() else Kind.LETTER, letter))
	var at: int = 0
	while true:
		at = await _pick(letters, at)
		if at <= 0 or await _pick(_values_of(groups[at - 1])) >= 0:
			return


func _pick(rows: Array[Vector2i], first: int = 0) -> int: ## Which of them, -1 for none.
	_rows = rows
	_open_list(first)
	var out: int = -1
	while true:
		await clock.steps(1)
		if bar.pushing():
			if _hear_bar() == Round.RETURN:
				break
			continue
		if _picks():
			if _about == About.MARKS or _rows[_list.item()].x != Kind.VALUE:
				if _enter():
					out = _list.item()
					break
				continue
			_want(_rows[_list.item()].y)
			out = _list.item()
			break
		if _list.idle:
			if pad.hit(PokeButton.SELECT):
				_want(0)
			else:
				_hear_bar()
	_grid.awake = not (bar.by_pen if out < 0 else _list.by_pen)
	_list.close()
	_list = null
	return out


func _enter() -> bool: ## A letter, or else a marking, which only changes.
	var row: Vector2i = _rows[_list.item()]
	if _about == About.MARKS:
		_want(search.wanted[_about] ^ 1 << row.y)
		return false
	sound(DECIDE if row.x == Kind.LETTER else REFUSE)
	return row.x == Kind.LETTER


func _want(value: int) -> void:
	sound(DECIDE)
	search.wanted[_about] = value
	_list.refresh_riders()
	_show_values()


func _open_list(first: int) -> void:
	_clear()
	_show_list(true)
	var long: bool = _rows.size() > VISIBLE
	var how: Dictionary = {
		"count": _rows.size(), "visible": VISIBLE, "at": Vector2i(LIST_X, 0), "height": ROW / Nds2d.TILE, "wide": WIDE, "plane": MIDDLE, "lit": LIT_ROW,
		"across": PULL if long else Vector2i(CHOOSE.x, PULL.y), "at_once": not long, "draw": _draw_row, "moved": _explain, "riders": _ride,
	}
	if long:
		how.merge({"bar": Rect2i(232, 0, 24, 168), "knob": KNOB_SIZE, "up": Rect2i(168, 168, 24, 24), "down": Rect2i(200, 168, 24, 24)})
	_windows.append(_window(bottom, Rect2i(1, 8, 12, 2), TOP_INK))
	_print(_windows[0], _words[Word.LABEL + _about])
	_list = Gen5FrameList.new(self, how)
	var own := Gen4Palette.new()
	own.load(files, ARCHIVE, COLOURS)
	var bytes: int = Gen4Palette.ROW * 4
	_list.blink = Gen5Blink.new(bottom.colours, LIT_ROW * Gen4Palette.ROW, own.bytes.slice(bytes, bytes * 2), own.bytes.slice(LIT_ROW * bytes, (LIT_ROW + 1) * bytes))
	_list.by_pen = not _grid.awake
	_list.scroll = maxi(0, first - _list.rows() + 1)
	_list.cursor = first - _list.scroll
	_list.refresh()
	_show_values()
	_show_arrows()


func _picks() -> bool: ## Whether the list, moved by the pad, or the pen on its left half chose the row of the cursor.
	var told: Told = _list.step(pad)
	_show_arrows()
	match told:
		Told.PAGED_UP, Told.PAGED_DOWN:
			var arrow: Round = Round.LEFT if told == Told.PAGED_UP else Round.RIGHT
			if bar.sprite_of(arrow).visible:
				bar.enable(arrow, true)
				bar.flash(arrow)
		Told.CHOSEN:
			return true
	var row: int = pad.touch.y / ROW
	if not _list.idle or not pad.touched or pad.touch.x < CHOOSE.x or pad.touch.x >= CHOOSE.y or row >= _list.rows():
		return false
	_list.show_cursor(false)
	_list.set_cursor(row)
	return true


func _show_arrows() -> void:
	if not _knob.visible:
		return
	if not bar.flashing():
		bar.enable(Round.LEFT, _list.item() > 0)
		bar.enable(Round.RIGHT, _list.item() < _rows.size() - 1)
	_knob.position.y = clampi(_list.knob(int(_knob.position.y)), KNOB_AT.y, KNOB_LOW)


func _draw_row(index: int, window: Gen4Window) -> void:
	var row: Vector2i = _rows[index]
	var inks: Vector2i = DEAD_INK if row.x == Kind.DEAD else VALUE_INK
	window.row = VALUE_ROW
	window.put_image(_row_images[int(row.x != Kind.VALUE)], Vector2i.ZERO)
	window.colours(inks.x, inks.y, 0)
	if _about != About.MARKS:
		var text: String = _words[Word.LETTER + row.y] if row.x != Kind.VALUE else _name_of(_about, row.y)
		window.write(_font, text, CENTRE - _font.text_width(text) / 2, 4)


func _ride(index: int, _above: bool) -> Array[Gen4Sprite]:
	var out: Array[Gen4Sprite] = []
	var row: Vector2i = _rows[index]
	if _about == About.MARKS:
		out.append(_mark(row.y, Vector2i(MARK_X, 8)))
	if _wants(row.y) == 1 if _about == About.MARKS else row.x == Kind.VALUE and row.y == search.wanted[_about]:
		out.append(_sprite(CHECKED, Vector2i(CHECK_X, ROW / 2), MIDDLE))
	return out


func _explain(index: int) -> void: ## What the cursor is on.
	var row: Vector2i = _rows[index]
	if ASKING.has(_about):
		_tell(_words[ASKING[_about]])
	elif _about == About.NATURE:
		_tell(_words[Word.NATURE + row.y] if row.y > 0 else "")
	elif row.x != Kind.VALUE or row.y == 0:
		_tell(_words[Word.SPECIES_LETTER if _about == About.SPECIES else Word.ABILITY_LETTER])
	elif _about == About.ABILITY:
		_tell(Gen4Text.filled(_words[Word.ABILITY], {0: _name_of(_about, row.y)}))
		_info.colours(TOP_INK.x, TOP_INK.y, 0)
		_print(_info, data.gen4_names(&"ability_descriptions")[row.y], Vector2i(1, 48))
	else:
		var types: Array = Gen4Mon.record(data, row.y, 0)["types"]
		var names: PackedStringArray = data.gen4_names(&"type_names")
		var alone: bool = types[0] == types[1]
		_tell(Gen4Text.filled(_words[Word.ONE_TYPE if alone else Word.TWO_TYPES], {0: _name_of(_about, row.y), 1: names[types[0]], 2: names[types[1]]}))
