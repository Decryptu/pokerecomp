class_name Gen3StorageScreen
extends Gen3StepScreen # `pokemon_storage_system.c`: the PC's five choices, then the boxes. Options: `backdrop` behind the choices, `map` [group, number], `frame`, `open_screen`.

enum Mode { WITHDRAW, DEPOSIT, MOVE, ITEMS }

const CHOICES: Dictionary = {&"ruby": [0, 1, 2, 4], &"firered": [0, 1, 2, 3, 4], &"emerald": [0, 1, 2, 3, 4]} # The texts' numbers; the last leaves.
const LEAVE: int = 4
const PARTY: int = Gen3Storage.BOXES # `TOTAL_BOXES_COUNT`, where a Pokémon out of the party comes from.
const PARTY_CLOSED: int = 2
const PARTY_OPEN: int = 22
const COMPACT_FRAMES: int = 8
const SHIFT_FRAMES: int = 16
const MOSAIC: int = 10
const SHRINK: int = 2
const GROW: int = 16
const SMALLEST: int = 16
const THEMES: Array[StringName] = [&"theme_0", &"theme_1", &"theme_2", &"theme_3"]
const FRIENDS: Array[StringName] = [&"theme_4"]
const SELECTED: Array[StringName] = [&"summary", &"", &"mark", &"release", &"cancel"] # After the first entry; the gap is MOVE's own.
const BOX_MENU: Array[StringName] = [&"jump", &"wallpaper", &"name", &"cancel"]

var storage: Gen3Storage
var party: Array[Dictionary] = []
var view: Gen3StorageView
var cursor := Gen3StorageCursor.new()
var group := Gen3StorageGroup.new()
var goods: Gen3StorageItems
var mode: Mode = Mode.WITHDRAW
var auto: bool = false # `sAutoActionOn`, the yellow hand.
var shown: Dictionary = {} # The Pokémon on the left panel.
var held: Dictionary = {}
var mosaic: int = 0
var party_rows: int = PARTY_CLOSED
var party_from: Array[int] = [] # The slot each party icon slides from while [member gap_left] runs down.
var gap_left: int = 0
var filled_slots: int = 0
var shift_step: int = 0
var release_scale: int = 256
var scroll_to: int = 0
var scroll_step: int = 0
var scroll_direction: int = 0
var wallpaper_fade: int = 0
var message := PackedByteArray()
var menu: Array[StringName] = []
var menu_texts: Array[PackedByteArray] = []
var menu_cursor: int = 0
var yes_no: int = -1
var popup_box: int = -1
var mark_menu: Gen3MarkMenu
var _choosing: bool = true # On the five choices, before any box is open.
var _choice: int = 0
var _refused: String = ""
var _wipe: int = Gen3MenuBox.STEP_STAGES[2]
var _saved_slot: int = 0
var _deposit_box: int = 0
var _opened_box: int = 0
var _actions: Dictionary = {}
var _arrival: Array = []


func _init(data: GameData, events: Gen3EventData, options: Dictionary = {}) -> void:
	super(data, events, options)
	help_for = Gen3HelpTopics.Context.STORAGE
	storage = Gen3Storage.of(data, events)
	party = events.party
	_keys = Gen3KeyRepeat.new(20)
	_actions = {
		&"move": _move, &"shift": _shift, &"place": _place, &"withdraw": _withdraw, &"store": _store, &"summary": _summary, &"mark": _mark,
		&"release": _release, &"cancel": _clear_message, &"jump": _jump, &"wallpaper": _pick_theme, &"name": _rename,
	}
	view = Gen3StorageView.new(data, engine, false, box)
	view.art.friends = Gen3Walda.of(_events)


func compose() -> Image:
	if _choosing:
		return _compose_choices()
	var out: Image = view.draw(self)
	if _wipe < Gen3MenuBox.STEP_STAGES[2]:
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i.ONE)
		canvas.image = out
		Gen3MenuBox.computer_screen(canvas, _wipe)
	return out


