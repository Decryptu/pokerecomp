class_name Gen3PartyItems
extends Gen3PartyMenu # What an item from the bag does to the Pokémon it is used on: medicine, vitamins, PP items, machines, RARE CANDY and stones.

const BLUE_FLUTE: int = 39
const RED_FLUTE: int = 41
const SACRED_ASH: int = 45
const CURE_ALL: int = 0x3F
const CURE_WORDS: Dictionary = {0x20: "woke_up", 0x10: "cured_poison", 0x08: "burn_healed", 0x04: "thawed_out", 0x02: "cured_paralysis", 0x01: "snapped_out"} # `GetItemEffectType`'s order.
const INFATUATION: int = 0x80 # In an effect's first byte.
const STAT_WORDS: Array[String] = ["stat_hp", "stat_attack", "stat_defense", "stat_speed", "stat_sp_attack", "stat_sp_defense"]
const STAT_ORDER: Array[int] = [0, 1, 2, 4, 5, 3] # The level-up window's rows.
const HM01: int = 339
const NO_MOVE: String = "-"
const PLUS: Dictionary = {&"ruby": [0xFC, 0x0C, 0xFB, 0xFF], &"firered": [0xF9, 4, 0xFF], &"emerald": [0xF9, 4, 0xFF]} # `{TALL_PLUS}` and `gText_Plus`.
const GROWTH_X: Dictionary = {&"ruby": [46, 64], &"firered": [56, 80], &"emerald": [56, 80]} # The level-up window's signs, and its numbers' right edge.

var item: int = 0


func is_machine() -> bool:
	return options.has("tutor") or item >= Gen3Bag.TM01 and item <= Gen3Bag.HM08


func machine_move() -> int:
	return Gen3Mon.tutor_move(data, int(options["tutor"])) if options.has("tutor") else data.tmhm_move(item - Gen3Bag.TM01 + 1)


func item_notes() -> void: # What each slot shows in its HP's place for a machine or a stone.
	view.notes = {}
	for slot: int in view.party.size():
		var mon: Dictionary = mon_at(slot)
		if is_machine():
			view.notes[slot] = "learned" if machine_move() in mon["moves"] and not mon["egg"] else ("able" if _learns(mon) else "not_able")
		elif is_stone() and (mon["egg"] or Gen3Mon.item_evolution(data, mon, item) == 0):
			view.notes[slot] = "no_use"


func is_stone() -> bool:
	if not (data.item(item).get("evolution", {}) as Dictionary).is_empty():
		return true
	var effect: PackedByteArray = Gen3ItemEffect.row(data, item)
	return not effect.is_empty() and effect[4] & Gen3ItemEffect.EVOLUTION_STONE != 0


func _learns(mon: Dictionary) -> bool:
	if options.has("tutor"):
		return not mon["egg"] and Gen3Mon.can_learn_tutor(data, int(mon["species"]), int(options["tutor"]))
	return not mon["egg"] and Gen3Mon.can_learn_machine(data, int(mon["species"]), item - Gen3Bag.TM01)


func named(mon: Dictionary, second: Variant = "", third: Variant = "") -> Dictionary:
	return {1: mon["nickname"], 2: second, 3: third}


func use_on(slot: int) -> void: # `gItemUseCB` on the slot A chose.
	var mon: Dictionary = mon_at(slot)
	if mon["egg"] and not is_machine():
		effect("failure")
		return
	sound("select")
	if is_machine():
		_teach_machine(mon)
	elif Gen3ItemEffect.needs_move(data, item):
		choose_move(mon, func(move_slot: int) -> void:
			if move_slot == CANCELLED:
				choose_target()
			else:
				_apply(mon, move_slot))
	else:
		_apply(mon, 0)


func choose_target() -> void:
	prompt("teach_which" if is_machine() else "use_which")
	pick(func(slot: int) -> void:
		if slot == CANCELLED:
			sound("select")
			leave({"action": "cancel"})
		else:
			use_on(slot))


