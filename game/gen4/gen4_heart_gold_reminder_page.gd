class_name Gen4HeartGoldReminderPage
extends Gen4Page

## HeartGold's screen of the moves a Pokémon can remember or be taught (`overlay_68`): its own four
## above, the list below. Answers `{"learned": bool}`, the Pokémon having been changed.

const ARCHIVE: StringName = &"waza_oshie_gra"
const BANK: int = 747
const TALK_LAYER: int = 0
const TEXT_LAYER: int = 2
const PICTURE_LAYER: int = 3
const TEXT_ROW: int = 15
const PLATE_ROW: int = 4 ## Below; above the plates have the first rows.
const ROWS: int = 4
const LINE: int = 32
const NONE: int = 4 ## The place of the move that is not learned.
const REMINDS: int = 11 ## From a tutor's sentences to the reminder's.
const WHITE_INK := Vector2i(15, 14)
const DARK_INK := Vector2i(1, 2)
const DECIDE: StringName = &"SEQ_SE_DP_DECIDE"
const CALLS: Dictionary = {3: {"kind": "sound", "id": &"SEQ_SE_DP_KON"}, 4: {"kind": "fanfare", "id": &"SEQ_ME_LVUP"}} ## What a text's `{WAIT n}` plays.
const CALL_WAITS: Dictionary = {1: &"effect", 2: &"fanfare", 5: &"effect"}

enum Say { TEACH = 1, GIVE_UP, LEARNED, FULL, POOF, LEARNED_LOUDLY, STOP, NOT_LEARNED, FORGET = 10 }
enum Entry { CLASS = 22, POWER, ACCURACY, PP, POWER_VALUE = 29, ACCURACY_VALUE, PP_VALUE, DASHES = 33, RETURN, TEACH, WHICH, NAME, LEVEL, LEARNED }
enum Spot { DOWN = 4, UP, RETURN, TEACH }

const SPOTS: Array[Rect2i] = [
	Rect2i(0, 32, 128, 32), Rect2i(0, 64, 128, 32), Rect2i(0, 96, 128, 32), Rect2i(0, 128, 128, 32),
	Rect2i(0, 168, 40, 24), Rect2i(40, 168, 40, 24), Rect2i(192, 166, 64, 26), Rect2i(120, 166, 64, 26),
]
const NEIGHBOURS: Array[Array] = [[6, 1, 0, 0], [0, 2, 1, 1], [1, 3, 2, 2], [2, 6, 3, 3], [4, 4, 4, 4], [5, 5, 5, 5], [3, 6, 6, 6], [7, 7, 7, 7]]

const NAMES := Rect2i(5, 4, 10, 16)
const DESCRIPTION := Rect2i(17, 10, 15, 10)
const POWER := Rect2i(28, 6, 3, 2)
const ACCURACY := Rect2i(28, 8, 3, 2)
const LABELS: Dictionary[Entry, Rect2i] = {Entry.CLASS: Rect2i(17, 4, 6, 2), Entry.POWER: Rect2i(17, 6, 6, 2), Entry.ACCURACY: Rect2i(17, 8, 8, 2)}
const TITLE := Rect2i(1, 0, 30, 3)
const BUTTONS: Dictionary[Entry, Rect2i] = {Entry.TEACH: Rect2i(15, 21, 8, 3), Entry.RETURN: Rect2i(24, 21, 8, 3)}
const KNOWN_TITLE := Rect2i(1, 0, 20, 3)
const KNOWN := Rect2i(19, 5, 10, 16)
const WHO := Rect2i(2, 5, 9, 8)
const LABEL_AT := Vector2i(16, 16) ## Of PP under a move's name, and its numbers.
const PP_AT: int = 45

const PICTURE_AT := Vector2i(52, 128)
const PLATES_AT := Vector2i(22, 40)
const KNOWN_PLATES_AT := Vector2i(134, 48)
const CLASS_AT := Vector2i(236, 40)
const UP_AT := Vector2i(40, 168)
const DOWN_AT := Vector2i(0, 168)
const CURSOR: int = 8 ## Its sequence: a frame each for a move, an arrow and a button.

