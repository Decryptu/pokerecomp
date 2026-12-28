class_name Gen5PhrasesPage
extends Gen5StoryPage
## The phrases the player has registered, to choose, change or add to (`easy_chat_select.c`). It answers `{"sentence": Gen5Sentence}`, or nothing.

enum Layer { MENU, BAR, PLATES, BACK }
enum Text { SELECT = 13, QUIT = 15, EDIT, NEW, TITLE = 21 }
enum Member { ROWS = 0, OBJECT_COLOURS = 7, BACK_TILES = 10, PLATE_TILES, TITLE_TILES = 18, TOP_BACK = 21, BACK, PLATE, TITLE }
enum Does { BACK, SELECT, EDIT, LEAVE }

const KEPT: String = "registered_phrases" ## In [member Gen4State.extra]
const MOST: int = 20
const PLATES: int = 4 ## Drawn, the last cut off.
const SHOWN: int = 3
const HIGH: int = 6 ## Tiles.
const WINDOW := Rect2i(2, 2, 25, 4)
const INKS := Vector2i(1, 2)
const PAPERS: Array[int] = [13, 14] ## The colours of a plate at rest and under the cursor, both of them white here.
const ROWS: int = 9
const TEXT_ROW: int = 9
const BAR_ROW: int = 14
const TITLE_ROW: int = 8
const PICTURE_ROW: int = 8
const TOUCH_ROW: int = 5
const PLATE_ROWS: int = 2 ## The first of a row for each list of phrases,
const CHOSEN_ROW: int = 7 ## the one under the cursor,
const NEW_ROW: int = 8 ## and the last.
const PULSES: Array[Vector3i] = [Vector3i(5, 0x7E80, 0x7FEF), Vector3i(9, 0x5164, 0x7F22), Vector3i(10, 0x69EA, 0x7FA5)] ## In [constant CHOSEN_ROW].
const FLASHES: int = 16 ## Vertical blanks.
const FLASH: int = 4
const RETURN_AT := Vector2i(232, 168)
const SCROLL_CELLS := Vector3i(13, 35, 41)
const SCROLL: int = 16
const SCROLL_X: int = 240
const SCROLL_FROM: int = 16
const SCROLL_TO: int = 152
const SCROLL_LONG: int = 137
const SCROLL_AREA := Rect2i(240, 8, 8, 152)
const PLATES_AREA := Rect2i(0, 8, 232, SHOWN * HIGH * Nds2d.TILE)
const DIM: int = 8

var state: Gen4State
var _texts: PackedStringArray
var _count: int ## Phrases there are.
var _at: int = 0 ## The one under the cursor, or less than 0 under the pen,
var _last: int = -1 ## and where it was before.
var _top: int = 0
var _plate: Dictionary
var _windows: Array[Gen4Window] = []
var _pictures: Array[Gen4Sprite] = []
var _pulses: Array[Gen5Blink] = []
var _bar: Gen5TouchBar
var _scroll: Gen4Sprite
var _dragged: bool = false
var _by_pen: bool
var _lit: Array[PackedByteArray] = [] ## Both palettes, while they are dimmed.


func _init(game_data: GameData, game_state: Gen4State, by_pen: bool = false) -> void:
	super(game_data)
	state = game_state
	_by_pen = by_pen
	_at = -1 if by_pen else 0
	_texts = data.gen4_text(Gen5WordsButtons.TEXTS[Gen5Layout.family(data.id)])
	_paint_top()
	_paint_bottom()
	_refresh()


func _paint_top() -> void:
	top.colours.load(files, Gen5Sentence.ARCHIVE, Member.ROWS, 0, TITLE_ROW)
	paint(top, 0, Gen5Sentence.ARCHIVE, Member.TITLE_TILES, Member.TITLE).repaint(Rect2i(Vector2i.ZERO, top.layer(0).size), TITLE_ROW)
	paint(top, 1, Gen5Sentence.ARCHIVE, Member.BACK_TILES, Member.TOP_BACK)
	Gen5WordsPage.tell(Gen5WordsPage.message(top, data, 0, TITLE_ROW), data, _texts[Text.TITLE])