func animate() -> void:
	cursor.animate()
	mosaic = maxi(mosaic - 1, 0)
	if goods != null:
		goods.step()


func idle() -> void:
	if _choosing:
		_choose()
	elif group.selecting:
		group.select_input(self, _held, _repeated)
	elif group.holding():
		group.hold_input(self, _repeated, _pressed)
	else:
		_read_buttons()


func _compose_choices() -> Image: # `CreateMainMenu` over the field.
	var canvas := Gen3Canvas.new()
	if _options.get("backdrop") is Image:
		canvas.draw(_options["backdrop"], Vector2i.ZERO)
	var area: Rect2i = Gen3StorageView.MAIN_MENU[engine]
	box.window(canvas, area)
	var origin: Vector2i = area.position * 8 + Vector2i(0, Gen3StorageView.MENU_TOP[engine])
	var choices: Array = CHOICES[engine]
	for row: int in choices.size():
		box.text(canvas, origin + Vector2i(Gen3StorageView.MENU_LEFT[engine], row * 16), view.art.words("text_option_%d" % choices[row]))
	box.cursor(canvas, origin + Vector2i(0, _choice * 16), area.size.x * 8)
	box.dialogue(canvas, view.art.words(_refused if not _refused.is_empty() else "text_option_%d_info" % choices[_choice]))
	return canvas.image


func _choose() -> void: # `Task_PCMainMenu`: a refusal stays until a button clears it.
	var step: int = int(PokeButton.DOWN in _pressed) - int(PokeButton.UP in _pressed)
	if step != 0:
		play("select")
		_choice = posmod(_choice + step, CHOICES[engine].size())
		_refused = ""
	elif not _refused.is_empty():
		if pressed_any([PokeButton.A, PokeButton.B]):
			_refused = ""
	elif PokeButton.B in _pressed:
		play("select")
		finish({"action": "close"})
	elif PokeButton.A in _pressed:
		play("select")
		_take_choice(CHOICES[engine][_choice])


func _take_choice(choice: int) -> void:
	if choice == LEAVE:
		finish({"action": "close"})
	elif choice == Mode.WITHDRAW and party.size() == Gen3Mon.PARTY_SIZE:
		_refused = "text_party_is_full"
	elif choice == Mode.DEPOSIT and party.size() == 1:
		_refused = "text_just_one_mon"
	else:
		mode = choice as Mode
		run([fade_out, call_once(_open_boxes), _wipe_in])


func _open_boxes() -> void:
	view = Gen3StorageView.new(_data, engine, mode == Mode.ITEMS, box)
	view.art.friends = Gen3Walda.of(_events)
	goods = Gen3StorageItems.new(_data, self) if mode == Mode.ITEMS else null
	_choosing = false
	fade = 0
	_wipe = 0
	_opened_box = storage.current
	auto = false
	_saved_slot = 0
	cursor = Gen3StorageCursor.new()
	cursor.jump(Gen3StorageCursor.Area.PARTY if mode == Mode.DEPOSIT else Gen3StorageCursor.Area.BOX, 0)
	party_rows = PARTY_OPEN if mode == Mode.DEPOSIT else PARTY_CLOSED
	_settle_party()
	refresh(false)
	play("pc_login")


func _wipe_in() -> bool:
	_wipe += 1
	return _wipe >= Gen3MenuBox.STEP_STAGES[2]


func _wipe_out() -> bool:
	_wipe -= 1
	return _wipe <= 0


func _close_boxes() -> void: # `UpdateBoxToSendMons`, then the choices again.
	if storage.current != _opened_box and Gen3Storage.SEND_VAR.has(engine):
		_events.flag_clear(Gen3Storage.FULL_FLAG[engine])
		_events.var_set(Gen3Storage.SEND_VAR[engine], storage.current)
	_choosing = true
	fade = FADE_FULL
	run([fade_in])


