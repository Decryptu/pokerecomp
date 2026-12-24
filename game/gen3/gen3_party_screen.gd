class_name Gen3PartyScreen
extends Gen3PartyItems # The party menu. `mode`: field, battle, battle_item, use_item (or a move `tutor` by number), give_item, give_mail, choose, choose_many or showcase.

const BADGE_FLAGS: Dictionary = {&"ruby": 0x807, &"firered": 0x820, &"emerald": 0x867} # `FLAG_BADGE01_GET`.
const FIELD_MOVES: Dictionary = { # `sFieldMoves`: the first [constant BADGE_MOVES] need the badge of their row.
	&"ruby": [15, 148, 249, 70, 57, 19, 291, 127, 100, 91, 290, 208, 135, 230],
	&"firered": [148, 15, 19, 70, 57, 249, 127, 100, 91, 208, 135, 230],
	&"emerald": [15, 148, 249, 70, 57, 19, 291, 127, 100, 91, 290, 208, 135, 230],
}
const BADGE_MOVES: Dictionary = {&"ruby": 8, &"firered": 7, &"emerald": 8}
const TELEPORT: int = 100
const DIG: int = 91
const MILK_DRINK: int = 208
const SOFT_BOILED: int = 135
const FIELD_WORDS: Dictionary = {148: "field_flash", 15: "field_cut", 19: "field_fly", 70: "field_strength", 57: "field_surf", 249: "field_rock_smash", 127: "field_waterfall",
	100: "field_teleport", 91: "field_dig", 208: "field_heal", 135: "field_heal", 230: "field_sweet_scent"}
const ORDER_WORDS: Array[String] = ["first", "second", "third", "fourth"]
const HELP_AREA := Rect2i(0, 13, 18, 3)
const MULTI_ORDER: Array[int] = [0, 3, 1, 2, 4, 5] # `BufferBattlePartyOrder` beside a partner, then `sMultiBattleOrder`.
const MULTI_SUMMARY: Array[int] = [0, 2, 3, 1, 4, 5]
const SHOWCASE_SLIDE: int = 256
const SHOWCASE_FRAMES: int = 256
const SHOWCASE_SOUND: int = 120 # `SE_M_HARDEN`.

var mode: String = "field"
var entered: Array[int] = [] # The slots a `choose_many` has so far, in order.


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	mode = String(options.get("mode", "field"))
	item = int(options.get("item", 0))
	var active: Array = options.get("active", [])
	if mode == "showcase":
		view.layout = &"showcase"
	elif options.has("team"):
		view.layout = &"multi"
		order = MULTI_ORDER.duplicate()
	elif bool(options.get("double", active.size() > 1)):
		view.layout = &"double"
	if options.has("order"):
		order.assign(options["order"])
	else:
		_lead_with(options.get("front", active))
	show_party()
	view.chosen = clampi(slot_of(int(options.get("index", order[0] if not order.is_empty() else 0))), 0, 5)
	match mode:
		"use_item": item_notes()
		"choose_many":
			view.many = true
			_mark_entries()
		"held_items": _mark_holders()
		"choose": _mark_able()
		"showcase":
			view.chosen = CANCELLED
			_slide_partner(SHOWCASE_SLIDE)
	if mode == "use_item" and item == SACRED_ASH:
		fade_in(heal_all)
	else:
		resume(begin)


func _lead_with(front: Array) -> void: # `UpdatePartyToBattleOrder`: whoever fights stands first.
	for place: int in front.size():
		var at: int = order.find(int(front[place]))
		if at >= 0:
			order[at] = order[place]
			order[place] = int(front[place])


func _slide_partner(from: int) -> void:
	for slot: int in Gen3PartyView.ALLIES[&"showcase"]:
		view.slides[slot] = from


func _show_partner() -> void: # `Task_MultiPartnerPartySlideIn`, then a pause that no button shortens.
	var from: int = int(view.slides[3]) - 8
	_slide_partner(from)
	if from == 0:
		sounds.append({"kind": "sound", "id": SHOWCASE_SOUND})
		wait(SHOWCASE_FRAMES, leave.bind({}))