func _paint_bottom() -> void:
	var archive: StringName = Gen5Sentence.ARCHIVE
	bottom.colours.load(files, archive, Member.ROWS, 0, ROWS)
	bottom.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), TEXT_ROW * Gen4Palette.ROW)
	for paper: int in PAPERS:
		bottom.colours.set_colour(TEXT_ROW * Gen4Palette.ROW + paper, Color.WHITE)
	bottom.sprite_colours.load(files, archive, Member.OBJECT_COLOURS, 0, TOUCH_ROW)
	Gen5Sentence.load_colours(data, bottom.sprite_colours, PICTURE_ROW)
	paint(bottom, Layer.BACK, archive, Member.BACK_TILES, Member.BACK)
	bottom.layer(Layer.PLATES).load_tiles(files, archive, Member.PLATE_TILES)
	_plate = Nds2d.screen(files.unpacked(archive, Member.PLATE))
	Gen5Common.load_bar(bottom, data, Layer.BAR, BAR_ROW)
	_bar = Gen5TouchBar.new(bottom, data, TOUCH_ROW, {Gen5TouchBar.Round.RETURN: RETURN_AT}, 1)
	_scroll = bottom.sprite(Gen4Cells.open(files, archive, SCROLL_CELLS.x, SCROLL_CELLS.y, SCROLL_CELLS.z), SCROLL, Vector2i(SCROLL_X, SCROLL_FROM), 1, 0)
	_scroll.speed = FRAMES
	for place: int in PLATES:
		_windows.append(bottom.window(Layer.PLATES, Rect2i(WINDOW.position + Vector2i(0, place * HIGH), WINDOW.size), TEXT_ROW))
	for pulse: Vector3i in PULSES:
		var ends := Gen4Palette.new(2)
		ends.set_colour(0, Gen4Palette.colour_of(pulse.y))
		ends.set_colour(1, Gen4Palette.colour_of(pulse.z))
		_pulses.append(Gen5Blink.new(bottom.colours, CHOSEN_ROW * Gen4Palette.ROW + pulse.x, ends.bytes.slice(0, 4), ends.bytes.slice(4, 8)))


func _kept(number: int) -> Gen5Sentence:
	var all: Array = state.extra.get(KEPT, [])
	return Gen5Sentence.of(all[number]) if number < all.size() else Gen5Sentence.unsaid()


func _keep(number: int, phrase: Gen5Sentence) -> void:
	var all: Array = state.extra.get_or_add(KEPT, [])
	while all.size() <= number:
		all.append(Gen5Sentence.unsaid().row())
	all[number] = phrase.row()


func _lines() -> int:
	return mini(_count + 1, MOST)


func _refresh() -> void:
	_count = 0
	while _count < MOST and _kept(_count).complete(data):
		_count += 1
	_scroll.visible = _lines() > SHOWN
	_scroll.position.y = _scroll_place()
	_draw()


func _draw() -> void:
	for picture: Gen4Sprite in _pictures:
		Gen4Talk.drop(picture)
	_pictures.clear()
	bottom.layer(Layer.PLATES).clear()
	if _top > 0:
		_draw_plate(0, _kept(_top - 1).kind + PLATE_ROWS, Rect2i(0, HIGH - 1, _plate.width, 1))
	for place: int in PLATES:
		var number: int = _top + place
		_windows[place].visible = number < _lines()
		if _windows[place].visible:
			_draw_phrase(_windows[place], number, 1 + place * HIGH)
	_pulse_from(0)


func _draw_plate(at: int, row: int, part := Rect2i(0, 0, _plate.width, HIGH)) -> void:
	bottom.layer(Layer.PLATES).copy_map(_plate.entries, _plate.width, part, Vector2i(0, at))
	bottom.layer(Layer.PLATES).repaint(Rect2i(Vector2i(0, at), part.size), row)


func _draw_phrase(window: Gen4Window, number: int, at: int) -> void:
	var paper: int = PAPERS[int(number == _at)]
	window.colours(INKS.x, INKS.y, paper)
	window.fill(paper)
	var row: int = NEW_ROW
	if number == _count:
		window.write(Gen5Font.of(data), _texts[Text.NEW])
	else:
		var phrase: Gen5Sentence = _kept(number)
		row = phrase.kind + PLATE_ROWS
		_pictures.append_array(phrase.draw(data, bottom, window, PICTURE_ROW, Layer.PLATES))
	_draw_plate(at, CHOSEN_ROW if number == _at else row)


func _pulse_from(turn: int) -> void:
	for pulse: Gen5Blink in _pulses:
		pulse.turn = turn


func _step_pulse() -> void:
	for pulse: Gen5Blink in _pulses:
		pulse.step()


func _tell() -> void:
	if _count == 0:
		_at = 0
		await _edit()
	var does: Does = Does.EDIT
	while does == Does.EDIT:
		shade(DARK, 0, 0)
		await shaded()
		does = await _choose()
		shade(0, DARK, 0)
		await shaded()
		if does == Does.EDIT:
			await _edit()
	finish({"sentence": _kept(_at)} if does == Does.SELECT else {})


func _edit() -> void:
	var page := Gen5WordsPage.new(data, state, {"sentence": _kept(_at), "pictures": true, "by_pen": _by_pen})
	var answer: Dictionary = await visit(page)
	if answer.has("sentence"):
		_keep(_at, answer.sentence)
	_by_pen = page.by_pen
	_dim(false)
	_last = _at
	if _by_pen:
		_at = -1
	_refresh()


