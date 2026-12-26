class_name Gen4BattleMoveEnd
extends Gen4BattleBeforeMove

## From a move that found its target to the end of its user's turn: the hit, what it triggers one
## step at a time, more hits and more targets, who fainted, and whether the battle is over.

const ONE_HIT: Array[StringName] = [
	&"_critical_message", &"_followup_message", &"_secondary_effect", &"_check_shaymin", &"_rage_building", &"_ability_on_hit", &"_extra_flinch",
]
const MANY_HITS: Array[StringName] = [
	&"_critical_message", &"_secondary_effect", &"_check_shaymin", &"_rage_building", &"_ability_on_hit", &"_followup_message", &"_extra_flinch",
]
const UNAIMED_RANGES: Array[int] = [RANGE_USER, RANGE_USER_SIDE, RANGE_FIELD, RANGE_OPPONENT_SIDE, RANGE_ALLY, RANGE_USER_OR_ALLY] ## Conversion 2 remembers none of these.


func _control_primary_effect() -> void:
	command = CONTROL_MOVE_FAILED
	var script: int = _primary_effect_script()
	if script != 0:
		_start_sub(script, CONTROL_MOVE_FAILED)


func _control_move_failed() -> void: ## `CheckMoveFailure`.
	if move_status & MOVE_STATUS_NO_MORE_WORK != 0:
		command = CONTROL_LOOP_SPREAD_MOVES
	elif move_status & MOVE_STATUS_NO_PP != 0:
		_start_sub(SUB_NO_PP, CONTROL_UPDATE_MOVE_BUFFERS)
	elif multi_hit_loop and move_status & MOVE_STATUS_MISSED != 0:
		move_status = move_status & ~MOVE_STATUS_MISSED | MOVE_STATUS_MULTI_HIT_DISRUPTED
		command = CONTROL_AFTER_MOVE_MESSAGE
	elif move_status & MOVE_STATUS_DID_NOT_HIT != 0:
		_start_sub(SUB_MISSED, CONTROL_LOOP_FAINTED)
	else:
		command = CONTROL_USE_MOVE


func _control_use_move() -> void:
	_start_sub(SUB_USE_MOVE, CONTROL_UPDATE_HP)


func _control_update_hp() -> void:
	if move_status & MOVE_STATUS_ONE_HIT_KO != 0:
		damage = -_target().max_hp()
	command = CONTROL_AFTER_MOVE_MESSAGE
	if damage == 0:
		return
	if _side(attacker) == _side(defender):
		_record(attacker, BATTLER_TYPE_SOLO_PLAYER, RECORDS[family][Counted.ATTACKED_ALLY])
	_target().last_hit_by = attacker
	if _target().volatile & VOLATILE_CONDITION_SUBSTITUTE != 0 and damage < 0:
		_hit_substitute()
		return
	_hold_on()
	_remember_damage()
	msg_battler = defender
	hp_calc = damage
	_start_sub(SUB_UPDATE_HP, CONTROL_AFTER_MOVE_MESSAGE)
	status_mask |= SYSCTL_MOVE_HIT


func _hit_substitute() -> void:
	var target: Gen4Battler = _target()
	if target.fx.substitute_hp + damage <= 0:
		hit_damage = -target.fx.substitute_hp
		target.volatile &= ~VOLATILE_CONDITION_SUBSTITUTE
		target.fx.substitute_hp = 0
	else:
		hit_damage = damage
		target.fx.substitute_hp += damage
	_user().self_turn.shell_bell_damage += hit_damage
	target.self_turn.flags |= SELF_TURN_FLAG_SUBSTITUTE_HIT
	msg_battler = defender
	_start_sub(SUB_HIT_SUBSTITUTE, CONTROL_AFTER_MOVE_MESSAGE)