const BOX := Rect2i(2, 19, 27, 4)
const QUESTION := Vector2i(26, 10)
const QUESTION_ROW: int = 11
const VEIL := Color(0.0, 0.0, 0.0, 0.5) ## `G2x_SetBlendBrightness`: all but the message halfway to black.

const PIECES: int = 3 ## The map of what the background's parts change into.
const ROW_SIZE := Vector2i(16, 4)
const TEACH_AREA := Rect2i(15, 20, 8, 4)
const RETURN_AREA := Rect2i(24, 20, 8, 4)
enum Piece { PLAIN = 0, EMPTY = 4, CHOSEN = 8, BUTTON = 12 }
const PRESSED_ROW: int = 7
const PRESS: int = 5 ## Steps a button is seen pressed, and a wait after it.
const PRESS_REST: int = 2
const SHUTTER: int = 16
enum Arrow { STILL, PUSHED, GONE, PUSHED_GONE, UP = 4 } ## The upper one's follow the lower one's.

signal stepped

var state: Gen4State
var _mon: Dictionary
var _moves: Array[int] = []
var _texts: PackedStringArray
var _first_text: int
var _font: Gen4Font
var _pad: Gen4Pad
var _begun: bool = false
var _pieces: PackedInt32Array
var _cursor := Gen4HeartGoldPokedexCursor.new(SPOTS, NEIGHBOURS)
var _at: int = 0 ## The place in the list last pointed at.
var _top: int = 0
var _teaches: bool = false ## TEACH is shown, a move having been touched.
var _names: Gen4Window
var _labels: Array[Gen4Window] = []
var _buttons: Dictionary[Entry, Gen4Window] = {}
var _power: Gen4Window
var _accuracy: Gen4Window
var _description: Gen4Window
var _plates: Array[Gen4Sprite] = []
var _class: Gen4Sprite
var _selector: Gen4Sprite
var _down: Gen4Sprite
var _up: Gen4Sprite
var _box: Gen4Window
var _printer: Gen4Printer
var _veil := Node2D.new()


func _init(game_data: GameData, game_state: Gen4State, mon: Dictionary, moves: Array, reminds: bool) -> void:
	super(game_data)
	state = game_state
	_mon = mon
	_moves.assign(moves)
	_texts = data.gen4_text(BANK)
	_first_text = REMINDS if reminds else 0
	_font = Gen4Font.of(data)
	_open_screen(top, 4)
	_open_screen(bottom, 2)
	_pieces = Nds2d.screen(files.unpacked(ARCHIVE, PIECES))["entries"]
	bottom.sprite_colours.load(files, ARCHIVE, 5, 0, PLATE_ROW)
	Gen4TypeIcons.load_colours(bottom.sprite_colours, data, PLATE_ROW)
	Gen4TypeIcons.load_colours(top.sprite_colours, data, 0)
	_open_sprites()
	_write_labels()
	_show_known()
	_names = bottom.window(TEXT_LAYER, NAMES, TEXT_ROW)
	_show_list()
	_teach_shown(false)
	_select(_moves[_top + _at])
	_mark(NONE)
	_push(0)
	_allow(Spot.DOWN, _more())
	_allow(Spot.UP, false)
	_veil.z_index = Gen4Surface.plane(TALK_LAYER, 0) - 1
	_veil.visible = false
	_veil.draw.connect(func() -> void: _veil.draw_rect(Rect2(Vector2.ZERO, Gen4Surface.SIZE), VEIL))
	bottom.add_child(_veil)
	fade(DARK, 0)


func _open_screen(surface: Gen4Surface, map: int) -> void:
	var picture: Gen4Layer = surface.layer(PICTURE_LAYER)
	picture.load_tiles(files, ARCHIVE, 1)
	picture.load_map(files, ARCHIVE, map)
	surface.colours.load(files, ARCHIVE, 0)
	surface.colours.put(Gen4Font.text_colours(data), TEXT_ROW * Gen4Palette.ROW)


