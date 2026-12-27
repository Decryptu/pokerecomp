class_name Gen5PokedexSearchPage
extends Gen5PokedexScreen

## The Pokédex's search (`zknsearch_main.c`): five things to ask for, each with a list to choose from.
## It answers `{"to": &"found", "found": species}`, `{"to": &"list"}` or `{"to": &"closed"}`.

const BANK: Array[int] = [277, 479]
enum Entry { ORDER, NAME, TYPE, COLOUR, SHAPE, START, RESET } ## The first five are [enum Gen5PokedexSearch.About]'s.
enum Line { ASK = 1, FOUND = 9, NOTHING, SEARCHING, ORDER, REGIONAL = 17, NATIONAL, START = 20, ORDERS = 25, NO_TYPE = 48, SLASH, LETTERS = 51, NO_NAME = 95, COLOURS }
const ASK_FOR: Array[int] = [4, 5, 6, 8, 7]
const TYPES: Array[int] = [42, 34, 44, 40, 38, 32, 47, 37, 43, 45, 46, 35, 39, 33, 36, 41, 31]
const TILES: int = 83
const FRAMES: Array[Rect2i] = [ ## Of the entries, in tiles.
	Rect2i(16, 0, 16, 3), Rect2i(16, 3, 16, 3), Rect2i(16, 6, 16, 3), Rect2i(16, 9, 16, 3), Rect2i(16, 12, 16, 5), Rect2i(14, 18, 18, 3), Rect2i(0, 18, 7, 3),
]
const AREAS: Array[Rect2i] = [ ## Where the pen finds them, in pixels.
	Rect2i(128, 0, 128, 24), Rect2i(128, 24, 128, 24), Rect2i(128, 48, 128, 24), Rect2i(128, 72, 128, 24), Rect2i(128, 96, 128, 40),
	Rect2i(113, 144, 143, 24), Rect2i(0, 144, 51, 24),
]
const UP: Array[Entry] = [Entry.START, Entry.ORDER, Entry.NAME, Entry.TYPE, Entry.COLOUR, Entry.SHAPE, Entry.SHAPE]
const DOWN: Array[Entry] = [Entry.NAME, Entry.TYPE, Entry.COLOUR, Entry.SHAPE, Entry.START, Entry.ORDER, Entry.ORDER]
const LABELS: Array[int] = [0, 3, 6, 9, 13] ## Their heights, in tiles.
const VALUES: Array[Rect2i] = [Rect2i(19, 0, 10, 3), Rect2i(23, 3, 2, 3), Rect2i(16, 6, 16, 3), Rect2i(19, 9, 10, 3)]
const INK := Vector2i(15, 2)
const ASK_INK := Vector2i(1, 2)
const ITEM_INK := Vector2i(14, 15)
const OFF: int = 1 ## Colours of a frame.
const PUSHED: int = 2
const FLASH: int = 5 ## Vertical blanks,
const FLASHES: int = 4
const MAPS: Array[int] = [91, 90, 92, 88, 89] ## Behind each list,
const MAIN_MAPS := Vector2i(95, 94) ## and with the five.
const GLASS := Vector2i(16, 6)
const ROW_MAPS: Array[int] = [99, 100]
const ROWS: Array[int] = [7, 4]
const HEIGHTS: Array[int] = [3, 5]
const ITEM_CENTRE: int = 68
const RAIL := Rect2i(232, 8, 24, 152)
const BOXES := Vector2i(128, 144) ## The pen checks a row there,
const ACROSS := Vector2i(152, 232) ## and pulls it here.
const MARK_X: int = 140
const SHAPE_X: int = 204
const SHAPE_ROW: int = 4
const LOADING_ROW: int = 3
const SHAPE_AT: Array[Vector2i] = [Vector2i(192, 116), Vector2i(64, 104)]
const ARROWS: Array[Gen5TouchBar.Round] = [Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT]
const LOADING: Rect2i = Rect2i(0, 17, 32, 6)
const SEARCH_SOUND: StringName = &"SEQ_SE_SYS_78"
const SEARCHING: int = 121 ## Vertical blanks,
const SEARCH_HEARD: int = 100
const RESULT: int = 90

var search: Gen5PokedexSearch
var list: Gen5FrameList
var at: Entry = Entry.ORDER
var _blinking: Gen5Blink
var _ask: Gen4Window
var _windows: Array[Gen4Window] = []
var _shape: Gen4Sprite
var _knob: Gen4Sprite
var _rail: Gen4Sprite
var _row_images: Array[Image] = []