func _hold_on() -> void: ## What leaves a battler one HP: False Swipe, Endure, a Focus Band or a Focus Sash.
	var target: Gen4Battler = _target()
	if _effect_of(move_cur) == BATTLE_EFFECT_LEAVE_WITH_1_HP and target.hp + damage <= 0:
		damage = 1 - target.hp
	if not target.turn.enduring:
		var held: int = _item_effect(defender)
		if held == HOLD_EFFECT_MAYBE_ENDURE and _next() % 100 < _item_power(defender) or held == HOLD_EFFECT_ENDURE and target.hp == target.max_hp():
			target.self_turn.focus_item = true
	if (target.turn.enduring or target.self_turn.focus_item) and target.hp + damage <= 0:
		damage = 1 - target.hp
		move_status |= MOVE_STATUS_ENDURED if target.turn.enduring else MOVE_STATUS_ENDURED_ITEM


func _remember_damage() -> void:
	var target: Gen4Battler = _target()
	target.stored_damage += damage
	target.times_damaged = mini(target.times_damaged + 1, 0xFF)
	match _move(move_cur).kind:
		CLASS_PHYSICAL:
			target.turn.physical_from[attacker] = damage
			target.turn.physical_attacker = attacker
			target.turn.physical_mask |= 1 << attacker
			target.self_turn.physical_taken = damage
			target.self_turn.physical_attacker = attacker
		CLASS_SPECIAL:
			target.turn.special_from[attacker] = damage
			target.turn.special_attacker = attacker
			target.turn.special_mask |= 1 << attacker
			target.self_turn.special_taken = damage
			target.self_turn.special_attacker = attacker
	_user().self_turn.shell_bell_damage += maxi(damage, -target.hp)
	target.turn.last_damage = damage
	target.turn.last_attacker = attacker


func _control_after_move_message() -> void:
	var steps: Array[StringName] = MANY_HITS if after_message_type == AFTER_MOVE_MESSAGE_MULTI_HIT else ONE_HIT
	while after_message_state < steps.size():
		after_message_state += 1
		if call(steps[after_message_state - 1]):
			return
	after_message_state = 0
	command = CONTROL_AFTER_MOVE_EFFECT


func _critical_message() -> bool:
	_interject(SUB_CRITICAL_HIT)
	return true


func _followup_message() -> bool:
	if move_status == 0 or multi_hit_hits != 0 and fainted_mon == BATTLER_NONE and multi_hit_counter != 1 \
			and move_status & MOVE_STATUS_MULTI_HIT_DISRUPTED == 0:
		return false
	_interject(SUB_MOVE_FOLLOWUP_MESSAGE)
	return true


func _secondary_effect() -> bool:
	var script: int = _secondary_effect_script()
	if script == 0 or move_status & MOVE_STATUS_DID_NOT_HIT != 0:
		return false
	_interject(script)
	return true


func _check_shaymin() -> bool: ## Shaymin leaves its Sky form when frozen. Diamond and Pearl have no such script.
	if family == &"diamond":
		return false
	_interject(SUB_CHECK_SHAYMIN_FORM)
	return true


func _was_hurt() -> bool: ## The target took damage from this very move.
	return _target().self_turn.physical_taken != 0 or _target().self_turn.special_taken != 0


func _rage_building() -> bool:
	if defender == BATTLER_NONE:
		return false
	var target: Gen4Battler = _target()
	if target.volatile & VOLATILE_CONDITION_RAGE == 0 or move_status & MOVE_STATUS_MULTI_HIT_DISRUPTED != 0 or defender == attacker \
			or target.hp == 0 or not _was_hurt() or target.stages[BATTLE_STAT_ATTACK] >= 12:
		return false
	target.stages[BATTLE_STAT_ATTACK] += 1
	_interject(SUB_RAGE_IS_BUILDING)
	return true


func _ability_on_hit() -> bool:
	var script: int = _ability_on_hit_script()
	if script == 0:
		return false
	_interject(script)
	return true


