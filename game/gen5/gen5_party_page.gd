class_name Gen5PartyPage
extends Gen4PartyPage

## Unova's party screen (`plist`): Sinnoh's program on the touch screen, with [Gen5PartyPanels], menus
## made of [Gen5Buttons] and the round buttons of a [Gen5TouchBar].

const HERE: Array[int] = [157, 178] ## The message bank, by pair.
const RUNS: Array[Array] = [ ## For [method Gen4PartyPage.rearranged], by pair.
	[
		Vector3i(0, 1, 0), Vector3i(29, 29, 9), Vector3i(30, 33, 11), Vector3i(36, 38, 17), Vector3i(39, 39, 18), Vector3i(40, 41, 21),
		Vector3i(43, 43, 23), Vector3i(46, 47, 26), Vector3i(50, 72, 30), Vector3i(75, 78, 55), Vector3i(81, 84, 61), Vector3i(91, 91, 71),
		Vector3i(100, 100, 94), Vector3i(102, 102, 79), Vector3i(104, 105, 80), Vector3i(107, 107, 88), Vector3i(110, 112, 83), Vector3i(118, 118, 86),
		Vector3i(119, 123, 89), Vector3i(124, 128, 95), Vector3i(131, 131, 100), Vector3i(138, 138, 107), Vector3i(145, 152, 108), Vector3i(154, 155, 117),
		Vector3i(160, 161, 123), Vector3i(167, 179, 129), Vector3i(180, 181, 140), Vector3i(182, 184, 144), Vector3i(185, 193, 149),
		Vector3i(194, 194, 41), Vector3i(196, 196, 159), Vector3i(197, 197, 163), Vector3i(198, 198, 162), Vector3i(200, 200, 165),
		Vector3i(201, 201, 148), Vector3i(202, 202, 166),
	],
	[
		Vector3i(0, 1, 0), Vector3i(29, 29, 9), Vector3i(30, 33, 11), Vector3i(36, 36, 17), Vector3i(37, 38, 19), Vector3i(39, 39, 19),
		Vector3i(40, 41, 22), Vector3i(43, 43, 24), Vector3i(46, 47, 27), Vector3i(50, 72, 31), Vector3i(75, 78, 56), Vector3i(81, 84, 62),
		Vector3i(91, 91, 72), Vector3i(100, 100, 104), Vector3i(102, 102, 80), Vector3i(104, 105, 81), Vector3i(107, 107, 98), Vector3i(110, 112, 89),
		Vector3i(118, 118, 92), Vector3i(119, 123, 99), Vector3i(124, 128, 105), Vector3i(131, 131, 110), Vector3i(138, 138, 117), Vector3i(145, 152, 118),
		Vector3i(154, 155, 127), Vector3i(160, 161, 133), Vector3i(167, 181, 141), Vector3i(182, 184, 156), Vector3i(185, 193, 161),
		Vector3i(194, 194, 42), Vector3i(196, 196, 171), Vector3i(197, 197, 175), Vector3i(198, 198, 174), Vector3i(200, 200, 177),
		Vector3i(201, 201, 160), Vector3i(202, 204, 178), Vector3i(210, 211, 139), Vector3i(212, 215, 93), Vector3i(216, 216, 18), Vector3i(217, 221, 83),
	],
]
enum More {
	MOVE_ITEM = 210, MOVE_MAIL, SWAPPED, ORB_NOT_TO, ORB_NOT_FROM, EGG_HOLDS_NOTHING, FUSE_WITH, NOT_FAINTED, NO_ROOM, NOT_THAT, NOT_THAT_FAINTED, NO_EGG,
} ## The sequels' own texts, after [enum Gen4PartyPage.Entry].
const SOMEONE_MISSING: Entry = Entry.SAME_KIND ## Its place, for who must enter.
const YES: Array[int] = [177, 189] ## And no after it.
const FIELD_MOVES_HERE: Array[int] = [15, 19, 57, 70, 127, 148, 100, 91, 230, 448, 291, 208, 135] ## `sFieldMoves`.
const SHORT_HERE := Rect2i(1, 21, 21, 2)
const MEDIUM_HERE := Rect2i(2, 19, 14, 4)
const LONG_HERE := Rect2i(2, 19, 28, 4)
const ANSWERS_CORNER := Vector2i(32, 18)
const ANSWERS_WIDE: int = 8
const ORDER_CORNERS: Array[Vector2i] = [Vector2i(22, 21), Vector2i(12, 21)] ## Of the confirm button alone, then with a cancel button, in the first one's place.
const ORDER_WIDE: int = 10
const SOUNDS: Dictionary[StringName, StringName] = {CHOSEN: &"SEQ_SE_SELECT1", REFUSED: &"SEQ_SE_BEEP", HEALED: &"SEQ_SE_RECOVERY"}
const DECIDED: StringName = &"SEQ_SE_DECIDE1"
const CANCELLED: StringName = &"SEQ_SE_CANCEL1"
const SLIDES: Array[StringName] = [&"SEQ_SE_SYS_02", &"SEQ_SE_SYS_03"]
const CALL_FANFARE: int = 2
const CALL_SOUND: int = 3
const CALLS_WAITED: Array[int] = [5, 6] ## For the fanfare, and for any sound.
const HP_PARTS: int = 100
const UP_FROM_LAST: Array[int] = [0, 1, 1, 3, 3, 5] ## By the Pokémon there are, from the button on the right and from the one on the left.
const UP_FROM_FIRST: Array[int] = [0, 0, 2, 2, 4, 4]
const LEADS: Array[int] = [-2, 2, -1, 1] ## By [constant WAYS].

