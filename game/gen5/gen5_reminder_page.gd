class_name Gen5ReminderPage
extends Gen4LessonPage
## Unova's screen of the moves a Pokémon can remember (`move_tutor`): it and its own four above, the list below.

const ARCHIVE: StringName = &"waza_oshie_gra"
const BANK: Dictionary[StringName, int] = {Gen5Layout.FIRST: 204, Gen5Layout.SECOND: 401}
enum Layer { TALK = 0, TEXT = 2, PICTURE = 3 }
enum Entry { POWER = 23, ACCURACY, PP, DASHES = 33, QUIT, TEACH, LEVEL = 38, TITLE, YES, NO }
enum Row { TOUCH = 0, CURSOR = 4, TYPES = 6, TEXT = 15 } ## Of colours.
enum Colours { BACK = 0, CURSOR = 5 }
const TILES: int = 1
const LOWER_MAP: int = 2
const UPPER_MAP: int = 4
const CURSOR := Vector3i(17, 7, 8) ## Tiles, cells and sequences.
const TYPES := Vector3i(23, 24, 25)
const CLASSES := Vector3i(26, 27, 28)
const ROWS: int = 4
const FIRST := Vector2i(21, 69) ## Where the pen finds the list,
const SPOT := Vector2i(213, 22) ## a move of it,
const LINE: int = 24 ## and the next.
const CURSOR_AT := Vector2i(130, 84)
const TYPE_AT := Vector2i(47, 80)
const CLASS_AT := Vector2i(33, 56)
const KNOWN_TYPE_AT := Vector2i(38, 48)
const KNOWN_LINE: int = 32
const PICTURE_AT := Vector2i(204, 124)
const ARROWS: Dictionary = {Gen5TouchBar.Round.DOWN: Vector2i(8, 168), Gen5TouchBar.Round.UP: Vector2i(40, 168), Gen5TouchBar.Round.RETURN: Gen5TouchBar.RETURN_SPOT}
const TITLE := Rect2i(1, 0, 20, 3)
const KNOWN := Rect2i(7, 5, 11, 16)
const WHO := Rect2i(21, 4, 9, 8)
const LIST := Rect2i(8, 9, 21, 11)
const DESCRIPTION := Rect2i(1, 0, 30, 6)
const LABELS: Dictionary[Entry, Rect2i] = {Entry.POWER: Rect2i(8, 6, 6, 2), Entry.ACCURACY: Rect2i(19, 6, 8, 2)}
const POWER := Rect2i(14, 6, 3, 2)
const ACCURACY := Rect2i(27, 6, 3, 2)
const PP_AT := Vector2i(8, 16) ## Under a known move's name, and its numbers.
const PP_X: int = 32
const LIST_PP_X: int = 96
const LIST_NUMBERS_X: int = 120
const PALE := Vector2i(15, 2)
const INK := Vector2i(1, 2)
const BOX := Rect2i(2, 19, 27, 4)
const QUESTION := Vector2i(31, 14)
const QUESTION_WIDE: int = 10
const BUTTONS_AT := Vector2i(22, 24)
const BUTTON_WIDE: int = 9
const FADE: int = 6
const DECIDE: StringName = &"SEQ_SE_DECIDE1"
const CALLS: Dictionary = {3: {"kind": "sound", "id": &"SEQ_SE_KON"}, 4: {"kind": "fanfare", "id": &"SEQ_ME_LVUP"}} ## What a text's `{WAIT n}` plays.
const CALL_WAITS: Dictionary = {1: &"effect", 2: &"effect", 5: &"fanfare"}

var _font: Gen4Font
var _at: int = 0
var _top: int = 0
var _by_pen: bool = false
var _bar: Gen5TouchBar
var _cursor: Gen4Sprite
var _class: Gen4Sprite
var _types: Array[Gen4Sprite] = []
var _list: Gen4Window
var _about: Dictionary[Rect2i, Gen4Window] = {}
var _choices: Array[Gen5Buttons] = [] ## TEACH and QUIT, once the pen was on a move.
var _box: Gen5Window
var _veil := ColorRect.new()


