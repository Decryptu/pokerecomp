class_name Gen5BattleChoice
extends Gen5BattleTurn

## What the player is asked and orders (`client.c`): an action for each of their Pokémon, who follows one that
## falls or goes back, and whether to call one back before the foe's next. Slots are those of the party as it was given.

const HINTS: Array[int] = [18, 17, 19, 20] ## Occasions of a trainer's words, in the order they are looked for.
const HINT_LAST: Array[int] = [19, 20]
const SUPERIOR_MUSIC: int = 1147 ## `SEQ_BGM_BATTLESUPERIOR`.
const RUNS: Array[String] = ["escape", "never", "forfeit"]
const TRAPPED: int = 0x4A
const LAUNCHER_MOST: int = 14
const SHIFTING: Array[int] = [0, 2] ## The slots a triple battle lets go to its middle.

var client_random := Gen5Random.new() ## The one of whoever chooses: neither the screens nor the AI draw from the battle's.

var launcher_energy: int = 0
var _spent: Array[int] = [0, 0, 0] ## By slot, the energy its item takes.

var _picks: Array = [] ## By slot, the actions chosen for it; null before that.
var _at: int = 0
var _leaving: bool = false ## Running away or throwing a ball leaves the others nothing to do.
var _hinted: Array[bool] = [false, false, false, false]
var _given: Array[Action] = [] ## What was chosen, once everything is.
var _to_fill: Array[int] = []


static func order_of(mon: Gen5Battler, kind: int) -> Action:
	var out: Action = fight(mon, 0, NOWHERE)
	out.kind = kind
	return out


static func change_for(mon: Gen5Battler, client: int, at: int, slot: int) -> Action:
	var out: Action = order_of(mon, ACT_CHANGE)
	out.client = client
	out.place = at
	out.slot = slot
	return out


func forced_act(mon: Gen5Battler) -> Action: ## `AutoSelectAction`: null for one that has a say.
	if mon.is_fainted():
		return order_of(mon, ACT_NONE)
	if mon.has_flag(STAYS_RECHARGING):
		return order_of(mon, ACT_SKIP)
	if mon.has(MOVE_LOCK):
		return fight(mon, mon.condition_param(MOVE_LOCK), mon.last_target)
	if mon.has(CHARGING):
		return fight(mon, mon.last_move, mon.last_target)
	return null


func struggle(mon: Gen5Battler) -> Action:
	return fight(mon, Move.STRUGGLE, usual_place(mon, Move.STRUGGLE, client_random))


func can_use_held(mon: Gen5Battler) -> bool:
	return not has_field(MAGIC_ROOM) and not mon.has(EMBARGO) and mon.active_ability() != Ability.KLUTZ


func why_unselectable(mon: Gen5Battler, number: int) -> Array: ## The message that says so, empty when it can be chosen.
	if number == Move.STRUGGLE:
		return []
	if can_use_held(mon) and mon.has(CHOICE_LOCK):
		var locked: int = mon.condition_param(CHOICE_LOCK)
		if mon.knows(locked) and locked != number:
			return [STD, 0x63, mon.item, locked]
	if mon.has(ENCORE) and mon.condition_param(ENCORE) != number:
		return [STD, 0x64, mon.id, mon.condition_param(ENCORE)]
	var reasons: Dictionary = {
		0x23B: mon.has(TAUNT) and move(number).category == STATUS, 0x244: mon.has(TORMENT) and number == mon.last_used,
		0x253: mon.has(DISABLE) and number == mon.condition_param(DISABLE), 0x37A: mon.has(HEAL_BLOCK) and has_move_flag(number, HEALING),
		0x24D: is_imprisoned(mon, number), 0x43E: has_field(GRAVITY) and has_move_flag(number, GRAVITY_BLOCKS),
	}
	for entry: int in reasons:
		if reasons[entry]:
			return [SET, entry, mon.id, number]
	return []


