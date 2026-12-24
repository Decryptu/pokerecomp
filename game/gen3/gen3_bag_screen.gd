class_name Gen3BagScreen
extends Gen3BagMenu # The bag: using, giving, tossing, registering, selling and storing items, in the field and in battle.

const MENUS: Dictionary = { # `sItemPopupMenuChoicesTable` and its successors, in reading order; "" is a hole.
	&"ruby": {&"items": ["use", "bag_give", "toss", "cancel"], &"balls": ["bag_give", "", "toss", "cancel"], &"machines": ["use", "bag_give", "", "cancel"],
		&"berries": ["check_tag", "", "use", "bag_give", "toss", "cancel"], &"key": ["use", "register", "", "cancel"]},
	&"emerald": {&"items": ["use", "bag_give", "toss", "cancel"], &"balls": ["bag_give", "", "toss", "cancel"], &"machines": ["use", "bag_give", "", "cancel"],
		&"berries": ["check_tag", "", "use", "bag_give", "toss", "cancel"], &"key": ["use", "register", "", "cancel"],
		&"battle": ["use", "bag_give", "toss", "cancel"]},
	&"firered": {&"items": ["use", "bag_give", "toss", "cancel"], &"balls": ["bag_give", "toss", "cancel"], &"machines": ["use", "bag_give", "exit"],
		&"berries": ["use", "bag_give", "toss", "exit"], &"key": ["use", "register", "cancel"]},
}
const BLENDER_MENU: Dictionary = {&"ruby": ["check_tag", "", "bag_confirm", "cancel"], &"emerald": ["bag_confirm", "check_tag", "", "cancel"]} # Both start on CONFIRM.
const OFFERS: Dictionary = {"favor": "bag_give", "quiz": "bag_confirm", "apprentice": "bag_show"} # What Lilycove's ladies may be given or have set as a prize, and what an apprentice is told to use: never a key item.
const BARRED: Array[int] = [2, 3, 5] # The pockets whose items do nothing on the Battle Pyramid's floors: balls, machines and key items.
const CONTAINERS: Dictionary = {&"tm_case": &"tm_case", &"berry_pouch": &"berry_pouch"} # What FireRed's OPEN shows, by the item's kind.
const FLUTES: Dictionary = { # The flags of the White Flute, then the Black, and the first one's item.
	&"ruby": [0x84D, 0x84E], &"firered": [0x803, 0x804], &"emerald": [0x8AD, 0x8AE],
}
const WHITE_FLUTE: int = 43
const AWAKENING: int = 17
const POKE_FLUTE_FANFARE: int = 0x152
const LOGIN_SOUND: int = 2 # SE_PC_LOGIN.
const REPEL_SOUND_FRAMES: int = 40 # How long `IsSEPlaying` holds SE_REPEL's message back.
const EFFECT_DELAY: int = 8
const HIGHEST_COUNT: int = 99
const UNSTORABLE: Dictionary = {&"ruby": 2, &"firered": 0x100, &"emerald": 1} # The least importance the PC turns away.


func select_item() -> void:
	var use: StringName = Gen3ItemUse.kind(data, item())
	if CONTAINERS.has(use) and page == &"firered" and mode in ["give", "sell"]:
		_open_container(use)
		return
	match mode:
		"give": _give_from_party()
		"sell": _sell()
		"deposit": _deposit()
		"berry_tree": leave({"action": "chosen", "item": item(), "quantity": 1})
		"blender":
			note("is_selected", fill("is_selected"))
			menu(BLENDER_MENU[engine], _run_action, "bag_confirm")
		"favor", "quiz", "apprentice":
			note("is_selected", fill("is_selected"))
			var barred: bool = int(data.item(item()).get("importance", 0)) != 0 or use == &"enigma_berry"
			menu(["cancel"] if barred else [OFFERS[mode], "cancel"], _run_action)
		_: _offer_menu(use)


func _offer_menu(use: StringName) -> void:
	var entries: Array = []
	if mode == "battle":
		var usable: bool = Gen3ItemUse.battle_kind(data, item()) != &"none"
		entries = ["use", "cancel"] if usable else ["cancel"]
	elif mode == "toss":
		entries = ["toss", "cancel"]
	else:
		entries = (MENUS[engine][view.pocket] as Array).duplicate()
		if events.registered_item == item() and engine != &"ruby" and "register" in entries:
			entries[entries.find("register")] = "deselect"
	if entries[0] == "use" and page != &"pyramid":
		entries[0] = _use_label(use)
	if view.pocket == &"machines" and engine == &"emerald":
		view.words = ""
		view.machine = item()
	elif page == &"tm_case":
		note("is_selected", "")
		var sheet: Gen3MenuWindow = windows[&"note"]
		view.write_numbered(sheet.canvas.image, item(), sheet.inset + Vector2i(0, 2), sheet.ink, words("is_selected", {1: ""}))
	else:
		note("is_selected", fill("is_selected"))
	menu(entries, _run_action)


