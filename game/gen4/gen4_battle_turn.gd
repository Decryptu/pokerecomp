class_name Gen4BattleTurn
extends Gen4BattleBagMenu

## The steps of a battle around the moves themselves: the start, who acts first, what each command
## becomes, and the end (`battle_controller_player.c`).

const TRAINER_ITEM_SCRIPTS: Dictionary[int, int] = {
	ITEM_AI_CATEGORY_FULL_RESTORE: SUB_USE_FULL_RESTORE, ITEM_AI_CATEGORY_RECOVER_HP: SUB_USE_POTION, ITEM_AI_CATEGORY_RECOVER_STATUS: SUB_USE_STATUS_RECOVERY,
	ITEM_AI_CATEGORY_STAT_BOOSTER: SUB_USE_STAT_BOOSTER, ITEM_AI_CATEGORY_GUARD_SPEC: SUB_USE_GUARD_SPEC,
}


func _control_get_battle_mon() -> void:
	for battler: int in battler_count:
		if switching_mask & 1 << battler == 0:
			_place(battler, mons[battler].party_slot)
	hp_temp = mons[1].hp
	command = CONTROL_START_ENCOUNTER


func _control_start_encounter() -> void:
	_start_sub(SUB_START_ENCOUNTER, CONTROL_TRAINER_MESSAGE)


func _control_trainer_message() -> void:
	if _trainer_message_due():
		_start_sub(SUB_TRAINER_MESSAGE, CONTROL_SHOW_BATTLE_MON)
	else:
		command = CONTROL_SHOW_BATTLE_MON
	_sort_speed_order()


func _control_show_battle_mon() -> void:
	var script: int = _effect_on_switch_script()
	if script != 0:
		_interject(script)
		return
	_sort_speed_order()
	command = CONTROL_INIT_COMMAND_SELECTION


func _control_calc_turn_order() -> void: ## Fleeing comes first, then items and switches, then moves by priority and speed.
	command = CONTROL_CHECK_PRE_MOVE_ACTIONS
	if battle_type & (BATTLE_TYPE_SAFARI | BATTLE_TYPE_PAL_PARK) != 0:
		action_order.assign([0, 1, 2, 3])
		return
	var runner: int = _first_runner()
	if runner >= 0:
		action_order.assign([runner] + range(battler_count).filter(func(battler: int) -> bool: return battler != runner))
		return
	var quick: Array = range(battler_count).filter(func(battler: int) -> bool: return mons[battler].actions[ACTION_SELECTED_COMMAND] in [PLAYER_INPUT_ITEM, PLAYER_INPUT_PARTY])
	action_order.assign(quick + range(battler_count).filter(func(battler: int) -> bool: return battler not in quick))
	for first: int in battler_count - 1:
		for later: int in range(first + 1, battler_count):
			var one: int = action_order[first]
			var two: int = action_order[later]
			var same: bool = mons[one].actions[ACTION_SELECTED_COMMAND] == mons[two].actions[ACTION_SELECTED_COMMAND]
			if same and _compare_speed(one, two, mons[one].actions[ACTION_SELECTED_COMMAND] != PLAYER_INPUT_FIGHT) != 0:
				action_order[first] = two
				action_order[later] = one


func _first_runner() -> int:
	if battle_type & BATTLE_TYPE_LINK != 0:
		for battler: int in battler_count:
			if mons[battler].actions[ACTION_SELECTED_COMMAND] == PLAYER_INPUT_RUN:
				return battler
		return -1
	for battler: int in [2, 0]:
		if battler < battler_count and mons[battler].actions[ACTION_SELECTED_COMMAND] == PLAYER_INPUT_RUN:
			return battler
	return -1


func _control_check_pre_move_actions() -> void:
	while turn_start_temp < battler_count:
		var battler: int = action_order[turn_start_temp]
		turn_start_temp += 1
		var who: Gen4Battler = mons[battler]
		if switching_mask & 1 << battler == 0 and who.status & MON_CONDITION_SLEEP == 0 and _selected_move(battler) == MOVE_FOCUS_PUNCH \
				and not _is_truant(battler) and not who.turn.struggling:
			_clear_message_box()
			msg_battler = battler
			_interject(SUB_TIGHTEN_FOCUS)
			return
	turn_start_temp = 0
	for battler: int in battler_count:
		if mons[battler].volatile & VOLATILE_CONDITION_RAGE != 0 and _selected_move(battler) != MOVE_RAGE:
			mons[battler].volatile &= VOLATILE_CONDITION_RAGE # The cartridge keeps Rage and drops everything else.
	for battler: int in BATTLERS:
		mons[battler].speed_rand = _next()
	command = CONTROL_BRANCH_ACTIONS


func _control_branch_actions() -> void:
	wait_counter = 0
	for battler: int in battler_count:
		wait_counter += int(mons[battler].actions[ACTION_PICK_COMMAND] != CONTROL_MOVE_END)
	_sort_speed_order()
	if turn_counter == battler_count:
		turn_counter = 0
		command = CONTROL_CHECK_FIELD_CONDITIONS
	else:
		command = mons[action_order[turn_counter]].actions[ACTION_PICK_COMMAND]