func in_party() -> bool:
	return cursor.area == Gen3StorageCursor.Area.PARTY


func pointed() -> Dictionary: # What lies under the hand.
	if in_party():
		return party[cursor.slot] if cursor.slot < party.size() else {}
	return storage.at(storage.current, cursor.slot) if cursor.area == Gen3StorageCursor.Area.BOX else {}


func refresh(fresh: bool = true) -> void: # `TryRefreshDisplayMon`: a held Pokémon stays on the panel. [param fresh] dissolves the picture in.
	shown = pointed() if held.is_empty() else held
	if fresh and held.is_empty() and not shown.is_empty():
		mosaic = MOSAIC
	if goods != null:
		goods.point(self)


func say(label: String, name: Variant = PackedByteArray()) -> void:
	message = view.art.words("text_" + label, name if name is PackedByteArray else Gen3Text.encode(String(name)))


func _clear_message() -> void:
	message = PackedByteArray()


func wait_message() -> bool:
	if dismissed():
		_clear_message()
		return true
	return false


func refuse(label: String) -> void:
	play("failure")
	say(label)
	run([wait_message])


func glide() -> bool:
	if cursor.step():
		return false
	refresh()
	return true


func _read_buttons() -> void:
	if in_party() and _leaving_party():
		return
	if cursor.input(_repeated, _pressed, engine == &"ruby"):
		play("select")
		run([glide])
	elif cursor.area == Gen3StorageCursor.Area.TITLE and (PokeButton.LEFT in _held or PokeButton.RIGHT in _held):
		play("select")
		scroll(posmod(storage.current + (-1 if PokeButton.LEFT in _held else 1), Gen3Storage.BOXES))
	elif PokeButton.A in _pressed:
		_press()
	elif PokeButton.B in _pressed:
		_leave("continue_box", 1)
	elif not in_party() and _events.shoulder(_held) != 0:
		play("select")
		scroll(posmod(storage.current + _events.shoulder(_held), Gen3Storage.BOXES))
	elif PokeButton.SELECT in _pressed:
		auto = not auto


func _leaving_party() -> bool: # Right from a side slot, CANCEL or B; the deposit page has no box to go back to.
	var back: bool = PokeButton.B in _pressed or PokeButton.A in _pressed and cursor.slot == Gen3StorageCursor.PARTY_CANCEL
	var right: bool = PokeButton.RIGHT in _repeated and cursor.slot != 0
	if mode == Mode.DEPOSIT:
		if back and PokeButton.A in _pressed:
			_leave("exit_box", 0)
			return true
		return right
	if not back and not right:
		return false
	if not held.is_empty() and _has_mail(held):
		refuse("remove_mail")
	else:
		run(_hide_party())
	return true


func _press() -> void:
	match cursor.area:
		Gen3StorageCursor.Area.TITLE:
			play("select")
			say("what_you_do")
			_open_menu(BOX_MENU, _box_choice)
		Gen3StorageCursor.Area.BUTTONS:
			if cursor.slot == 1:
				_leave("exit_box", 0)
			elif mode in [Mode.WITHDRAW, Mode.DEPOSIT]:
				say("which_one")
				run([wait_message])
			else:
				_saved_slot = 0
				run(_show_party())
		_: _press_mon()


func _press_mon() -> void:
	var entries: Array[StringName] = []
	entries.assign(goods.entries(self) if mode == Mode.ITEMS else _entries())
	if entries.is_empty():
		return
	if not auto:
		run([_announce.bind(entries)])
	elif mode == Mode.MOVE and held.is_empty() and not in_party() and engine != &"ruby":
		group.start(self)
	else:
		act(entries[0])