func _use_label(use: StringName) -> String:
	if use == &"mail" and mode == "field":
		return "check"
	if use == &"bike" and options.get("biking", false):
		return "walk"
	return "open" if CONTAINERS.has(use) and engine == &"firered" else "use"


func _run_action(action: String) -> void:
	match action:
		"use", "check", "walk", "open": _use()
		"bag_give" when mode == "favor": leave({"action": "chosen", "item": item(), "quantity": 1})
		"bag_give": _give()
		"toss": _toss()
		"register", "deselect":
			events.registered_item = item() if action == "register" else 0
			back_to_list()
		"bag_confirm", "bag_show": leave({"action": "chosen", "item": item(), "quantity": 1})
		"check_tag" when mode == "blender": nest(Gen3BerryTagScreen.new(data, events, {"item": item()}), _return_from_tag)
		"check_tag": leave({"action": "check_tag", "item": item()})
		_: back_to_list()


func _open_container(container: StringName) -> void:
	var inside: Dictionary = options.duplicate()
	inside.merge({"page": CONTAINERS[container], "pocket": PAGE_POCKETS[container][0]}, true)
	nest((get_script() as GDScript).new(data, events, inside), _return_from_container)


func _return_from_container(answer: Dictionary) -> void:
	if answer.get("action", "cancel") == "cancel":
		resume(back_to_list)
	else:
		finish(answer)


func _return_from_tag(_seen: Dictionary) -> void: # The cursor is on the last berry shown.
	open_pocket(view.pocket, true)
	resume(back_to_list)


func _use() -> void:
	windows.erase(&"note")
	if engine != &"firered":
		view.words = ""
	var refusal: String = _refusal()
	if not refusal.is_empty():
		refuse(refusal)
		return
	if mode == "battle":
		_use_in_battle()
		return
	var use: StringName = Gen3ItemUse.kind(data, item())
	if CONTAINERS.has(use):
		_open_container(use)
	elif use == &"machine" and engine != &"firered":
		_boot_machine()
	elif use in Gen3ItemUse.PARTY:
		_use_on_party()
	else:
		_use_here(use)


func _refusal() -> String: # The caller's own check: a `menu` text key, or nothing.
	if page == &"pyramid" and mode != "battle" and (bag.pocket_of(item()) in BARRED or Gen3PartyView.is_mail(item())):
		return "dads_advice"
	var check: Callable = options.get("item_check", Callable())
	return String(check.call(item())) if check.is_valid() else ""


func _use_here(use: StringName) -> void:
	match use:
		&"none", &"enigma_berry": refuse("dads_advice")
		&"coin_case": tell(words("coins", {1: bag.coins}), back_to_list)
		&"powder_jar": tell(words("powder", {1: int(options.get("powder", 0))}), back_to_list)
		&"repel": _use_repel()
		&"flute": _use_flute()
		&"poke_flute": _use_poke_flute()
		_: leave({"action": "use_field", "item": item()})


func _use_repel() -> void:
	var steps: int = int(Gen3FieldInput.FLAGS[engine]["repel"])
	if events.var_get(steps) != 0:
		refuse("repel_lingers")
		return
	_after(EFFECT_DELAY if engine != &"firered" else 1, func() -> void:
		effect("repel")
		_after(REPEL_SOUND_FRAMES, func() -> void:
			events.var_set(steps, int(data.item(item()).get("hold_effect_parameter", 0)))
			var used: String = fill_used("player_used")
			bag.take(view.pocket, view.list.at(), 1)
			tell(used, back_to_list)))


func fill_used(text: String) -> String:
	return words(text, {1: events.player_name, 2: item_name()})


func _use_flute() -> void:
	var flags: Array = FLUTES[engine]
	var white: bool = item() == WHITE_FLUTE
	events.flag_set(flags[0 if white else 1])
	events.flag_clear(flags[1 if white else 0])
	_after(EFFECT_DELAY, func() -> void:
		effect("flute")
		tell(fill_used("wild_lured" if white else "wild_repelled"), back_to_list))


func _use_poke_flute() -> void: # FieldUseFunc_PokeFlute.
	var woken: bool = false
	for index: int in events.party.size():
		woken = Gen3ItemEffect.use(data, events.party[index], AWAKENING) or woken
	if not woken:
		tell(words("flute_catchy"), back_to_list)
		return
	tell(words("flute_awake"), func() -> void:
		sounds.append({"kind": "fanfare", "id": POKE_FLUTE_FANFARE})
		tell(words("flute_woke"), back_to_list))


func _after(frames: int, then: Callable) -> void:
	var waited: Array[int] = [0]
	task(func() -> void:
		waited[0] += 1
		if waited[0] >= frames:
			task(Callable())
			then.call())


func _boot_machine() -> void: # ItemUseOutOfBattle_TMHM.
	var move: String = String(data.move(data.tmhm_move(item() - Gen3Bag.TM01 + 1)).get("name", ""))
	tell(words("booted_hm" if item() >= Gen3Bag.TM01 + 50 else "booted_tm"), func() -> void:
		sounds.append({"kind": "sound", "id": LOGIN_SOUND})
		task(func() -> void:
			if PokeButton.A in pressed or PokeButton.B in pressed:
				_confirm(words("machine_contains", {1: move}), _use_on_party)))


