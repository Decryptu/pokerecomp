class_name Gen4HeartGoldSealsPage
extends Gen4SealsPage

## HeartGold's Ball Capsules, which are chosen on the screen under the pen and decorated after the two have changed places.

const PROMPT := Rect2i(1, 21, 20, 2)
const TOLD := Rect2i(1, 21, 30, 2)
const FRAME: Array[int] = [24, 25, 27, 40, 41, 43, 72, 73, 75] ## Tiles of the capsules' own background, corner by corner.
const FRAME_TILES: int = 0x120 ## Where they are laid, out of the menu's way.
const FRAME_ROW: int = 12
const FRAME_COLOURS: int = 2 ## The row of the background's.
const LEAVE := Rect2i(23, 21, 8, 2)
const LEAVE_AREA := Rect2i(192, 168, 64, 24)
const MENU_AT := Vector2i(22, 23)
const MENU_WIDE: int = 8
const MENU_ROW: int = 11
const GRID := Vector2i(40, 24)
const GRID_APART: int = 56
const REACH: int = 24
const LINGER: int = 20
const BUTTONS: Dictionary[int, int] = {
	PokeButton.A: Gen4SealsDesk.Knob.CONFIRM, PokeButton.B: Gen4SealsDesk.Knob.CANCEL, PokeButton.X: Gen4SealsDesk.Knob.THROW, PokeButton.Y: Gen4SealsDesk.Knob.THROW,
}

var _prompt: Gen4Window
var _leave: Gen4Window
var _list: Gen4HeartGoldTouchList
var _listed: Array = []


func _init(game_data: GameData, game_state: Gen4State, party_how: Dictionary = {}) -> void:
	super(game_data, game_state, party_how)
	swapped = true


func _open_boxes() -> void:
	_box = _window(TOLD)
	_prompt = _window(PROMPT)
	_leave = _window(LEAVE)
	_leave.colours(1, Gen4Font.PAPER, 0)
	_leave.fill(0)
	_leave.write_centred(Gen4Font.of(data, Gen4Font.BUTTONS_HEARTGOLD), texts[Entry.EXIT])
	top.colours.load(files, Gen4SealsView.ARCHIVE, view.members["colours"], FRAME_ROW, 1, FRAME_COLOURS)
	var pixels: PackedByteArray = Nds2d.characters(files.unpacked(Gen4SealsView.ARCHIVE, view.members["grid"]))["pixels"]
	for index_of: int in FRAME.size():
		top.layer(MESSAGE_LAYER).put_tiles(pixels.slice(FRAME[index_of] * 64, FRAME[index_of] * 64 + 64), FRAME_TILES + index_of)


func _window(area: Rect2i) -> Gen4Window:
	var out: Gen4Window = text_window(top, MESSAGE_LAYER, area)
	out.palette.put(Gen4Font.battle_colours(data))
	return out


func prompt(entry: Entry) -> void:
	_box.visible = false
	_told = ""
	_draw_frame(false)
	_prompt.visible = true
	_leave.visible = true
	_prompt.fill(Gen4Font.PAPER)
	_prompt.write(Gen4Font.of(data), texts[entry])


func tell(text: String) -> void:
	if _box.visible and text == _told:
		return
	_told = text
	_prompt.visible = false
	_leave.visible = false
	_draw_frame(true)
	_box.visible = true
	_box.fill(Gen4Font.PAPER)
	_box.write(Gen4Font.of(data), text)


func _draw_frame(on: bool) -> void: ## Of three by three tiles, the middle ones repeated around [constant TOLD].
	var area: Rect2i = TOLD.grow(1)
	for y: int in area.size.y:
		for x: int in area.size.x:
			var part := Vector2i(0 if x == 0 else 2 if x == area.size.x - 1 else 1, 0 if y == 0 else 2 if y == area.size.y - 1 else 1)
			top.layer(MESSAGE_LAYER).put_entry(area.position.x + x, area.position.y + y, FRAME_TILES + part.y * 3 + part.x | FRAME_ROW << 12 if on else 0)


# --- The twelve ---------------------------------------------------------------------------------------------------