func selectable_slots(mon: Gen5Battler) -> Array[int]:
	var out: Array[int] = []
	for slot: int in mon.move_count:
		if mon.pp_of(slot) != 0 and why_unselectable(mon, mon.slots[slot].id).is_empty():
			out.append(slot)
	return out


func what_traps(mon: Gen5Battler) -> Array: ## `IsMonTrapped`: the message, empty for nothing.
	for number: int in standing(NEAR_FOES, place_held(mon.id)):
		var ability: int = mons[number].active_ability()
		if _is_caught_by(mon, ability):
			return [SET, 0x365, number, ability]
	return [STD, TRAPPED] if Gen5ConditionRules.is_trapped(mon) else []


func _is_caught_by(mon: Gen5Battler, ability: int) -> bool:
	match ability:
		Ability.SHADOW_TAG:
			return mon.active_ability() != Ability.SHADOW_TAG
		Ability.ARENA_TRAP:
			return _is_on_ground(mon)
		Ability.MAGNET_PULL:
			return mon.is_type(Type.STEEL)
	return false


func _is_on_ground(mon: Gen5Battler) -> bool:
	var held: int = mon.item if can_use_held(mon) else 0
	if has_field(GRAVITY) or mon.has(SMACK_DOWN) or mon.has(INGRAIN) or held == Item.IRON_BALL:
		return true
	return not (mon.active_ability() == Ability.LEVITATE or mon.is_type(Type.FLYING) or mon.has(MAGNET_RISE) or mon.has(TELEKINESIS) or held == Item.AIR_BALLOON)


func why_no_switch(mon: Gen5Battler) -> Array:
	return [] if can_use_held(mon) and mon.item == Item.SHED_SHELL else what_traps(mon)


func why_no_escape(client: Client) -> Array:
	var front: Array[Gen5Battler] = client.party.slice(0, client.cover)
	for mon: Gen5Battler in front:
		if not mon.is_fainted() and (can_use_held(mon) and mon.item == Item.SMOKE_BALL or mon.active_ability() == Ability.RUN_AWAY):
			return []
	for mon: Gen5Battler in front:
		var why: Array = what_traps(mon)
		if not why.is_empty():
			return why
	return []


func run_mode() -> String:
	return RUNS[0 if type in [WILD, TUTORIAL] else 1 if type == TRAINER else 2]


func alert(text: Array) -> void: ## Waits for a button.
	say(text)
	rows[-1]["alert"] = true


func choose_acts() -> void: ## Asks for one Pokémon after the other; [member _given] is complete when nothing is asked any more.
	client_random = clients[0].dice
	if has_launcher():
		launcher_energy = mini(LAUNCHER_MOST, launcher_energy + 1 + (_empty_places() if style == TRIPLE else 0))
	_spent.fill(0)
	_picks = []
	_picks.resize(clients[0].cover)
	_at = 0
	_leaving = false
	_given = []
	_choose_next()


func _empty_places() -> int:
	return range(place_clients.size()).filter(func(place: int) -> bool: return place_clients[place] == 0 and places[place] == NOBODY).size()


func launcher_items() -> Dictionary: ## The cost of each, but for those the rules of the battle leave out.
	var rows: PackedByteArray = Gen5Tables.of(data.gen4_files(), &"launcher_items")
	var out: Dictionary = {}
	for at: int in range(0, rows.size(), 4):
		if rows.decode_u16(at) not in setup.get("launcher_banned", []):
			out[rows.decode_u16(at)] = rows.decode_u16(at + 2)
	return out


func _choose_next() -> void:
	while _at < clients[0].cover:
		var mon: Gen5Battler = clients[0].party[_at]
		var forced: Action = forced_act(mon)
		if forced == null and not _leaving:
			_hint()
			_ask_action(mon)
			return
		_picks[_at] = [forced if forced != null else order_of(mon, ACT_NONE)]
		_at += 1
	for pick: Array in _picks:
		_given.append_array(pick)


