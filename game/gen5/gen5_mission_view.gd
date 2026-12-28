class_name Gen5MissionView
extends RefCounted
## A running Funfest Mission in the C-Gear's place (`fmission_view_setup.c`): what it asks for, what was done, and a bar of buttons.

const ARCHIVE: StringName = &"fmission_view"
const TEXTS: int = 40
enum Line { PARTICIPANTS = 5, QUIT = 8, SCORE = 14 }
enum Layer { MENU, TEXT, TALK, BACK }
enum Look { REST, TOUCHED, OFF }
enum Frame { PLAIN, COUNTS }
const BUTTONS: Dictionary[StringName, Vector2i] = { ## In the order of their motions, three each.
	&"powers": Vector2i(164, 172), &"greeting": Vector2i(196, 172), &"quit": Vector2i(228, 172), &"mission": Vector2i(16, 172),
	&"newer": Vector2i(88, 172), &"older": Vector2i(112, 172),
}
const ARROWS: Array[StringName] = [&"newer", &"older"]
const ALONE: Array[StringName] = [&"powers", &"quit"] ## Of use without anybody else.
const BUTTON := Vector2i(24, 24)
const TITLE := Rect2i(5, 0, 23, 3)
const GOAL := Rect2i(2, 3, 15, 2)
const PARTICIPANTS := Rect2i(18, 3, 12, 2)
const MESSAGE := Rect2i(2, 22, 28, 6)
const INKS := Vector2i(1, 2)
const PAPER: int = 13
const MESSAGE_PAPER: int = 9
const TEXT_ROW: int = 1
const FONT_ROW: int = 13
const SLIDE := Vector2i(16, 4) ## Dots a step, and steps.
const SHADED_ROWS: int = 14
const SHADE: int = 6
const BLENDS: Array[Vector2i] = [Vector2i(13, 3), Vector2i(10, 6)] ## Of the message with what it covers, and in the shade.
const LISTED: int = 3
const ENTRY := Vector2i(8, 48)
const ENTRY_HIGH: int = 40
const PICTURE: int = 3 ## Of the player, facing.
const PICTURE_ROW: int = 9
const WORDS := Rect2i(48, 4, 24, 4) ## Its place in dots, its size in tiles.
const POINTS := Rect2i(128, 4, 12, 2)
const ENTRY_ROW: int = 3
const ENTRY_INKS: Array[Vector2i] = [Vector2i(15, 3), Vector2i(6, 5)]
const BETWEEN: int = 90 ## Steps from one new entry to the next.
const ANSWERS := Vector2i(16, 21)
const ANSWER_WIDE: int = 8
const PRESSED: StringName = &"SEQ_SE_SYS_79"

var wish: StringName = &"" ## What was touched, once it has shown it.
var touched: StringName = &"" ## The same as soon as the pen is down.
var _page: Gen4Page
var _field: Gen5Field
var _texts: PackedStringArray
var _cells: Gen4Cells
var _picture: Gen4Cells
var _own := Gen4Palette.new() ## The colours without any shade.
var _sprites_own := Gen4Palette.new()
var _buttons: Dictionary[StringName, Gen4Sprite] = {}
var _entries: Array[Gen4Sprite] = []
var _question: Gen4Window
var _menu: Gen5ButtonRow
var _clock := Gen4StorageClock.new()
var _busy: bool = false
var _dark: bool
var _top: int = 0
var _wait: int = 0


func _init(on: Gen4Page, from: Gen5Field, dark: bool) -> void:
	_page = on
	_field = from
	_texts = on.data.gen4_text(TEXTS)
	_draw()
	_shade(dark)
	_list()
	_rest()