func begin() -> void: # The page's own question, asked again after each answer that keeps it open.
	view.source = -1
	match mode:
		"use_item": choose_target()
		"battle_item":
			prompt("use_which")
			pick(_battle_target)
		"give_item":
			prompt("give_which")
			pick(_chosen_to_hold)
		"give_mail":
			prompt("give_which")
			pick(_chosen_for_mail)
		"choose_many":
			prompt("choose_confirm" if has_words("choose_confirm") else "choose_mon")
			pick(_open_actions, _confirm_entries)
		"held_items":
			prompt(_question())
			_mark_holders()
			pick(_open_held)
		"choose":
			prompt(String(options.get("prompt", _question())))
			pick(_chosen)
		"showcase": task(_show_partner)
		_:
			prompt(_question())
			pick(_open_actions)


func _question() -> String: # `ShouldUseChooseMonText`.
	var able: int = team().filter(func(mon: Dictionary) -> bool: return not mon.is_empty() and (mon["egg"] or int(mon["hp"]) != 0)).size()
	return "choose_mon" if able > 1 or options.get("reason", "") == "fainted" else "choose_cancel"


func _cancelled() -> void:
	if mode == "battle" and String(options.get("reason", "choice")) in ["fainted", "baton_pass"]:
		effect("failure")
		return
	sound("select")
	leave({"action": "cancel"})


func _chosen(slot: int) -> void:
	if slot == CANCELLED:
		_cancelled()
	elif options.has("filter") and not (options["filter"] as Callable).call(mon_at(slot)):
		effect("failure")
	else:
		sound("select")
		leave({"action": "chosen", "party": order[slot]})


func _battle_target(slot: int) -> void: # The battle applies the item itself, so this only refuses one that could do nothing.
	if slot == CANCELLED:
		_cancelled()
		return
	var mon: Dictionary = mon_at(slot)
	if mon["egg"]:
		effect("failure")
		return
	sound("select")
	if Gen3ItemEffect.needs_move(data, item):
		choose_move(mon, func(move_slot: int) -> void:
			if move_slot == CANCELLED:
				begin()
			else:
				_answer_target(mon, slot, move_slot))
	else:
		_answer_target(mon, slot, 0)


func _answer_target(mon: Dictionary, slot: int, move_slot: int) -> void:
	var row: PackedByteArray = Gen3ItemEffect.row(data, item)
	var fights: bool = order[slot] in options.get("active", [])
	var volatile: bool = not row.is_empty() and (row[3] & 1 != 0 or row[0] & INFATUATION != 0)
	if fights and volatile or Gen3ItemEffect.use(data, mon.duplicate(true), item, move_slot):
		leave({"action": "chosen", "party": order[slot], "slot": move_slot})
	else:
		_refuse()


func _open_actions(slot: int) -> void:
	if slot == CANCELLED:
		_cancelled()
	else:
		sound("select")
		_reopen()


func _reopen() -> void: # The chosen Pokémon's menu, which every page opened from it returns to.
	var slot: int = view.chosen
	var rows: Array = _action_rows(mon_at(slot))
	prompt("what_mon" if engine == &"ruby" and mode == "field" or engine != &"ruby" else "choose_mon", named(mon_at(slot)))
	var blue: Array = range(rows.size()).filter(func(row: int) -> bool: return rows[row] is int)
	var labels: Array = rows.map(func(row: Variant) -> String: return String(row["label"]) if row is Dictionary else String(data.move(row)["name"]) if row is int else words(row))
	actions("battle" if mode != "field" else "actions", labels, func(row: int) -> void: _act(rows[row] if row >= 0 else "cancel"),
		{"blue": blue, "wrap": rows.size() > 3 or engine == &"ruby", "moved": func(row: int) -> void: _describe(rows[row])})