func _init(game_data: GameData, game_state: Gen4State, asked: Gen5PokedexSearch) -> void:
	super(game_data, game_state)
	search = asked
	texts = data.gen4_text(BANK[int(later)])
	_open_top()
	_open_bottom()
	_open_main()


func _open_top() -> void:
	top.colours.load(files, ARCHIVE, member(76), 0, 5)
	top.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), TEXT_ROW * Gen4Palette.ROW)
	top.sprite_colours.load(files, ARCHIVE, member(77), 0, 3)
	top.sprite_colours.load(files, ARCHIVE, member(78), SHAPE_ROW, 1)
	put(top, BACK, 82, 98)
	put(top, BAR, 82, 96)
	var title: Gen4Window = window(top, BAR, Rect2i(1, 0, 30, 3), INK)
	title.write(font, texts[Line.NATIONAL if dex.mode() == Gen5Dex.Mode.NATIONAL else Line.REGIONAL], 0, 4)
	_ask = window(top, BAR, Rect2i(1, 3, 30, 3), ASK_INK)


func _open_bottom() -> void:
	bottom.colours.load(files, ARCHIVE, member(75), 0, 6)
	bottom.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), TEXT_ROW * Gen4Palette.ROW)
	_blinking = _blink(bottom.colours, 75)
	put(bottom, BACK, 81, 97)
	Gen5Common.load_bar(bottom, data, BAR, BAR_ROW)
	bottom.layer(MIDDLE).load_tiles(files, ARCHIVE, member(TILES))
	bottom.layer(MIDDLE).add_up(GLASS.x, GLASS.y)
	bottom.layer(WINDOWS).load_tiles(files, ARCHIVE, member(TILES))
	bottom.sprite_colours.load(files, ARCHIVE, member(77), 0, 3)
	bottom.sprite_colours.load(files, ARCHIVE, member(74), LOADING_ROW, 1)
	bottom.sprite_colours.load(files, ARCHIVE, member(78), SHAPE_ROW, 1)
	bar = Gen5TouchBar.new(bottom, data, TOUCH_ROW, {
		Gen5TouchBar.Round.RETURN: Vector2i(232, 168), Gen5TouchBar.Round.CLOSE: Vector2i(208, 168), Gen5TouchBar.Round.CHECK: Vector2i(188, 172),
		Gen5TouchBar.Round.RIGHT: Vector2i(208, 168), Gen5TouchBar.Round.LEFT: Vector2i(188, 168),
	}, 1)
	bar.apart = ARROWS
	bar.cover(Gen5TouchBar.Round.CHECK, Rect2i(184, 168, 24, 24))
	bar.cover(Gen5TouchBar.Round.LEFT, Rect2i(184, 168, 24, 24))
	bar.checked = Gen5Shortcuts.has(state, Gen5Shortcuts.Kind.POKEDEX_SEARCH)
	var tiles: PackedByteArray = Nds2d.characters(files.unpacked(ARCHIVE, member(TILES)))["pixels"]
	for kind: int in 2:
		var map: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, member(ROW_MAPS[kind])))
		_row_images.append(Gen5Window.tiled(tiles, map["entries"], Vector2i(16, HEIGHTS[kind])))


# --- The five -----------------------------------------------------------------------------------------------

func _open_main() -> void:
	_clear()
	put(bottom, WINDOWS, TILES, MAIN_MAPS.x)
	bottom.layer(MIDDLE).load_map(files, ARCHIVE, member(MAIN_MAPS.y))
	_show_round(true)
	for entry: int in LABELS.size():
		_write(Rect2i(3, LABELS[entry], 10, 3), texts[Line.ORDER + [0, 1, 2, 3, 4][entry]], 40)
	_write(Rect2i(19, 18, 10, 3), texts[Line.START], 40)
	_show_values()
	_point(at)


func _clear() -> void:
	for old: Gen4Window in _windows:
		old.free()
	_windows.clear()
	bottom.layer(WINDOWS).clear()
	bottom.layer(MIDDLE).clear()


func _show_round(main: bool) -> void:
	for button: Gen5TouchBar.Round in [Gen5TouchBar.Round.CLOSE, Gen5TouchBar.Round.CHECK]:
		bar.show(button, main)
	for button: Gen5TouchBar.Round in ARROWS:
		bar.show(button, not main and list.most() > 0)