func _pick(given: Array) -> void:
	_picks[_at] = given
	_at += 1
	_choose_next()


func _ask_action(mon: Gen5Battler) -> void:
	var row: Dictionary = _prompt(mon)
	row.merge({"kind": "action", "battler": place_held(mon.id), "slot": mon.id % PARTY_SIZE, "can_cancel": _before_at() >= 0, "run": run_mode(),
		"bag": can_use_bag()}, true)
	put_question(row, _on_action.bind(mon))


func _prompt(mon: Gen5Battler) -> Dictionary:
	return worded(&"battle_plain", 0x46, [0]) if style == ROTATION else worded(&"battle_plain", 0x45, [mon.id])


func can_use_bag() -> bool:
	return type in [WILD, TRAINER, TUTORIAL] and not bool(setup.get("no_bag", false)) or has_launcher()


func _before_at() -> int: ## The Pokémon whose order can still be taken back, -1 for none.
	for slot: int in range(_at - 1, -1, -1):
		if forced_act(clients[0].party[slot]) == null:
			return slot
	return -1


func _on_action(given: Dictionary, mon: Gen5Battler) -> void:
	var action: String = str(given.get("action", ""))
	if mon.has(SKY_DROP) and (action in ["pokemon", "bag"] or action == "run" and run_mode() != RUNS[2]):
		alert([STD, 0xC5, mon.id])
		action = ""
	match action:
		"fight":
			_ask_move(mon)
		"pokemon":
			_ask_change(mon)
		"bag" when can_use_bag():
			_ask_item(mon)
		"run" when _before_at() < 0:
			_choose_to_run(mon)
		"cancel" when _before_at() >= 0:
			_at = _before_at()
			launcher_energy += _spent[_at]
			_spent[_at] = 0
			_choose_next()
		_:
			_ask_action(mon)


func _move_rows(mon: Gen5Battler) -> Array:
	var out: Array = []
	var able: Array[int] = selectable_slots(mon)
	for slot: int in mon.move_count:
		var known: Gen5Battler.Slot = mon.slots[slot]
		out.append({"move": known.id, "pp": known.pp, "max_pp": known.most, "type": move(known.id).type, "usable": slot in able and not mon.is_fainted()})
	return out


func _ask_move(mon: Gen5Battler) -> void:
	if style == ROTATION:
		_ask_rotation(mon)
		return
	if selectable_slots(mon).is_empty():
		_pick([struggle(mon)])
		return
	var row: Dictionary = {"kind": "move", "battler": place_held(mon.id), "moves": _move_rows(mon), "can_shift": style == TRIPLE and _at in SHIFTING}
	put_question(row, _on_move.bind(mon))


func _on_move(given: Dictionary, mon: Gen5Battler) -> void:
	var slot: int = int(given.get("slot", -1))
	if bool(given.get("shift", false)) and style == TRIPLE and _at in SHIFTING:
		_pick([order_of(mon, ACT_SHIFT)])
	elif slot < 0 or slot >= mon.move_count:
		_ask_action(mon)
	elif _refuses(mon, slot):
		_ask_move(mon)
	elif style in [DOUBLES, TRIPLE]:
		_ask_target(mon, mon.slots[slot].id)
	else:
		_pick([fight(mon, mon.slots[slot].id, facing(place_held(mon.id)))])


func _refuses(mon: Gen5Battler, slot: int) -> bool:
	var why: Array = why_unselectable(mon, mon.slots[slot].id)
	if not why.is_empty():
		alert(why)
	return not why.is_empty() or mon.pp_of(slot) == 0