func _action_rows(mon: Dictionary) -> Array: # `SetPartyMonFieldSelectionActions` and `GetPartyMenuActionsType`: texts by name, and field moves as numbers.
	var alone: bool = view.party.size() == 1
	match mode:
		"battle":
			var send: Array = [] if mon["egg"] or alone else ["send_out" if options.get("reason", "") == "fainted" else "shift"]
			return send + ["summary", "cancel"]
		"choose_many":
			var slot: int = view.chosen
			return ([] if view.notes.get(slot) == "not_able" else ["no_entry" if slot in entered else "enter"]) + ["summary", "cancel"]
	var hall: StringName = events.hall
	if hall == &"partners":
		return ["summary", "switch", "cancel"]
	var moves: Array = [] if mon["egg"] else (mon["moves"] as Array).map(func(move: Variant) -> int: return int(move)).filter(func(move: int) -> bool: return move in FIELD_MOVES[engine])
	var rows: Array = moves + ["summary"] if engine == &"ruby" else ["summary"] + moves
	if hall == &"pike":
		return rows + ["cancel"]
	if not alone:
		rows.append("switch")
	if not mon["egg"]:
		rows.append("mail" if Gen3PartyView.is_mail(int(mon["item"])) else "item")
	return rows + Gen2ModHost.instance().party_member_entries(order[view.chosen] + 1) + ["cancel"]


func _describe(row: Variant) -> void: # FireRed's bar over a field move.
	close(&"help")
	if engine == &"firered" and row is int:
		var window: Gen3MenuWindow = open(&"help", HELP_AREA, &"help", &"help")
		window.text(Vector2i(3, 6), words(FIELD_WORDS[row]), pair(window.palette, [1, 2]), Gen3Font.NORMAL, 14)


func _act(row: Variant) -> void:
	if row is int:
		_field_move(row)
		return
	if row is Dictionary: # A mod's own.
		(row["handler"] as Callable).call(order[view.chosen] + 1)
		begin()
		return
	match row:
		"summary": _open_summary()
		"switch": _choose_switch()
		"item": _item_menu()
		"mail": _mail_menu()
		"shift", "send_out": _send_out()
		"enter": _enter()
		"no_entry":
			entered.erase(view.chosen)
			_mark_entries()
			begin()
		_: begin()


func _open_summary() -> void:
	var shown: Array = (MULTI_SUMMARY if view.layout == &"multi" else range(view.party.size())).filter(view.has_mon)
	var mons: Array = shown.map(func(slot: int) -> Dictionary: return view.party[slot])
	nest(Gen3SummaryScreen.new(data, events, _page_options({"index": shown.find(view.chosen), "party": mons, "borrowed": team().slice(Gen3Battle.PARTNER_START) if options.has("team") else [], "locked": mode in ["battle", "battle_item"]})), func(answer: Dictionary) -> void:
		view.chosen = shown[int(answer["index"])] if answer.has("index") else view.chosen
		resume(_reopen))


func _choose_switch() -> void:
	view.source = view.chosen
	prompt("move_where")
	pick(func(slot: int) -> void:
		sound("select")
		var from: int = view.source
		if slot == CANCELLED or slot == from:
			view.chosen = from if slot == CANCELLED else slot
			begin()
		else:
			close(&"prompt")
			swap_slots(from, slot, begin))


func _send_out() -> void: # `TrySwitchInPokemon`.
	var refusal: Variant = _send_refusal(current(), order[view.chosen])
	if refusal == null:
		leave({"action": "chosen", "party": order[view.chosen]})
		return
	effect("failure")
	close(&"prompt")
	say(refusal, _settle.bind(refusal), layout("message"), &"user")


func _send_refusal(mon: Dictionary, index: int) -> Variant: # Its message, or null.
	if view.is_ally(view.chosen):
		return (options.get("blocked", {}) as Dictionary).get(index)
	if int(mon["hp"]) == 0:
		return words("no_energy", named(mon))
	if index in options.get("active", []):
		return words("already_in_battle", named(mon))
	if mon["egg"]:
		return words("egg_cant_battle")
	return (options.get("blocked", {}) as Dictionary).get(index)


func _settle(message: String) -> void: # A line that did not wait for a button itself does so now.
	if message.contains("PAUSE_UNTIL_PRESS"):
		begin()
	else:
		press(begin)