func _init(game_data: GameData, game_state: Gen4State, mon: Dictionary, moves: Array, reminds: bool = true) -> void:
	super(game_data, game_state, mon, moves, reminds, BANK[Gen5Layout.family(game_data.id)])
	_font = Gen5Font.of(data)
	for row: Array in [[top, UPPER_MAP], [bottom, LOWER_MAP]]:
		_open_screen(row[0], row[1])
	_open_sprites()
	_show_known()
	for entry: Entry in LABELS:
		_write(LABELS[entry], _texts[entry])
	_list = bottom.window(Layer.TEXT, LIST, Row.TEXT)
	_show_list()
	_show_move()
	_bar.enable(Gen5TouchBar.Round.UP, false)
	_bar.enable(Gen5TouchBar.Round.DOWN, _moves.size() > ROWS)
	_veil.color = Gen4Surface.HALF_DARK
	_veil.size = Gen4Surface.SIZE
	_veil.z_index = Gen4Surface.plane(Layer.TALK, 0) - 1
	_veil.visible = false
	bottom.add_child(_veil)
	fade(DARK, 0, FADE, 1)


func _open_screen(surface: Gen4Surface, map: int) -> void:
	surface.set_priority(Layer.TEXT, 2)
	surface.colours.load(files, ARCHIVE, Colours.BACK)
	surface.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), Row.TEXT * Gen4Palette.ROW)
	surface.layer(Layer.PICTURE).load_tiles(files, ARCHIVE, TILES)
	surface.layer(Layer.PICTURE).load_map(files, ARCHIVE, map)


func _open_sprites() -> void:
	_bar = Gen5TouchBar.new(bottom, data, Row.TOUCH, ARROWS, 1)
	_bar.apart = [Gen5TouchBar.Round.DOWN, Gen5TouchBar.Round.UP]
	_bar.sound_of(Gen5TouchBar.Round.RETURN, DECIDE)
	bottom.sprite_colours.load(files, ARCHIVE, Colours.CURSOR, Row.CURSOR, 1)
	Gen5Common.load_colours(data, bottom.sprite_colours, Gen5Common.Icons.TYPE, Row.TYPES)
	Gen5Common.load_colours(data, top.sprite_colours, Gen5Common.Icons.TYPE, 0)
	_cursor = bottom.sprite(_cells(CURSOR), 0, CURSOR_AT, 1, 3)
	_cursor.row = Row.CURSOR
	_cursor.speed = Gen4Sprite.SPEED
	_class = bottom.sprite(_cells(CLASSES), 0, CLASS_AT, 1, 6)
	_class.row = Row.TYPES
	for row: int in ROWS:
		_types.append(bottom.sprite(_cells(TYPES), 0, TYPE_AT + Vector2i(0, row * LINE), 1, 6))
		_types[row].row = Row.TYPES


func _cells(members: Vector3i) -> Gen4Cells:
	return Gen4Cells.open(files, ARCHIVE, members.x, members.y, members.z)


func step(pad: Gen4Pad) -> void:
	super(pad)
	top.step_sprites()


# --- The conversation ---------------------------------------------------------------------------------------------

func _say(number: Say, about: int) -> void:
	_choose_by_pen(false)
	if _box == null:
		_box = Gen5Window.open(bottom, data, Layer.TALK, BOX)
		_box.dress_up(data, Gen5Window.Edge.SYSTEM)
	_box.fill(Gen4Font.PAPER)
	var printer := Gen5Printer.new(_box, _font, _sentence(number, about))
	printer.ticks = 2
	printer.speed = clampi(int(state.options.get("text_speed", 1)), 0, 2)
	printer.by_touch = true
	while not printer.done:
		await stepped
		if CALL_WAITS.has(printer.call) and playing(CALL_WAITS[printer.call]):
			continue
		printer.step(_pad)
		if printer.pressed:
			sound(&"SEQ_SE_MESSAGE")
		if CALLS.has(printer.call):
			sounds.append(CALLS[printer.call])