func _control_fight() -> void:
	attacker = action_order[turn_counter]
	var who: Gen4Battler = _user()
	var known: int = who.moves[who.move_slot]
	var randomize: bool = true
	move_temp = known
	if who.turn.struggling:
		move_temp = MOVE_STRUGGLE
	elif who.fx.encored_move != 0:
		move_temp = who.moves[who.fx.encored_slot]
		if move_temp != who.fx.encored_move: # Encored into a move another one called: it gets away.
			who.fx.encored_move = 0
			who.fx.encored_slot = 0
			who.fx.encored_turns = 0
	elif not _can_pick_command(attacker):
		move_temp = who.locked_move
		randomize = false
	else:
		randomize = who.selected_move != known
	move_cur = move_temp
	command = CONTROL_BEFORE_MOVE
	defender = _defender_of(attacker, move_temp, randomize, RANGE_SINGLE_TARGET)
	_clear_message_box()


func _control_item() -> void:
	attacker = action_order[turn_counter]
	defender = _random_opponent(attacker)
	if _side(attacker) != 0:
		_trainer_uses_item()
	else:
		_player_uses_item(_user().actions[ACTION_TEMP_VALUE])
	move_status |= MOVE_STATUS_NO_MORE_WORK


func _trainer_uses_item() -> void:
	var use: Dictionary = used_items[attacker >> 1]
	var condition: int = int(use["condition"])
	if use["kind"] == ITEM_AI_CATEGORY_RECOVER_STATUS:
		msg_temp = MSGCOND_INFATUATION if condition & 1 != 0 and condition & ~1 != 0 else _lowest_bit(condition)
	elif use["kind"] == ITEM_AI_CATEGORY_STAT_BOOSTER:
		msg_temp = condition
	msg_item = int(use["item"])
	_start_sub(TRAINER_ITEM_SCRIPTS[use["kind"]], CONTROL_MOVE_END)


func _player_uses_item(item: int) -> void:
	var row: Dictionary = data.item(item)
	msg_item = item
	if int(row.get("battle_usage", 0)) == DOLLS:
		return _start_sub(SUB_ESCAPE_ITEM, CONTROL_MOVE_END)
	if int(row.get("battle_usage", 0)) != BALLS and int(row.get("battle_pocket", 0)) & 1 == 0:
		return _start_sub(SUB_BATTLE_ITEM, CONTROL_MOVE_END)
	if battle_type & (BATTLE_TYPE_TRAINER | BATTLE_TYPE_CATCH_TUTORIAL) == 0:
		_emit("bag", {"item": item, "change": -1, "ball": true})
	_start_sub(SUB_THROW_POKEBALL, CONTROL_MOVE_END)


func _control_party() -> void:
	attacker = action_order[turn_counter]
	switched_mon = attacker
	script_temp = 0
	move_status |= MOVE_STATUS_NO_MORE_WORK
	_start_sub(SUB_SWITCH_POKEMON, CONTROL_CHECK_ANY_FAINTED)


func _control_run() -> void:
	attacker = action_order[turn_counter]
	if _side(attacker) != 0 and battle_type & BATTLE_TYPE_LINK == 0:
		if _user().volatile & (VOLATILE_CONDITION_BIND | VOLATILE_CONDITION_MEAN_LOOK) != 0:
			_start_sub(SUB_ENEMY_ESCAPE_FAILED, CONTROL_MOVE_END)
		else:
			_start_sub(SUB_ENEMY_ESCAPE, CONTROL_FIGHT_END)
	elif _can_escape(attacker):
		_start_sub(SUB_ESCAPE, CONTROL_FIGHT_END)
	else:
		_start_sub(SUB_ESCAPE_FAILED, CONTROL_MOVE_END)


func _player_against_wild(script: int) -> void:
	attacker = 0
	defender = 1
	_start_sub(script, CONTROL_MOVE_END)


func _control_safari_ball() -> void:
	_player_against_wild(SUB_THROW_SAFARI_BALL)
	msg_item = ITEM_SAFARI_BALL
	safari_balls -= 1
	_emit("healthbox_refresh", {"battler": 0, "panel": _panel(0)})


func _control_contest_ball() -> void:
	_player_against_wild(SUB_THROW_POKEBALL)
	msg_item = SPORT_BALL
	safari_balls -= 1
	move_status |= MOVE_STATUS_NO_MORE_WORK


## Bait makes a Pokémon easier to catch and quicker to flee in Diamond, Pearl and Platinum, and mud
## the reverse. HeartGold and SoulSilver swapped the two.
func _control_safari_bait() -> void:
	_player_against_wild(SUB_SAFARI_THROW_BAIT)
	_stir_safari(family != &"heartgold")


func _control_safari_rock() -> void:
	_player_against_wild(SUB_SAFARI_THROW_ROCK)
	_stir_safari(family == &"heartgold")


func _stir_safari(bolder: bool) -> void:
	script_temp = _next() % 10
	if bolder:
		safari_catch_stage = mini(safari_catch_stage + 1, HIGHEST_STAGE)
		if script_temp != 0:
			safari_escape_count = mini(safari_escape_count + 1, HIGHEST_STAGE)
		return
	safari_escape_count = maxi(safari_escape_count - 1, 0)
	if script_temp != 0:
		msg_temp = 1
		safari_catch_stage = maxi(safari_catch_stage - 1, 0)


func _control_safari_wait() -> void:
	_player_against_wild(SUB_SAFARI_ESCAPE)


func _control_exec_script() -> void:
	if _run_script():
		command = command_next


func _control_fight_end() -> void:
	command = CONTROL_END_WAIT