func _field_move(move: int) -> void: # `CursorCb_FieldMove`.
	var row: int = (FIELD_MOVES[engine] as Array).find(move)
	if row < int(BADGE_MOVES[engine]) and not events.flag_get(int(BADGE_FLAGS[engine]) + row):
		notice("need_badge", {}, begin)
		return
	if move in [MILK_DRINK, SOFT_BOILED]:
		if int(current()["hp"]) > int(current()["stats"][0]) / 5:
			_share_health()
		else:
			field_message("not_enough_hp", begin)
		return
	var refusal: String = String((options["field_move"] as Callable).call(order[view.chosen], move)) if options.has("field_move") else ""
	if refusal != "":
		field_message(refusal, begin)
		return
	var answer: Dictionary = {"action": "field_move", "party": order[view.chosen], "move": move}
	var map: String = String(options.get({TELEPORT: "heal_map", DIG: "escape_map"}.get(move, ""), ""))
	if map != "" and engine != &"ruby":
		close(&"prompt")
		ask(words("return_to_heal" if move == TELEPORT else "escape_from_here", {1: map}), leave.bind(answer), begin, layout("message"), &"user")
	else:
		leave(answer)


func _share_health() -> void: # fldeff_softboiled.c.
	view.source = view.chosen
	prompt("use_which")
	pick(_share_with)


func _share_with(slot: int) -> void:
	var from: int = view.source
	if slot == CANCELLED:
		sound("select")
		begin()
		return
	var taker: Dictionary = mon_at(slot)
	var giver: Dictionary = mon_at(from)
	if int(taker["hp"]) == 0 or slot == from or int(taker["hp"]) == int(taker["stats"][0]):
		sound("select")
		notice("no_effect", {}, _share_health_again.bind(from))
		return
	var share: int = int(giver["stats"][0]) / 5
	var before: int = int(giver["hp"])
	giver["hp"] = before - share
	effect("use_item")
	count_hp(from, before, func() -> void:
		var had: int = int(taker["hp"])
		taker["hp"] = mini(had + share, int(taker["stats"][0]))
		effect("use_item")
		count_hp(slot, had, func() -> void: notice("hp_restored", named(taker, int(taker["hp"]) - had), begin)))


func _share_health_again(from: int) -> void:
	view.source = from
	prompt("use_which")
	pick(_share_with)


func _item_menu() -> void: # GIVE, TAKE, CANCEL.
	var mon: Dictionary = current()
	prompt("what_item", named(mon))
	actions("items", [words("give"), words("take"), words("cancel")], _item_action.bind(mon), {"wrap": false})


func _item_action(row: int, mon: Dictionary) -> void:
	match row:
		0: nest(Gen3BagScreen.new(data, events, _page_options({"mode": "give"})), _given_from_bag.bind(mon))
		1: _take_item(mon)
		_: begin()


func _given_from_bag(answer: Dictionary, mon: Dictionary) -> void:
	close(&"prompt")
	var given: int = int(answer.get("item", 0)) if answer.get("action", "") == "chosen" else 0
	if given != 0 and int(mon["item"]) == 0 and Gen3PartyView.is_mail(given):
		_hold(mon, given, begin)
	else:
		resume(_reopen if given == 0 else _hold.bind(mon, given, begin))


func _mark_holders() -> void: # `DisplayPartyPokemonDataForBattlePyramidHeldItem`.
	for slot: int in view.party.size():
		view.notes[slot] = "have" if int(mon_at(slot)["item"]) != 0 else "dont_have"


func _open_held(slot: int) -> void: # `ACTIONS_TAKEITEM_TOSS`: what the Battle Pyramid's bag had no room for.
	if slot == CANCELLED:
		_cancelled()
		return
	sound("select")
	var mon: Dictionary = mon_at(slot)
	if int(mon["item"]) == 0:
		notice("not_holding", named(mon), begin)
		return
	prompt("holds_one", named(mon, data.item(int(mon["item"]))["name"]))
	actions("items", [words("take"), words("toss"), words("cancel")], func(row: int) -> void: [_take_item.bind(mon), _toss_held.bind(mon), begin, begin][row].call(), {"wrap": false})


func _toss_held(mon: Dictionary) -> void: # `CursorCb_Toss`.
	var name: Dictionary = {1: data.item(int(mon["item"]))["name"]}
	close(&"prompt")
	ask(words("throw_away", name), func() -> void:
		mon["item"] = 0
		notice("thrown_away", name, begin), begin, layout("message"), &"user")


