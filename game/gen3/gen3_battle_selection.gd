class_name Gen3BattleSelection
extends Gen3BattleHalls # `HandleTurnActionSelectionState`: what every battler will do this turn, asked of the player or worked out for the rest.

const BEFORE: int = 0 # `STATE_*`, without the ones that only wait for a controller.
const CHOOSING: int = 1
const DETAILS: int = 2
const SPEAKING: int = 4
const PENDING: int = -1
const ACTIONS: Dictionary = {"fight": B_ACTION_USE_MOVE, "bag": B_ACTION_USE_ITEM, "pokemon": B_ACTION_SWITCH, "run": B_ACTION_RUN, "cancel_partner": B_ACTION_CANCEL_PARTNER}
const SAFARI_ACTIONS: Dictionary = {
	&"emerald": {"ball": B_ACTION_SAFARI_BALL, "block": B_ACTION_SAFARI_POKEBLOCK, "go_near": B_ACTION_SAFARI_GO_NEAR, "run": B_ACTION_SAFARI_RUN},
	&"firered": {"ball": B_ACTION_SAFARI_BALL, "bait": B_ACTION_SAFARI_BAIT, "rock": B_ACTION_SAFARI_GO_NEAR, "run": B_ACTION_SAFARI_RUN},
}
const NO_ITEMS: int = Type.LINK | (FRONTIER & ~Type.PYRAMID) | Type.EREADER_TRAINER

var chosen_block: Dictionary = {} # The Pokéblock thrown this turn: its `name` and five `flavors`.


func _choose_actions() -> void:
	var moved: bool = true
	while moved and main == &"_choose_actions":
		moved = false
		for who: Gen3Battler in mons.slice(0, battler_count):
			active = who.index
			if main == &"_choose_actions" and _advance_choice(who):
				moved = true
	if main == &"_choose_actions" and mons.slice(0, battler_count).all(func(who: Gen3Battler) -> bool: return who.action_state == CONFIRMED_ACTION):
		main = &"_order_actions"


func _advance_choice(who: Gen3Battler) -> bool: # False while it waits.
	match who.action_state:
		BEFORE:
			return _may_choose(who)
		CHOOSING:
			return _take_action(who)
		DETAILS:
			return _take_details(who)
		SPEAKING:
			attacker = who.index
			script_at = who.selection_script
			while not who.selection_done and request.is_empty():
				_run_script()
			who.selection_script = script_at
			if not who.selection_done:
				return false
			who.action_state = who.state_after_script
			return true
	return false


func _speak(who: Gen3Battler, script: String, then: int) -> bool: # A selection script, which says why something cannot be chosen.
	who.selection_script = _script(script)
	who.selection_done = false
	who.state_after_script = then
	who.action_state = SPEAKING
	return true


func _settle(who: Gen3Battler, choice: int) -> bool:
	who.chosen_action = choice
	who.action_state = CONFIRMED_ACTION
	return true


func _may_choose(who: Gen3Battler) -> bool:
	who.switch_into = PARTY_SIZE
	if not _is(Type.MULTI) and who.index >= 2 and absent_at_start & _bit(who.partner()) == 0 and mons[who.partner()].action_state != CONFIRMED_ACTION:
		return false
	if absent_at_start & _bit(who.index) != 0:
		return _settle(who, B_ACTION_NOTHING_FAINTED)
	if who.status2 & (STATUS2_MULTIPLETURNS | STATUS2_RECHARGE) != 0:
		return _settle(who, B_ACTION_USE_MOVE)
	who.action_state = CHOOSING
	return true


func _can_cancel_partner(who: Gen3Battler) -> bool: # An item already used cannot be taken back, but a ball can.
	if not _is_double() or _is(Type.MULTI) or _is(Type.INGAME_PARTNER) or who.index != 2 or _gone(0):
		return false
	return mons[0].chosen_action != B_ACTION_USE_ITEM or mons[0].chosen_item <= LAST_BALL


func _asked_action(who: Gen3Battler) -> int:
	if reply.is_empty():
		if request.is_empty():
			_ask({"kind": "action", "battler": who.index, "can_cancel_partner": _can_cancel_partner(who)})
		return PENDING
	var choices: Dictionary = SAFARI_ACTIONS[&"firered" if engine == &"firered" else &"emerald"] if _is(Type.SAFARI) else ACTIONS
	var picked: int = int(choices.get(String(reply.get("action", "")), PENDING))
	if picked == B_ACTION_CANCEL_PARTNER and not _can_cancel_partner(who):
		picked = PENDING
	if picked == B_ACTION_SAFARI_POKEBLOCK and choices.has("block"):
		chosen_block = reply if reply.has("flavors") else {}
	reply = {}
	if picked == PENDING:
		_ask({"kind": "action", "battler": who.index, "can_cancel_partner": _can_cancel_partner(who)})
	return picked