func _extra_flinch() -> bool: ## King's Rock.
	if defender == BATTLER_NONE or _item_effect(attacker) != HOLD_EFFECT_SOMETIMES_FLINCH or move_status & MOVE_STATUS_NO_EFFECTS != 0 or not _was_hurt():
		return false
	if _next() % 100 >= _item_power(attacker) or _move(move_cur).flags & MOVE_FLAG_TRIGGERS_KINGS_ROCK == 0 or _target().hp == 0:
		return false
	side_effect_mon = defender
	side_effect_type = SIDE_EFFECT_TYPE_INDIRECT
	_interject(SUB_FLINCH_MON)
	return true


func _control_after_move_effect() -> void:
	if after_effect_state == 0:
		if _battler_reappears(&"after_effect_temp"):
			return
		after_effect_state = 1
		after_effect_temp = 0
	if after_effect_state == 1:
		after_effect_state = 2
		if _synchronize_status(command):
			return
	if after_effect_state == 2:
		var script: int = _effect_on_switch_script()
		if script != 0:
			_interject(script)
			return
		after_effect_state = 3
	while after_effect_state < 7:
		after_effect_state += 1
		if _after_effect_item(after_effect_state):
			return
	for battler: int in speed_order.slice(0, battler_count):
		if switching_mask & 1 << battler == 0 and _held_item_on_status(battler) != 0:
			break # The cartridge loads this script and then goes on without it; the end of the turn runs it.
	after_effect_state = 0
	after_effect_temp = 0
	command = CONTROL_LOOP_MULTI_HIT


func _after_effect_item(step: int) -> bool:
	match step:
		4: return _trigger_held_item(attacker)
		5: return defender != BATTLER_NONE and _trigger_held_item(defender)
		6:
			var script: int = _held_item_on_hit_script()
			if script != 0:
				_interject(script)
			return script != 0
	if defender == BATTLER_NONE or _target().status & MON_CONDITION_FREEZE == 0 or move_status & MOVE_STATUS_MULTI_HIT_DISRUPTED != 0 \
			or defender == attacker or not _was_hurt() or _target().hp == 0 or _current_move_type() != TYPE_FIRE:
		return false
	msg_battler = defender
	_interject(SUB_THAW_OUT)
	return true


func _battler_reappears(counter: StringName) -> bool: ## A battler that is no longer in the air, underground or under water is drawn again.
	while int(get(counter)) < battler_count:
		var battler: int = get(counter)
		set(counter, battler + 1)
		var who: Gen4Battler = mons[battler]
		if who.effects & MOVE_EFFECT_SEMI_INVULNERABLE == 0 and who.effects_before & MOVE_EFFECT_SEMI_INVULNERABLE != 0:
			who.effects_before &= ~MOVE_EFFECT_SEMI_INVULNERABLE
			msg_battler = battler
			_interject(SUB_VANISH_OFF)
			return true
	return false


func _control_loop_multi_hit() -> void:
	command = CONTROL_LOOP_FAINTED
	if multi_hit_hits == 0:
		return
	_clear_message_box()
	var over: bool = fainted_mon != BATTLER_NONE or _user().status & MON_CONDITION_SLEEP != 0
	if over or move_status & MOVE_STATUS_MULTI_HIT_DISRUPTED != 0:
		msg_temp = multi_hit_hits - multi_hit_counter + int(over)
		_start_sub(SUB_HIT_X_TIMES, CONTROL_LOOP_FAINTED)
		return
	multi_hit_counter -= 1
	if multi_hit_counter == 0:
		msg_temp = multi_hit_hits
		_start_sub(SUB_HIT_X_TIMES, CONTROL_LOOP_FAINTED)
		return
	multi_hit_loop = true
	_setup_loop()
	status_mask &= ~SYSCTL_PLAYED_MOVE_ANIMATION
	multi_hit_checks = multi_hit_accuracy
	_load_script(&"waza_seq", move_cur)
	command = CONTROL_EXEC_SCRIPT
	command_next = CONTROL_TRY_MOVE


func _control_loop_fainted() -> void:
	if status_mask & SYSCTL_MON_FAINTED != 0:
		_any_fainted(CONTROL_LOOP_FAINTED, CONTROL_LOOP_FAINTED, false)
	else:
		command = CONTROL_LOOP_SPREAD_MOVES


