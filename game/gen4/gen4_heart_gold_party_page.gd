class_name Gen4HeartGoldPartyPage
extends Gen4PartyPage

## HeartGold's party (`party_menu.c`): Sinnoh's program with the Pokémon on the touch screen, where the
## pen chooses them, and menus and questions made of buttons.

const BANK: int = 300
const TEXTS: Array[Vector3i] = [ ## The first and the last of Sinnoh's entries, and where the first is here.
	Vector3i(0, 1, 0), Vector3i(29, 29, 29), Vector3i(30, 91, 31), Vector3i(100, 100, 99), Vector3i(102, 102, 100), Vector3i(104, 105, 101), Vector3i(107, 107, 103),
	Vector3i(110, 112, 104), Vector3i(118, 138, 107), Vector3i(145, 161, 128), Vector3i(166, 173, 149), Vector3i(175, 177, 158), Vector3i(178, 179, 161), Vector3i(182, 184, 165),
	Vector3i(185, 190, 169), Vector3i(192, 195, 176), Vector3i(196, 196, 180), Vector3i(197, 197, 184), Vector3i(198, 198, 183), Vector3i(200, 201, 186), Vector3i(202, 203, 188), Vector3i(204, 204, 181),
	Vector3i(205, 205, 168), Vector3i(206, 206, 191),
]
const INCREASE: int = 175 ## A plus sign alone; the number comes after it.
const FIELD_MOVES_HERE: Array[int] = [15, 19, 57, 70, 249, 127, 431, 250, 148, 100, 91, 230, 448, 29, 208, 135]
const EXIT_AREA := Rect2i(200, 152, 56, 40)
const ORDER_AREAS: Array[Rect2i] = [Rect2i(200, 160, 56, 16), Rect2i(200, 176, 56, 16)] ## Confirm, and cancel under it.
const QUESTION := Vector2i(25, 10)
const QUESTION_TILE: int = 0x260
const QUESTION_ROW: int = 11
const VEIL := Gen4Surface.HALF_LIGHT ## `G2_SetBlendBrightness(30, 8)`: all but the menus halfway to white.
const FLASH_STEPS: int = 2
const SHUTTER: int = 8 ## `FADE_TYPE_CAMERA_SHUTTER_CLOSE`
const DOWNWARD: int = 3 ## `FADE_TYPE_DOWNWARD_IN`
const CANCELLED: StringName = &"SEQ_SE_GS_GEARCANCEL"

var _buttons: Gen4HeartGoldPartyMenu
var _question: Gen4YesNoPrompt
var _veil := Node2D.new()
var _closing: bool = false


func _set_up() -> void:
	stage = bottom
	texts = arranged(data.gen4_text(BANK))
	field_moves = FIELD_MOVES_HERE
	most_choices = Gen4HeartGoldPartyMenu.PLACES.size() - Gen4HeartGoldPartyMenu.RIGHT_ROWS
	fanfare = &"SEQ_ME_LVUP"
	panels = Gen4HeartGoldPartyPanels.new(self, party, bool(how.get("with_partner", false)))
	_veil.z_index = Gen4Surface.plane(0, 0) - 1
	_veil.visible = false
	_veil.draw.connect(func() -> void: _veil.draw_rect(Rect2(Vector2.ZERO, Gen4Surface.SIZE), VEIL))
	stage.add_child(_veil)


static func arranged(bank: PackedStringArray) -> PackedStringArray: ## HeartGold's texts where [enum Gen4PartyPage.Entry] and [enum Gen4PartyItems.Entry] look for them.
	var out := PackedStringArray()
	out.resize(TEXTS[-1].y + 1)
	for run: Vector3i in TEXTS:
		for entry: int in range(run.x, run.y + 1):
			out[entry] = bank[run.z + entry - run.x]
	out[Gen4PartyItems.Entry.INCREASE] = "%s %s" % [bank[INCREASE], bank[INCREASE + 1]]
	return out


func _appear() -> void:
	wipe_in_turn(false, top, bottom, Vector2i(DOWNWARD, DOWNWARD), _started)


func _come_back() -> void:
	(panels as Gen4HeartGoldPartyPanels).lower_board(true)
	wipe_in_turn(false, top, bottom, Vector2i(DOWNWARD, DOWNWARD))


func _go_dark(then: Callable) -> void: ## `App_StartScreenFade`: a shutter above while it gets dark below.
	close_menu()
	_closing = true
	wipe(true, SHUTTER, 6, 1, false, func() -> void:
		_closing = false
		then.call(), [top] as Array[Gen4Surface])


func leave(answer: Dictionary = {}, _to: int = DARK, _steps: int = 6, _every: int = 1) -> void:
	_go_dark(finish.bind(answer))


func step(pad: Gen4Pad) -> void:
	super(pad)
	if _closing:
		bottom.brightness = Gen4Wipe.brightness(0, DARK, mini(_fade_step + 1, _fade_steps), _fade_steps)


# --- Messages -----------------------------------------------------------------------------------------------

func say(text: String, then: Callable, waits: bool = true) -> void: ## Most texts wait for the press themselves.
	super(text, then, waits and not text.ends_with("\r"))


func _wait(pad: Gen4Pad) -> void:
	if pad.touched:
		sound(CHOSEN)
		_then.call()
	else:
		super(pad)