var _bar: Gen5TouchBar
var _choices_menu: Gen5Buttons
var _order: Array[Gen5Buttons] = []


func _set_up() -> void:
	var pair: int = int(Gen5Layout.family(data.id) == Gen5Layout.SECOND)
	var runs: Array[Vector3i] = []
	runs.assign(RUNS[pair])
	stage = bottom
	texts = rearranged(data.gen4_text(HERE[pair]), runs)
	texts[Entry.FIELD_MOVE] = "{STRVAR_1 1,0}"
	texts[Gen4PartyItems.Entry.INCREASE] = texts[Gen4PartyItems.Entry.NEW_VALUE] # The sign is written apart.
	field_moves = FIELD_MOVES_HERE
	most_choices = Gen4Surface.SIZE.y / Nds2d.TILE / Gen5Buttons.HIGH
	fanfare = &"SEQ_ME_LVUP"
	press_sound = &"SEQ_SE_MESSAGE"
	short_box = SHORT_HERE
	medium_box = MEDIUM_HERE
	long_box = LONG_HERE
	slide_steps = SLIDE_STEPS / 2
	text_spot = Vector2i.ONE
	panels = Gen5PartyPanels.new(self, party)


func _open_items() -> Gen4PartyItems:
	return Gen5PartyItems.new(self)


func letters(_kind: int = Gen4Font.SYSTEM) -> Gen4Font:
	return Gen5Font.of(data)


func _open_exits() -> void:
	var order: bool = mode == Mode.ENTER
	_bar = Gen5TouchBar.of_menu(stage, data, Gen5PartyPanels.Row5.TOUCH, Gen5PartyPanels.TEXT_LAYER)
	_show_menu_buttons(mode == Mode.FIELD)
	_bar.show(Gen5TouchBar.Round.RETURN, _can_leave() and not order)
	_bar.checked = Gen5Shortcuts.has(state, Gen5Shortcuts.Kind.PARTY)
	if order:
		_order.append(_order_button(Entry.CONFIRM_BUTTON, ORDER_CORNERS[int(_can_leave())]))
		if _can_leave():
			_order.append(_order_button(Entry.CANCEL_BUTTON, ORDER_CORNERS[0]))


func _show_menu_buttons(on: bool) -> void: ## What only a page of the field menu has.
	_bar.show(Gen5TouchBar.Round.CHECK, on and Gen5Layout.family(data.id) == Gen5Layout.SECOND)
	_bar.show(Gen5TouchBar.Round.CLOSE, on)


func _order_button(entry: int, corner: Vector2i) -> Gen5Buttons:
	var out := Gen5Buttons.new(stage, data, MESSAGE_LAYER, [[texts[entry], entry, Gen5Buttons.INK, entry == Entry.CANCEL_BUTTON]], corner, ORDER_WIDE, true)
	out.lit = false
	return out


func sound(id: Variant) -> void:
	super(SOUNDS.get(StringName(id), id) if id is StringName or id is String else id)


func slide_sound(back: bool) -> StringName:
	return SLIDES[int(back)]


func step(pad: Gen4Pad) -> void:
	for button: Gen5Buttons in _order:
		button.pulse()
	super(pad)


func finish(answer: Dictionary = {}) -> void:
	Gen5Shortcuts.put(state, Gen5Shortcuts.Kind.PARTY, _bar.checked)
	super(answer)


func summary_page(options: Dictionary) -> Gen4Page:
	return Gen5SummaryPage.new(data, state, options.merged({"menu": mode == Mode.FIELD and not options.has("move")}))


func _summary_closed(answer: Dictionary) -> void:
	if answer.get("action") == &"closed":
		finish({"action": &"closed", "slot": -1})
	else:
		super(answer)


func _bag_to_give() -> Gen4Page:
	return Gen5BagPage.new(data, state, {"mode": Gen4BagRules.Mode.GIVE})


func met(changed: Dictionary) -> void:
	Gen5Dex.new(data.gen4_files(), state).take(changed)


