class_name Gen4SealsPage
extends Gen4Page

## The Ball Capsules of the PC (`applications/capsule_menu`): which of the twelve a Pokémon's ball has, and what seals
## are on each. HeartGold's is [Gen4HeartGoldSealsPage].

signal stepped ## Ends a step, for what is written as a coroutine.
signal decided(what: int) ## By the player, while one waits for it.

enum Entry { EDIT, QUIT, SET, REMOVE, SHIFT, CHOOSE = 7, DO_WHAT, REMOVED, SWITCH_WITH, SWITCHED, FINISHED, CONFIRMING, DISCARD, NO_ROOM, NONE_LEFT, EXIT }
const BANKS: Dictionary = {&"diamond": 8, &"platinum": 8, &"heartgold": 11}
const BOX := Rect2i(2, 21, 27, 2)
const MESSAGE_LAYER: int = 1
const MENU := Rect2i(21, 11, 9, 8)
const MENU_X: int = 8
const QUESTION := Rect2i(2, 1, 27, 4)
const YES_NO_AT := Vector2i(25, 6)
const YES_NO_TILE: int = 1
const YES_NO_ROW: int = 5
const CHANGED: int = 6 ## `TRAINER_SCORE_EVENT_UNK_06`
const BLEND: int = 2 ## Sixteenths a step.
const CHOSEN: StringName = &"SEQ_SE_DP_SELECT"
const DECIDED: StringName = &"SEQ_SE_DP_DECIDE"
const PRESSED: StringName = &"SEQ_SE_DP_BUTTON9"
const DONE: StringName = &"SEQ_SE_DP_PIRORIRO"

var state: Gen4State
var index: int = 0
var view: Gen4SealsView
var desk: Gen4SealsDesk
var texts: PackedStringArray
var _party_how: Dictionary
var _second: int = 0 ## The capsule to change places with.
var _changed: bool = false ## The seals were, and their places are not in order yet.
var _box: Gen4Window
var _told: String = ""
var _menu: Gen4Menu
var _throw: Gen4SealsThrow
var _yes_no: RefCounted
var _now: Callable = _choose


static func for_game(game_data: GameData, game_state: Gen4State, party_how: Dictionary = {}) -> Gen4SealsPage:
	if Gen4Layout.family(game_data.id) == &"heartgold":
		return Gen4HeartGoldSealsPage.new(game_data, game_state, party_how)
	return Gen4SealsPage.new(game_data, game_state, party_how)


func _init(game_data: GameData, game_state: Gen4State, party_how: Dictionary = {}) -> void: ## [param party_how] is what a party page has to know of the field.
	super(game_data)
	state = game_state
	_party_how = party_how
	texts = data.gen4_text(BANKS[Gen4Layout.family(data.id)])
	view = Gen4SealsView.new(self, state, index)
	desk = Gen4SealsDesk.new(self, state, view, texts)
	desk.told = func(what: Variant) -> void: tell(what if what is String else texts[what])
	view.point(index)
	view.worn.wear(Gen4Seals.capsules(state)[index], -Gen4SealsView.ASIDE)
	_open_boxes()
	prompt(Entry.CHOOSE)
	fade(DARK, 0)


func _open_boxes() -> void:
	_box = framed(top, BOX)


func framed(screen: Gen4Surface, area: Rect2i) -> Gen4Window:
	var out: Gen4Window = text_window(screen, MESSAGE_LAYER if screen == top else 0, area)
	out.palette.put(Gen4Font.battle_colours(data))
	out.fill(Gen4Font.PAPER)
	out.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	return out


func step(pad: Gen4Pad) -> void:
	stepped.emit()
	if not fading() and _now.is_valid():
		_now.call(pad)
	var thrown: Gen4SealsThrow = _throw # Which may end on this step.
	if thrown != null:
		thrown.step(pad)
	top.step_sprites()
	bottom.step_sprites()


func close() -> void:
	if _throw != null:
		_throw.close()
	super()


func prompt(entry: Entry) -> void: ## While a capsule is chosen.
	tell(texts[entry])


func tell(text: String) -> void:
	if text == _told:
		return
	_told = text
	_box.fill(Gen4Font.PAPER)
	_box.write(Gen4Font.of(data, Gen4Font.MESSAGE), text)


# --- The twelve ---------------------------------------------------------------------------------------------------

static func moved(from: int, pad: Gen4Pad) -> int: ## `CapsuleManager_HandleCapsulePadMovement`
	if pad.again(PokeButton.RIGHT):
		return (from + 1) % Gen4Seals.CAPSULES
	if pad.again(PokeButton.LEFT):
		return posmod(from - 1, Gen4Seals.CAPSULES)
	if pad.again(PokeButton.UP) and from >= Gen4SealsView.COLUMNS:
		return from - Gen4SealsView.COLUMNS
	if pad.again(PokeButton.DOWN) and from + Gen4SealsView.COLUMNS < Gen4Seals.CAPSULES:
		return from + Gen4SealsView.COLUMNS
	return from