func _mail_menu() -> void: # READ, TAKE, CANCEL.
	var mon: Dictionary = current()
	prompt("what_mail" if has_words("what_mail") else "what_item", named(mon))
	actions("mail", [words("read"), words("take"), words("cancel")], _mail_action.bind(mon), {"wrap": engine == &"ruby"})


func _mail_action(row: int, mon: Dictionary) -> void:
	match row:
		0: leave({"action": "read_mail", "party": order[view.chosen]})
		1: _take_mail(mon)
		_: begin()


func _chosen_to_hold(slot: int) -> void:
	if slot == CANCELLED:
		_cancelled()
	elif mon_at(slot)["egg"]:
		effect("failure")
	else:
		sound("select")
		_hold(mon_at(slot), item, leave.bind({"action": "used", "party": order[slot], "evolve": 0}), leave.bind({"action": "cancel"}))


func _chosen_for_mail(slot: int) -> void: # `TryGiveMailToSelectedMon` with option `letter`, a [Gen3Mailbox] row.
	if slot == CANCELLED:
		_cancelled()
	elif mon_at(slot)["egg"]:
		effect("failure")
	elif int(mon_at(slot)["item"]) != 0:
		sound("select")
		notice("mail_cant_hold", {}, leave.bind({"action": "cancel"}))
	else:
		sound("select")
		Gen3Mailbox.give(mon_at(slot), options["letter"])
		notice("mail_given", {}, leave.bind({"action": "given", "party": order[slot]}))


func _hold(mon: Dictionary, given: int, then: Callable, refused: Callable = then) -> void: # `Task_GiveHoldItem` and `Task_SwitchHoldItemsPrompt`.
	var old: int = int(mon["item"])
	if old == 0:
		_supply(given)
		_put(mon, given, then)
	elif Gen3PartyView.is_mail(old):
		notice("remove_mail", {}, refused)
	else:
		close(&"prompt")
		ask(words("already_holding", named(mon, data.item(old)["name"])), _swap_held.bind(mon, given, then, refused), refused, layout("message"), &"user")


func _swap_held(mon: Dictionary, given: int, then: Callable, refused: Callable) -> void:
	var old: int = int(mon["item"])
	_supply(given)
	if not events.bag.add(old, 1):
		_supply(given, true)
		notice("bag_full", _bag_name(), refused)
	elif engine == &"ruby" and Gen3PartyView.is_mail(given):
		notice("received_item", named(mon, data.item(old)["name"]), _put.bind(mon, given, then))
	else:
		_put(mon, given, then)


func _put(mon: Dictionary, given: int, then: Callable) -> void: # A letter is written before its line, which Ruby words the same after a switch.
	if Gen3PartyView.is_mail(given):
		nest(Gen3EasyChatScreen.new(data, events, _page_options({"kind": Gen3EasyChatScreen.Kind.MAIL})), _written.bind(mon, given, then))
	else:
		_tell_held(mon, given, then)


func _tell_held(mon: Dictionary, given: int, then: Callable) -> void: # `DisplayGaveHeldItemMessage` or `DisplaySwitchedHeldItemMessage`.
	var old: int = int(mon["item"])
	mon["item"] = given
	if old == 0 or engine == &"ruby" and Gen3PartyView.is_mail(given):
		notice("given_item", named(mon, data.item(given)["name"]), then)
	else:
		notice("switched_item", {1: data.item(given)["name"], 2: data.item(old)["name"]}, then)


func _written(answer: Dictionary, mon: Dictionary, given: int, then: Callable) -> void: # `CB2_ReturnToPartyMenuFromWritingMail`: with nothing written, everything goes back.
	var old: int = int(mon["item"])
	if not answer.is_empty():
		mon["mail"] = Gen3Mailbox.letter(given, events.player_name, events.trainer_id, int(mon["species"]), answer["words"])
		resume(_tell_held.bind(mon, given, then))
		return
	if old != 0:
		events.bag.remove(old, 1)
	_supply(given, true)
	if mode == "give_item":
		finish({"action": "cancel"})
	else:
		resume(begin if engine == &"ruby" else _reopen)