func _agrees(number: Say, about: int = 0) -> bool:
	await _say(number, about)
	_veil.visible = true
	var menu := Gen5Buttons.new(bottom, data, Layer.TALK, [[_texts[Entry.YES], 1], [_texts[Entry.NO], 0]], QUESTION, QUESTION_WIDE)
	menu.by_pen = _by_pen
	menu.point(0)
	var answer: int = Gen5Buttons.NOTHING
	while answer == Gen5Buttons.NOTHING:
		await stepped
		answer = menu.step(_pad)
		if menu.heard != &"":
			sound(menu.heard)
	_by_pen = menu.by_pen
	menu.close()
	_veil.visible = false
	return answer == 1


func _pick_again() -> void:
	Gen4Talk.drop(_box)
	_box = null


func _choose_old(move: int) -> int:
	fade(0, DARK, FADE, 1)
	await _until_faded()
	var slot: int = await _forgotten(move)
	_pick_again()
	fade(DARK, 0, FADE, 1)
	await _until_faded()
	return slot


func _until_faded() -> void:
	await stepped
	while fading():
		await stepped


func _summary(how: Dictionary) -> Gen4Page:
	return Gen5SummaryPage.new(data, state, how.merged({"at": 0, "page": 1}))


func _go(learned: bool) -> void:
	fade(0, DARK, FADE, 1, finish.bind({"learned": learned}))


# --- Choosing -----------------------------------------------------------------------------------------------------

func _pick() -> int:
	while true:
		await stepped
		var chosen: int = _decided()
		if chosen != Gen4List.NOTHING:
			return chosen
		if not _bar.pushing() and not _choices.any(func(button: Gen5Buttons) -> bool: return button.is_chosen()):
			_touch()
			chosen = _keys()
			if chosen != Gen4List.NOTHING:
				return chosen
	return Gen4List.CANCEL


func _decided() -> int: ## What a button that has finished its motion does.
	for index: int in _choices.size():
		var button: Gen5Buttons = _choices[index]
		var done: bool = button.step(_pad) != Gen5Buttons.NOTHING
		if button.heard != &"":
			sound(DECIDE)
		if done:
			_choose_by_pen(false)
			return _moves[_top + _at] if index == 0 else Gen4List.CANCEL
	if _choices.any(func(button: Gen5Buttons) -> bool: return button.is_chosen()):
		return Gen4List.NOTHING
	var left: bool = _bar.step(_pad) == Gen5TouchBar.Round.RETURN
	if _bar.heard != &"":
		sound(_bar.heard)
		_choose_by_pen(false)
	return Gen4List.CANCEL if left else Gen4List.NOTHING


func _touch() -> void:
	if not _pad.touched:
		return
	for row: int in ROWS:
		if _pad.touched_in(Rect2i(FIRST + Vector2i(0, row * LINE), SPOT)):
			_point(row)
			_choose_by_pen(_top + row < _moves.size())
	for way: int in [1, -1]:
		if _bar.touched(_pad, Gen5TouchBar.Round.DOWN if way > 0 else Gen5TouchBar.Round.UP):
			_choose_by_pen(false)
			_scroll(way)
	_by_pen = true


func _keys() -> int:
	if _pad.hit(PokeButton.A) and _top + _at < _moves.size():
		_by_pen = false
		sound(DECIDE)
		return _moves[_top + _at]
	for way: int in [1, -1]:
		if _pad.again(PokeButton.DOWN if way > 0 else PokeButton.UP):
			_by_pen = false
			_choose_by_pen(false)
			if _at + way >= 0 and _at + way < ROWS:
				_point(_at + way)
			elif _top + way >= 0 and _top + way + ROWS <= _moves.size():
				_scroll(way)
	return Gen4List.NOTHING


func _point(row: int) -> void:
	sound(DECIDE)
	_at = row
	_cursor.position.y = CURSOR_AT.y + row * LINE
	_cursor.play(0, true)
	_show_move()


func _scroll(way: int) -> void:
	sound(DECIDE)
	_top += way
	_show_list()
	_show_move()
	_bar.enable(Gen5TouchBar.Round.UP, _top > 0)
	_bar.enable(Gen5TouchBar.Round.DOWN, _top + ROWS < _moves.size())
	_bar.flash(Gen5TouchBar.Round.DOWN if way > 0 else Gen5TouchBar.Round.UP)