func _control_loop_spread_moves() -> void:
	if status_mask_2 & SYSCTL_MAGIC_COAT_REFLECTED != 0:
		status_mask_2 &= ~SYSCTL_MAGIC_COAT_REFLECTED
		defender = attacker
		attacker = magic_coat_mon
	_update_flags_when_hit()
	command = CONTROL_FAINT_AFTER_SELFDESTRUCT
	var reach: int = _move(move_cur).range
	if reach not in [RANGE_ADJACENT_OPPONENTS, RANGE_ALL_ADJACENT] or status_mask & SYSCTL_CHECK_LOOP_ONLY_ONCE != 0 or battler_counter >= battler_count:
		return
	command = CONTROL_LOOP_SPREAD_MOVES
	multi_hit_checks = SYSCTL_HIT_MULTIPLE_TARGETS
	while battler_counter < battler_count:
		var battler: int = speed_order[battler_counter]
		battler_counter += 1
		if switching_mask & 1 << battler != 0 or mons[battler].hp == 0:
			continue
		if _side(battler) != _side(attacker) if reach == RANGE_ADJACENT_OPPONENTS else battler != attacker:
			_setup_loop()
			defender = battler
			command = CONTROL_BEFORE_MOVE
			break
	_clear_message_box()


func _control_faint_after_selfdestruct() -> void:
	command = CONTROL_TRIGGER_AFTER_HIT_EFFECTS
	if status_mask & SYSCTL_MON_SELFDESTRUCTED != 0:
		fainted_mon = _lowest_bit((status_mask & SYSCTL_MON_SELFDESTRUCTED) >> SYSCTL_MON_SELFDESTRUCTED_SHIFT)
		status_mask &= ~SYSCTL_MON_SELFDESTRUCTED
		_start_sub(SUB_AFTER_SELFDESTRUCT, CONTROL_TRIGGER_AFTER_HIT_EFFECTS)


func _control_trigger_after_hit_effects() -> void:
	if _any_fainted(command, command, true):
		return
	if after_hit_state == 0:
		if _user().volatile & VOLATILE_CONDITION_RAGE != 0 and move_cur != MOVE_RAGE:
			_user().volatile &= ~VOLATILE_CONDITION_RAGE
		after_hit_state = 1
	if after_hit_state == 1:
		after_hit_state = 2
		if _shell_bell():
			return
	if after_hit_state == 2:
		after_hit_state = 3
		if _life_orb():
			return
	after_hit_state = 0
	command = CONTROL_UPDATE_MOVE_BUFFERS


func _hits_with_item(effect: int) -> bool:
	return _item_effect(attacker) == effect and status_mask_2 & SYSCTL_UTURN_ACTIVE == 0 and status_mask & SYSCTL_MOVE_HIT != 0 and _user().hp != 0


func _shell_bell() -> bool:
	var dealt: int = _user().self_turn.shell_bell_damage
	if not _hits_with_item(HOLD_EFFECT_HP_RESTORE_ON_DMG) or defender in [BATTLER_NONE, attacker] or dealt == 0 or _user().hp >= _user().max_hp():
		return false
	hp_calc = _divide(-dealt, _item_power(attacker))
	msg_battler = attacker
	_interject(SUB_RESTORE_A_LITTLE_HP)
	return true


func _life_orb() -> bool:
	if not _hits_with_item(HOLD_EFFECT_HP_DRAIN_ON_ATK) or _ability(attacker) == ABILITY_MAGIC_GUARD or _move(move_cur).kind == CLASS_STATUS:
		return false
	hp_calc = _divide(-_user().max_hp(), 10)
	msg_battler = attacker
	_interject(SUB_LOSE_HP_FROM_ITEM)
	return true


