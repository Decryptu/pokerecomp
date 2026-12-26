class_name Gen4BattleChoice
extends Gen4BattleTurnEnd

## Every battler's command for the turn (`BattleControllerPlayer_CommandSelectionInput`). The AI's
## come first, as the player's own choices draw no random number.

enum Pick { START, COMMAND, MOVE, TARGET, BAG, PARTY, RUN, DONE }

const ACTIONS: Dictionary[String, int] = {"fight": PLAYER_INPUT_FIGHT, "bag": PLAYER_INPUT_ITEM, "pokemon": PLAYER_INPUT_PARTY, "run": PLAYER_INPUT_RUN}
const SAFARI_ACTIONS: Dictionary[String, int] = {"ball": CONTROL_SAFARI_BALL, "bait": CONTROL_SAFARI_BAIT, "rock": CONTROL_SAFARI_ROCK, "run": CONTROL_RUN}
const CONTROL_CONTEST_BALL: int = 64 ## HeartGold and SoulSilver put it among the others.
const STRUGGLES: int = 15 ## `STRUGGLING_ALL`.
const PARTNER_SHARES: Array[int] = [BATTLE_TYPE_TRAINER_DOUBLES, BATTLE_TYPE_LINK_DOUBLES, BATTLE_TYPE_FRONTIER_DOUBLES, BATTLE_TYPE_TAG_DOUBLES]


func _control_init_command_selection() -> void:
	for who: Gen4Battler in mons.slice(0, battler_count):
		who.select_state = Pick.START
		who.effects_before = who.effects
	command = CONTROL_COMMAND_SELECTION_INPUT


func _control_command_selection_input() -> void:
	for group: Array in _ai_groups():
		_ai_select(group)
	while true:
		var next: int = _next_to_choose()
		if next < 0:
			break
		_select(next)
		if not request.is_empty():
			return
	command = CONTROL_CALC_TURN_ORDER
	for battler: int in battler_count:
		if mons[battler].actions[ACTION_PICK_COMMAND] == CONTROL_PARTY:
			_switch_slots(battler, mons[battler].switched_slot)


func _next_to_choose() -> int:
	for battler: int in battler_count:
		if mons[battler].select_state != Pick.DONE:
			return battler
	return -1


func _ai_groups() -> Array: ## Two that share a trainer decide one after the other; otherwise all of them at the same time.
	var out: Array = []
	for battler: int in battler_count:
		if _is_player(battler) or mons[battler].select_state == Pick.DONE:
			continue
		if out.is_empty() or battle_type & BATTLE_TYPE_2VS2 == 0:
			out.append([])
		out[-1].append(battler)
	return out


func _ai_select(group: Array) -> void:
	for battler: int in group:
		if not _has_no_say(battler):
			_ai_select_command(battler)
	for battler: int in group:
		if mons[battler].select_state == Pick.MOVE:
			_ai_select_move(battler)
		mons[battler].select_state = Pick.DONE


func _choose(battler: int, control: int) -> void:
	mons[battler].actions[ACTION_PICK_COMMAND] = control
	mons[battler].select_state = Pick.DONE


func _has_no_say(battler: int) -> bool:
	var who: Gen4Battler = mons[battler]
	if switching_mask & 1 << battler != 0:
		_choose(battler, CONTROL_MOVE_END)
		return true
	if not _can_pick_command(battler):
		who.turn.pp_decremented = true
		_choose(battler, CONTROL_FIGHT)
		return true
	return false


func _ai_select_command(battler: int) -> void:
	var who: Gen4Battler = mons[battler]
	if battle_type & BATTLE_TYPE_PAL_PARK != 0:
		who.actions[ACTION_SELECTED_COMMAND] = PLAYER_INPUT_PAL_PARK_RUN
		return _choose(battler, CONTROL_RUN)
	if battle_type & BATTLE_TYPE_SAFARI != 0:
		var stage: Array = STAT_STAGES[safari_escape_count]
		var flees: bool = _next() % 255 <= int(data.species(who.species)["safari_flee_rate"]) * int(stage[0]) / int(stage[1])
		who.actions[ACTION_SELECTED_COMMAND] = PLAYER_INPUT_SAFARI_RUN if flees else PLAYER_INPUT_SAFARI_WAIT
		return _choose(battler, CONTROL_RUN if flees else CONTROL_SAFARI_WAIT)
	var picked: int = _ai_pick_command(battler)
	who.actions[ACTION_SELECTED_COMMAND] = picked
	match picked:
		PLAYER_INPUT_FIGHT:
			who.actions[ACTION_PICK_COMMAND] = CONTROL_FIGHT
			if not _cannot_choose_move(battler):
				who.select_state = Pick.MOVE
		PLAYER_INPUT_ITEM:
			_choose(battler, CONTROL_ITEM)
		PLAYER_INPUT_PARTY:
			who.switched_slot = who.ai_slot
			who.actions[ACTION_TEMP_VALUE] = who.ai_slot
			_choose(battler, CONTROL_PARTY)