func _draw() -> void:
	var files: Gen4Files = _page.files
	var bottom: Gen4Surface = _page.bottom
	_own.load(files, ARCHIVE, 4)
	_own.put(Gen5Font.colours_of(_page.data, Gen5Font.Colours.TALK), FONT_ROW * Gen4Palette.ROW)
	_sprites_own.load(files, ARCHIVE, 0)
	var looks: NdsTexture = NdsTexture.open(files.member(&"mmodel", Gen5NamingPage.HEROES[Gen5Layout.SECOND][_field.state.gender]))
	_sprites_own.put(looks.colours(0, looks.format(PICTURE), true).slice(0, Gen4Palette.ROW * 4), PICTURE_ROW * Gen4Palette.ROW)
	_picture = Gen4Cells.picture(looks.indices(PICTURE), Gen5NamingPage.HERO_SIZE, Gen5NamingPage.HERO_SIZE)
	_cells = Gen4Cells.open(files, ARCHIVE, 1, 2, 3)
	for number: int in [Layer.TEXT, Layer.TALK, Layer.BACK]:
		bottom.set_priority(number, number)
		bottom.layer(number).load_tiles(files, ARCHIVE, 5)
		bottom.layer(number).load_map(files, ARCHIVE, 5 + number)
	bottom.set_priority(Layer.MENU, Layer.MENU)
	for name: StringName in BUTTONS:
		_buttons[name] = bottom.sprite(_cells, _motion(name, Look.REST), BUTTONS[name], 1, 2)
		_buttons[name].speed = Gen4Sprite.SPEED if name not in ARROWS else 0.0
	var mission: Gen5Funfest = _field.funfest
	_window(Layer.TEXT, TITLE, PAPER).write_centred(Gen5Font.of(_page.data), mission.title(mission.on), 4)
	_window(Layer.TEXT, GOAL, PAPER).write(Gen5Font.of(_page.data), Gen4Text.filled(_texts[mission.on.unit], {0: str(mission.on.goal).lpad(4)}))
	var alone: String = Gen4Text.filled(_texts[Line.PARTICIPANTS], {0: "1".lpad(3)})
	_window(Layer.TEXT, PARTICIPANTS, PAPER).write_right(Gen5Font.of(_page.data), alone, PARTICIPANTS.size.x * Nds2d.TILE)
	_question = _window(Layer.TALK, MESSAGE, MESSAGE_PAPER)


func _window(number: int, area: Rect2i, paper: int) -> Gen4Window:
	var out: Gen4Window = _page.bottom.window(number, area, TEXT_ROW)
	out.colours(INKS.x, INKS.y, paper)
	out.fill(paper)
	return out


func _motion(name: StringName, look: Look) -> int:
	return (BUTTONS.keys().find(name) + 1) * Look.size() + look


func _shade(on: bool) -> void: ## While something else goes on.
	_dark = on
	_page.bottom.colours.put(_own.bytes)
	_page.bottom.sprite_colours.put(_sprites_own.bytes)
	if on:
		_page.bottom.colours.blend(0, SHADED_ROWS * Gen4Palette.ROW, Color.BLACK, SHADE, _own.bytes)
		_page.bottom.sprite_colours.blend(0, SHADED_ROWS * Gen4Palette.ROW, Color.BLACK, SHADE, _sprites_own.bytes)
	_page.bottom.layer(Layer.TALK).mix(BLENDS[int(on)].x, BLENDS[int(on)].y)


func _read() -> int: ## How many of the entries are on the list.
	return int(_field.funfest.on.read)


func _can(name: StringName) -> bool:
	match name:
		&"newer": return _top > 0
		&"older": return _top + LISTED < _read()
		&"powers": return not Gen5PassPowers.held(_field.state).is_empty()
	return name in ALONE


func _rest() -> void:
	for name: StringName in BUTTONS:
		_buttons[name].play(_motion(name, Look.REST if _can(name) else Look.OFF))


func _list() -> void:
	for sprite: Gen4Sprite in _entries:
		Gen4Talk.drop(sprite)
	_entries.clear()
	for index: int in mini(_read() - _top, LISTED):
		_show_entry(_field.funfest.on.log[_read() - 1 - _top - index], ENTRY + Vector2i(0, index * ENTRY_HIGH), index)