func _open_sprites() -> void:
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 6, 7, 8)
	_down = bottom.sprite(cells, Arrow.STILL, DOWN_AT, TEXT_LAYER, 1)
	_up = bottom.sprite(cells, Arrow.UP, UP_AT, TEXT_LAYER, 1)
	for arrow: Gen4Sprite in [_down, _up]:
		arrow.speed = Gen4Sprite.SPEED
	_selector = bottom.sprite(cells, CURSOR, Vector2i.ZERO, TEXT_LAYER)
	_class = bottom.sprite(Gen4TypeIcons.class_of_move(data, 0), 0, CLASS_AT, TEXT_LAYER)
	for row: int in ROWS:
		_plates.append(bottom.sprite(Gen4TypeIcons.type(data, 0), 0, PLATES_AT + Vector2i(0, LINE * row), TEXT_LAYER, 1))
	_point()


func step(pad: Gen4Pad) -> void:
	_pad = pad
	_print()
	if _begun:
		stepped.emit()
	else:
		_begun = true
		_run()
	bottom.step_sprites()


# --- The conversation ------------------------------------------------------------------------------------------

func _run() -> void:
	while fading():
		await stepped
	while true:
		var move: int = await _pick()
		if move == Gen4List.CANCEL:
			if await _agrees(Say.GIVE_UP):
				_go(false)
				return
		elif (_mon["moves"] as Array).size() >= NONE:
			await _replace(move)
			return
		elif await _agrees(Say.TEACH, move):
			await _say(Say.LEARNED, move)
			_learn((_mon["moves"] as Array).size(), move)
			return
		_box.visible = false
		if not _teaches:
			_mark(NONE)


func _replace(move: int) -> void: ## Until a known move is given up for [param move], or it is.
	while true:
		if await _agrees(Say.FULL, move):
			var slot: int = await _choose_old(move)
			while slot < NONE and not await _agrees(Say.FORGET, slot):
				slot = await _choose_old(move)
			if slot < NONE:
				await _say(Say.POOF, slot)
				await _say(Say.LEARNED_LOUDLY, move)
				_learn(slot, move)
				return
		if await _agrees(Say.STOP, move):
			await _say(Say.NOT_LEARNED, move)
			_go(false)
			return


func _learn(slot: int, move: int) -> void:
	if slot == (_mon["moves"] as Array).size():
		for key: String in ["moves", "pp", "pp_ups"]:
			_mon[key].append(0)
	Gen4Mon.replace_move(data, _mon, slot, move)
	_go(true)


func _go(learned: bool) -> void: ## `App_StartScreenFade`: a shutter above while it gets dark below.
	wipe(true, SHUTTER, 6, 1, false, finish.bind({"learned": learned}), [top] as Array[Gen4Surface])
	_darken()


func _darken() -> void:
	while fading():
		bottom.brightness = Gen4Wipe.brightness(0, DARK, mini(_fade_step + 1, _fade_steps), _fade_steps)
		await stepped
	bottom.brightness = DARK


func _choose_old(move: int) -> int:
	wipe(true, SHUTTER, 6, 1, false, Callable(), [top] as Array[Gen4Surface])
	await _darken()
	var answer: Array[int] = []
	open(Gen4SummaryPage.open_for(data, state, {"list": [_mon], "locked": true, "move": move}), func(result: Dictionary) -> void: answer.append(int(result.get("slot", NONE))))
	while answer.is_empty():
		await stepped
	_box.visible = false
	_teach_shown(false)
	_mark(_at)
	fade(DARK, 0)
	while fading():
		await stepped
	return answer[0] if answer[0] >= 0 else NONE