func _ask_rotation(front: Gen5Battler) -> void: ## A move of any of the three, who turns to the front to use it.
	var trio: Array = []
	for turned: int in [0, 2, 3]:
		var mon: Gen5Battler = clients[0].party[ROTATION_IN[turned]]
		var usable: bool = not mon.is_fainted()
		trio.append({"turned": turned, "number": mon.id, "slot": mon.id % PARTY_SIZE, "mon": look(mon), "panel": panel(mon), "able": usable,
			"struggles": usable and selectable_slots(mon).is_empty(), "moves": _move_rows(mon)})
	put_question({"kind": "rotation", "battler": 0, "mons": trio}, _on_rotation.bind(front))


func _on_rotation(given: Dictionary, front: Gen5Battler) -> void:
	var turned: int = int(given.get("turned", 0))
	var slot: int = int(given.get("slot", -1))
	var mon: Gen5Battler = clients[0].party[ROTATION_IN[turned if turned in [2, 3] else 0]]
	if slot < 0 or slot >= mon.move_count or mon.is_fainted():
		_ask_action(front)
		return
	var chosen: Action = fight(mon, mon.slots[slot].id, NOWHERE)
	if selectable_slots(mon).is_empty():
		chosen = struggle(mon)
	elif _refuses(mon, slot):
		_ask_rotation(front)
		return
	var turning: Action = order_of(mon, ACT_ROTATE)
	turning.slot = turned
	_pick([turning, chosen] if turned in [2, 3] else [chosen])


func aimed_range(mon: Gen5Battler, number: int) -> int:
	if number == Move.CURSE:
		return TO_SELECTED if mon.is_type(Type.GHOST) else TO_USER
	return move(number).target


func target_choices(mon: Gen5Battler, number: int) -> Array[int]: ## `BuildTargetList`: empty when there is nothing to choose.
	var place: int = place_held(mon.id)
	var kinds: Dictionary = {TO_SELECTED: NEAR_OTHERS, TO_FOE: NEAR_FOES, TO_USER_OR_ALLY: NEAR_SIDE, TO_ALLY: NEAR_ALLIES}
	var aimed: int = aimed_range(mon, number)
	if not kinds.has(aimed):
		return []
	var out: Array[int] = expand(kinds[aimed], place).duplicate()
	if style == TRIPLE and aimed in [TO_SELECTED, TO_FOE] and has_move_flag(number, DISTANT) and not is_centre(place):
		var near: Array[int] = expand(NEAR_FOES, place)
		for far: int in expand(ALL_FOES, place):
			if far not in near:
				out.append_array([far, facing(far)] as Array[int])
	return out


func _ask_target(mon: Gen5Battler, number: int) -> void:
	var row: Dictionary = {"kind": "target", "battler": place_held(mon.id), "move": number, "range": aimed_range(mon, number), "choices": target_choices(mon, number)}
	put_question(row, _on_target.bind(mon, number, row["choices"]))


func _on_target(given: Dictionary, mon: Gen5Battler, number: int, choices: Array[int]) -> void:
	var place: int = int(given.get("target", -1))
	if place < 0:
		_ask_move(mon)
	elif choices.is_empty():
		_pick([fight(mon, number, NOWHERE)])
	elif place in choices:
		_pick([fight(mon, number, place)])
	else:
		_ask_target(mon, number)


func _reserved() -> Array[int]: ## The items the others are about to use.
	var out: Array[int] = []
	for pick: Array in _picks.slice(0, _at):
		out.append_array(pick.filter(func(act: Action) -> bool: return act.kind == ACT_ITEM).map(func(act: Action) -> int: return act.item))
	return out


func ball_refused() -> bool: ## `IsPokemonBallTargetHiding`: nobody can be seen.
	var foes: Array[Gen5Battler] = clients[1].party.slice(0, clients[1].cover).filter(func(mon: Gen5Battler) -> bool: return not mon.is_fainted())
	return foes.size() == 1 and foes[0].is_hidden()