func choose_move(mon: Dictionary, then: Callable) -> void: # `ShowMoveSelectWindow`.
	var effect_row: PackedByteArray = Gen3ItemEffect.row(data, item)
	prompt("restore_which" if effect_row[4] & 0x08 != 0 else "boost_which")
	var labels: Array = (mon["moves"] as Array).map(func(move: Variant) -> String: return String(data.move(int(move))["name"]))
	while labels.size() < Gen3Mon.MOVES:
		labels.append(NO_MOVE)
	var moves: Rect2i = layout("moves")
	choose(&"menu", moves, labels, func(row: int) -> void:
		close(&"menu")
		if row >= (mon["moves"] as Array).size():
			choose_move(mon, then)
		else:
			then.call(row), {"wrap": false if engine != &"ruby" else true})


func _refuse(name: String = "no_effect", values: Dictionary = {}) -> void:
	notice(name, values, leave.bind({"action": "cancel"}))


func _spend() -> void:
	events.bag.remove(item, 1)


func _used(evolve: int = 0) -> void:
	leave({"action": "used", "party": order[view.chosen], "evolve": evolve})


func _apply(mon: Dictionary, move_slot: int) -> void: # `ItemUseCB_Medicine`, `ItemUseCB_TryRestorePP`, `ItemUseCB_RareCandy` and `ItemUseCB_EvolutionStone`.
	var row: PackedByteArray = Gen3ItemEffect.row(data, item)
	if is_stone():
		_evolve(mon)
	elif row.is_empty():
		_refuse()
	elif row[3] & Gen3ItemEffect.LEVEL_UP != 0:
		_raise_level(mon)
	else:
		_treat(mon, move_slot, row)


func _evolve(mon: Dictionary) -> void:
	var target: int = Gen3Mon.item_evolution(data, mon, item)
	if target == 0 or Gen3Mon.hold_effect(data, mon) == Gen3Mon.HOLD_PREVENT_EVOLVE and engine != &"ruby":
		_refuse()
		return
	effect("use_item")
	_spend()
	if int((data.item(item).get("evolution", {}) as Dictionary).get("method", 0)) == Gen2Layout.EVOLVE_TRADE:
		Gen3Mon.spend_trade_item(data, mon)
	_used(target)


func _treat(mon: Dictionary, move_slot: int, row: PackedByteArray) -> void:
	var before: Dictionary = mon.duplicate(true)
	if not Gen3ItemEffect.use(data, mon, item, move_slot, int(options.get("map_section", -1))):
		_refuse()
		return
	if item >= BLUE_FLUTE and item <= RED_FLUTE:
		effect("flute")
	else:
		effect("use_item")
		_spend()
	var gained: int = int(mon["hp"]) - int(before["hp"])
	if gained > 0 and mon["stats"][0] == before["stats"][0]:
		count_hp(view.chosen, int(before["hp"]), func() -> void: notice(_healed_words(before), named(mon, gained), _used))
	else:
		var told: Array = _effect_words(mon, before, move_slot, row)
		notice(told[0], told[1], _used)


func _healed_words(before: Dictionary) -> String:
	return "regained_health" if int(before["hp"]) == 0 and has_words("regained_health") else "hp_restored"


func count_hp(slot: int, from: int, then: Callable) -> void: # `PartyMenuModifyHP`: one point a frame.
	close(&"prompt")
	var to: int = int(mon_at(slot)["hp"])
	view.shown_hp[slot] = from
	task(func() -> void:
		var shown: int = int(view.shown_hp[slot])
		view.shown_hp[slot] = move_toward(shown, to, 1)
		if shown == to:
			view.shown_hp.erase(slot)
			then.call())