func _choose(pad: Gen4Pad) -> void:
	if pad.touched:
		_edit()
	elif moved(index, pad) != index:
		sound(CHOSEN)
		_go_to(moved(index, pad))
	elif pad.hit(PokeButton.A):
		_ask_what()
	elif pad.hit(PokeButton.B):
		sound(DECIDED)
		leave()


func _go_to(to: int) -> void:
	_keep()
	index = to
	view.point(index)
	view.worn.wear(Gen4Seals.capsules(state)[index], -Gen4SealsView.ASIDE)


func _keep() -> void: ## What is on the capsule, and a Pokémon does not keep a bare one.
	if _changed:
		view.worn.sort()
		_changed = false
	_store()


func _store() -> void:
	Gen4Seals.capsules(state)[index] = view.worn.bytes()
	if Gen4Seals.is_bare(view.worn.bytes()):
		Gen4Seals.undress(state, index)
	view.show_grid(state)


func _ask_what() -> void:
	sound(CHOSEN)
	prompt(Entry.DO_WHAT)
	_open_menu(_choices())
	_now = _choose_action


func _choices() -> Array:
	var rows: Array = [Entry.EDIT, Entry.SHIFT, Entry.QUIT]
	if not Gen4Seals.is_bare(Gen4Seals.capsules(state)[index]):
		rows.push_front(Entry.SET if Gen4Seals.wearer(state, index) < 0 else Entry.REMOVE)
	return rows


func _open_menu(rows: Array) -> void:
	var corner := Vector2i(MENU.position.x, MENU.end.y - rows.size() * 2)
	_menu = Gen4Menu.open(top, data, MESSAGE_LAYER, rows.map(func(entry: Entry) -> Array: return [texts[entry], entry]), corner, MENU.size.x)
	_menu.window.palette.put(Gen4Font.battle_colours(data))
	_menu.text_x = MENU_X
	_menu.loop = true
	_menu.draw()


func _step_menu(pad: Gen4Pad) -> int: ## One of [enum Entry], or [constant Gen4List.NOTHING] or [constant Gen4List.CANCEL].
	var out: int = _menu.step(pad)
	if _menu.heard:
		sound(CHOSEN)
	return out


func _close_menu() -> void:
	_menu.close()


func _choose_action(pad: Gen4Pad) -> void:
	var chosen: int = _step_menu(pad)
	if chosen == Gen4List.NOTHING:
		return
	_close_menu()
	match chosen:
		Entry.EDIT:
			_edit()
		Entry.SET:
			_keep()
			fade(0, DARK, 6, 1, _choose_wearer)
		Entry.REMOVE:
			Gen4Seals.undress(state, index)
			view.show_grid(state)
			tell(texts[Entry.REMOVED])
			_now = _wait
		Entry.SHIFT:
			_second = index
			view.point(index, _second)
			prompt(Entry.SWITCH_WITH)
			_now = _shift
		_:
			_choose_again()


func _choose_again() -> void:
	prompt(Entry.CHOOSE)
	view.point(index)
	_now = _choose


func _wait(pad: Gen4Pad) -> void:
	if not pad.pressed.is_empty():
		_choose_again()


func _choose_wearer() -> void:
	open(Gen4PartyPage.for_game(data, state, _party_how.merged({"mode": Gen4PartyPage.Mode.CAPSULE}, true)), _dress)


func _dress(answer: Dictionary) -> void:
	if int(answer.get("slot", -1)) >= 0:
		Gen4Seals.dress(state, int(answer["slot"]), index)
		Gen4TelevisionNews.sealed(state, data, state.party[int(answer["slot"])], Gen4Seals.title_entry(data, int(Gen4Seals.capsules(state)[index][0])))
	view.show_grid(state)
	desk.begin()
	_choose_again()
	fade(DARK, 0)


func _shift(pad: Gen4Pad) -> void:
	if moved(_second, pad) != _second:
		_second = moved(_second, pad)
		view.point(index, _second)
		sound(CHOSEN)
	elif pad.hit(PokeButton.A):
		_swap()
	elif pad.hit(PokeButton.B):
		sound(DECIDED)
		_choose_again()


func _swap() -> void: ## The seals shown go with their capsule.
	sound(CHOSEN)
	Gen4Seals.swap(state, index, _second)
	index = _second
	view.show_grid(state)
	view.point(index, _second)
	tell(texts[Entry.SWITCHED])
	_now = _wait


# --- One of them --------------------------------------------------------------------------------------------------

