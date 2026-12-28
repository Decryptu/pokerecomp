class_name Gen4PartyPage
extends Gen4Page

## Sinnoh's party screen (`applications/party_menu`): the START menu's, and the one that asks for a Pokémon to use, teach or give something to. What
## an item does here is [Gen4PartyItems]'s, and how HeartGold's differs [Gen4HeartGoldPartyPage]'s.

## CHOOSE answers a Pokémon at once, CHOOSE_NO_EGG refuses an egg, STORE, EGG and CONTEST ask first, and ENTER has some put in an order.
enum Mode { FIELD, USE, TEACH, GIVE, CHOOSE, CHOOSE_NO_EGG, STORE, EGG, ENTER, CONTEST, CAPSULE }
enum Entry {
	CONFIRM_BUTTON = 0, CANCEL_BUTTON = 1, CHOOSE = 29, MOVE_WHERE, GIVE_WHICH, USE_ON, TEACH_WHICH, CHOOSE_AND_CONFIRM, USE_ON_WHICH = 36, DO_WHAT, DO_WHAT_ITEM, DO_WHAT_MAIL, SET_BALL = 42,
	BADGE_NEEDED = 76, NO_MORE_THAN_TWO = 100, SURFING = 102, NOT_HERE = 104, NO_EFFECT, TWO_NEEDED = 107, THREE_NEEDED = 119, NO_MORE_THAN_ONE = 123, NO_MORE_THAN_THREE,
	CAPSULE_SET = 129, TWO_CAPSULES, NOT_ON_THAT, NOT_ENOUGH_HP = 138, SWITCH = 145, SUMMARY, ITEM, MAIL, READ, TAKE_MAIL, STORE, CANCEL, ENTER = 154, NO_ENTRY, FIELD_MOVE = 156, GIVE = 160, TAKE, SET = 166,
	NOT_ENTERED = 167, BANNED, FIRST, ABLE = 180, NOT_ABLE, IDENTICAL, SAME_ITEMS, TOO_HIGH, DETACHES = 195, WITH_SOMEONE, CHOOSE_EGG, DO_WHAT_EGG, CONFIRM = 200, SAME_KIND, IN_COSTUME = 204, LEGENDS, SOUL_DEW, ## The last three are HeartGold's alone.
} ## Of the message bank; the choices of the menus are their own values.
const BANKS: Dictionary = {&"diamond": 402, &"platinum": 453}
const FIELD_MOVES: Array[int] = [15, 19, 57, 70, 432, 249, 127, 431, 148, 100, 91, 230, 448, 208, 135] ## `sFieldMoves`, in the order of the field's own table.
const HEALERS: Array[int] = [208, 135] ## Milk Drink and Softboiled, which are used right here.
const FIRST_MOD: int = 2000 ## Values of the rows mods add, by [member _mod_rows].
const FIRST_FIELD_MOVE: int = 1000 ## Values of a menu's field moves, their number added.
const REFUSALS: Array[int] = [0, Entry.NOT_HERE, Entry.BADGE_NEEDED, Entry.WITH_SOMEONE, Entry.SURFING, Entry.IN_COSTUME] ## By what the field answers for a move.
const CONFIRM: int = 6 ## Places of the cursor after the six Pokémon.
const CANCEL: int = 7
const NEIGHBOURS: Array = [[7, 2, 7, 1], [7, 3, 0, 2], [0, 4, 1, 3], [1, 5, 2, 4], [2, 7, 3, 5], [3, 7, 4, 7], [], [5, 1, 5, 0]] ## Up, down, left and right of each.
const ORDER_NEIGHBOURS: Array = [[7, 2, 7, 1], [7, 3, 0, 2], [0, 4, 1, 3], [1, 5, 2, 4], [2, 6, 3, 5], [3, 6, 4, 6], [5, 7, 5, 7], [6, 1, 6, 0]]
const EGG_NEIGHBOURS: Array = [[5, 2, 5, 1], [5, 3, 0, 2], [0, 4, 1, 3], [1, 5, 2, 4], [2, 0, 3, 5], [3, 0, 4, 0], [], []]
const MULTI_NEIGHBOURS: Array = [[4, 2, 1, 1], [7, 3, 0, 0], [0, 4, 3, 3], [1, 5, 2, 2], [2, 0, 5, 5], [3, 7, 4, 4], [], [5, 1, 7, 7]]
const DOWN_FROM_EXIT: Array = [[0, 2, 4, 1, 3, 5], [1, 3, 5, 0, 2, 4]] ## By the column the cursor came from.
const UP_FROM_EXIT: Array = [[4, 2, 0, 5, 3, 1], [5, 3, 1, 4, 2, 0]]
const WAYS: Array[int] = [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]
const EXIT_SPOT := Vector2i(232, 184)
const EXIT_LIFT := Vector2i(0, 8) ## The lone cancel button is that much higher than under a confirm button.
const CONFIRM_SPOT := Vector2i(232, 168)
const EXIT_WINDOWS: Array[Rect2i] = [Rect2i(25, 20, 7, 2), Rect2i(26, 22, 5, 2), Rect2i(26, 21, 5, 2)] ## Confirm, cancel under it, cancel alone.
const MESSAGE_LAYER: int = 0
const SHORT := Rect2i(2, 21, 20, 2)
const MEDIUM := Rect2i(2, 19, 13, 4)
const LONG := Rect2i(2, 19, 27, 4)
const MENU := Rect2i(19, 23, 12, 0) ## Grows upwards.
const SUB_MENU_TOP: int = 17
const MOVES_TOP: int = 15 ## The list of moves keeps four rows.
const LOOPS_FROM: int = 4
const YES_NO := Vector2i(23, 13)
const YES_NO_WIDE: int = 7
const SLIDE_STEPS: int = 16
const REFUSED: StringName = &"SEQ_SE_DP_CUSTOM06"
const CHOSEN: StringName = &"SEQ_SE_DP_SELECT"
const HEALED: StringName = &"SEQ_SE_DP_KAIFUKU"
const POOF: int = 3 ## The texts' own `{WAIT n}` calls (`TextPrinter_HandleSound`).
const FANFARE: int = 4
const PRESSES: Array[int] = [PokeButton.A, PokeButton.B]
const ASKING: Array[Mode] = [Mode.FIELD, Mode.STORE, Mode.EGG, Mode.ENTER, Mode.CONTEST, Mode.CAPSULE] ## A menu opens on the Pokémon chosen.