func _entries() -> Array[StringName]: # `SetMenuTexts_Mon`.
	var empty: bool = pointed().is_empty()
	var first: StringName = &"store" if mode == Mode.DEPOSIT else &"withdraw"
	if mode == Mode.MOVE:
		first = &"move" if held.is_empty() else (&"place" if empty else &"shift")
	if empty and first != &"place":
		return []
	var out: Array[StringName] = [first]
	for entry: StringName in SELECTED:
		if entry == &"":
			if mode == Mode.MOVE:
				out.append(&"store" if in_party() else &"withdraw")
		else:
			out.append(entry)
	return out


func _announce(entries: Array[StringName]) -> bool: # `Task_OnSelectedMon` waits for the picture to settle.
	if mosaic > 0:
		return false
	play("select")
	if mode == Mode.ITEMS:
		goods.announce(self)
	else:
		say("is_selected", String(shown["nickname"]))
	_open_menu(entries, act)
	return false


func act(entry: StringName) -> void:
	if entry != &"cancel" and mode != Mode.ITEMS and entry in [&"move", &"store", &"release"] and _is_last_mon():
		refuse("last_mon")
	elif entry == &"shift" and not _can_shift():
		refuse("last_mon")
	elif entry == &"release" and bool(shown["egg"]):
		refuse("cant_release_egg")
	elif mode != Mode.ITEMS and entry in [&"store", &"release"] and _has_mail(shown):
		refuse("remove_mail")
	else:
		if entry != &"cancel":
			play("select")
		run([])
		if mode == Mode.ITEMS and goods.actions.has(entry):
			goods.actions[entry].call(self)
		else:
			_actions[entry].call()


func _open_menu(entries: Array[StringName], chosen: Callable, cancelled: Callable = _clear_message) -> void:
	menu = entries
	menu_cursor = 0
	menu_texts.assign(entries.map(func(entry: StringName) -> PackedByteArray: return view.art.words("menu_%s" % entry)))
	run([_read_menu.bind(chosen, cancelled)])


func _read_menu(chosen: Callable, cancelled: Callable) -> bool: # `HandleMenuInput`.
	var step: int = int(PokeButton.DOWN in _pressed) - int(PokeButton.UP in _pressed)
	if PokeButton.A in _pressed:
		var entry: StringName = menu[menu_cursor]
		menu = []
		run([])
		if entry == &"cancel":
			cancelled.call()
		else:
			chosen.call(entry)
	elif PokeButton.B in _pressed:
		play("select")
		menu = []
		run([])
		cancelled.call()
	elif step != 0:
		play("select")
		menu_cursor = posmod(menu_cursor + step, menu.size())
	return false


func ask(default: int, answered: Callable) -> void: # `ShowYesNoWindow`; [param answered] gets whether YES was taken.
	yes_no = default
	run([_read_yes_no.bind(answered)])


func _read_yes_no(answered: Callable) -> bool:
	if pressed_any([PokeButton.A, PokeButton.B]):
		play("select")
		var yes: bool = PokeButton.A in _pressed and yes_no == 0
		yes_no = -1
		run([])
		answered.call(yes)
	elif pressed_any([PokeButton.UP, PokeButton.DOWN]):
		var to: int = int(PokeButton.DOWN in _pressed)
		if to != yes_no:
			play("select")
		yes_no = to
	return false


func _leave(label: String, stays_on_yes: int) -> void: # `Task_OnCloseBoxPressed` asks to exit, `Task_OnBPressed` to go on.
	if not held.is_empty():
		refuse("holding_mon")
	elif goods != null and goods.held != 0:
		goods.stow(self)
	else:
		play("select")
		say(label)
		ask(0, func(yes: bool) -> void:
			_clear_message()
			if yes == (stays_on_yes == 0):
				play("pc_off")
				run([_wipe_out, call_once(_close_boxes)]))


func dip_down() -> bool:
	cursor.dip = mini(cursor.dip + 1, Gen3StorageCursor.DEPTH)
	return cursor.dip == Gen3StorageCursor.DEPTH


func dip_up() -> bool:
	cursor.dip = maxi(cursor.dip - 1, 0)
	return cursor.dip == 0