func _effect_words(mon: Dictionary, before: Dictionary, move_slot: int, row: PackedByteArray) -> Array: # `GetMedicineItemEffectMessage`.
	if row[3] & CURE_ALL == CURE_ALL:
		return ["became_healthy", named(mon)]
	for bit: int in CURE_WORDS:
		if row[3] & bit != 0:
			return [CURE_WORDS[bit], named(mon)]
	for stat: int in STAT_WORDS.size():
		if int(mon["evs"][stat]) < int(before["evs"][stat]):
			return ["friendly_fell" if mon["friendship"] != before["friendship"] else "adores_fell", named(mon, words(STAT_WORDS[stat]))]
	for stat: int in STAT_WORDS.size():
		if int(mon["evs"][stat]) > int(before["evs"][stat]):
			return ["stat_raised", named(mon, words(STAT_WORDS[stat]))]
	if mon["pp_ups"] != before["pp_ups"]:
		return ["pp_increased", {1: data.move(int(mon["moves"][move_slot]))["name"]}]
	if mon["friendship"] != before["friendship"] and has_words("friendly_cant_fall"):
		return ["friendly_cant_fall", named(mon, words(STAT_WORDS[_lowered_stat(row)]))]
	return ["pp_restored", named(mon)]


func _lowered_stat(row: PackedByteArray) -> int: # `ItemEffectToStatString` for a berry whose stat was already bare.
	for index: int in Gen3ItemEffect.HP_EV_STATS.size():
		if row[4] >> index & 1 != 0:
			return Gen3ItemEffect.HP_EV_STATS[index]
	for index: int in Gen3ItemEffect.OTHER_EV_STATS.size():
		if row[5] >> index & 1 != 0:
			return Gen3ItemEffect.OTHER_EV_STATS[index]
	return 0


func _raise_level(mon: Dictionary) -> void: # `ItemUseCB_RareCandy`.
	if int(mon["level"]) >= Gen3Mon.MAX_LEVEL:
		_refuse()
		return
	var old: Array = (mon["stats"] as Array).duplicate()
	var raised: Dictionary = mon.duplicate(true)
	raised["exp"] = Gen3Mon.exp_for_level(data, int(mon["species"]), int(mon["level"]) + 1)
	Gen3Mon.calculate_stats(data, raised)
	Gen3ItemEffect.use(data, mon, item, 0, int(options.get("map_section", -1)), int(raised["stats"][0]) - int(old[0]))
	_spend()
	fanfare("level_up")
	var ends: int = clock + LEVEL_UP_FRAMES
	notice("elevated", named(mon, mon["level"]), func() -> void:
		wait(maxi(ends - clock, 0), func() -> void:
			press(_show_growth.bind(mon, old))))


func _show_growth(mon: Dictionary, old: Array) -> void: # `DrawLevelUpWindowPg1` and `Pg2`.
	_stat_page(func(stat: int) -> int: return int(mon["stats"][stat]) - int(old[stat]), true)
	press(func() -> void:
		_stat_page(func(stat: int) -> int: return int(mon["stats"][stat]), false)
		press(func() -> void:
			close(&"stats")
			_learn_level_moves(mon, Gen3Mon.moves_at_level(data, int(mon["species"]), int(mon["level"])))))


func _stat_page(value: Callable, growth: bool) -> void:
	var window: Gen3MenuWindow = open(&"stats", layout("stats"))
	for row: int in STAT_ORDER.size():
		var number: int = value.call(STAT_ORDER[row])
		var at := Vector2i(0, row * 15)
		if engine == &"ruby":
			at = Vector2i(row / 3 * 72, row % 3 * 16)
		window.text(at, words(STAT_WORDS[STAT_ORDER[row]]))
		if growth:
			window.text(at + Vector2i(GROWTH_X[engine][0], 0), PackedByteArray(PLUS[engine]) if number >= 0 else NO_MOVE)
		window.text_right(at + Vector2i(GROWTH_X[engine][1], 0), str(absi(number)))