func _touched(pad: Gen4Pad) -> int: ## The capsule under a pen that came down.
	if not pad.touched:
		return -1
	return range(Gen4Seals.CAPSULES).find_custom(func(number: int) -> bool:
		return pad.touch.distance_squared_to(GRID + Vector2i(number % Gen4SealsView.COLUMNS, number / Gen4SealsView.COLUMNS) * GRID_APART) <= REACH * REACH)


func _left(pad: Gen4Pad) -> bool:
	return pad.hit(PokeButton.B) or pad.touched_in(LEAVE_AREA) and top.layer(Gen4SealsView.SKY).pixel(pad.touch) != 0


func _choose(pad: Gen4Pad) -> void:
	var under_pen: int = _touched(pad)
	if under_pen >= 0:
		_go_to(under_pen)
		_ask_what()
	elif _left(pad):
		sound(DECIDED)
		leave()
	elif pad.hit(PokeButton.A):
		_ask_what()
	elif moved(index, pad) != index:
		sound(CHOSEN)
		_go_to(moved(index, pad))


func _open_menu(rows: Array) -> void:
	_listed = rows
	_leave.visible = false
	_list = Gen4HeartGoldTouchList.new(top, data, MESSAGE_LAYER, MENU_AT - Vector2i(0, rows.size() * Gen4HeartGoldTouchList.APART), MENU_ROW, rows.map(func(entry: Entry) -> String: return texts[entry]), MENU_WIDE)


func _step_menu(pad: Gen4Pad) -> int:
	var out: int = _list.step(pad)
	if _list.heard != &"":
		sound(_list.heard)
	return _listed[out] if out >= 0 else out


func _close_menu() -> void:
	_list.close()
	_leave.visible = true


func _wait(pad: Gen4Pad) -> void:
	if pad.touched or not pad.pressed.is_empty():
		_choose_again()


func _shift(pad: Gen4Pad) -> void:
	var under_pen: int = _touched(pad)
	if under_pen >= 0:
		_second = under_pen
	if _left(pad) or (under_pen >= 0 or pad.hit(PokeButton.A)) and _second == index:
		sound(DECIDED)
		_choose_again()
	elif under_pen >= 0 or pad.hit(PokeButton.A):
		_swap()
	elif moved(_second, pad) != _second:
		_second = moved(_second, pad)
		view.point(index, _second)
		sound(CHOSEN)


# --- One of them --------------------------------------------------------------------------------------------------

func _decorate(pad: Gen4Pad) -> void:
	for button: int in BUTTONS:
		if pad.hit(button):
			_press(BUTTONS[button])
			return
	super(pad)


func _press(button: int) -> void:
	if desk.held >= 0:
		sound(Gen4SealsDesk.REFUSED)
		return
	sound(DONE if button == Gen4SealsDesk.Knob.CONFIRM else DECIDED)
	decided.emit(desk.press(button))


func _go_in() -> void:
	await _change_screens(true)


func _go_out() -> void:
	if _told == texts[Entry.FINISHED]:
		for count: int in LINGER:
			await stepped
	await _change_screens(false)


func _change_screens(decorating: bool) -> void:
	fade(0, DARK)
	while fading():
		await stepped
	var priority: int = 1 if decorating else 3
	top.set_priority(Gen4SealsView.SKY, priority)
	bottom.set_priority(Gen4SealsView.DESK, priority)
	view.let_see(state, not decorating)
	view.slide(Gen4SealsView.SLIDE, 1 if decorating else -1)
	if decorating:
		desk.show(true)
		tell("")
	else:
		desk.close()
		prompt(Entry.CHOOSE)
	swapped = not decorating
	fade(DARK, 0)
	while fading():
		await stepped


func _ask_yes_no() -> void:
	_yes_no = Gen4YesNoPrompt.new(bottom, data, 0, YES_NO_AT, YES_NO_TILE, YES_NO_ROW)


func _answer(pad: Gen4Pad) -> void:
	desk.settle()
	var question: Gen4YesNoPrompt = _yes_no
	var chosen: int = question.step(pad)
	if question.heard != &"":
		sound(question.heard)
	if chosen != Gen4List.NOTHING:
		decided.emit(chosen)