func _set_hand(hand: Gen3StorageCursor.Hand) -> Callable:
	return call_once(cursor.set_hand.bind(hand))


func _grab() -> Array:
	if not held.is_empty():
		return []
	return [_set_hand(Gen3StorageCursor.Hand.OPEN), dip_down, call_once(_pick_up), dip_up]


func _pick_up() -> void:
	held = pointed()
	if in_party():
		party.remove_at(cursor.slot)
		_slide_from(range(Gen3Mon.PARTY_SIZE).filter(func(slot: int) -> bool: return slot != cursor.slot))
	else:
		storage.take(storage.current, cursor.slot)
	cursor.holding = true
	cursor.set_hand(Gen3StorageCursor.Hand.FIST)


func _drop() -> Array:
	return [dip_down, call_once(_put_down), dip_up, _set_hand(Gen3StorageCursor.Hand.BOUNCE)]


func _put_down() -> void:
	if in_party():
		party.append(held)
		var from: Array = range(Gen3Mon.PARTY_SIZE)
		from[party.size() - 1] = cursor.slot
		_slide_from(from)
	else:
		storage.put(storage.current, cursor.slot, held)
	_let_go()
	cursor.set_hand(Gen3StorageCursor.Hand.OPEN)


func _let_go() -> void:
	held = {}
	cursor.holding = false


func _slide_from(slots: Array) -> void:
	party_from.assign(slots)
	gap_left = COMPACT_FRAMES


func compact() -> bool: # `CompactPartySprites`.
	gap_left = maxi(gap_left - 1, 0)
	if gap_left == 0:
		_settle_party()
	return gap_left == 0


func _compacting() -> Array:
	return [compact] if in_party() else []


func _settle_party() -> void: # `UpdatePartySlotColors`.
	party_from.assign(range(Gen3Mon.PARTY_SIZE + 1))
	gap_left = 0
	filled_slots = maxi(party.size() - 1, 0)


func _move() -> void:
	_clear_message()
	run(_grab() + _compacting())


func _place() -> void:
	_clear_message()
	run(_drop() + _compacting())


func _shift() -> void:
	_clear_message()
	run([_set_hand(Gen3StorageCursor.Hand.OPEN), _shift_icons, call_once(_swap)])


func _shift_icons() -> bool:
	shift_step += 1
	return shift_step >= SHIFT_FRAMES


func _swap() -> void: # `SetShiftedMonData`.
	var under: Dictionary = pointed()
	if in_party():
		party[cursor.slot] = held
	else:
		storage.put(storage.current, cursor.slot, held)
	held = under
	shift_step = 0
	cursor.set_hand(Gen3StorageCursor.Hand.FIST)
	refresh(false)
	mosaic = MOSAIC


func _show_party() -> Array:
	return [call_once(play.bind("win_open")), _party_down, call_once(_enter_party), glide]


func _party_down() -> bool:
	party_rows += 1
	return party_rows == PARTY_OPEN


func _enter_party() -> void: # `SetCursorInParty`.
	cursor.go(Gen3StorageCursor.Area.PARTY, 0 if held.is_empty() else mini(party.size(), Gen3Mon.PARTY_SIZE - 1), Vector2i.ZERO, cursor.flipped)


func _hide_party() -> Array:
	return [call_once(play.bind("select")), _party_up, call_once(func() -> void: cursor.go(Gen3StorageCursor.Area.BOX, _saved_slot)), glide]


func _party_up() -> bool:
	party_rows -= 1
	return party_rows == PARTY_CLOSED


func _withdraw() -> void:
	if party.size() == Gen3Mon.PARTY_SIZE:
		say("party_full")
		run([wait_message])
		return
	_clear_message()
	_saved_slot = cursor.slot
	run(_grab() + _show_party() + _drop() + [compact] + _hide_party())


func _store() -> void:
	say("deposit_in_which_box")
	_open_popup(_deposit_box, _store_in)