func _write(area: Rect2i, words: String, centre: int, y: int = 4) -> Gen4Window:
	var out: Gen4Window = window(bottom, WINDOWS, area, INK)
	out.write(font, words, centre - font.text_width(words) / 2, y)
	_windows.append(out)
	return out


func _say(line: int) -> void:
	_ask.fill(0)
	if line >= 0:
		_ask.write(font, texts[line], 0, 4)


func _show_values() -> void:
	_say(Line.ASK)
	while _windows.size() > LABELS.size() + 1:
		(_windows.pop_back() as Gen4Window).free()
	for key: int in VALUES.size():
		var words: PackedStringArray = _words(key)
		if words.size() < 2:
			_write(VALUES[key], words[0], VALUES[key].size.x * Nds2d.TILE / 2)
			continue
		var both: Gen4Window = _write(VALUES[key], texts[Line.SLASH], 66)
		var left: int = 64 - font.text_width(texts[Line.SLASH]) / 2
		both.write_right(font, words[0], left + 2, 4)
		both.write(font, words[1], left + font.text_width(texts[Line.SLASH]) + 2, 4)
	_show_shape(0)


func _words(key: int) -> PackedStringArray: ## What is asked for.
	var out := PackedStringArray()
	for item: int in search.chosen[key]:
		out.append(_name_of(key, item))
	if out.is_empty():
		out.append(texts[Line.NO_NAME if key == Entry.NAME else Line.NO_TYPE])
	return out


func _name_of(key: int, item: int) -> String:
	match key:
		Entry.ORDER: return texts[Line.ORDERS + item]
		Entry.NAME: return texts[Line.LETTERS + item]
		Entry.TYPE: return texts[TYPES[item]]
		Entry.COLOUR: return texts[Line.COLOURS + item]
	return ""


func _show_shape(place: int) -> void:
	if _shape != null:
		_shape.free()
		_shape = null
	if not search.chosen[Entry.SHAPE].is_empty():
		_shape = _shape_sprite(bottom, search.chosen[Entry.SHAPE][0], SHAPE_AT[place], WINDOWS)


func _shape_sprite(screen: Gen4Surface, shape: int, place: Vector2i, priority: int) -> Gen4Sprite:
	var out: Gen4Sprite = screen.sprite(cells(84, 87, 103), shape, place, priority, 0)
	out.row = SHAPE_ROW
	return out


func _colour(entry: Entry, row: int) -> void:
	bottom.layer(WINDOWS).repaint(FRAMES[entry], row)


func _point(entry: Entry) -> void:
	_colour(at, OFF)
	at = entry
	_colour(at, OFF if by_pen else LIT)


func _live() -> void:
	await slide_in()
	while not finished:
		await clock.steps(1)
		await _heed()


func step(buttons: Gen4Pad) -> void:
	super(buttons)
	if list == null:
		_blinking.step()


func _heed() -> void:
	if not bar.pushing():
		var entry: int = _asked()
		if entry >= 0:
			sound(DECIDED)
			await _flash(entry as Entry)
			await _do(entry as Entry)
			return
	var done: Gen5TouchBar.Round = _hear_bar()
	if done == Gen5TouchBar.Round.CHECK:
		Gen5Shortcuts.put(state, Gen5Shortcuts.Kind.POKEDEX_SEARCH, bar.checked)
	elif done != Gen5TouchBar.Round.NONE:
		await slide_out()
		finish({"to": &"list" if done == Gen5TouchBar.Round.RETURN else &"closed"})


func _hear_bar() -> Gen5TouchBar.Round:
	var done: Gen5TouchBar.Round = bar.step(pad)
	if bar.heard != &"":
		sound(bar.heard)
	return done


func _asked() -> int: ## The entry that the pen or the pad chooses, or -1.
	for entry: int in AREAS.size():
		if pad.touched_in(AREAS[entry]):
			by_pen = true
			_point(entry as Entry)
			return entry
	for key: int in [PokeButton.START, PokeButton.SELECT]:
		if pad.hit(key):
			by_pen = false
			_point(Entry.START if key == PokeButton.START else Entry.RESET)
			return at
	var way: Array[Entry] = [UP[at], DOWN[at]]
	var side: Entry = at if at < Entry.START else (Entry.START + Entry.RESET - at) as Entry
	way.append_array([side, side])
	if by_pen:
		if [PokeButton.A, PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT].any(pad.hit):
			by_pen = false
			sound(Gen5FrameList.MOVE_SOUND)
			_point(at)
	elif pad.hit(PokeButton.A):
		return at
	else:
		for index: int in 4:
			if pad.again([PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT][index]) and way[index] != at:
				sound(Gen5FrameList.MOVE_SOUND)
				_blinking.turn = 0
				_point(way[index])
				break
	return -1