func _agrees(sentence: Say, about: int = 0) -> bool: ## [param about]: the move, or for [constant Say.FORGET] the place of the one it takes.
	await _say(sentence, about)
	_veil.visible = true
	var prompt := Gen4YesNoPrompt.new(bottom, data, TALK_LAYER, QUESTION, 1, QUESTION_ROW)
	var answer: int = Gen4List.NOTHING
	while answer == Gen4List.NOTHING:
		await stepped
		answer = prompt.step(_pad)
		if prompt.heard != &"":
			sound(prompt.heard)
	prompt.close()
	_veil.visible = false
	return answer == Gen4YesNoPrompt.YES


func _say(sentence: Say, about: int) -> void:
	if _box == null:
		_box = text_window(bottom, TALK_LAYER, BOX)
		_box.palette.put(Gen4Font.battle_colours(data))
		_box.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	_box.visible = true
	_box.fill(Gen4Font.PAPER)
	_printer = Gen4Printer.new(_box, Gen4Font.of(data, Gen4Font.MESSAGE), _sentence(sentence, about))
	_printer.speed = Gen4Printer.SPEEDS[clampi(int(state.options.get("text_speed", 1)), 0, 2)]
	while not _printer.done:
		await stepped


func _print() -> void:
	if _printer == null or _printer.done or CALL_WAITS.has(_printer.call) and playing(CALL_WAITS[_printer.call]):
		return
	_printer.step(_pad)
	if _printer.pressed:
		sound(&"SEQ_SE_DP_SELECT")
	if CALLS.has(_printer.call):
		sounds.append(CALLS[_printer.call])


func _sentence(number: Say, about: int) -> String:
	var move: int = int(_mon["moves"][about]) if number in [Say.FORGET, Say.POOF] else about
	var name_of: String = String(data.move(move)["name"]) if move != 0 else ""
	return Gen4Text.filled(_texts[_first_text + number], {0: name_of if number == Say.FORGET else String(_mon["nickname"]), 1: name_of})


# --- Choosing --------------------------------------------------------------------------------------------------

func _pick() -> int: ## The move to teach, or [constant Gen4List.CANCEL].
	while true:
		await stepped
		var before: int = _cursor.at
		var chosen: int = _cursor.step(_pad)
		if _cursor.moved:
			_moved(before)
		elif chosen == Gen4HeartGoldPokedexCursor.CANCELLED or chosen == Spot.RETURN:
			sound(DECIDE)
			if before != Spot.RETURN:
				_cursor.at = _at
			_mark(NONE)
			_teach_shown(false)
			await _press(RETURN_AREA)
			return Gen4List.CANCEL
		elif chosen == Spot.TEACH:
			sound(DECIDE)
			_cursor.at = _at
			await _press(TEACH_AREA)
			return _moves[_top + _at]
		elif chosen >= 0 and _cursor.by_pen:
			_touched(chosen)
		elif chosen >= 0 and _top + chosen < _moves.size():
			sound(DECIDE)
			_mark(chosen)
			return _moves[_top + chosen]
	return Gen4List.CANCEL


func _moved(before: int) -> void: ## `ov68_021E7618`: the pad's cursor left [param before], and pulls the list along at its ends.
	_teach_shown(false)
	_mark(NONE)
	if _cursor.at < ROWS:
		_at = _cursor.at
		sound(DECIDE)
		_select(_moves[_top + _at] if _top + _at < _moves.size() else 0)
	elif before == ROWS - 1 and _more():
		_cursor.at = before
		_scroll(1)
	elif before == 0:
		_cursor.at = 0
		if _top > 0:
			_scroll(-1)
	else:
		sound(DECIDE)
		_select(0)
	_point()


func _touched(spot: int) -> void: ## `ov68_021E773C`
	if spot in [Spot.DOWN, Spot.UP]:
		_mark(NONE)
		_teach_shown(false)
		_scroll(1 if spot == Spot.DOWN else -1)
		_cursor.at = _at
	else:
		_at = spot
		var there: bool = _top + spot < _moves.size()
		_mark(spot if there else NONE)
		_teach_shown(there)
		_select(_moves[_top + spot] if there else 0)
		if there:
			sound(DECIDE)
	_point()