func _learn_level_moves(mon: Dictionary, moves: Array) -> void: # `MonTryLearningNewMove`, then `PartyMenuTryEvolution`.
	if moves.is_empty():
		_used(Gen3Mon.level_evolution(data, mon, bool(options.get("day", true))))
		return
	var next: Callable = _learn_level_moves.bind(mon, moves.slice(1))
	var move: int = int(moves[0])
	if move in mon["moves"]:
		next.call()
	elif Gen3Mon.add_move(data, mon, move):
		_tell_learned(mon, move, next)
	else:
		offer_replace(mon, move, next, next)


func _tell_learned(mon: Dictionary, move: int, then: Callable) -> void: # `Task_LearnedMove`, then its fanfare.
	notice("learned_move", named(mon, data.move(move)["name"]), func() -> void:
		fanfare("level_up")
		wait(LEVEL_UP_FRAMES, press.bind(then)))


func _teach_machine(mon: Dictionary) -> void: # `ItemUseCB_TMHM`.
	var move: int = machine_move()
	var names: Dictionary = named(mon, data.move(move)["name"])
	var knows: bool = move in mon["moves"] and not mon["egg"]
	if knows and (engine == &"ruby" or _learns(mon)):
		_refuse("already_knows", names)
	elif not _learns(mon):
		_refuse("cant_learn", names)
	elif Gen3Mon.add_move(data, mon, move):
		_machine_done(mon)
		_tell_learned(mon, move, _used)
	else:
		offer_replace(mon, move, _used, leave.bind({"action": "cancel"}), _machine_done.bind(mon))


func _machine_done(mon: Dictionary) -> void:
	if options.has("tutor"):
		return
	Gen3Mon.adjust_friendship(data, mon, Gen3Mon.Friendship.LEARN_TMHM, int(options.get("map_section", -1)), events.random)
	if item < HM01:
		_spend()


func offer_replace(mon: Dictionary, move: int, learned: Callable, refused: Callable, paid: Callable = Callable()) -> void: # `DisplayLearnMoveMessage`'s loop: four moves are known already.
	var names: Dictionary = named(mon, data.move(move)["name"])
	var stop := func() -> void:
		ask(words("stop_learning", names), func() -> void: notice("not_learned", names, refused), offer_replace.bind(mon, move, learned, refused, paid), layout("message"), &"user")
	close(&"prompt")
	ask(words("needs_replace", names), func() -> void:
		notice("which_forget", names, func() -> void:
			nest(Gen3SummaryScreen.new(data, events, _page_options({"index": order[view.chosen], "forget_move": move})), func(answer: Dictionary) -> void:
				close(&"message")
				var slot: int = int(answer.get("slot", -1))
				resume(stop if slot < 0 else _forget.bind(mon, slot, move, learned, paid)))), stop, layout("message"), &"user")


func _page_options(more: Dictionary) -> Dictionary: # What the player set, for a page opened from this one.
	for name: String in ["frame", "text_speed"]:
		if options.has(name):
			more[name] = options[name]
	return more


func _forget(mon: Dictionary, slot: int, move: int, learned: Callable, paid: Callable) -> void:
	notice("poof", named(mon, data.move(int(mon["moves"][slot]))["name"]), func() -> void:
		Gen3Mon.replace_move(data, mon, slot, move)
		_call(paid)
		_tell_learned(mon, move, learned))


func heal_all() -> void: # SACRED ASH: every fainted Pokémon in turn.
	var fainted: Array = range(view.party.size()).filter(func(slot: int) -> bool: return int(mon_at(slot)["hp"]) == 0 and not mon_at(slot)["egg"])
	if fainted.is_empty():
		_refuse()
		return
	_spend()
	_heal_next(fainted)


func _heal_next(slots: Array) -> void:
	if slots.is_empty():
		_used()
		return
	view.chosen = slots[0]
	var mon: Dictionary = current()
	Gen3ItemEffect.use(data, mon, item)
	effect("use_item")
	count_hp(view.chosen, 0, func() -> void: notice("regained_health" if has_words("regained_health") else "hp_restored", named(mon, mon["hp"]), _heal_next.bind(slots.slice(1))))