func _use_on_party() -> void:
	if events.party.is_empty():
		refuse("no_pokemon")
		return
	nest(Gen3PartyScreen.new(data, events, _party_options("use_item")), _return_from_party)


func _party_options(what: String) -> Dictionary:
	var passed: Dictionary = {"mode": what, "item": item()}
	for name: String in ["frame", "text_speed", "gender", "day", "map_section"]:
		if options.has(name):
			passed[name] = options[name]
	return passed


func _return_from_party(answer: Dictionary) -> void: # An evolution ends the page, since its scene is the caller's.
	if int(answer.get("evolve", 0)) != 0:
		finish(answer)
	else:
		resume(back_to_list)


func _use_in_battle() -> void:
	var use: StringName = Gen3ItemUse.battle_kind(data, item())
	if use == &"berry_pouch":
		_open_container(use)
	elif options.has("target") and use in [&"medicine", &"pp_recovery", &"enigma_berry", &"sacred_ash"]:
		var passed: Dictionary = _party_options("battle_item")
		passed.merge(options["target"], true)
		var chosen: int = item()
		nest(Gen3PartyScreen.new(data, events, passed), func(answer: Dictionary) -> void:
			if answer.get("action", "cancel") == "cancel":
				resume(back_to_list)
			else:
				finish({"action": "chosen", "item": chosen, "quantity": 1, "party": answer["party"], "slot": answer.get("slot", 0)}))
	else:
		leave({"action": "chosen", "item": item(), "quantity": 1})


func _held_refused() -> bool:
	return view.pocket == &"key" or view.important(item())


func _give() -> void:
	windows.erase(&"note")
	if engine == &"ruby":
		view.words = ""
	if page == &"pyramid" and Gen3PartyView.is_mail(item()):
		refuse("cant_write_mail")
	elif _held_refused():
		refuse("cant_be_held")
	elif events.party.is_empty():
		refuse("no_pokemon")
	else:
		nest(Gen3PartyScreen.new(data, events, _party_options("give_item")), _return_from_party)


func _give_from_party() -> void: # Task_ItemContext_GiveToParty.
	if page == &"pyramid" and Gen3PartyView.is_mail(item()):
		refuse("cant_write_mail")
	elif _held_refused():
		refuse("cant_be_held")
	else:
		leave({"action": "chosen", "item": item(), "quantity": 1})


func _toss() -> void:
	_count_out("toss_how_many", count(), func(number: int) -> void:
		note("toss_confirm", fill("toss_confirm", number))
		yes_no(func() -> void:
			var message: String = fill("tossed", number)
			bag.take(view.pocket, view.list.at(), number)
			_report(message), back_to_list, AREAS[engine]["yes_no"]))


func _count_out(prompt: String, most: int, then: Callable) -> void: # Asks how many, unless there is only one.
	if most == 1:
		then.call(1)
		return
	note(prompt, fill(prompt))
	pick_count(most, false, func(number: int) -> void:
		if number == 0:
			back_to_list()
		else:
			then.call(number))


func _report(message: String) -> void:
	windows.erase(&"yes_no")
	note("", message)
	hold(back_to_list)


func _deposit() -> void: # Task_ItemContext_Deposit.
	view.source = view.list.at()
	view.arrows = false
	_count_out("deposit_how_many", count(), func(number: int) -> void:
		if int(data.item(item()).get("importance", 0)) >= int(UNSTORABLE[engine]):
			_report(words("cant_store"))
		elif not bag.pc_add(item(), number):
			_report(words("no_room_pc"))
		else:
			var message: String = fill("deposited", number)
			bag.take(view.pocket, view.list.at(), number)
			_report(message))


func _sell() -> void: # Task_ItemContext_Sell.
	view.source = view.list.at()
	if unit_price() == 0:
		refuse("cant_buy")
	elif count() == 1 and engine != &"ruby":
		Gen3MoneyBox.open(self)
		_offer(1)
	else:
		tell(fill("sell_how_many"), func() -> void:
			Gen3MoneyBox.open(self)
			pick_count(mini(count(), HIGHEST_COUNT), true, func(number: int) -> void:
				if number == 0:
					back_to_list()
				else:
					_offer(number)))


func _offer(number: int) -> void:
	var price: int = unit_price() * number
	_confirm(fill("can_pay", price), func() -> void:
		var sold: String = fill("sold", price)
		tell(sold, func() -> void:
			effect("shop")
			bag.take(view.pocket, view.list.at(), number)
			bag.add_money(price)
			view.rows = bag.contents(view.pocket)
			view.list.resize(view.rows.size() + 1, view.window_rows())
			Gen3MoneyBox.open(self)
			hold(back_to_list)))


func _confirm(message: String, yes: Callable) -> void:
	tell(message, func() -> void: yes_no(yes, back_to_list, AREAS[engine]["sell_yes_no"]))