func _cannot_choose_move(battler: int) -> bool: ## Out of PP, or held to the last move by Encore.
	var who: Gen4Battler = mons[battler]
	if _invalid_moves(battler, 0, CHECK_INVALID_ALL) == STRUGGLES:
		who.turn.struggling = true
		return true
	if who.fx.encored_move != 0:
		who.move_slot = who.fx.encored_slot
		who.selected_move = who.fx.encored_move
		who.actions[ACTION_TEMP_VALUE] = 0
		return true
	return false


func _ai_select_move(battler: int) -> void: ## Wild Pokémon choose at random, trainers and roamers by the AI's script.
	var who: Gen4Battler = mons[battler]
	var slot: int = 0
	if battle_type & (BATTLE_TYPE_TRAINER | BATTLE_TYPE_ROAMER) != 0 or battle_status & BATTLE_STATUS_FIRST_BATTLE != 0 or _side(battler) == 0:
		slot = _ai_pick_move(battler)
	else:
		var barred: int = _invalid_moves(battler, 0, CHECK_INVALID_ALL)
		var open: Array = range(4).filter(func(place: int) -> bool: return barred & 1 << place == 0)
		slot = open[_next() % open.size()]
		ai_targets[battler] = _defender_of(battler, who.moves[slot], true, RANGE_SINGLE_TARGET)
	if slot == AI_ENEMY_ESCAPE:
		who.actions[ACTION_PICK_COMMAND] = CONTROL_RUN
		return
	who.move_slot = slot
	who.selected_move = who.moves[slot]
	who.actions[ACTION_TEMP_VALUE] = slot + 1
	who.actions[ACTION_CHOOSE_TARGET] = ai_targets[battler] if battle_type & BATTLE_TYPE_DOUBLES != 0 else (battler if _aimed_range(battler) & RANGE_MY_SIDE != 0 else battler ^ 1)


func _aimed_range(battler: int) -> int: ## The range `MustSelectTarget` goes by.
	var move: int = mons[battler].moves[mons[battler].move_slot]
	return RANGE_USER if move == MOVE_CURSE and not _is_ghost_curse(move, battler) else _move(move).range


func _select(battler: int) -> void:
	match mons[battler].select_state:
		Pick.START:
			if not _has_no_say(battler):
				mons[battler].select_state = Pick.COMMAND
		Pick.COMMAND: _select_command(battler)
		Pick.MOVE: _select_move(battler)
		Pick.TARGET: _select_target(battler)
		Pick.BAG: _select_item(battler)
		Pick.PARTY: _select_party(battler)
		Pick.RUN: _select_run(battler)


func _select_command(battler: int) -> void:
	var who: Gen4Battler = mons[battler]
	var safari: bool = battle_type & (BATTLE_TYPE_SAFARI | BATTLE_TYPE_PAL_PARK) != 0
	var goes_back: bool = battler == 2 and _is_player(0) and switching_mask & 1 == 0 and _can_pick_command(0)
	var given: Dictionary = _ask({"kind": "action", "battler": battler, "mon": _look(battler), "safari": safari, "can_cancel_partner": goes_back, "balls": safari_balls})
	if given.is_empty():
		return
	var action: String = String(given.get("action", ""))
	if action == "cancel_partner" and goes_back:
		mons[0].select_state = Pick.START
		who.select_state = Pick.START
	elif safari and SAFARI_ACTIONS.has(action):
		who.actions[ACTION_SELECTED_COMMAND] = SAFARI_ACTIONS.keys().find(action) + 1
		_choose(battler, SAFARI_ACTIONS[action])
	elif not safari and ACTIONS.has(action):
		who.actions[ACTION_SELECTED_COMMAND] = ACTIONS[action]
		_follow_action(battler, ACTIONS[action])


func _follow_action(battler: int, action: int) -> void:
	var who: Gen4Battler = mons[battler]
	match action:
		PLAYER_INPUT_FIGHT:
			who.actions[ACTION_PICK_COMMAND] = CONTROL_FIGHT
			who.select_state = Pick.MOVE
			if _cannot_choose_move(battler):
				who.select_state = Pick.DONE
				if who.turn.struggling:
					_alert(608, TAG_NICKNAME, [_nickname_tag(battler)])
		PLAYER_INPUT_ITEM:
			if battle_type & BATTLE_TYPE_BUG_CONTEST != 0:
				_choose(battler, CONTROL_CONTEST_BALL)
			elif battle_type & BATTLE_TYPE_FRONTIER_LINK != 0:
				_alert(593, TAG_NONE)
			else:
				who.select_state = Pick.BAG
		PLAYER_INPUT_PARTY:
			who.select_state = Pick.PARTY
		PLAYER_INPUT_RUN:
			who.select_state = Pick.RUN


func _alert(id: int, tags: int, params: Array = []) -> void: ## `BattleController_EmitSetAlertMessage`: waits for a button.
	_message(id, tags, params)
	events[-1]["alert"] = true