func _take_action(who: Gen3Battler) -> bool:
	var choice: int = _asked_action(who) if _known(who.index) else _choose_action_alone()
	if choice == PENDING:
		return false
	who.chosen_action = choice
	who.action_state = DETAILS
	match choice:
		B_ACTION_USE_MOVE:
			return _begin_fight(who)
		B_ACTION_USE_ITEM:
			if type_flags & NO_ITEMS != 0:
				return _speak(who, "ActionSelectionItemsCantBeUsed", BEFORE)
		B_ACTION_SWITCH:
			_find_switch_bar(who)
		B_ACTION_SAFARI_BALL:
			if bool(setup.get("storage_full", false)):
				return _speak(who, "PrintFullBox", BEFORE)
		B_ACTION_CANCEL_PARTNER:
			_cancel_partner(who)
		B_ACTION_RUN:
			return _begin_run(who)
	return true


func _cancel_partner(who: Gen3Battler) -> void:
	var partner: Gen3Battler = mons[who.partner()]
	if partner.chosen_action == B_ACTION_USE_ITEM and bag != null:
		bag.add(partner.chosen_item, 1)
	for back: Gen3Battler in [partner, who]:
		back.action_state = BEFORE
		back.chosen_action = Gen3Battler.NO_ACTION


func _begin_fight(who: Gen3Battler) -> bool:
	who.protect.no_valid_moves = _unusable_moves(who.index) == 0xF
	if who.protect.no_valid_moves:
		return _speak(who, "NoMovesLeft", CONFIRMED_ACTION)
	if who.disable.encored_move != 0:
		who.chosen_move = who.disable.encored_move
		who.chosen_slot = who.disable.encored_slot
		who.action_state = CONFIRMED_ACTION
	return true


func _begin_run(who: Gen3Battler) -> bool:
	if _in_frontier() and _is(Type.TRAINER):
		return _speak(who, "AskIfWantsToForfeitMatch", BEFORE)
	if _is(Type.TRAINER):
		who.action_state = BEFORE
		_execute(_script("PrintCantRunFromTrainer"))
	elif _running_impossible(who.index) != RUNS:
		return _speak(who, "PrintCantEscapeFromBattle", BEFORE)
	return true


func _find_switch_bar(who: Gen3Battler) -> void:
	switch_bar = 0
	if who.status2 & (STATUS2_WRAPPED | STATUS2_ESCAPE_PREVENTION) != 0 or arena != null or who.status3 & STATUS3_ROOTED != 0:
		switch_bar = CANNOT_RUN
		return
	var holder: int = _ability_on_side(who.side() ^ 1, ABILITY_SHADOW_TAG)
	if holder < 0 and not who.has_type(TYPE_FLYING) and who.ability != ABILITY_LEVITATE:
		holder = _ability_on_side(who.side() ^ 1, ABILITY_ARENA_TRAP)
	if holder < 0 and who.has_type(TYPE_STEEL):
		holder = _ability_elsewhere(who.index, ABILITY_MAGNET_PULL)
	if holder >= 0:
		switch_bar = PREVENTED
		who.preventing_switch = holder


func _take_details(who: Gen3Battler) -> bool: # `STATE_WAIT_ACTION_CASE_CHOSEN`.
	match who.chosen_action:
		B_ACTION_USE_MOVE:
			return _take_move(who)
		B_ACTION_USE_ITEM:
			return _take_item(who)
		B_ACTION_SWITCH:
			return _take_switch(who)
		B_ACTION_SAFARI_POKEBLOCK:
			if engine != &"firered":
				return _take_block(who)
		B_ACTION_RUN, B_ACTION_SAFARI_RUN:
			hit_marker |= HITMARKER_RUN
	return _settle(who, who.chosen_action)


func _take_move(who: Gen3Battler) -> bool:
	var choice: Array[int] = _own_choice(who) if _is(Type.PALACE) else _asked_move(who) if _known(who.index) else _choose_move_alone()
	if choice.is_empty():
		return false
	if choice[0] != B_ACTION_USE_MOVE:
		who.chosen_action = choice[0]
		who.action_state = BEFORE if choice[0] == B_ACTION_CANCEL_PARTNER else DETAILS
		return true
	if _is(Type.PALACE):
		_note_refusal(who, choice[1])
	else:
		var refusals: Array[String] = _selection_refusals(who.index, choice[1])
		if not refusals.is_empty():
			return _speak(who, refusals.back(), DETAILS)
	who.chosen_slot = choice[1]
	who.chosen_move = who.moves[choice[1]]
	who.move_target = choice[2]
	return _settle(who, B_ACTION_USE_MOVE)