func _open_popup(from: int, chosen: Callable) -> void: # `HandleChooseBoxMenuInput`; [param chosen] gets the box, or -1.
	popup_box = from
	run([_read_popup.bind(chosen)])


func _read_popup(chosen: Callable) -> bool:
	var step: int = int(PokeButton.RIGHT in _pressed) - int(PokeButton.LEFT in _pressed)
	if pressed_any([PokeButton.A, PokeButton.B]):
		play("select")
		var picked: int = popup_box if PokeButton.A in _pressed else -1
		run([])
		chosen.call(picked)
	elif step != 0:
		play("select")
		popup_box = posmod(popup_box + step, Gen3Storage.BOXES)
	return false


func _store_in(picked: int) -> void:
	var slot: int = storage.first_free(picked) if picked >= 0 else -1
	if picked >= 0 and slot < 0:
		say("box_is_full")
		run([wait_message, call_once(_store.bind())])
		_deposit_box = picked
		return
	popup_box = -1
	_clear_message()
	if picked < 0:
		return
	_deposit_box = picked
	if held.is_empty():
		_pick_up()
	storage.put(picked, slot, held)
	_let_go()
	cursor.set_hand(Gen3StorageCursor.Hand.STILL)
	run([compact, call_once(cursor.set_hand.bind(Gen3StorageCursor.Hand.BOUNCE)), call_once(refresh)])


func _release() -> void:
	say("release_mon")
	ask(1, func(yes: bool) -> void:
		_clear_message()
		if yes:
			run([_shrink, call_once(_resolve_release)]))


func _shrink() -> bool:
	release_scale -= SHRINK
	return release_scale <= SMALLEST


func _regrow() -> bool:
	release_scale = mini(release_scale + GROW, 256)
	return release_scale == 256


func _tell(label: String, name: String = "") -> Array: # A message, then the button that ends it.
	return [call_once(say.bind(label, name)), wait_message]


func _resolve_release() -> void:
	var name: String = shown["nickname"]
	if not Gen3StorageRules.can_release(shown, engine, held, party, storage, _options.get("map", [])):
		run(_tell("was_released", name) + _tell("surprise") + [_regrow] + _tell("came_back", name) + _tell("worried"))
		return
	var from_party: bool = in_party() and held.is_empty()
	if held.is_empty():
		_pick_up()
	_let_go()
	cursor.set_hand(Gen3StorageCursor.Hand.BOUNCE)
	release_scale = 256
	shown = {}
	run(_tell("was_released", name) + _tell("bye_bye", name) + ([compact] if from_party else []) + [call_once(refresh)])


func _is_last_mon() -> bool: # `IsRemovingLastPartyMon`.
	return in_party() and held.is_empty() and not Gen3StorageRules.others_can_fight(party, cursor.slot)


func _can_shift() -> bool: # The Pokémon coming in may be the only one able to fight.
	return not in_party() or Gen3StorageRules.others_can_fight(party, cursor.slot) or Gen3StorageRules.can_fight(held)


func _has_mail(mon: Dictionary) -> bool:
	return Gen3StorageRules.is_mail(int(mon.get("item", 0)))


func _mark() -> void:
	say("mark_mon")
	mark_menu = Gen3MarkMenu.new(_data, box, int(shown.get("markings", 0)))
	run([_read_marks])


func _read_marks() -> bool:
	var did: StringName = mark_menu.step(_pressed)
	if did != &"":
		play("select")
	if did == &"taken":
		shown["markings"] = mark_menu.marks
	if did not in [&"taken", &"left"]:
		return false
	mark_menu = null
	_clear_message()
	return true