func _scroll(by: int) -> void:
	sound(DECIDE)
	_top += by
	_show_list()
	_select(_moves[_top + _at])
	_push(by)
	_allow(Spot.DOWN, _more())
	_allow(Spot.UP, _top > 0)


func _more() -> bool:
	return _top + ROWS < _moves.size()


func _allow(spot: Spot, on: bool) -> void:
	_cursor.off.erase(spot)
	if not on:
		_cursor.off.append(spot)


func _press(area: Rect2i) -> void: ## The button in its other colours, then the wait before what it does.
	bottom.layer(PICTURE_LAYER).repaint(area, PRESSED_ROW)
	for step_number: int in PRESS:
		await stepped
	bottom.layer(PICTURE_LAYER).repaint(area, 0)
	for step_number: int in PRESS_REST:
		await stepped


func _teach_shown(on: bool) -> void:
	_teaches = on
	_buttons[Entry.TEACH].visible = on
	_put(TEACH_AREA, Vector2i(8 if on else 0, Piece.BUTTON))
	_allow(Spot.TEACH, on)


# --- The picture -----------------------------------------------------------------------------------------------

func _write(area: Rect2i, text: String, ink: Vector2i, y: int = 0, surface: Gen4Surface = bottom) -> Gen4Window:
	var window: Gen4Window = surface.window(TEXT_LAYER, area, TEXT_ROW)
	window.colours(ink.x, ink.y, 0)
	window.write(_font, text, 0, y)
	return window


func _write_labels() -> void:
	for entry: Entry in LABELS:
		_labels.append(_write(LABELS[entry], _texts[entry], WHITE_INK))
	_write(TITLE, _texts[Entry.WHICH], DARK_INK, 4)
	for entry: Entry in BUTTONS:
		var window: Gen4Window = bottom.window(TEXT_LAYER, BUTTONS[entry], TEXT_ROW)
		window.colours(WHITE_INK.x, WHITE_INK.y, 0)
		window.write_centred(_font, _texts[entry], 4)
		_buttons[entry] = window
	_power = bottom.window(TEXT_LAYER, POWER, TEXT_ROW)
	_accuracy = bottom.window(TEXT_LAYER, ACCURACY, TEXT_ROW)
	_description = bottom.window(TEXT_LAYER, DESCRIPTION, TEXT_ROW)
	for window: Gen4Window in [_power, _accuracy, _description]:
		window.colours(DARK_INK.x, DARK_INK.y, 0)


func _show_known() -> void: ## The upper screen: who it is about, and the moves it has.
	var nickname: Dictionary = {0: _mon["nickname"]}
	_write(KNOWN_TITLE, Gen4Text.filled(_texts[Entry.LEARNED], nickname), DARK_INK, 4, top)
	var who: Gen4Window = _write(WHO, Gen4Text.filled(_texts[Entry.NAME], {0: data.species(int(_mon["species"]))["name"]}), DARK_INK, 0, top)
	who.write_right(_font, Gen4Text.filled(_texts[Entry.LEVEL], {0: Gen4SummaryText.padded(int(_mon["level"]), 3)}), WHO.size.x * Nds2d.TILE, LABEL_AT.y)
	var known: Gen4Window = top.window(TEXT_LAYER, KNOWN, TEXT_ROW)
	var moves: Array = _mon["moves"]
	for place: int in moves.size():
		var move: Dictionary = data.move(int(moves[place]))
		_write_move(known, place, move, int(_mon["pp"][place]), Gen4Mon.slot_max_pp(data, _mon, place))
		var plate: Gen4Sprite = top.sprite(Gen4TypeIcons.type(data, int(move["type"])), 0, KNOWN_PLATES_AT + Vector2i(0, LINE * place), TEXT_LAYER)
		plate.row = Gen4TypeIcons.TYPE_ROWS[int(move["type"])]
	var look: Array = Gen4Pics.picture(data, _mon)
	var picture: Gen4Sprite = top.sprite(look[0], 0, PICTURE_AT, TEXT_LAYER, 1)
	picture.palette = Gen4Palette.new(Gen4Palette.ROW)
	picture.palette.put(look[1])
	picture.flip_x = not bool(Gen4Mon.record(data, int(_mon["species"]), int(_mon["form"])).get("no_flip", false))