func _show_entry(entry: Dictionary, at: Vector2i, order: int) -> void:
	var font: Gen4Font = Gen5Font.of(_page.data)
	var score: String = Gen4Text.filled(_texts[Line.SCORE], {0: str(entry.score).lpad(4)})
	var told: Array = [[_field.state.player_name, 0, 0], [Gen4Text.filled(_texts[Line.SCORE + entry.event], {0: entry.about}), 0, 16]]
	_entries.append(_page.bottom.sprite(_cells, Frame.COUNTS if entry.counts else Frame.PLAIN, at, Layer.BACK, 12 + order))
	_add(_picture, at + Vector2i(16, 16), PICTURE_ROW, 6 + order)
	_add(Gen5Common.text_cells(font, WORDS.size, told, ENTRY_INKS[0]), at + _middle(WORDS), ENTRY_ROW, 0)
	_add(Gen5Common.text_cells(font, POINTS.size, [[score, -POINTS.size.x * Nds2d.TILE, 0]], ENTRY_INKS[1]), at + _middle(POINTS), ENTRY_ROW, 0)


func _middle(area: Rect2i) -> Vector2i:
	return area.position + area.size * Nds2d.TILE / 2


func _add(cells: Gen4Cells, at: Vector2i, row: int, order: int) -> void:
	var out: Gen4Sprite = _page.bottom.sprite(cells, 0, at, Layer.BACK, order)
	out.row = row
	_entries.append(out)


func step(pad: Gen4Pad, free: bool) -> void: ## [param free] while the player may walk.
	_clock.step()
	if touched != &"":
		return
	if free == _dark:
		_shade(not free)
	if not free:
		return
	if _menu != null:
		_step_menu(pad)
	elif not _busy:
		_wait = maxi(_wait - 1, 0)
		_touch(pad)
		if _wait == 0 and not _busy and _read() < _field.funfest.on.log.size():
			_take_entry()


func _take_entry() -> void:
	_wait = BETWEEN
	_page.sound(&"SEQ_SE_SW_FES_03" if _field.funfest.on.log[_read()].counts else &"SEQ_SE_SYS_11")
	_field.funfest.on.read += 1
	_list()
	_rest()


func _touch(pad: Gen4Pad) -> void:
	for name: StringName in BUTTONS:
		if not pad.touched_in(Rect2i(BUTTONS[name], BUTTON)) or not _can(name):
			continue
		if name in ARROWS:
			_page.sound(&"SEQ_SE_SELECT4")
			_top += 1 if name == &"older" else -1
			_list()
			_rest()
		else:
			_page.sound(PRESSED)
			_press(name)
		return


func _press(name: StringName) -> void:
	_busy = true
	if name == &"quit":
		_ask()
		return
	touched = name
	_buttons[name].play(_motion(name, Look.TOUCHED), true)
	await _clock.until(_buttons[name].finished)
	wish = name


func _ask() -> void:
	for name: StringName in BUTTONS:
		_buttons[name].play(_motion(name, Look.TOUCHED if name == &"quit" else Look.OFF))
	_question.fill(MESSAGE_PAPER)
	_question.write(Gen5Font.of(_page.data), _texts[Line.QUIT])
	await _slide(1)
	_show_buttons(false)
	var common: PackedStringArray = Gen5GearQuestion.texts_of(_page.data)
	var rows: Array = [[common[Gen5GearQuestion.Words.YES], 1], [common[Gen5GearQuestion.Words.NO], 0]]
	_menu = Gen5ButtonRow.new(_page.bottom, _page.data, Layer.MENU, rows, ANSWERS, ANSWER_WIDE, true)
	_menu.locked = true
	_menu.by_pen = true
	_menu.point(0)


func _show_buttons(on: bool) -> void: ## But for the note, which no answer covers.
	for name: StringName in BUTTONS:
		_buttons[name].visible = on or name == &"mission"


func _step_menu(pad: Gen4Pad) -> void:
	var chosen: int = _menu.step(pad)
	if _menu.heard != &"":
		_page.sound(_menu.heard)
	if chosen == 1:
		touched = &"quit"
		wish = touched
	elif chosen == 0:
		_menu.close()
		_menu = null
		_show_buttons(true)
		await _slide(-1)
		_rest()
		_busy = false


func _slide(way: int) -> void:
	for step_left: int in SLIDE.y:
		_page.bottom.layer(Layer.TALK).scroll.y += SLIDE.x * way
		_question.position.y -= SLIDE.x * way
		await _clock.stepped


func close() -> void:
	_clock.stop()
	if _menu != null:
		_menu.close()
	_menu = null
	_page = null
	_field = null