func _select_move(battler: int) -> void:
	var who: Gen4Battler = mons[battler]
	var moves: Array = []
	for slot: int in 4:
		if who.moves[slot] != 0:
			moves.append({"move": who.moves[slot], "pp": who.pp[slot], "max_pp": _max_pp(who, slot), "type": _shown_type(battler, slot)})
	var given: Dictionary = _ask({"kind": "move", "battler": battler, "moves": moves})
	if given.is_empty():
		return
	var slot: int = int(given.get("slot", -1))
	if slot < 0 or slot >= 4 or who.moves[slot] == 0:
		who.select_state = Pick.COMMAND
		return
	if not _can_use_move(battler, slot):
		_print_buffer()
		events[-1]["alert"] = true
		return
	who.move_slot = slot
	who.selected_move = who.moves[slot]
	who.actions[ACTION_TEMP_VALUE] = slot + 1
	var in_range: int = _aimed_range(battler)
	if battle_type & BATTLE_TYPE_DOUBLES == 0:
		who.actions[ACTION_CHOOSE_TARGET] = battler if in_range & RANGE_MY_SIDE != 0 else battler ^ 1
		who.select_state = Pick.DONE
	elif in_range == RANGE_ALLY and switching_mask & 1 << (battler ^ 2) != 0:
		who.select_state = Pick.DONE
	else:
		who.select_state = Pick.TARGET
		if given.has("target"):
			reply = {"target": given["target"]}


func _shown_type(battler: int, slot: int) -> int: ## The move menu lists a move under its own type; only Hidden Power's real one is worked out for the damage.
	return _move(mons[battler].moves[slot]).type


func _target_choices(battler: int, in_range: int) -> Array[int]: ## Whom the target screen lets the player touch.
	var out: Array[int] = []
	for other: int in battler_count:
		var ally: bool = _side(other) == _side(battler)
		var fits: bool = other != battler
		match in_range:
			RANGE_USER_OR_ALLY: fits = ally
			RANGE_ALLY: fits = ally and other != battler
			RANGE_USER, RANGE_USER_SIDE, RANGE_SINGLE_TARGET_SPECIAL, RANGE_FIELD: fits = other == battler
			RANGE_RANDOM_OPPONENT, RANGE_ADJACENT_OPPONENTS, RANGE_OPPONENT_SIDE, RANGE_SINGLE_TARGET_ME_FIRST: fits = not ally
		if fits and switching_mask & 1 << other == 0:
			out.append(other)
	return out


func _select_target(battler: int) -> void:
	var who: Gen4Battler = mons[battler]
	var in_range: int = _aimed_range(battler)
	var choices: Array[int] = _target_choices(battler, in_range)
	var given: Dictionary = _ask({"kind": "target", "battler": battler, "move": who.selected_move, "range": in_range, "choices": choices})
	if given.is_empty():
		return
	var target: int = int(given.get("target", -1))
	if target in choices or choices.is_empty() and target >= 0:
		who.actions[ACTION_CHOOSE_TARGET] = target
		who.select_state = Pick.DONE
	elif target < 0:
		who.select_state = Pick.MOVE


func _select_item(_battler: int) -> void:
	pass


func _select_party(battler: int) -> void:
	var who: Gen4Battler = mons[battler]
	var partner: Gen4Battler = mons[battler ^ 2]
	var blocked: Array[int] = _taken_slots(battler)
	if battler == 2 and battle_type in PARTNER_SHARES and partner.actions[ACTION_PICK_COMMAND] == CONTROL_PARTY:
		blocked.append(partner.actions[ACTION_TEMP_VALUE])
	var trapped: bool = _pinned(battler)
	var given: Dictionary = _ask({"kind": "switch", "battler": battler, "reason": "choose", "can_cancel": true, "trapped": trapped, "blocked": blocked, "order": _party_order(battler)})
	if given.is_empty():
		return
	var slot: int = int(given.get("party", NO_SLOT))
	if trapped or slot in blocked or not _can_come_in(battler, slot):
		who.select_state = Pick.COMMAND
		return
	who.actions[ACTION_TEMP_VALUE] = slot
	who.switched_slot = slot
	_choose(battler, CONTROL_PARTY)


func _select_run(battler: int) -> void:
	var who: Gen4Battler = mons[battler]
	if battle_type & BATTLE_TYPE_FRONTIER != 0:
		match _ask_yes_no(955, TAG_NONE, []):
			-1: return
			0:
				who.select_state = Pick.COMMAND
				return
	elif battle_type & BATTLE_TYPE_TRAINER != 0 and battle_type & BATTLE_TYPE_LINK == 0:
		_alert(793, TAG_NONE)
		who.select_state = Pick.COMMAND
		return
	elif _trapped(battler, true):
		_print_buffer()
		events[-1]["alert"] = true
		who.select_state = Pick.COMMAND
		return
	_choose(battler, CONTROL_RUN)
	if battle_type & BATTLE_TYPE_DOUBLES != 0 and battle_type & BATTLE_TYPE_2VS2 == 0 and mons[battler ^ 2].select_state != Pick.DONE:
		_choose(battler ^ 2, CONTROL_MOVE_END)