func _flash(entry: Entry) -> void:
	clock.play(FLASH * FLASHES, func(tick: int) -> void: _colour(entry, PUSHED if (tick - 1) / FLASH % 2 == 1 else OFF))
	await clock.settled()
	_colour(entry, OFF if by_pen else LIT)


func _do(entry: Entry) -> void:
	match entry:
		Entry.START:
			await _search()
		Entry.RESET:
			search.reset()
			_show_values()
		_:
			_open_choices(entry as int)
			await _choose_in(entry as int)
			_close_choices()


# --- A list to choose from ----------------------------------------------------------------------------------

func _open_choices(key: int) -> void:
	var tall: int = int(key == Entry.SHAPE)
	_clear()
	bottom.layer(MIDDLE).load_map(files, ARCHIVE, member(MAPS[key]))
	_say(ASK_FOR[key])
	list = Gen5FrameList.new(self, {
		"count": Gen5PokedexSearch.COUNTS[key], "visible": ROWS[tall], "at": Vector2i(16, 0), "height": HEIGHTS[tall], "wide": 16, "plane": MIDDLE,
		"lit": LIT, "pushed": PUSHED, "across": ACROSS if key != Entry.ORDER else Vector2i.ZERO, "bar": RAIL,
		"up": Rect2i(184, 168, 24, 24), "down": Rect2i(208, 168, 24, 24), "upper": _shape_share if tall == 1 else share_at,
		"draw": _draw_row.bind(key), "moved": func(_item: int) -> void: pass, "riders": _ride.bind(key),
	})
	list.blink = _blinking
	list.by_pen = by_pen
	list.open(0)
	if list.most() > 0:
		_knob = bottom.sprite(cells(80, 86, 102), 0, Vector2i(252, 12), MIDDLE, 0)
		_rail = bottom.sprite(cells(80, 86, 102), 1, Vector2i(252, 84), MIDDLE, 10)
	_show_round(false)
	_show_choice(key)
	_show_arrows()


func _close_choices() -> void:
	for above: int in 2:
		for number: int in list.windows[above].keys():
			list.drop(number, above)
	list = null
	for sprite: Gen4Sprite in [_knob, _rail]:
		if sprite != null:
			sprite.free()
	_knob = null
	_rail = null
	_open_main()


static func _shape_share(y: int) -> Vector2i:
	var own: int = [6, 8, 9, 10, 11][clampi((y + 8) / 40, 0, 4)]
	return Vector2i(own, WHOLE - own)


func _draw_row(item: int, row: Gen4Window, key: int) -> void:
	row.row = OFF
	row.put_image(_row_images[int(key == Entry.SHAPE)], Vector2i.ZERO)
	if key != Entry.SHAPE:
		row.colours(ITEM_INK.x, ITEM_INK.y, 0)
		row.write(font, _name_of(key, item), ITEM_CENTRE - font.text_width(_name_of(key, item)) / 2, 4)


func _ride(item: int, above: bool, key: int) -> Array[Gen4Sprite]:
	var out: Array[Gen4Sprite] = []
	var screen: Gen4Surface = top if above else bottom
	var middle: int = HEIGHTS[int(key == Entry.SHAPE)] * Nds2d.TILE / 2
	if item in search.chosen[key]:
		out.append(screen.sprite(cells(80, 86, 102), 2, Vector2i(MARK_X, middle), MIDDLE, 0))
	if key == Entry.SHAPE:
		out.append(_shape_sprite(screen, item, Vector2i(SHAPE_X, middle), MIDDLE))
	return out


func _show_choice(key: int) -> void:
	for old: Gen4Window in _windows:
		old.free()
	_windows.clear()
	_write(Rect2i(3, 8, 10, 2), texts[Line.ORDER + key], 40, 0)
	if key == Entry.SHAPE:
		_show_shape(1)
		return
	if _shape != null:
		_shape.visible = false
	var words: PackedStringArray = _words(key)
	if key == Entry.TYPE and words.size() < 2:
		words.append(texts[Line.NO_TYPE])
	for index: int in words.size():
		_write(Rect2i(2, 11 + index * 3, 12, 2), words[index], 48, 0)