func _control_update_move_buffers() -> void:
	var who: Gen4Battler = _user()
	var shown: bool = status_mask_2 & SYSCTL_ATTACK_MESSAGE_SHOWN != 0
	var succeeded: bool = status_mask_2 & SYSCTL_MOVE_SUCCEEDED != 0
	if status_mask & SYSCTL_FIRST_OF_MULTI_TURN != 0 or shown:
		if _item_effect(attacker) not in CHOICE_ITEMS:
			who.fx.choice_move = 0
		elif move_temp != MOVE_STRUGGLE and (move_temp != MOVE_U_TURN or status_mask_2 & SYSCTL_UTURN_ACTIVE == 0) \
				and (move_temp != MOVE_BATON_PASS or not succeeded):
			who.fx.choice_move = move_temp
	if status_mask & SYSCTL_REUSE_LAST_MOVE == 0:
		who.move_protect = move_cur if shown else 0
		move_prev = move_temp if shown else 0
		who.last_move = move_temp if succeeded else 0
	if shown:
		who.sketched_move = move_temp
	_update_flags_when_hit()
	_verify_metronome_count()
	command = CONTROL_MOVE_END


func _update_flags_when_hit() -> void:
	if defender == BATTLER_NONE:
		return
	var target: Gen4Battler = _target()
	var shown: bool = status_mask_2 & SYSCTL_ATTACK_MESSAGE_SHOWN != 0
	var reused: bool = status_mask & SYSCTL_REUSE_LAST_MOVE != 0
	if _move(move_temp).flags & MOVE_FLAG_CAN_MIRROR_MOVE != 0 and not reused and shown:
		target.copied_move = move_temp
		target.copied_from[attacker] = move_temp
	if (status_mask & SYSCTL_FIRST_OF_MULTI_TURN != 0 or shown) and _item_effect(defender) not in CHOICE_ITEMS:
		target.fx.choice_move = 0
	if reused:
		return
	target.move_hit = move_cur if shown else 0
	target.move_hit_by = attacker if shown else BATTLER_NONE
	target.move_hit_type = _current_move_type() if shown else TYPE_NORMAL
	move_prev = move_temp if shown else 0
	var landed: bool = status_mask_2 & SYSCTL_MOVE_SUCCEEDED != 0 and move_status & MOVE_STATUS_NO_EFFECTS == 0 \
			and _move(move_cur).range not in UNAIMED_RANGES
	target.conversion2_move = move_cur if landed else 0
	target.conversion2_battler = attacker if landed else BATTLER_NONE
	target.conversion2_type = _current_move_type() if landed else TYPE_NORMAL


func _control_move_end() -> void:
	if battle_type & BATTLE_TYPE_NO_MOVES == 0:
		if _recover_status_by_ability(attacker, false) or defender != BATTLER_NONE and _recover_status_by_ability(defender, false) \
				or _any_exp_payout(command, command) or _check_battle_over():
			return
		var script: int = _effect_on_switch_script()
		if script != 0:
			_interject(script)
			return
		if _battler_reappears(&"vanished_check"):
			return
		vanished_check = 0
		_clear_flags()
	mons[action_order[turn_counter]].actions[ACTION_PICK_COMMAND] = CONTROL_MOVE_END
	if _user().self_turn.trick_room:
		_sort_action_order()
		_sort_speed_order()
		turn_counter = 0
	else:
		turn_counter += 1
	_context_init()
	command = CONTROL_BRANCH_ACTIONS


func _clear_flags() -> void:
	for who: Gen4Battler in mons.slice(0, battler_count):
		who.volatile &= ~who.clear_volatile
		who.clear_volatile = 0
	_user().move_hit = 0
	_user().conversion2_move = 0


func _control_check_any_fainted() -> void:
	if not _any_fainted(command, command, true):
		command = CONTROL_MOVE_END


func _control_result() -> void:
	battle_ended = true
	if result_mask & BATTLE_RESULT_TRY_FLEE == 0:
		if result_mask == BATTLE_RESULT_LOSE or result_mask == BATTLE_RESULT_DRAW:
			_start_sub(SUB_BATTLE_LOST, CONTROL_FIGHT_END)
			return
		if result_mask == BATTLE_RESULT_WIN:
			_start_sub(SUB_BATTLE_WON, CONTROL_FIGHT_END)
			return
		if result_mask not in [BATTLE_RESULT_CAPTURED_MON, BATTLE_RESULT_PLAYER_FLED]: # The script of either is over by now.
			return
	command = CONTROL_FIGHT_END