func _open_answer(yes: Callable, no: Callable) -> void:
	_question = Gen4YesNoPrompt.new(stage, data, MESSAGE_LAYER, QUESTION, QUESTION_TILE, QUESTION_ROW)
	_veil.visible = true
	_now = _answer.bind(yes, no)


func _answer(pad: Gen4Pad, yes: Callable, no: Callable) -> void:
	var chosen: int = _question.step(pad)
	if _question.heard != &"":
		sound(_question.heard)
	if chosen != Gen4List.NOTHING:
		_question.close()
		_question = null
		_veil.visible = false
		(yes if chosen == Gen4YesNoPrompt.YES else no).call()


# --- Choosing a Pokémon -------------------------------------------------------------------------------------

func prompt() -> void:
	(panels as Gen4HeartGoldPartyPanels).lower_board()
	super()


func _pressed_place(pad: Gen4Pad) -> int: ## Where the pen came down, which the cursor follows; else the cursor's for A and [constant CANCEL] for B; -1 for nothing.
	var slot: int = _touched_place(pad)
	if slot >= 0 and slot < CANCEL:
		move_cursor(slot)
	elif slot < 0 and pad.hit(PokeButton.A):
		slot = panels.at
	elif slot < 0 and pad.hit(PokeButton.B):
		slot = CANCEL
	elif slot < 0:
		navigate(pad)
	return slot if slot != CANCEL or _can_leave() or panels.switching >= 0 else -1


func _touched_place(pad: Gen4Pad) -> int:
	if mode == Mode.ENTER:
		var button: int = ORDER_AREAS.find_custom(pad.touched_in)
		return CONFIRM + button if button >= 0 else panels.touched(pad)
	return CANCEL if pad.touched_in(EXIT_AREA) else panels.touched(pad)


func _choose(pad: Gen4Pad) -> void:
	var slot: int = _pressed_place(pad)
	if slot == CANCEL:
		sound(CANCELLED)
		move_cursor(CANCEL)
		_flash(CANCEL, _quit)
	elif slot == CONFIRM:
		_flash(CONFIRM, _confirm)
	elif slot >= 0 and mode in [Mode.USE, Mode.TEACH, Mode.GIVE, Mode.CHOOSE_NO_EGG, Mode.CAPSULE] and bool(mon()["egg"]):
		sound(REFUSED)
	elif slot >= 0:
		sound(CHOSEN)
		_pick()


func _flash(slot: int, then: Callable) -> void: ## `PartyMenu_AnimateContextMenuButtonPress` of a blue button.
	_clock = 0
	_now = _flash_on.bind(_exits[slot - CONFIRM], then)


func _flash_on(_pad: Gen4Pad, button: Gen4Sprite, then: Callable) -> void:
	if _clock % FLASH_STEPS == 0 and _clock < 2 * FLASH_STEPS:
		button.play(button.sequence & 2 | _clock / FLASH_STEPS, true)
	_clock += 1
	if _clock == 2 * FLASH_STEPS + 1:
		then.call()


# --- The menu of a Pokémon ----------------------------------------------------------------------------------

func _open_menu() -> void:
	(panels as Gen4HeartGoldPartyPanels).raise_board(texts[Entry.ITEM])
	super()


func _choices() -> Array: ## The field moves come last.
	var out: Array = super()
	return out.filter(func(entry: int) -> bool: return entry < FIRST_FIELD_MOVE) + out.filter(func(entry: int) -> bool: return entry >= FIRST_FIELD_MOVE)


func _open_choices(rows: Array, _from: int, second: bool = false) -> void:
	close_menu()
	panels.cursor.row = 1
	if not rows.any(func(row: Array) -> bool: return row[1] == Entry.CANCEL):
		rows = rows + [[texts[Entry.CANCEL], Gen4List.CANCEL]]
	_buttons = Gen4HeartGoldPartyMenu.new(stage, data, MESSAGE_LAYER, rows, second)
	_show_under_menu(false)
	_now = _choose_action


func _show_under_menu(clear: bool) -> void:
	_veil.visible = not clear
	_exits[0].visible = clear and mode == Mode.ENTER
	_exits[1].visible = clear and _can_leave()


func _step_menu(pad: Gen4Pad) -> int:
	var chosen: int = _buttons.step(pad)
	if _buttons.heard != &"":
		sound(_buttons.heard)
	return chosen


func close_menu() -> void:
	if _buttons != null:
		_buttons.close()
		_buttons = null
		_show_under_menu(true)


# --- Switching two, and healing one with another's HP --------------------------------------------------------

func _choose_place(pad: Gen4Pad) -> void:
	var slot: int = _pressed_place(pad)
	if slot >= CONFIRM:
		_leave_switch()
	elif slot >= 0:
		sound(CHOSEN)
		_start_slide()


func _leave_switch() -> void:
	sound(CANCELLED)
	_end_switch()
	if panels.at == CANCEL:
		_flash(CANCEL, prompt)


func _start_slide() -> void:
	(panels as Gen4HeartGoldPartyPanels).lower_board()
	super()


func _choose_healed(pad: Gen4Pad) -> void:
	var slot: int = _pressed_place(pad)
	if slot >= CONFIRM:
		_leave_switch()
	elif slot >= 0:
		_heal_with()