func _choose_by_pen(on: bool) -> void:
	if on == not _choices.is_empty():
		return
	for button: Gen5Buttons in _choices:
		button.close()
	_choices.clear()
	if on:
		for index: int in 2:
			var row: Array = [_texts[[Entry.TEACH, Entry.QUIT][index]], index, Gen5Buttons.INK, index == 1]
			_choices.append(Gen5Buttons.new(bottom, data, Layer.TALK, [row], BUTTONS_AT + Vector2i(index * BUTTON_WIDE, 0), BUTTON_WIDE))
			_choices[index].locked = true
			_choices[index].lit = false


# --- The picture --------------------------------------------------------------------------------------------------

func _write(area: Rect2i, text: String, surface: Gen4Surface = bottom, ink: Vector2i = INK, y: int = 0) -> Gen4Window:
	var window: Gen4Window = surface.window(Layer.TEXT, area, Row.TEXT)
	window.colours(ink.x, ink.y, 0)
	window.write(_font, text, 0, y)
	return window


func _show_known() -> void: ## The upper screen.
	_write(TITLE, _texts[Entry.TITLE], top, PALE, 4)
	var known: Gen4Window = top.window(Layer.TEXT, KNOWN, Row.TEXT)
	for slot: int in (_mon["moves"] as Array).size():
		var move: Dictionary = data.move(int(_mon["moves"][slot]))
		var y: int = slot * KNOWN_LINE
		_write_move(known, move, y, y + PP_AT.y, Vector2i(PP_AT.x, PP_X), "%d/%d" % [_mon["pp"][slot], Gen4Mon.slot_max_pp(data, _mon, slot)])
		var type: int = int(move["type"])
		var plate: Gen4Sprite = top.sprite(Gen5Common.cells(data, Gen5Common.Icons.TYPE, type), 0, KNOWN_TYPE_AT + Vector2i(0, y), 1)
		plate.row = Gen5Common.TYPE_ROWS[type]
	var who: Gen4Window = _write(WHO, data.species(int(_mon["species"]))["name"], top)
	who.write_right(_font, Gen4Text.filled(_texts[Entry.LEVEL], {0: str(int(_mon["level"]))}), WHO.size.x * Nds2d.TILE, 16)
	var still: Array = Gen5Pics.still(data, _mon)
	var picture: Gen4Sprite = top.sprite(still[0], 0, PICTURE_AT, 0)
	picture.palette = Gen4Palette.new(Gen4Palette.ROW)
	picture.palette.put(still[1])


func _write_move(window: Gen4Window, move: Dictionary, y: int, pp_y: int, pp_x: Vector2i, numbers: String) -> void:
	window.colours(PALE.x, PALE.y, 0)
	window.write(_font, String(move["name"]), 0, y)
	window.colours(INK.x, INK.y, 0)
	window.write(_font, _texts[Entry.PP], pp_x.x, pp_y)
	window.write(_font, numbers, pp_x.y, pp_y)


func _show_list() -> void:
	_list.fill(0)
	for row: int in ROWS:
		_types[row].visible = _top + row < _moves.size()
		if _types[row].visible:
			var move: Dictionary = data.move(_moves[_top + row])
			_write_move(_list, move, row * LINE, row * LINE, Vector2i(LIST_PP_X, LIST_NUMBERS_X), "%d/%d" % [move["pp"], move["pp"]])
			_types[row].play(int(move["type"]))


func _show_move() -> void: ## What the one under the cursor does.
	for area: Rect2i in _about:
		_about[area].free()
	_about.clear()
	var there: bool = _top + _at < _moves.size()
	_class.visible = there
	if not there:
		return
	var move: Dictionary = data.move(_moves[_top + _at])
	_about[DESCRIPTION] = _write(DESCRIPTION, String(move["description"]))
	for row: Array in [[POWER, "power", 2], [ACCURACY, "accuracy", 1]]:
		var area: Rect2i = row[0]
		var value: int = int(move[row[1]])
		_about[area] = bottom.window(Layer.TEXT, area, Row.TEXT)
		_about[area].colours(INK.x, INK.y, 0)
		_about[area].write_right(_font, str(value) if value >= int(row[2]) else _texts[Entry.DASHES], area.size.x * Nds2d.TILE, 0)
	_class.play(int(move["class"]))