func _any_fainted(next: int, otherwise: int, only_faint: bool) -> bool:
	if status_mask & SYSCTL_MON_FAINTED == 0:
		command = otherwise
		return false
	for battler: int in speed_order:
		var bit: int = 1 << battler << SYSCTL_MON_FAINTED_SHIFT
		if status_mask & bit != 0:
			status_mask &= ~bit
			fainted_mon = battler
			break
	_start_sub(SUB_FAINT_MON if only_faint else SUB_FAINT_CHECK_DESTINY_BOND, next)
	mons[fainted_mon].actions[ACTION_PICK_COMMAND] = CONTROL_MOVE_END
	return true


func _any_exp_payout(next: int, otherwise: int) -> bool:
	if status_mask_2 & SYSCTL_PAYOUT_EXP == 0:
		command = otherwise
		return false
	fainted_mon = _lowest_bit((status_mask_2 & SYSCTL_PAYOUT_EXP) >> SYSCTL_PAYOUT_EXP_SHIFT)
	status_mask_2 &= ~(1 << fainted_mon << SYSCTL_PAYOUT_EXP_SHIFT)
	_start_sub(SUB_GRANT_EXP, next)
	return true


func _replace_fainted() -> bool: ## `ReplaceFainted`.
	var shared: bool = battle_type & BATTLE_TYPE_DOUBLES != 0 and battle_type & BATTLE_TYPE_2VS2_TAG == 0
	var wanted: bool = false
	for battler: int in battler_count:
		var who: Gen4Battler = mons[battler]
		who.switching = false
		var pair: bool = shared or battle_type & BATTLE_TYPE_TAG != 0 and _side(battler) == 0
		if who.hp != 0 or pair and mons[battler ^ 2].hp == 0 and battler & 2 != 0:
			continue
		if _team_hp(battler, mons[battler ^ 2].party_slot if pair else -1) == 0:
			switching_mask |= 1 << battler
			who.party_slot = 6
		else:
			who.switching = true
			wanted = true
	if not wanted:
		return false
	if battle_type & BATTLE_TYPE_FORCED_SET_MODE == 0 and battle_style == BATTLE_STYLE_SHIFT and not (mons[0].switching and mons[1].switching) \
			and _any_replacement(0):
		script_temp = int(not mons[0].switching)
		_start_sub(SUB_REPLACE_FAINTED, command)
	else:
		_start_sub(SUB_SHOW_PARTY_LIST, command)
	return true


func _check_battle_over() -> bool:
	var result: int = 0
	for battler: int in battler_count:
		if mons[battler].hp == 0 and _side_is_beaten(battler):
			result |= BATTLE_RESULT_WIN if _side(battler) != 0 else BATTLE_RESULT_LOSE
	if result == BATTLE_RESULT_WIN and battle_type & (BATTLE_TYPE_TRAINER | BATTLE_TYPE_FRONTIER) != 0 and battle_type & BATTLE_TYPE_LINK == 0:
		_emit("victory_music", {"trainer_class": trainer_class(1)})
	if result != 0:
		result_mask = result
	return result != 0


func _side_is_beaten(battler: int) -> bool:
	if (battle_type == BATTLE_TYPE_TRAINER_WITH_AI_PARTNER or battle_type == BATTLE_TYPE_AI_PARTNER) and _side(battler) == 0:
		return _battler_type(battler) == BATTLER_TYPE_PLAYER_SIDE_SLOT_1 and _team_hp(battler) == 0
	if battle_type & BATTLE_TYPE_2VS2 != 0 or battle_type & BATTLE_TYPE_TAG != 0 and _side(battler) != 0:
		return _team_hp(battler) + _team_hp(_partner(battler)) == 0
	return _team_hp(battler) == 0