func _ask_item(mon: Gen5Battler) -> void:
	var row: Dictionary = {"kind": "item", "battler": place_held(mon.id), "can_cancel": true, "reserved": _reserved(), "first": _before_at() < 0,
		"foe_hidden": ball_refused(), "order": party_order()}
	if has_launcher():
		row["launcher"] = {"energy": launcher_energy, "items": launcher_items()}
	put_question(row, _on_item.bind(mon))


func _on_item(given: Dictionary, mon: Gen5Battler) -> void:
	var item_id: int = int(given.get("item", 0))
	if item_id == 0:
		_ask_action(mon)
		return
	if has_launcher():
		var cost: int = launcher_items().get(item_id, LAUNCHER_MOST + 1)
		if cost > launcher_energy:
			_ask_item(mon)
			return
		launcher_energy -= cost
		_spent[_at] = cost
	var act: Action = order_of(mon, ACT_ITEM)
	act.item = item_id
	act.slot = clients[0].party.find(mons[clampi(int(given.get("party", mon.id)), 0, PARTY_SIZE - 1)])
	act.move_slot = int(given.get("slot", 0))
	_leaving = _leaving or int(item(item_id)["type"]) == BALL
	_pick([act])


func party_order() -> Array[int]: ## The slots of the party as it stands now.
	var out: Array[int] = []
	for mon: Gen5Battler in clients[0].party:
		out.append(mon.id)
	return out


func _blocked(others: Array) -> Array[int]: ## Slots that cannot come in: fainted, fighting or already called.
	var out: Array[int] = []
	for slot: int in clients[0].party.size():
		var mon: Gen5Battler = clients[0].party[slot]
		if slot < bench_start(0) and not (style == ROTATION and mon.is_fainted()) or not mon.can_battle() or slot in others:
			out.append(mon.id)
	return out


func _ask_change(mon: Gen5Battler) -> void:
	var called: Array = []
	for pick: Array in _picks.slice(0, _at):
		for act: Action in pick:
			if act.kind == ACT_CHANGE:
				called.append(act.slot)
	var why: Array = why_no_switch(mon)
	_ask_party(mon.id, "choose", _blocked(called), func(slot: int) -> void:
		if slot < 0 or not why.is_empty():
			_ask_action(mon)
		else:
			_pick([change_for(mon, 0, _at, slot)]), true, why)


## [param then] gets the slot in the party as it stands, -1 for none.
func _ask_party(battler: int, reason: String, blocked: Array[int], then: Callable, can_cancel: bool, why: Array = []) -> void:
	var row: Dictionary = {"kind": "switch", "battler": place_held(battler) if reason == "choose" else battler, "reason": reason, "can_cancel": can_cancel,
		"blocked": blocked, "order": party_order(), "trapped": _message(why)["text"] if not why.is_empty() else ""}
	put_question(row, func(given: Dictionary) -> void:
		var number: int = int(given.get("party", -1))
		var slot: int = clients[0].party.find(mons[number]) if number >= 0 and number < PARTY_SIZE and number not in blocked else -1
		if slot < 0 and not can_cancel:
			_ask_party(battler, reason, blocked, then, can_cancel, why)
		else:
			then.call(slot))


func _choose_to_run(mon: Gen5Battler) -> void:
	match run_mode():
		"escape":
			var why: Array = why_no_escape(clients[0])
			if why.is_empty():
				_run_for_it(mon)
				return
			alert(why)
			_ask_action(mon)
		"never":
			alert([STD, 0x4C])
			_ask_action(mon)
		_:
			ask_yes_no([&"battle_plain", 0x4D, []], [[&"battle_screen", 8, []], [&"battle_screen", 9, []]], func(yes: bool) -> void:
				if yes:
					_run_for_it(mon)
				else:
					_ask_action(mon))


func _run_for_it(mon: Gen5Battler) -> void:
	_leaving = true
	_pick([order_of(mon, ACT_ESCAPE)])