func _choose() -> Does:
	var does: Does = Does.BACK
	while does == Does.BACK:
		_pulse_from(0)
		if not await _picked():
			return Does.LEAVE
		if _at == _count:
			return Does.EDIT
		does = await _asked()
	return does


func _picked() -> bool:
	while true:
		await stepped
		_step_pulse()
		if not _dragged and _bar.step(pad) == Gen5TouchBar.Round.RETURN:
			return false
		if _bar.heard != &"":
			sound(_bar.heard)
		if not _bar.pushing() and _hear():
			break
	sound(&"SEQ_SE_DECIDE1")
	for blank: int in range(0, FLASHES, FRAMES):
		_pulse_from((0 if blank / FLASH % 2 == 1 else 0x8000) - Gen5Blink.PACE * FRAMES)
		await stepped
		_step_pulse()
	return true


func _asked() -> Does:
	_dim(true)
	var menu := Gen5Buttons.new(
			bottom, data, Layer.MENU, [[_texts[Text.SELECT], Does.SELECT], [_texts[Text.EDIT], Does.EDIT], [_texts[Text.QUIT], Does.BACK, Gen5Buttons.INK, true]])
	menu.by_pen = _by_pen
	menu.point(0)
	var does: Does = await ask(menu)
	_by_pen = menu.by_pen
	if does == Does.BACK:
		_dim(false)
		if _by_pen:
			_move(-1, _top)
	return does


func _dim(on: bool) -> void: ## What the menu is over.
	var both: Array[Gen4Palette] = [bottom.colours, bottom.sprite_colours]
	if on:
		_lit.assign(both.map(func(own: Gen4Palette) -> PackedByteArray: return own.bytes.duplicate()))
	for index: int in _lit.size():
		both[index].dim(0, _lit[index].size() / 4, DIM if on else 0, _lit[index])


func _hear() -> bool: ## Whether a plate is chosen.
	if _dragged:
		_dragged = pad.touch != Gen4Pad.NO_TOUCH
		if _dragged and _drag():
			sound(&"SEQ_SE_SELECT1")
		return false
	if _at < 0 and pad.pressed.any(func(button: int) -> bool: return button != PokeButton.B):
		_by_pen = false
		_move(_last if _last >= _top and _last < _top + SHOWN else _top, _top)
		_last = -1
		sound(&"SEQ_SE_SELECT1")
		return false
	return _by_keys() or _by_touch()


func _by_keys() -> bool:
	if _at < 0:
		return false
	if pad.hit(PokeButton.A):
		_by_pen = false
		return true
	var to: int = _at + int(pad.again(PokeButton.DOWN)) - int(pad.again(PokeButton.UP))
	if to != _at and to >= 0 and to < _lines():
		_by_pen = false
		_move(to, clampi(_top, to - SHOWN + 1, to))
		if _top_at(int(_scroll.position.y)) != _top:
			_scroll.position.y = _scroll_place()
		sound(&"SEQ_SE_SELECT1")
	return false


func _by_touch() -> bool:
	if pad.touched_in(PLATES_AREA):
		var number: int = _top + (pad.touch.y - PLATES_AREA.position.y) / (HIGH * Nds2d.TILE)
		if number < _lines():
			_by_pen = true
			_move(number, _top)
			return true
	elif _scroll.visible and pad.touched_in(SCROLL_AREA):
		_by_pen = true
		_dragged = true
		_drag()
		if _at >= 0:
			_move(-1, _top)
		sound(&"SEQ_SE_SELECT1")
	return false


func _move(to: int, top_plate: int) -> void:
	_last = _at
	_at = to
	_top = top_plate
	_draw()


func _drag() -> bool: ## Whether the phrases follow.
	_scroll.position.y = clampi(pad.touch.y, SCROLL_FROM, SCROLL_TO)
	var before: int = _top
	_top = _top_at(pad.touch.y)
	if _top != before:
		_draw()
	return _top != before


func _stops() -> int: ## Places of the first plate.
	return _lines() - SHOWN + 1


func _scroll_from(top_plate: int) -> int:
	return top_plate * SCROLL_LONG / _stops() + SCROLL_FROM


func _top_at(y: int) -> int:
	for index: int in _stops() - 1:
		if y < _scroll_from(index + 1):
			return index
	return _stops() - 1


func _scroll_place() -> int:
	if _top == 0:
		return SCROLL_FROM
	return SCROLL_TO if _top == _stops() - 1 else mini(_scroll_from(_top) + SCROLL_LONG / (_stops() * 2), SCROLL_TO)