func _show_arrows() -> void:
	bar.enable(ARROWS[0], list.item() > 0)
	bar.enable(ARROWS[1], list.item() < int(list.how.count) - 1)
	if _knob != null:
		_knob.position.y = list.knob(int(_knob.position.y))


func _choose_in(key: int) -> void: ## Until it is left.
	while true:
		await clock.steps(1)
		if not bar.pushing():
			var told: Gen5FrameList.Told = list.step(pad)
			by_pen = list.by_pen
			_show_arrows()
			match told:
				Gen5FrameList.Told.PAGED_UP, Gen5FrameList.Told.PAGED_DOWN, Gen5FrameList.Told.TOP, Gen5FrameList.Told.BOTTOM:
					await _turn(ARROWS[int(told in [Gen5FrameList.Told.PAGED_DOWN, Gen5FrameList.Told.BOTTOM])])
					continue
				Gen5FrameList.Told.CHOSEN:
					_check(key, list.item())
					continue
			if not list.idle or _checked(key):
				continue
			if pad.hit(PokeButton.START):
				bar.push(Gen5TouchBar.Round.RETURN)
				sound(bar.heard)
				continue
		if _hear_bar() == Gen5TouchBar.Round.RETURN:
			by_pen = bar.by_pen
			return


func _checked(key: int) -> bool:
	if pad.hit(PokeButton.SELECT):
		list.show_cursor(true)
		by_pen = false
		search.clear(key)
		_show_check(key)
		return true
	var row: int = pad.touch.y / (HEIGHTS[int(key == Entry.SHAPE)] * Nds2d.TILE)
	if not pad.touched or pad.touch.x < BOXES.x or pad.touch.x >= BOXES.y or row >= list.rows():
		return false
	list.show_cursor(false)
	by_pen = true
	list.set_cursor(row)
	_check(key, list.item())
	return true


func _check(key: int, item: int) -> void:
	search.choose(key as Gen5PokedexSearch.About, item)
	_show_check(key)


func _show_check(key: int) -> void:
	sound(DECIDED)
	list.refresh_riders()
	_show_choice(key)


func _turn(arrow: Gen5TouchBar.Round) -> void:
	bar.enable(arrow, true)
	bar.flash(arrow)
	while bar.flashing() or list.moving():
		await clock.steps(1)
		pad.hush()
		list.step(pad)
		bar.step(pad)
		_show_arrows()


# --- The search ---------------------------------------------------------------------------------------------

func _search() -> void:
	var map: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, member(93)))
	bottom.layer(WINDOWS).copy_map(map["entries"], LOADING.size.x, Rect2i(Vector2i.ZERO, LOADING.size), LOADING.position)
	_windows[LABELS.size()].visible = false
	bar.enable_all(false)
	_say(-1)
	var told: Gen4Window = window(bottom, WINDOWS, Rect2i(1, 18, 30, 2), ASK_INK, 5)
	_tell(told, Line.SEARCHING)
	var runner: Gen4Sprite = bottom.sprite(cells(79, 85, 101), 0, Vector2i(8, 168), 1, 0)
	runner.row = LOADING_ROW
	sound(SEARCH_SOUND)
	clock.play(SEARCHING, func(tick: int) -> void:
		runner.position.x = tick * 2 + 8
		if tick == SEARCH_HEARD:
			sounds.append({"kind": "stop_sound", "id": SEARCH_SOUND}))
	await clock.steps(1)
	var species: Array[int] = search.find(data, dex)
	await clock.settled()
	sound(&"SEQ_SE_BEEP" if species.is_empty() else &"SEQ_SE_SYS_84")
	_tell(told, Line.NOTHING if species.is_empty() else Line.FOUND)
	clock.play(RESULT, func(_tick: int) -> void: pass)
	while clock.moving() and not (pad.touched or pad.hit(PokeButton.A) or pad.hit(PokeButton.B)):
		await clock.steps(1)
	clock.stop()
	if not species.is_empty():
		await slide_out()
		finish({"to": &"found", "found": species})
		return
	by_pen = pad.touched
	runner.free()
	told.free()
	bar.enable_all(true)
	_open_main()


func _tell(out: Gen4Window, line: int) -> void:
	out.fill(6)
	out.colours(ASK_INK.x, ASK_INK.y, 6)
	out.write(font, texts[line], 120 - font.text_width(texts[line]) / 2, 0)