var state: Gen4State
var how: Dictionary = {} ## `mode`, `at`, `list` in place of the party, `item`, `move`, `closed` when it cannot be left, `least`, `most`, `level`, `allowed` (a Pokémon to bool), `check` (the slots entered to the [enum Entry] that refuses them, or 0), `field_move` (a move to one of [constant REFUSALS]), `location`, `day`, `with_partner`.
var mode: Mode = Mode.FIELD
var party: Array
var stage: Gen4Surface ## The screen the Pokémon are on.
var panels: Gen4PartyPanels
var texts: PackedStringArray ## By [enum Entry].
var field_moves: Array[int] = FIELD_MOVES
var fanfare: StringName = &"SEQ_FANFA1" ## A new level's, or a new move's.
var most_choices: int = 11 ## Rows its menu has room for.
var short_box := SHORT ## Where a prompt, a question beside a menu, and a text stand.
var medium_box := MEDIUM
var long_box := LONG
var slide_steps: int = SLIDE_STEPS
var text_spot := Vector2i.ZERO ## In a box.
var press_sound: StringName = CHOSEN
var _items: Gen4PartyItems
var _mod_rows: Array = [] ## [method Gen2ModHost.party_member_entries], of the one asked about.
var _entered: Array[int] = [] ## Slots, in the order they were put in.
var _before: int = 0 ## The slot the cursor was on last.
var _exits: Array[Gen4Sprite] = [null, null] ## The buttons of [constant CONFIRM] and [constant CANCEL].
var _box: Gen4Window
var _menu: Gen4Menu
var _printer: Gen4Printer
var _now := Callable() ## What a step is given to.
var _then := Callable()
var _waits_for: int = 0 ## One of [constant Gen4Talk.CALL_WAITS].
var _clock: int = 0
var _amount: int = 0
var _healer: int = 0 ## The move.


static func for_game(game_data: GameData, game_state: Gen4State, options: Dictionary = {}) -> Gen4PartyPage:
	if Gen4Layout.family(game_data.id) == &"heartgold":
		return Gen4HeartGoldPartyPage.new(game_data, game_state, options)
	return Gen4PartyPage.new(game_data, game_state, options)