func _edit() -> void:
	_now = Callable()
	var case: Dictionary = (state.extra.get(Gen4Seals.KEY, {}) as Dictionary).duplicate()
	desk.open(Gen4Seals.capsules(state)[index])
	await _go_in()
	_changed = false
	var goes_on: bool = true
	while goes_on:
		_now = _decorate
		var asked: int = await decided
		_now = _settle
		match asked:
			Gen4SealsDesk.THROW:
				await _try_out()
			Gen4SealsDesk.CONFIRM:
				_finish()
				goes_on = false
			_:
				goes_on = _differs() and not await _discard(case)
	await _go_out()
	_choose_again()


func _decorate(pad: Gen4Pad) -> void:
	var asked: int = desk.step(pad)
	if asked != Gen4SealsDesk.NOTHING:
		sound(DONE if asked == Gen4SealsDesk.CONFIRM else DECIDED)
		decided.emit(asked)


func _settle(_pad: Gen4Pad) -> void:
	desk.settle()


func _differs() -> bool:
	return view.worn.bytes() != Gen4Seals.capsules(state)[index]


func _finish() -> void:
	tell(texts[Entry.FINISHED])
	_changed = _differs()
	_store()
	Gen4FieldRecords.score(state, Gen4Layout.family(data.id), CHANGED)
	var slot: int = Gen4Seals.wearer(state, index)
	if slot >= 0:
		Gen4Seals.dress(state, slot, index)


func _go_in() -> void:
	tell("")
	await _slide(1)
	desk.show(true)
	bottom.set_priority(Gen4SealsView.DESK, 1)
	view.let_see(state, false)
	await _blend(0, Gen4SealsView.DARK, view.darken.bind(top.colours, [0, 1]))
	top.set_priority(Gen4SealsView.SKY, 1)
	await _blend(Gen4SealsView.DARK, 0, view.darken.bind(top.colours, [1]))


func _go_out() -> void:
	await _blend(0, Gen4SealsView.DARK, view.darken.bind(top.colours, [1]))
	top.set_priority(Gen4SealsView.SKY, 3)
	bottom.set_priority(Gen4SealsView.DESK, 3)
	desk.close()
	view.let_see(state, true)
	_slide(-1)
	await _blend(Gen4SealsView.DARK, 0, func(sixteenths: int) -> void:
		view.darken(sixteenths, top.colours, [0])
		view.darken(sixteenths, top.sprite_colours, range(16)))


func _slide(way: int) -> void:
	for tick: int in range(1, Gen4SealsView.SLIDE + 1):
		view.slide(tick, way)
		await stepped


func _blend(from: int, to: int, show: Callable) -> void: ## `PaletteData_StartFade` without a wait; [param show] is given how dark it is.
	var now: int = from
	while true:
		show.call(now)
		await stepped
		if now == to:
			return
		now = int(move_toward(now, to, BLEND))


func _try_out() -> void:
	tell(texts[Entry.CONFIRMING])
	await _blend(0, Gen4SealsView.DIM, view.dim_low)
	var slot: int = Gen4Seals.wearer(state, index)
	if slot < 0:
		slot = state.party.find_custom(func(mon: Dictionary) -> bool: return not bool(mon["egg"]))
	_throw = Gen4SealsThrow.new(self)
	await _throw.show(state.party[slot], Gen4Seals.listed(view.worn.bytes()))
	_throw.close()
	_throw = null
	await _blend(Gen4SealsView.DIM, 0, view.dim_low)
	tell("")


func _discard(case: Dictionary) -> bool: ## Whether the player does, and the capsule is as it was with [param case].
	await _blend(0, Gen4SealsView.DIM, view.dim_low)
	var box: Gen4Window = framed(bottom, QUESTION)
	box.write(Gen4Font.of(data, Gen4Font.MESSAGE), texts[Entry.DISCARD])
	_ask_yes_no()
	_now = _answer
	var yes: bool = await decided == Gen4TouchYesNo.YES
	_now = _settle
	bottom.layer(0).clear()
	box.queue_free()
	await _blend(Gen4SealsView.DIM, 0, view.dim_low)
	if yes:
		state.extra[Gen4Seals.KEY] = case
		view.worn.wear(Gen4Seals.capsules(state)[index])
		desk.count_all()
		_finish()
	return yes


func _ask_yes_no() -> void:
	_yes_no = Gen4TouchYesNo.new(bottom, data, 0, YES_NO_AT, YES_NO_TILE, YES_NO_ROW)


func _answer(pad: Gen4Pad) -> void:
	desk.settle()
	var question: Gen4TouchYesNo = _yes_no
	var chosen: int = question.step(pad)
	if question.pressed:
		sound(PRESSED)
	if chosen != Gen4List.NOTHING:
		decided.emit(chosen)