func _write_move(window: Gen4Window, place: int, move: Dictionary, left: int, most: int) -> void:
	window.colours(WHITE_INK.x, WHITE_INK.y, 0)
	window.write(_font, String(move["name"]), 0, LINE * place)
	window.colours(DARK_INK.x, DARK_INK.y, 0)
	window.write(_font, _texts[Entry.PP], LABEL_AT.x, LINE * place + LABEL_AT.y)
	window.write(_font, Gen4Text.filled(_texts[Entry.PP_VALUE], {0: Gen4SummaryText.padded(left, 2), 1: str(most)}), PP_AT, LINE * place + LABEL_AT.y)


func _show_list() -> void:
	_names.fill(0)
	for row: int in ROWS:
		var index: int = _top + row
		_plates[row].visible = index < _moves.size()
		if index < _moves.size():
			var move: Dictionary = data.move(_moves[index])
			_write_move(_names, row, move, int(move["pp"]), int(move["pp"]))
			_plates[row].show_cells(Gen4TypeIcons.type(data, int(move["type"])))
			_plates[row].row = PLATE_ROW + Gen4TypeIcons.TYPE_ROWS[int(move["type"])]


func _select(number: int) -> void: ## What move [param number] does, or nothing for 0.
	for window: Gen4Window in [_power, _accuracy, _description]:
		window.fill(0)
	for window: Gen4Window in _labels:
		window.visible = number != 0
	_class.visible = number != 0
	if number == 0:
		return
	var move: Dictionary = data.move(number)
	_power.write_right(_font, _number(int(move["power"]), 2), POWER.size.x * Nds2d.TILE)
	_accuracy.write_right(_font, _number(int(move["accuracy"]), 1), ACCURACY.size.x * Nds2d.TILE)
	_description.write(_font, String(move["description"]))
	_class.show_cells(Gen4TypeIcons.class_of_move(data, int(move["class"])))
	_class.row = PLATE_ROW + Gen4TypeIcons.CLASS_ROWS[int(move["class"])]


func _number(value: int, least: int) -> String:
	return str(value) if value >= least else _texts[Entry.DASHES]


func _put(area: Rect2i, piece: Vector2i) -> void:
	bottom.layer(PICTURE_LAYER).copy_map(_pieces, ROW_SIZE.x, Rect2i(piece, area.size), area.position)


func _mark(row: int) -> void: ## The move being taught, in its other colours; [constant NONE] for no move.
	for each: int in ROWS:
		var piece: Piece = Piece.CHOSEN if each == row else Piece.PLAIN if _top + each < _moves.size() else Piece.EMPTY
		_put(Rect2i(Vector2i(0, ROW_SIZE.y * (each + 1)), ROW_SIZE), Vector2i(0, piece))


func _point() -> void: ## `ov68_021E73A4`
	var spot: int = _cursor.at
	_selector.position = Vector2i(0, LINE * (spot + 1)) if spot < ROWS else DOWN_AT + Vector2i((spot - ROWS) * UP_AT.x, 0) if spot < Spot.RETURN else Vector2i(192, 160)
	_selector.set_frame(0 if spot < ROWS else 1 if spot < Spot.RETURN else 2)


func _push(way: int) -> void: ## `ov68_021E797C`: the arrows after the list went down, up, or was opened.
	var down: int = Arrow.STILL if _more() else Arrow.GONE
	var up: int = Arrow.UP + (Arrow.STILL if _top > 0 else Arrow.GONE)
	_down.play(down + int(way > 0), true)
	_up.play(up + int(way < 0), true)