func choose_replacements() -> void: ## For the player's among [member asked_places]; [member _given] has them once nothing is asked.
	_given = []
	_to_fill = asked_places.filter(func(place: int) -> bool: return place_clients[place] == 0)
	if _to_fill.is_empty():
		return
	var able: int = able_count(0, bench_start(0))
	if style == ROTATION and clients[0].party[0].is_fainted():
		if able == 0:
			_turn_to_the_living(clients[0], _given)
			return
		if able == 1:
			var slot: int = clients[0].party.find_custom(func(mon: Gen5Battler) -> bool: return mon.can_battle() and not is_out(mon.id))
			_given.append(change_for(clients[0].party[0], 0, 0, slot))
			return
	_to_fill.resize(mini(_to_fill.size(), able))
	_fill_next()


func _turn_to_the_living(client: Client, into: Array[Action]) -> void: ## `RotateToLivingMon`.
	for turned: int in [2, 3]:
		var mon: Gen5Battler = client.party[ROTATION_IN[turned]] if ROTATION_IN[turned] < client.party.size() else null
		if mon != null and not mon.is_fainted():
			var act: Action = order_of(mon, ACT_ROTATE)
			act.slot = turned
			into.append(act)
			return


func _fill_next() -> void:
	if _given.size() == _to_fill.size():
		return
	var place: int = _to_fill[_given.size()]
	var called: Array = _given.map(func(act: Action) -> int: return act.slot)
	_ask_party(place, "fainted" if result == ASKS_REPLACEMENT else "move", _blocked(called), func(slot: int) -> void:
		var at: int = slot_at(place)
		_given.append(change_for(clients[0].party[at], 0, at, slot))
		_fill_next(), false)


func offer_shift(foe: Gen5Battler) -> void: ## Before the foe's next one comes, the player may change theirs.
	ask_yes_no([&"battle_plain", 20, [1, foe.id]], [[&"battle_screen", 6, []], [&"battle_screen", 7, []]], func(yes: bool) -> void:
		if yes:
			_ask_party(0, "shift", _blocked([]), func(slot: int) -> void:
				if slot > 0:
					_given.append(change_for(clients[0].party[0], 0, 0, slot)), true))


func _hint() -> void: ## `CheckTrainerHintMessage`.
	if type != TRAINER:
		return
	var party: Array[Gen5Battler] = clients[1].party
	var foe: Gen5Battler = party[0]
	for mon: Gen5Battler in party.slice(0, clients[1].cover):
		if not mon.is_fainted():
			foe = mon
			break
	var last: bool = party.size() > 1 and able_count(1) == 1
	var half: bool = foe.hp <= foe.part_of_hp(2)
	var due: Array[bool] = [half, not foe.is_full(), last, last and half]
	var found: int = -1
	for index: int in HINTS.size():
		if not _hinted[index]:
			if trainer_words(1, HINTS[index]).is_empty():
				_hinted[index] = true
			elif due[index]:
				_hinted[index] = true
				found = HINTS[index]
	if found < 0:
		return
	slide_trainer(1, true)
	if found in HINT_LAST and is_leader(1):
		put("music", {"id": SUPERIOR_MUSIC, "fade": true})
	say_words(1, found)
	slide_trainer(1, false)


func is_leader(client: int) -> bool:
	return str(clients[client].trainer.get("group", "")) == "leader"


func trainer_words(client: int, when: int) -> String:
	if when == Gen5TrainerWords.When.LOST and clients[client].trainer.has("words_lost"):
		return str(clients[client].trainer["words_lost"])
	return Gen5TrainerWords.of(data.id, data.gen4_files(), int(clients[client].trainer.get("id", 0)), when)


func slide_trainer(client: int, comes: bool) -> void:
	put("trainer", {"client": client, "act": "slide_in" if comes else "slide_out", "class": int(clients[client].trainer.get("class", 0))})


func say_words(client: int, when: int) -> void:
	put("message", {"text": trainer_words(client, when), "trainer": client})