func _asked_move(who: Gen3Battler) -> Array[int]: # `[action, slot, target]`, B_ACTION_CANCEL_PARTNER standing for a step back; empty while the question stands.
	if not reply.is_empty():
		var slot: int = int(reply.get("slot", -1))
		var cancelled: bool = bool(reply.get("cancel", false))
		var aimed: int = int(reply.get("target", -1))
		reply = {}
		if cancelled:
			return [B_ACTION_CANCEL_PARTNER, 0, 0]
		if slot >= 0 and slot < 4 and who.moves[slot] != 0:
			var targets: Array[int] = _choosable(who, who.moves[slot])
			return [B_ACTION_USE_MOVE, slot, aimed if aimed in targets or targets.is_empty() and aimed >= 0 and aimed < battler_count else _first_target(who, who.moves[slot], targets)]
	if request.is_empty():
		_ask_move(who)
	return []


func _menu_rows(who: Gen3Battler) -> Array[Dictionary]: # What the move menu shows.
	var rows: Array[Dictionary] = []
	var unusable: int = _unusable_moves(who.index)
	for slot: int in 4:
		if who.moves[slot] == 0:
			continue
		var kind: int = _shown_target(who, who.moves[slot])
		rows.append({"slot": slot, "move": who.moves[slot], "pp": who.pp[slot], "max_pp": _max_pp(who.index, slot), "type": int(_move(who.moves[slot])["type"]), "target": kind,
			"usable": unusable >> slot & 1 == 0, "targets": _choosable(who, who.moves[slot])})
	return rows


func _ask_move(who: Gen3Battler) -> void:
	var targets: Array = []
	for battler: int in battler_count:
		if battler != who.index and not _gone(battler):
			targets.append(battler)
	_ask({"kind": "move", "battler": who.index, "moves": _menu_rows(who), "targets": targets})


func _shown_target(who: Gen3Battler, move: int) -> int: # Curse aims at a foe only from a Ghost.
	if move == MOVE_CURSE and not who.has_type(TYPE_GHOST):
		return MOVE_TARGET_USER
	return int(_move(move)["target"])


func _choosable(who: Gen3Battler, move: int) -> Array[int]: # Whom `HandleInputChooseTarget` lets the cursor rest on; empty where nothing is asked.
	var out: Array[int] = []
	var kind: int = _shown_target(who, move)
	if not _is_double() or kind & (MOVE_TARGET_RANDOM | MOVE_TARGET_BOTH | MOVE_TARGET_DEPENDS | MOVE_TARGET_FOES_AND_ALLY | MOVE_TARGET_OPPONENTS_FIELD | MOVE_TARGET_USER) != 0:
		return out
	var either: bool = kind & MOVE_TARGET_USER_OR_SELECTED != 0
	for battler: int in battler_count:
		if not _gone(battler) and (battler != who.index or either):
			out.append(battler)
	return out if out.size() > 1 or either else ([] as Array[int])


func _first_target(who: Gen3Battler, move: int, targets: Array[int]) -> int: # `HandleInputChooseMove`: where the cursor starts, or the only possible target.
	if _shown_target(who, move) & (MOVE_TARGET_USER | MOVE_TARGET_USER_OR_SELECTED) != 0:
		return who.index
	var foe: int = who.side() ^ 1
	if _is_double() and _gone(foe):
		foe ^= 2
	return foe if targets.is_empty() or foe in targets else targets[0]


func _take_item(who: Gen3Battler) -> bool:
	if not _known(who.index):
		last_item = who.chosen_item
		return _settle(who, B_ACTION_USE_ITEM)
	if reply.is_empty():
		if request.is_empty():
			_ask({"kind": "item", "battler": who.index})
		return false
	var answer: Dictionary = reply
	reply = {}
	if bool(answer.get("cancel", false)):
		who.action_state = BEFORE
		return true
	if not _take_from_bag(who.index, answer):
		_ask({"kind": "item", "battler": who.index})
		return false
	who.chosen_item = int(answer["item"])
	return _settle(who, B_ACTION_USE_ITEM)


func _take_switch(who: Gen3Battler) -> bool:
	var slot: int = _ask_switch(who.index, "choice") if _known(who.index) else _ai_replacement(who.index)
	if slot == PENDING:
		return false
	who.action_state = BEFORE
	if slot != PARTY_SIZE:
		who.switch_into = slot
		who.switch_answer = slot
		return _settle(who, B_ACTION_SWITCH)
	return true


func _take_block(who: Gen3Battler) -> bool: # The Pokéblock case, which the host keeps.
	if chosen_block.is_empty():
		if reply.is_empty():
			if request.is_empty():
				_ask({"kind": "block", "battler": who.index})
			return false
		var answer: Dictionary = reply
		reply = {}
		if bool(answer.get("cancel", false)) or not answer.has("flavors"):
			who.action_state = BEFORE
			return true
		chosen_block = answer
	return _settle(who, B_ACTION_SAFARI_POKEBLOCK)