func _supply(given: int, back: bool = false) -> void: # The item to hold leaves the bag, or the PC with option `from_pc`; [param back] returns it.
	var from_pc: bool = options.get("from_pc", false)
	if back:
		(events.bag.pc_add if from_pc else events.bag.add).call(given, 1)
	elif not from_pc:
		events.bag.remove(given, 1)
	else:
		events.bag.pc_take(events.bag.pc_contents().find_custom(func(slot: Vector2i) -> bool: return slot.x == given), 1)


func _bag_name() -> Dictionary: # FireRed's line names the bag.
	return {1: "BAG"}


func _take_item(mon: Dictionary) -> void: # `CursorCb_TakeItem`.
	var old: int = int(mon["item"])
	if old == 0:
		notice("not_holding", named(mon), begin)
	elif not events.bag.add(old, 1):
		notice("bag_full", _bag_name(), begin)
	else:
		mon["item"] = 0
		notice("received_item", named(mon, data.item(old)["name"]), begin)


func _take_mail(mon: Dictionary) -> void: # `CursorCb_TakeMail`; option `mailbox` takes the row and answers whether the PC had room.
	close(&"prompt")
	var strip := func() -> void:
		ask(words("mail_lost"), func() -> void:
			if events.bag.add(int(mon["item"]), 1):
				mon["item"] = 0
				mon.erase("mail")
				notice("mail_taken", {}, begin)
			else:
				notice("bag_full", _bag_name(), begin), begin, layout("message"), &"user")
	if not options.has("mailbox"):
		strip.call()
		return
	ask(words("send_mail"), func() -> void:
		if (options["mailbox"] as Callable).call(mon):
			mon["item"] = 0
			notice("mail_sent", {}, begin)
		else:
			notice("mailbox_full", {}, begin), strip, layout("message"), &"user")


func _mark_entries() -> void: # `DisplayPartyPokemonDataForChooseHalf`.
	for slot: int in view.party.size():
		var mon: Dictionary = mon_at(slot)
		var able: bool = not mon["egg"] and (not options.has("filter") or (options["filter"] as Callable).call(mon))
		view.notes[slot] = "not_able" if not able else (ORDER_WORDS[entered.find(slot)] if slot in entered else "able")


func _mark_able() -> void: # `DisplayPartyPokemonDataForContest`, which bars nobody from being chosen.
	for slot: int in view.party.size() if options.has("able") else 0:
		view.notes[slot] = "able" if (options["able"] as Callable).call(mon_at(slot)) else "not_able"


func _enter() -> void: # `CursorCb_Enter`.
	var most: int = int(options.get("max", 3))
	if entered.size() >= most:
		effect("failure")
		var name: String = "no_more_than_two" if most == 2 and has_words("no_more_than_two") else "no_more_than"
		notice(name, {1: most}, begin)
		return
	entered.append(view.chosen)
	_mark_entries()
	if entered.size() == most:
		view.chosen = Gen3PartyView.CONFIRM
	begin()


func _confirm_entries() -> void: # `CheckBattleEntriesAndGetMessage`.
	var refusal: String = _entry_refusal()
	if refusal != "":
		effect("failure")
		prompt(refusal, {1: options.get("min", 1)})
		press(begin)
		return
	sound("select")
	leave({"action": "chosen_many", "party": entered.map(func(slot: int) -> int: return order[slot])})


func _entry_refusal() -> String:
	var least: int = int(options.get("min", 1))
	if entered.size() < least:
		return "no_mon_for_battle" if least == 1 else ("two_needed" if least == 2 and has_words("two_needed") else "mons_needed")
	if not bool(options.get("unique", true)):
		return ""
	for at: int in entered.size():
		for other: int in range(at + 1, entered.size()):
			var first: Dictionary = mon_at(entered[at])
			var second: Dictionary = mon_at(entered[other])
			if first["species"] == second["species"]:
				return "cant_be_same"
			if int(first["item"]) != 0 and first["item"] == second["item"]:
				return "no_identical_items"
	return ""