func _summary() -> void: # Every Pokémon of the box or party can be paged through; a held one shows alone.
	var mons: Array[Dictionary] = []
	var slots: Array[int] = []
	var source: Array = [held] if not held.is_empty() else ((party as Array) if in_party() else storage.boxes[storage.current])
	for slot: int in source.size():
		if not (source[slot] as Dictionary).is_empty():
			mons.append(source[slot])
			slots.append(slot)
	var index: int = maxi(slots.find(cursor.slot), 0) if held.is_empty() else 0
	_visit(&"summary", {"party": mons, "index": index, "box": not in_party()}, func(answer: Dictionary) -> void:
		var to: int = int(answer.get("index", index))
		if held.is_empty() and to >= 0 and to < slots.size():
			cursor.jump(cursor.area, slots[to])
			refresh(false))


func _visit(screen_name: StringName, options: Dictionary, done: Callable) -> void: # Another page between two fades to black; nothing happens when the host has none.
	var entered: Callable = func() -> void:
		_clear_message()
		var opened: bool = open(screen_name, options, func(answer: Dictionary) -> void:
			_arrival = [fade_in]
			done.call(answer)
			run(_arrival))
		run([_never] if opened else [fade_in])
	run([fade_out, call_once(entered)])


func bag() -> Gen3Bag:
	if _events.bag == null:
		_events.bag = Gen3Bag.new(_data, _events)
	return _events.bag


func after_fade(action: Callable) -> void: # From a visit's answer: once the boxes are back, [param action] says something.
	_arrival = [fade_in, call_once(action), wait_message]


func _never() -> bool: # Holds the queue while another page shows.
	return false


func visit(screen_name: StringName, options: Dictionary, done: Callable) -> void:
	_visit(screen_name, options, done)


func _box_choice(entry: StringName) -> void:
	play("select")
	_actions[entry].call()


func _rename() -> void:
	_visit(&"naming", {"kind": "box"}, func(answer: Dictionary) -> void:
		var name: String = String(answer.get("name", ""))
		if not name.is_empty():
			storage.names[storage.current] = name)


func _pick_theme() -> void:
	say("pick_a_theme")
	_open_menu(THEMES + FRIENDS if view.art.friends["liked"] else THEMES, _pick_wallpaper)


func _pick_wallpaper(theme: StringName) -> void:
	if theme in FRIENDS:
		_hang_wallpaper(StringName("wallpaper_%d" % Gen3Storage.FRIENDS))
		return
	play("select")
	say("pick_a_wallpaper")
	var first: int = THEMES.find(theme) * 4
	var entries: Array[StringName] = []
	for index: int in 4:
		entries.append(StringName("wallpaper_%d" % (first + index)))
	_open_menu(entries, _hang_wallpaper, _pick_theme)


func _hang_wallpaper(entry: StringName) -> void:
	play("select")
	_clear_message()
	var index: int = String(entry).trim_prefix("wallpaper_").to_int()
	run([_whiten, call_once(func() -> void: storage.wallpapers[storage.current] = index), _clear_white])


func _whiten() -> bool:
	wallpaper_fade += 1
	return wallpaper_fade == FADE_FULL


func _clear_white() -> bool:
	wallpaper_fade -= 1
	return wallpaper_fade == 0


func _jump() -> void:
	say("jump_to_which_box")
	_open_popup(storage.current, func(picked: int) -> void:
		popup_box = -1
		_clear_message()
		if picked >= 0 and picked != storage.current:
			scroll(picked))


func scroll(to: int) -> void: # `SetUpScrollToBox`: the shorter way round, right when it is a tie.
	scroll_to = to
	scroll_step = 0
	scroll_direction = 1 if posmod(to - storage.current - 1, Gen3Storage.BOXES) < Gen3Storage.BOXES / 2 else -1
	if goods != null:
		goods.hide()
	run([_scroll_boxes])


func _scroll_boxes() -> bool:
	scroll_step += 1
	if scroll_step < Gen3StorageView.SCROLL_FRAMES:
		return false
	storage.current = scroll_to
	scroll_direction = 0
	scroll_step = 0
	if not in_party() and held.is_empty():
		refresh()
	return true