# --- Messages -----------------------------------------------------------------------------------------------

func framed(area: Rect2i, _kind: Gen4Window.Frame) -> Gen4Window:
	var out: Gen5Window = Gen5Window.open(stage, data, MESSAGE_LAYER, area)
	out.fill(Gen4Font.PAPER)
	out.dress_up(data, Gen5Window.Edge.SYSTEM)
	return out


func say(text: String, then: Callable, waits: bool = true) -> void:
	_bar.visible = false
	super(text, then, waits)


func _open_printer(text: String) -> Gen4Printer:
	var out := Gen5Printer.new(_box, letters(), text)
	out.speed = clampi(int(state.options.get("text_speed", 1)), 0, 2)
	out.ticks = 2
	return out


func _still_heard(call: int) -> bool:
	return call == CALLS_WAITED[0] and playing(&"fanfare") or call == CALLS_WAITED[1] and [&"effect", &"fanfare", &"cry"].any(playing)


func _heed(call: int) -> void:
	if call == CALL_FANFARE:
		sounds.append({"kind": "fanfare", "id": fanfare})
	elif call == CALL_SOUND:
		sound(&"SEQ_SE_KON")
	elif call in CALLS_WAITED:
		_waits_for = call


func _wait(pad: Gen4Pad) -> void:
	if pad.touched:
		sound(press_sound)
		_then.call()
	else:
		super(pad)


func _open_answer(yes: Callable, no: Callable) -> void:
	var bank: PackedStringArray = data.gen4_text(HERE[int(Gen5Layout.family(data.id) == Gen5Layout.SECOND)])
	var first: int = YES[int(Gen5Layout.family(data.id) == Gen5Layout.SECOND)]
	_open_buttons([[bank[first], 1], [bank[first + 1], 0]], ANSWERS_CORNER, ANSWERS_WIDE)
	_now = _answer.bind(yes, no)


func _open_buttons(rows: Array, corner := Vector2i(32, 24), wide: int = Gen5Buttons.WIDE) -> void:
	close_menu()
	_choices_menu = Gen5Buttons.new(stage, data, MESSAGE_LAYER, rows, corner, wide)
	(panels as Gen5PartyPanels).still = true
	_bar.visible = false
	stage.veil(true)


func _step_menu(pad: Gen4Pad) -> int:
	var chosen: int = _choices_menu.step(pad)
	if _choices_menu.heard != &"":
		sound(_choices_menu.heard)
	return chosen


func close_menu() -> void:
	if _choices_menu != null:
		_choices_menu.close()
		_choices_menu = null
		(panels as Gen5PartyPanels).still = false
		stage.veil(false)


# --- Choosing a Pokémon -------------------------------------------------------------------------------------

func prompt() -> void:
	_bar.visible = true
	super()
	if mode == Mode.ENTER:
		close_box()


func _picked(pad: Gen4Pad) -> bool: ## By the pen, which the cursor follows, or by A.
	var slot: int = panels.touched(pad)
	if slot >= 0:
		move_cursor(slot)
		return true
	return pad.hit(PokeButton.A) or navigate(pad) and false


func _choose(pad: Gen4Pad) -> void:
	var button: Gen5TouchBar.Round = _bar.step(pad)
	if _bar.heard != &"":
		sound(_bar.heard)
	if button == Gen5TouchBar.Round.RETURN:
		_quit()
	elif button == Gen5TouchBar.Round.CLOSE:
		leave({"action": &"closed", "slot": -1})
	elif not _bar.pushing() and button == Gen5TouchBar.Round.NONE and not _order_pressed(pad) and _picked(pad):
		_press(panels.at)


func _order_pressed(pad: Gen4Pad) -> bool:
	for index: int in _order.size():
		if _order[index].touched(pad):
			move_cursor(CONFIRM + index)
			_press(CONFIRM + index)
			return true
	if not _order.is_empty() and _can_leave() and pad.hit(PokeButton.B):
		sound(CANCELLED)
		_quit()
		return true
	return false


func _press(slot: int) -> void:
	if slot < CONFIRM and mode in [Mode.USE, Mode.TEACH, Mode.GIVE, Mode.CHOOSE_NO_EGG] and bool(mon()["egg"]):
		sound(REFUSED)
	elif slot == CONFIRM:
		_confirm()
	else:
		sound(CANCELLED if slot == CANCEL else DECIDED)
		(_quit if slot == CANCEL else _pick).call()


func _next(from: int, way: int) -> int:
	var last: int = CONFIRM - 1 + _order.size()
	if from >= CONFIRM and way < 2:
		var alone: bool = from == last
		var least: int = mini(int(alone), party.size() - 1)
		return (UP_FROM_LAST if alone else UP_FROM_FIRST)[party.size() - 1] if way == 0 else least
	var at: int = from
	while true:
		var past: bool = at + LEADS[way] > last and way == 1 or at + LEADS[way] < 0
		at = last if past and _order.size() == 1 and from != last else posmod(at + LEADS[way], last + 1)
		if at >= CONFIRM or panels.has(at):
			return at
	return from