func _init(game_data: GameData, game_state: Gen4State, options: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	how = options
	mode = how.get("mode", Mode.FIELD)
	party = how.get("list", state.party)
	_set_up()
	_items = _open_items()
	_open_exits()
	for slot: int in party.size():
		panels.comment(slot, _comment(slot))
	if mode in [Mode.USE, Mode.TEACH, Mode.GIVE, Mode.CHOOSE_NO_EGG]:
		panels.hide_buttons()
	panels.move_to(clampi(int(how.get("at", 0)), 0, maxi(party.size() - 1, 0)))
	prompt()
	_appear()


func _set_up() -> void: ## What is the region's own.
	stage = top
	texts = data.gen4_text(BANKS[Gen4Layout.family(data.id)])
	panels = Gen4PartyPanels.new(self, party, bool(how.get("with_partner", false)))


func _open_items() -> Gen4PartyItems:
	return Gen4PartyItems.new(self)


func letters(kind: int = Gen4Font.SYSTEM) -> Gen4Font:
	return Gen4Font.of(data, kind)


func _appear() -> void:
	bottom.brightness = DARK
	fade(DARK, 0, 6, 1, fade.bind(DARK, 0, 6, 1, _started, [bottom] as Array[Gen4Surface]), [top] as Array[Gen4Surface])


func _come_back() -> void: ## From a page that was over this one.
	fade(DARK, 0)


func _go_dark(then: Callable) -> void:
	fade(0, DARK, 6, 1, then)


func _started() -> void:
	if how.has("letter"):
		_items.hold_letter()
		return
	if mode == Mode.USE and _items.revives_all():
		_items.revive_next(0)


func _open_exits() -> void:
	var cells: Gen4Cells = Gen4Cells.open(files, Gen4PartyPanels.ARCHIVE, Gen4PartyPanels.Member.EXIT + 2, Gen4PartyPanels.Member.EXIT + 1, Gen4PartyPanels.Member.EXIT)
	var order: bool = mode == Mode.ENTER
	_exits[0] = stage.sprite(cells, 2, CONFIRM_SPOT, 2)
	_exits[0].visible = order
	_exits[1] = stage.sprite(cells, 2 if order else 0, EXIT_SPOT - (Vector2i.ZERO if order else EXIT_LIFT), 2)
	_exits[1].visible = _can_leave()
	if order:
		_label(EXIT_WINDOWS[0], Entry.CONFIRM_BUTTON)
	if _can_leave():
		_label(EXIT_WINDOWS[1 if order else 2], Entry.CANCEL_BUTTON)


func _label(area: Rect2i, entry: int) -> void:
	var window: Gen4Window = stage.window(Gen4PartyPanels.TEXT_LAYER, area, 0)
	window.colours(Gen4PartyPanels.INK.x, Gen4PartyPanels.INK.y, 0)
	window.write_centred(letters(), texts[entry])


func _can_leave() -> bool:
	return mode != Mode.EGG and not bool(how.get("closed", false))


func mon() -> Dictionary: ## The one the cursor is on.
	return party[panels.at]


func step(pad: Gen4Pad) -> void:
	panels.step()
	for surface: Gen4Surface in [top, bottom]:
		surface.step_sprites()
	if not fading() and _now.is_valid():
		_now.call(pad)


# --- Messages -----------------------------------------------------------------------------------------------

func framed(area: Rect2i, kind: Gen4Window.Frame) -> Gen4Window:
	var out: Gen4Window = text_window(stage, MESSAGE_LAYER, area)
	out.fill(Gen4Font.PAPER)
	out.frame(data, kind, int(state.options.get("frame", 0)))
	out.palette.put(Gen4Font.battle_colours(data))
	return out


func note(text: String, area: Rect2i = short_box) -> void: ## A question or a prompt, whole at once.
	close_box()
	_box = framed(area, Gen4Window.Frame.MESSAGE)
	_box.write(letters(Gen4Font.MESSAGE), text, text_spot.x, text_spot.y)


func say(text: String, then: Callable, waits: bool = true) -> void: ## [param then] follows the text, and with [param waits] a press.
	note("", long_box)
	panels.rest(true)
	_then = then
	_printer = _open_printer(text)
	_now = _print.bind(waits)


func _open_printer(text: String) -> Gen4Printer:
	var out := Gen4Printer.new(_box, letters(Gen4Font.MESSAGE), text)
	out.speed = Gen4Printer.SPEEDS[clampi(int(state.options.get("text_speed", 1)), 0, 2)]
	return out


func _print(pad: Gen4Pad, waits: bool) -> void:
	if _still_heard(_waits_for):
		return
	_waits_for = 0
	_printer.step(pad)
	if _printer.pressed:
		sound(press_sound)
	_heed(_printer.call)
	if not _printer.done or _waits_for > 0:
		return
	if waits:
		_now = _wait
	else:
		_then.call()


func _still_heard(call: int) -> bool: ## What a text stopped for.
	return Gen4Talk.CALL_WAITS.has(call) and playing(Gen4Talk.CALL_WAITS[call])


func _heed(call: int) -> void: ## A text's own `{WAIT n}`.
	if call == POOF:
		sound(&"SEQ_SE_DP_KON")
	elif call == FANFARE:
		sounds.append({"kind": "fanfare", "id": fanfare})
	elif call > 0:
		_waits_for = call


func run(step_by: Callable) -> void: ## [param step_by] is given the pad on each step, until something is said or asked.
	_now = step_by


func wait_press(then: Callable) -> void:
	_then = then
	_now = _wait


func _wait(pad: Gen4Pad) -> void:
	if PRESSES.any(pad.hit):
		sound(press_sound)
		_then.call()


func ask(text: String, yes: Callable, no: Callable) -> void:
	say(text, _open_answer.bind(yes, no), false)


func _open_answer(yes: Callable, no: Callable) -> void:
	_menu = Gen4Menu.yes_no(stage, data, MESSAGE_LAYER, YES_NO, YES_NO_WIDE)
	_menu.colour_from(stage, 0)
	_now = _answer.bind(yes, no)


func _answer(pad: Gen4Pad, yes: Callable, no: Callable) -> void:
	var chosen: int = _step_menu(pad)
	if chosen != Gen4Menu.NOTHING:
		close_menu()
		(yes if chosen == 1 else no).call()


func close_box() -> void:
	if is_instance_valid(_box):
		_box.get_parent().remove_child(_box)
		_box.free()


func close_menu() -> void:
	if _menu != null:
		_menu.close()
		_menu = null


func _bag_to_give() -> Gen4Page:
	return Gen4BagPage.for_game(data, state, {"mode": Gen4BagPage.Mode.GIVE})


func met(changed: Dictionary) -> void: ## In a form that the Pokédex may not know yet.
	Gen4PokedexRecords.meet(data, state, changed)


static func rearranged(bank: PackedStringArray, runs: Array[Vector3i]) -> PackedStringArray: ## Another region's texts where [enum Entry] and [enum Gen4PartyItems.Entry]
	## look for them, from the first and the last of these entries, and where the first is there.
	var out := PackedStringArray()
	for each: Vector3i in runs:
		out.resize(maxi(maxi(out.size(), each.y + 1), Entry.SOUL_DEW + 1))
		for entry: int in range(each.x, each.y + 1):
			out[entry] = bank[each.z + entry - each.x]
	return out


func text(entry: int, values: Dictionary = {}) -> String:
	return Gen4Text.filled(texts[entry], values)


# --- Choosing a Pokémon -------------------------------------------------------------------------------------

func prompt() -> void: ## Back to the six, the cursor free.
	close_menu()
	panels.rest(false)
	note(texts[{
		Mode.USE: Entry.USE_ON, Mode.TEACH: Entry.TEACH_WHICH, Mode.GIVE: Entry.GIVE_WHICH, Mode.EGG: Entry.CHOOSE_EGG,
		Mode.ENTER: Entry.CHOOSE_AND_CONFIRM, Mode.CAPSULE: Entry.CHOOSE_AND_CONFIRM,
	}.get(mode, Entry.CHOOSE)])
	_now = _choose


func _choose(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.A):
		_press(panels.at)
	elif pad.hit(PokeButton.B):
		if _can_leave():
			sound(CHOSEN)
			_quit()
	elif not navigate(pad):
		_touch(pad, _set_capsule if mode == Mode.CAPSULE else open_summary if mode in ASKING else _pick)


func _press(slot: int) -> void:
	if slot == CONFIRM:
		_confirm()
	elif slot == CANCEL:
		sound(CHOSEN)
		if _can_leave():
			_quit()
	elif mode in [Mode.USE, Mode.TEACH, Mode.CHOOSE_NO_EGG, Mode.CAPSULE] and bool(mon()["egg"]):
		sound(REFUSED)
	else:
		sound(CHOSEN)
		_pick()


func _quit() -> void:
	leave({"action": &"none", "slot": -1})


func _pick() -> void:
	match mode:
		Mode.USE:
			_items.use()
		Mode.TEACH:
			_items.teach()
		Mode.GIVE:
			_items.give(int(how["item"]))
		Mode.CHOOSE when bool(how.get("detaches", false)):
			_hand_over()
		Mode.CHOOSE, Mode.CHOOSE_NO_EGG:
			leave({"action": &"chosen", "slot": panels.at})
		_:
			_open_menu()


func navigate(pad: Gen4Pad) -> bool: ## `PartyMenu_TryHandleDirectionPadInput`: whether a direction was pressed.
	for way: int in WAYS.size():
		if pad.again(WAYS[way]):
			var next: int = _next(panels.at, way)
			if next != panels.at:
				_before = panels.at if panels.at < CONFIRM else _before
				move_cursor(next)
				sound(CHOSEN)
			return true
	return false


func _table() -> Array:
	return MULTI_NEIGHBOURS if panels.multi else ORDER_NEIGHBOURS if mode == Mode.ENTER else EGG_NEIGHBOURS if mode == Mode.EGG else NEIGHBOURS


func _next(from: int, way: int) -> int:
	var table: Array = _table()
	if way == 1 and from == CANCEL or way == 0 and from == (CONFIRM if mode == Mode.ENTER else CANCEL):
		var found: Array = ((DOWN_FROM_EXIT if way == 1 else UP_FROM_EXIT)[_before & 1] as Array).filter(panels.has)
		return found[0] if not found.is_empty() else from
	var at: int = from
	while true:
		at = table[at][way]
		if at >= CONFIRM or panels.has(at) or at == from:
			break
	return at


func move_cursor(slot: int) -> void:
	for button: int in 2:
		_exits[button].play(_exits[button].sequence & 2 | (1 if slot == CONFIRM + button else 0))
	if panels.has(panels.at):
		panels.button(panels.at)
	panels.move_to(slot)


func _touch(pad: Gen4Pad, then: Callable) -> void:
	var slot: int = panels.touched(pad)
	if slot < 0:
		return
	_before = panels.at if panels.at < CONFIRM else _before
	move_cursor(slot)
	sound(&"SEQ_SE_DP_BUTTON9")
	panels.ripple(slot)
	panels.button(slot, 2)
	_now = _push.bind(then)


func _push(_pad: Gen4Pad, then: Callable) -> void:
	panels.button(panels.at, 1)
	then.call()


# --- The menu of a Pokémon ----------------------------------------------------------------------------------

func _open_menu() -> void:
	note(texts[Entry.SET_BALL] if mode == Mode.CAPSULE else texts[Entry.DO_WHAT_EGG] if mode == Mode.EGG and bool(mon()["egg"]) else text(Entry.DO_WHAT, {0: mon()["nickname"]}), medium_box)
	var rows: Array = []
	for entry: int in _choices():
		rows.append([_choice_text(entry), entry])
	_open_choices(rows, MENU.end.y - rows.size() * 2)


func _choices() -> Array:
	var egg: bool = bool(mon()["egg"])
	match mode:
		Mode.STORE:
			return [Entry.SUMMARY, Entry.CANCEL] if egg else [Entry.STORE, Entry.SUMMARY, Entry.CANCEL]
		Mode.EGG:
			return [Entry.SUMMARY, Entry.CONFIRM, Entry.CANCEL] if egg else [Entry.SUMMARY, Entry.CANCEL]
		Mode.ENTER:
			return ([Entry.NO_ENTRY] if panels.at in _entered else [Entry.ENTER] if _allowed(panels.at) else []) + [Entry.SUMMARY, Entry.CANCEL]
		Mode.CONTEST:
			return ([Entry.ENTER] if _allowed(panels.at) else []) + [Entry.SUMMARY, Entry.CANCEL]
		Mode.CAPSULE:
			return [Entry.SET, Entry.CANCEL]
	if egg:
		return [Entry.SUMMARY, Entry.SWITCH, Entry.CANCEL]
	var moves: Array = (mon()["moves"] as Array).filter(func(move: Variant) -> bool: return int(move) in field_moves)
	var holds_mail: bool = Gen4Bag.is_mail(data, int(mon()["item"]))
	var rows: Array = [Entry.SUMMARY] + moves.map(func(move: Variant) -> int: return FIRST_FIELD_MOVE + int(move)) + [Entry.SWITCH, Entry.MAIL if holds_mail else Entry.ITEM]
	_mod_rows = Gen2ModHost.instance().party_member_entries(panels.at + 1).slice(0, most_choices - rows.size() - 1) if mode == Mode.FIELD and Gen2ModHost.instance() != null else []
	return rows + range(FIRST_MOD, FIRST_MOD + _mod_rows.size()) + [Entry.CANCEL]


func _choice_text(entry: int) -> String:
	if entry < FIRST_FIELD_MOVE:
		return texts[entry]
	if entry >= FIRST_MOD:
		return String(_mod_rows[entry - FIRST_MOD]["label"])
	return text(Entry.FIELD_MOVE, {0: data.move(entry - FIRST_FIELD_MOVE)["name"]})


func _open_choices(rows: Array, from: int, _second: bool = false) -> void: ## [param _second] for a menu that follows another.
	close_menu()
	panels.rest(true)
	_menu = Gen4Menu.open(stage, data, MESSAGE_LAYER, rows, Vector2i(MENU.position.x, from), MENU.size.x)
	_menu.colour_from(stage, 0)
	_menu.text_x = 8
	_menu.loop = rows.size() >= LOOPS_FROM
	_menu.draw()
	_now = _choose_action


func _step_menu(pad: Gen4Pad) -> int:
	var chosen: int = _menu.step(pad)
	if _menu.heard:
		sound(CHOSEN)
	return chosen


func _choose_action(pad: Gen4Pad) -> void:
	var chosen: int = _step_menu(pad)
	if chosen != Gen4Menu.NOTHING:
		_act(chosen)


func _act(chosen: int) -> void: ## By [enum Entry], or a move's or a mod's value.
	if chosen >= FIRST_MOD:
		(_mod_rows[chosen - FIRST_MOD]["handler"] as Callable).call(panels.at + 1)
		prompt()
		return
	if chosen >= FIRST_FIELD_MOVE:
		_use_field_move(chosen - FIRST_FIELD_MOVE)
		return
	match chosen:
		Entry.SUMMARY:
			open_summary()
		Entry.SWITCH:
			_pick_place(Entry.MOVE_WHERE, _choose_place)
		Entry.ITEM:
			_open_sub_menu(Entry.DO_WHAT_ITEM, [Entry.GIVE, Entry.TAKE, Entry.CANCEL])
		Entry.MAIL:
			_open_sub_menu(Entry.DO_WHAT_MAIL, [Entry.READ, Entry.TAKE_MAIL, Entry.CANCEL])
		Entry.GIVE:
			leave_to(_bag_to_give, _given)
		Entry.TAKE:
			close_menu()
			_items.take()
		Entry.TAKE_MAIL:
			close_menu()
			_items.take_mail()
		Entry.READ:
			leave({"action": &"read_mail", "slot": panels.at})
		Entry.SET:
			_set_capsule()
		Entry.STORE:
			_hand_over()
		Entry.CONFIRM:
			leave({"action": &"chosen", "slot": panels.at})
		Entry.ENTER when mode == Mode.CONTEST:
			leave({"action": &"chosen", "slot": panels.at})
		Entry.ENTER:
			_enter()
		Entry.NO_ENTRY:
			_entered.erase(panels.at)
			_show_order()
			prompt()
		_:
			prompt()
			note(texts[Entry.CHOOSE])


func _set_capsule() -> void: ## `PartyMenu_SetBallCapsule`: whoever opened the page says which one it is.
	close_menu()
	if bool(mon()["egg"]):
		sound(REFUSED)
		_now = _choose
		return
	var free: bool = int(mon()["capsule"]) == 0
	if free:
		panels.wear_capsule(panels.at)
	say(texts[Entry.CAPSULE_SET if free else Entry.TWO_CAPSULES], leave.bind({"action": &"chosen", "slot": panels.at} if free else {"action": &"none", "slot": -1}))


func _hand_over() -> void: ## `CheckForItemApplication`: a Pokémon that goes away keeps no capsule.
	close_menu()
	var gone: Callable = leave.bind({"action": &"chosen", "slot": panels.at})
	if int(mon()["capsule"]) == 0:
		gone.call()
		return
	ask(texts[Entry.DETACHES], func() -> void:
		mon().merge({"capsule": 0, "seals": []}, true)
		gone.call(), prompt)


func _open_sub_menu(question: int, entries: Array) -> void:
	note(text(question, {0: mon()["nickname"]}), medium_box)
	_open_choices(entries.map(func(entry: int) -> Array: return [texts[entry], entry]), SUB_MENU_TOP, true)


func choose_move(question: int, then: Callable) -> void: ## One of the Pokémon's, whose slot [param then] is given, or -1.
	note(texts[question], medium_box)
	var rows: Array = []
	for slot: int in (mon()["moves"] as Array).size():
		rows.append([data.move(int(mon()["moves"][slot]))["name"], slot])
	_open_choices(rows, MOVES_TOP, true)
	_now = _pick_move.bind(then)


func _pick_move(pad: Gen4Pad, then: Callable) -> void:
	var chosen: int = _step_menu(pad)
	if chosen != Gen4Menu.NOTHING:
		close_menu()
		then.call(chosen)


func leave_to(page: Callable, then: Callable) -> void: ## Another screen over this one, dark in between; [param then] has its result.
	_go_dark(func() -> void: open(page.call(), func(answer: Dictionary) -> void:
		_come_back()
		then.call(answer)))


func summary_page(options: Dictionary) -> Gen4Page:
	return Gen4SummaryPage.open_for(data, state, options)


func open_summary() -> void:
	leave_to(summary_page.bind({"list": party, "at": panels.at}), _summary_closed)


func _summary_closed(answer: Dictionary) -> void:
	for slot: int in party.size():
		panels.draw(slot)
	move_cursor(int(answer.get("at", panels.at)))
	prompt()


func _given(answer: Dictionary) -> void:
	if int(answer.get("item", 0)) == 0:
		prompt()
	else:
		close_menu()
		_items.give(int(answer["item"]))


func _use_field_move(move: int) -> void:
	if move in HEALERS:
		_amount = Gen4Mon.max_hp(mon()) / 5
		_healer = move
		if int(mon()["hp"]) <= _amount:
			close_menu()
			say(texts[Entry.NOT_ENOUGH_HP], prompt)
		else:
			_pick_place(Entry.USE_ON_WHICH, _choose_healed)
		return
	var refusal: int = int((how["field_move"] as Callable).call(move)) if how.has("field_move") else 1
	if refusal == 0:
		leave({"action": &"move", "slot": panels.at, "move": move})
	else:
		close_menu()
		say(texts[REFUSALS[refusal]], prompt)


# --- Switching two, and healing one with another's HP --------------------------------------------------------

func _pick_place(question: int, next: Callable) -> void:
	close_menu()
	panels.rest(false)
	panels.start_switch(panels.at)
	note(texts[question])
	_now = next


func _end_switch() -> void:
	panels.start_switch(-1)
	prompt()


func _choose_place(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.A):
		sound(CHOSEN)
		_start_slide()
	elif pad.hit(PokeButton.B):
		sound(CHOSEN)
		_end_switch()
	elif not navigate(pad):
		_touch(pad, _start_slide)


func _start_slide() -> void:
	if panels.at >= CONFIRM or panels.at == panels.switching:
		_end_switch()
		return
	_clock = 0
	panels.hold([panels.at, panels.switching])
	_now = _slide


func _slide(_pad: Gen4Pad) -> void: ## `PartyMenu_DoSwitch`: both off their own side, and back with their places exchanged.
	if _clock % (slide_steps + 1) == 0:
		sound(slide_sound(_clock > 0))
		if _clock > 0:
			var moved: Dictionary = party[panels.at]
			party[panels.at] = party[panels.switching]
			party[panels.switching] = moved
			for slot: int in [panels.at, panels.switching]:
				panels.draw(slot)
	_clock += 1
	var out: int = _clock if _clock <= slide_steps else 2 * slide_steps + 1 - _clock
	for slot: int in [panels.at, panels.switching]:
		panels.slide(slot, out * Gen4Surface.SIZE.x / 2 / slide_steps)
	if out == 0:
		panels.hold([])
		_end_switch()


func slide_sound(_back: bool) -> StringName:
	return &"SEQ_SE_DP_POKELIST_001"


func _choose_healed(pad: Gen4Pad) -> void: ## `PartyMenu_UseHPTransferFieldMove`.
	if pad.hit(PokeButton.B):
		sound(CHOSEN)
		_end_switch()
	elif pad.hit(PokeButton.A):
		_heal_with()
	elif not navigate(pad):
		_touch(pad, _heal_with)


func _heal_with() -> void:
	_now = _choose_healed
	if panels.at >= CONFIRM:
		sound(CHOSEN)
		_end_switch()
		return
	var hurt: int = Gen4Mon.max_hp(mon()) - int(mon()["hp"])
	if bool(mon()["egg"]):
		sound(REFUSED)
	elif panels.at == panels.switching or int(mon()["hp"]) == 0 or hurt == 0:
		sound(CHOSEN)
		say(texts[Entry.NOT_ON_THAT], _pick_healed_again)
	else:
		panels.rest(true)
		_amount = mini(_amount, hurt)
		var giver: Dictionary = party[panels.switching]
		giver["hp"] = int(giver["hp"]) - _amount
		sound(HEALED)
		move_hp(panels.switching, _receive)


func _pick_healed_again() -> void:
	panels.rest(false)
	note(texts[Entry.USE_ON_WHICH])
	_now = _choose_healed


func _receive() -> void:
	mon()["hp"] = int(mon()["hp"]) + _amount
	sound(HEALED)
	move_hp(panels.at, func() -> void:
		Gen4Journal.note(state, Gen4Journal.Place.MILK_DRINK if _healer == HEALERS[0] else Gen4Journal.Place.SOFTBOILED)
		say(text(Gen4PartyItems.Entry.HP_RESTORED, {0: mon()["nickname"], 1: str(_amount)}), _end_switch))


func move_hp(slot: int, then: Callable) -> void: ## The bar goes to the Pokémon's HP, one a step.
	_now = _move_hp.bind(slot, then)


func _move_hp(_pad: Gen4Pad, slot: int, then: Callable) -> void:
	panels.hp[slot] = move_toward(panels.hp[slot], int(party[slot]["hp"]), _hp_pace(slot))
	panels.write(slot)
	if panels.hp[slot] == int(party[slot]["hp"]):
		panels.recolour(slot)
		then.call()


func _hp_pace(_slot: int) -> int:
	return 1


# --- Putting some in an order -------------------------------------------------------------------------------

func _allowed(slot: int) -> bool:
	var candidate: Dictionary = party[slot]
	if bool(candidate["egg"]) or int(candidate["level"]) > int(how.get("level", Gen4Mon.MAX_LEVEL)):
		return false
	return not how.has("allowed") or bool((how["allowed"] as Callable).call(candidate))


func _comment(slot: int) -> String:
	if mode == Mode.ENTER:
		if slot in _entered:
			return texts[Entry.FIRST + _entered.find(slot)]
		return texts[Entry.NOT_ENTERED if _allowed(slot) else Entry.BANNED]
	if mode == Mode.CONTEST:
		return texts[Entry.ABLE if _allowed(slot) else Entry.NOT_ABLE]
	return _items.comment(party[slot])


func _show_order() -> void:
	for slot: int in party.size():
		panels.comment(slot, _comment(slot))


func _enter() -> void:
	var most: int = int(how.get("most", party.size()))
	close_menu()
	if _entered.size() == most:
		say(texts[Entry.NO_MORE_THAN_ONE if most == 1 else Entry.NO_MORE_THAN_TWO if most == 2 else Entry.NO_MORE_THAN_THREE + most - 3], prompt)
		return
	_entered.append(panels.at)
	_show_order()
	if _entered.size() == most:
		move_cursor(CONFIRM)
	prompt()


func _confirm() -> void:
	var refusal: int = 0
	if _entered.size() < int(how.get("least", 1)):
		var most: int = int(how.get("most", party.size()))
		refusal = Entry.CHOOSE if most < 2 else Entry.TWO_NEEDED if most == 2 else Entry.THREE_NEEDED + most - 3
	elif how.has("check"):
		refusal = int((how["check"] as Callable).call(_entered))
	if refusal == 0:
		sound(CHOSEN)
		leave({"action": &"entered", "slots": _entered.duplicate(), "slot": _entered[0]})
	else:
		sound(REFUSED)
		say(Gen4Text.filled(texts[refusal], {0: str(how.get("limit", 0))}), prompt)