func move_cursor(slot: int) -> void:
	for index: int in _order.size():
		_order[index].lit = slot == CONFIRM + index
	panels.move_to(slot)


# --- The menu of a Pokémon ----------------------------------------------------------------------------------

func _open_choices(rows: Array, _from: int, _second: bool = false) -> void:
	var out: Array = []
	for row: Array in rows:
		var is_move: bool = int(row[1]) >= FIRST_FIELD_MOVE and int(row[1]) < FIRST_MOD
		out.append([row[0], row[1], Gen5Buttons.MOVE_INK if is_move else Gen5Buttons.INK, int(row[1]) == Entry.CANCEL])
	if not out.any(func(row: Array) -> bool: return row[3]):
		out.append([texts[Entry.CANCEL], Gen4List.CANCEL, Gen5Buttons.INK, true])
	_open_buttons(out)
	_now = _choose_action


func _open_sub_menu(question: int, entries: Array) -> void: ## An item can move to another Pokémon in the sequels.
	var orb: bool = int(mon()["item"]) == Gen4Mon.GRISEOUS_ORB and int(mon()["species"]) == Gen4Mon.GIRATINA
	if texts.size() > More.MOVE_ITEM and not orb:
		entries = entries.slice(0, -1) + [More.MOVE_MAIL if question == Entry.DO_WHAT_MAIL else More.MOVE_ITEM, Entry.CANCEL]
	super(question, entries)


func _act(chosen: int) -> void:
	if chosen not in [More.MOVE_ITEM, More.MOVE_MAIL]:
		super(chosen)
	elif int(mon()["item"]) == 0:
		close_menu()
		say(text(Gen4PartyItems.Entry.HOLDS_NOTHING, {0: mon()["nickname"]}), prompt)
	else:
		_pick_place(Entry.MOVE_WHERE, _choose_other.bind((_items as Gen5PartyItems).move_held))


func _enter() -> void: ## A twin is turned away at once.
	match _rules().fault((_entered + [panels.at]).map(func(slot: int) -> Dictionary: return party[slot])):
		Gen5Regulation.Fault.SAME_SPECIES: _turn_away(Entry.IDENTICAL)
		Gen5Regulation.Fault.SAME_ITEM: _turn_away(Entry.SAME_ITEMS)
		_: super()


func _turn_away(why: Entry) -> void:
	close_menu()
	sound(REFUSED)
	say(texts[why], prompt)


func _confirm() -> void:
	var fault: Gen5Regulation.Fault = _rules().fault(_entered.map(func(slot: int) -> Dictionary: return party[slot]))
	var least: int = int(how["least"])
	if _entered.size() < least:
		_turn_away(Entry.CHOOSE if least < 2 else Entry.TWO_NEEDED if least == 2 else Entry.THREE_NEEDED + least - 3)
	elif fault == Gen5Regulation.Fault.REQUIRED:
		_turn_away(SOMEONE_MISSING)
	else:
		how["check"] = func(_slots: Array) -> int: return Entry.TOO_HIGH if fault == Gen5Regulation.Fault.LEVEL_TOTAL else 0
		super()


func _rules() -> Gen5Regulation:
	return how["regulation"]


func pick_partner(then: Callable) -> void: ## For the Kyurem under the cursor.
	_pick_place(More.FUSE_WITH, _choose_other.bind(then))


func _choose_place(pad: Gen4Pad) -> void:
	_choose_other(pad, _start_slide)


func _choose_healed(pad: Gen4Pad) -> void:
	_choose_other(pad, _heal_with)


func _choose_other(pad: Gen4Pad, then: Callable) -> void:
	_show_menu_buttons(false)
	var button: Gen5TouchBar.Round = _bar.step(pad)
	if _bar.heard != &"":
		sound(_bar.heard)
	if button == Gen5TouchBar.Round.RETURN:
		_end_switch()
	elif not _bar.pushing() and _picked(pad):
		var itself: bool = panels.at == panels.switching and then == (_items as Gen5PartyItems).move_held
		sound(REFUSED if itself else DECIDED)
		if not itself:
			then.call()


func _start_slide() -> void:
	close_box()
	super()


func _pick_place(question: int, next: Callable) -> void:
	super(question, next)
	_bar.visible = true


func _end_switch() -> void:
	_show_menu_buttons(mode == Mode.FIELD)
	super()


func _hp_pace(slot: int) -> int: ## `PokemonListPlate_StartHpChange`: twice a step.
	return 2 * (absi(int(party[slot]["hp"]) - panels.hp[slot]) / HP_PARTS + 1)
