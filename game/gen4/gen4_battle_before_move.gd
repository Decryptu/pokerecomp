class_name Gen4BattleBeforeMove
extends Gen4BattleAiChoice

## `BattleControllerPlayer_BeforeMove` and `_TryMove`: what may stop a battler, take its move
## away or make it miss, one check after another, each picking up where the last script left it.

const STATUS_CHECKS: Array[StringName] = [
	&"_status_start", &"_status_sleep", &"_status_freeze", &"_status_truant", &"_status_recharging", &"_status_flinch", &"_status_disable",
	&"_status_taunt", &"_status_imprison", &"_status_gravity", &"_status_heal_block", &"_status_confusion", &"_status_paralysis", &"_status_attract",
	&"_status_bide", &"_status_self_thaw",
]
const GO_ON: int = 0
const DISRUPTED: int = 1 ## The turn is lost.
const INTERRUPTED: int = 2 ## A script plays before the move goes on.
const THAWING: Array[int] = [BATTLE_EFFECT_THAW_AND_BURN_HIT, BATTLE_EFFECT_RECOIL_BURN_HIT]
const HIT_RATES: Array = [[33, 100], [36, 100], [43, 100], [50, 100], [60, 100], [75, 100], [1, 1], [133, 100], [166, 100], [2, 1], [233, 100], [133, 50], [3, 1]]
const OBEY_LEVELS: Array[int] = [10, 10, 30, 30, 50, 50, 70, 70] ## By the number of badges.
const MULTI_TARGET_COSTS: Dictionary = { ## Who Pressure is counted among, by the move's range.
	RANGE_ALL_ADJACENT: COUNT_ALIVE_BATTLERS_EXCEPT_ME, RANGE_FIELD: COUNT_ALIVE_BATTLERS_EXCEPT_ME,
	RANGE_ADJACENT_OPPONENTS: COUNT_ALIVE_BATTLERS_THEIR_SIDE, RANGE_OPPONENT_SIDE: COUNT_ALIVE_BATTLERS_THEIR_SIDE,
}
const OWN_RANGES: Array[int] = [RANGE_USER_SIDE, RANGE_USER, RANGE_USER_OR_ALLY, RANGE_ALLY]


func _control_before_move() -> void:
	if before_move_state == 0:
		before_move_state = 1
		_interject(SUB_CHECK_QUICK_CLAW)
		return
	if _before_move_stops():
		return
	before_move_state = 0
	if move_status & MOVE_STATUS_NO_EFFECTS != 0:
		command = CONTROL_MOVE_FAILED
	else:
		status_mask_2 |= SYSCTL_MOVE_SUCCEEDED
		_load_script(&"waza_seq", move_cur)
		command = CONTROL_EXEC_SCRIPT
		command_next = CONTROL_TRY_MOVE
		_update_last_resort()
	_update_metronome_count()


func _before_move_stops() -> bool:
	if before_move_state == 1:
		if multi_hit_checks & SYSCTL_SKIP_STATUS_CHECK == 0 and _status_disrupts():
			return true
		before_move_state = 2
	if before_move_state == 2:
		if multi_hit_checks & SYSCTL_SKIP_OBEDIENCE_CHECK == 0 and _disobeys():
			return true
		before_move_state = 3
	if before_move_state == 3:
		if multi_hit_checks & SYSCTL_SKIP_PP_DECREMENT == 0:
			_decrement_pp()
		before_move_state = 4
	if before_move_state == 4:
		if _has_no_target():
			return true
		before_move_state = 5
	if before_move_state == 5:
		if multi_hit_checks & SYSCTL_SKIP_STOLEN_CHECK == 0 and _move_stolen():
			return true
		before_move_state = 6
	_check_redirection_abilities(attacker, move_cur)
	return false


func _status_disrupts() -> bool: ## `CheckStatusDisruption`.
	var result: int = GO_ON
	while result == GO_ON and status_check_state < STATUS_CHECKS.size():
		status_check_state += 1
		result = call(STATUS_CHECKS[status_check_state - 1])
	if result == GO_ON:
		status_check_state = 0
	_copy_to_party(attacker)
	if result == DISRUPTED:
		status_mask |= SYSCTL_CHECK_LOOP_ONLY_ONCE
		move_status |= MOVE_STATUS_NO_MORE_WORK
	return result != GO_ON


func _lose_turn(script: int, next: int = CONTROL_UPDATE_MOVE_BUFFERS) -> int:
	_start_sub(script, next)
	return DISRUPTED


func _interrupted(script: int) -> int:
	_interject(script)
	return INTERRUPTED


func _status_start() -> int:
	_user().volatile &= ~VOLATILE_CONDITION_DESTINY_BOND
	_user().effects &= ~MOVE_EFFECT_GRUDGE
	return GO_ON


func _status_sleep() -> int:
	var who: Gen4Battler = _user()
	if who.status & MON_CONDITION_SLEEP == 0:
		return GO_ON
	if field_mask & FIELD_CONDITION_UPROAR != 0 and _ability(attacker) != ABILITY_SOUNDPROOF:
		msg_battler = attacker
		return _interrupted(SUB_WAKE_UP)
	if move_cur != MOVE_SLEEP_TALK and move_temp == MOVE_SLEEP_TALK: # The move Sleep Talk called.
		return GO_ON
	var less: int = 2 if _ability(attacker) == ABILITY_EARLY_BIRD else 1
	who.status = who.status & ~MON_CONDITION_SLEEP | maxi((who.status & MON_CONDITION_SLEEP) - less, 0)
	if who.status & MON_CONDITION_SLEEP == 0:
		msg_battler = attacker
		return _interrupted(SUB_WAKE_UP)
	if move_cur != MOVE_SNORE and move_temp != MOVE_SLEEP_TALK:
		_start_sub(SUB_SLEEPING, CONTROL_UPDATE_MOVE_BUFFERS)
		return INTERRUPTED
	return GO_ON


func _status_freeze() -> int:
	if _user().status & MON_CONDITION_FREEZE == 0:
		return GO_ON
	if _next() % 5 != 0:
		return GO_ON if _effect_of(move_cur) in THAWING else _lose_turn(SUB_FROZEN)
	msg_battler = attacker
	return _interrupted(SUB_THAW_OUT)


func _status_truant() -> int:
	return _lose_turn(SUB_LOAFING_AROUND) if _is_truant(attacker) else GO_ON


func _status_recharging() -> int:
	if _user().volatile & VOLATILE_CONDITION_RECHARGING == 0:
		return GO_ON
	_user().volatile &= ~VOLATILE_CONDITION_RECHARGING
	return _lose_turn(SUB_RECHARGING)


func _status_flinch() -> int:
	if _user().volatile & VOLATILE_CONDITION_FLINCH == 0:
		return GO_ON
	_user().volatile &= ~VOLATILE_CONDITION_FLINCH
	_user().failed = true
	return _lose_turn(SUB_FLINCHED)


func _refused(holds: bool, script: int) -> int:
	if not holds:
		return GO_ON
	_user().failed = true
	return _lose_turn(script)


func _status_disable() -> int:
	return _refused(_user().fx.disabled_move == move_temp, SUB_MOVE_IS_DISABLED)


func _status_taunt() -> int:
	return _refused(_user().fx.taunted_turns != 0 and _move(move_cur).power == 0, SUB_MOVE_FAIL_TAUNTED)


func _status_imprison() -> int:
	return _refused(_move_imprisoned(attacker, move_cur), SUB_MOVE_IS_IMPRISONED)


func _status_gravity() -> int:
	return _refused(_fails_in_gravity(move_cur), SUB_MOVE_FAIL_GRAVITY)


func _status_heal_block() -> int:
	return _lose_turn(SUB_MOVE_IS_HEAL_BLOCKED) if _move_heal_blocked(attacker, move_cur) else GO_ON # `BattleContext_MoveFailed` forgets this one.


func _status_confusion() -> int:
	var who: Gen4Battler = _user()
	if who.volatile & VOLATILE_CONDITION_CONFUSION == 0:
		return GO_ON
	who.volatile -= 1
	if who.volatile & VOLATILE_CONDITION_CONFUSION == 0:
		return _interrupted(SUB_SNAP_OUT_OF_CONFUSION)
	if _next() & 1 != 0:
		return _interrupted(SUB_CONFUSED)
	who.failed = true
	_hit_self(MOVE_STRUGGLE)
	return _lose_turn(SUB_HURT_SELF_IN_CONFUSION, CONTROL_LOOP_FAINTED)


func _hit_self(with: int) -> void: ## `CALC_SELF_HIT`: 40 points of [param with]'s kind.
	defender = attacker
	msg_battler = defender
	hp_calc = -_damage_variance(_calc_move_damage(with, 0, 0, 40, 0, attacker, attacker, 1))


func _status_paralysis() -> int:
	if _user().status & MON_CONDITION_PARALYSIS == 0 or _ability(attacker) == ABILITY_MAGIC_GUARD:
		return GO_ON
	return _refused(_next() % 4 == 0, SUB_FULLY_PARALYZED)


func _status_attract() -> int:
	var love: int = (_user().volatile & VOLATILE_CONDITION_ATTRACT) >> VOLATILE_CONDITION_ATTRACT_SHIFT
	if love == 0:
		return GO_ON
	msg_battler = _lowest_bit(love)
	if _next() & 1 != 0:
		return _interrupted(SUB_INFATUATED)
	return _refused(true, SUB_IMMOBILIZED_BY_LOVE)


func _status_bide() -> int:
	var who: Gen4Battler = _user()
	if who.volatile & VOLATILE_CONDITION_BIDE == 0:
		return GO_ON
	who.volatile -= 1 << VOLATILE_CONDITION_BIDE_SHIFT
	if who.volatile & VOLATILE_CONDITION_BIDE == 0 and who.stored_damage != 0:
		damage = who.stored_damage * 2
		defender = who.last_hit_by if mons[who.last_hit_by].hp != 0 else _random_opponent(attacker)
		if _target().hp == 0:
			_start_sub(SUB_BIDE_NO_TARGET, CONTROL_UPDATE_MOVE_BUFFERS)
			return INTERRUPTED
	return _interrupted(SUB_BIDE_END)


func _status_self_thaw() -> int:
	return _interrupted(SUB_DEFROSTED_BY_MOVE) if _user().status & MON_CONDITION_FREEZE != 0 and _effect_of(move_cur) in THAWING else GO_ON


func _must_obey() -> bool:
	return battle_type & BATTLE_TYPE_FRONTIER_LINK != 0 or _side(attacker) != 0 \
			or battle_type & BATTLE_TYPE_AI != 0 and _battler_type(attacker) == BATTLER_TYPE_PLAYER_SIDE_SLOT_2 \
			or _is_own(attacker) or not _can_pick_command(attacker) \
			or move_cur == MOVE_BIDE and status_mask & SYSCTL_LAST_OF_MULTI_TURN != 0 \
			or badges >= OBEY_LEVELS.size() or _user().level <= _obeyed_level()


func _obeyed_level() -> int: ## HeartGold and SoulSilver count the first two badges, then look for the fourth and the sixth of Johto.
	if family != &"heartgold":
		return OBEY_LEVELS[badges]
	if badge_mask & 1 << 5 != 0:
		return 70
	return 50 if badge_mask & 1 << 3 != 0 else 10 + 10 * mini(badges, 2)


func _disobeys() -> bool: ## `CheckObedience`: a traded Pokémon over the badges' level may do as it likes.
	if _must_obey():
		return false
	var who: Gen4Battler = _user()
	var most: int = _obeyed_level()
	if (_next() & 0xFF) * (who.level + most) >> 8 < most:
		return false
	if move_cur == MOVE_RAGE:
		who.volatile &= ~VOLATILE_CONDITION_RAGE
	if who.status & MON_CONDITION_SLEEP != 0 and move_cur in [MOVE_SNORE, MOVE_SLEEP_TALK]:
		_start_sub(SUB_DISOBEY_WHILE_ASLEEP, CONTROL_UPDATE_MOVE_BUFFERS)
	elif (_next() & 0xFF) * (who.level + most) >> 8 < most:
		_picks_own_move()
	else:
		_idles(who.level - most)
	return true


func _picks_own_move() -> void:
	var who: Gen4Battler = _user()
	var barred: int = _invalid_moves(attacker, 1 << who.move_slot, CHECK_INVALID_ALL)
	if barred == STRUGGLING_ALL:
		_start_sub(SUB_DISOBEY_DO_NOTHING, CONTROL_UPDATE_MOVE_BUFFERS)
		return
	var slot: int = _next() & 3
	while barred & 1 << slot != 0:
		slot = _next() & 3
	who.move_slot = slot
	move_temp = who.moves[slot]
	move_cur = move_temp
	defender = _defender_of(attacker, move_temp, true, RANGE_SINGLE_TARGET)
	who.actions[ACTION_CHOOSE_TARGET] = _random_opponent(attacker) if defender == BATTLER_NONE else defender
	multi_hit_checks |= SYSCTL_SKIP_OBEDIENCE_CHECK
	_interject(SUB_DISOBEY_ORDERS)


func _idles(over: int) -> void:
	var roll: int = _next() & 0xFF
	if roll < over and _user().status & MON_CONDITION_ANY == 0 and _ability(attacker) not in [ABILITY_VITAL_SPIRIT, ABILITY_INSOMNIA] \
			and field_mask & FIELD_CONDITION_UPROAR == 0:
		_start_sub(SUB_DISOBEY_SLEEP, CONTROL_UPDATE_MOVE_BUFFERS)
	elif roll - over < over:
		_hit_self(MOVE_POUND)
		status_mask |= SYSCTL_CHECK_LOOP_ONLY_ONCE
		_start_sub(SUB_DISOBEY_HIT_SELF, CONTROL_LOOP_FAINTED)
	else:
		_start_sub(SUB_DISOBEY_DO_NOTHING, CONTROL_UPDATE_MOVE_BUFFERS)


func _pp_cost() -> int:
	if _user().self_turn.skip_pressure or defender == BATTLER_NONE:
		return 1
	var reach: int = _move(move_temp).range
	if move_temp == MOVE_IMPRISON:
		return 1 + _count_ability(COUNT_ALIVE_BATTLERS_THEIR_SIDE, attacker, ABILITY_PRESSURE)
	if MULTI_TARGET_COSTS.has(reach):
		return 1 + _count_ability(MULTI_TARGET_COSTS[reach], attacker, ABILITY_PRESSURE)
	return 2 if reach not in OWN_RANGES and attacker != defender and _ability(defender) == ABILITY_PRESSURE else 1


func _decrement_pp() -> void:
	var who: Gen4Battler = _user()
	var cost: int = _pp_cost()
	var slot: int = who.moves.find(move_temp)
	if not who.turn.pp_decremented and not who.turn.struggling:
		who.turn.pp_decremented = true
		if slot >= 0 and who.pp[slot] != 0:
			who.pp[slot] = maxi(who.pp[slot] - cost, 0)
			_copy_to_party(attacker)
		else:
			move_status |= MOVE_STATUS_NO_PP
	elif slot >= 0 and who.pp[slot] == 0 and status_mask & SYSCTL_LAST_OF_MULTI_TURN == 0 \
			and who.volatile & (VOLATILE_CONDITION_MOVE_LOCKED | VOLATILE_CONDITION_THRASH) == 0 and not _is_uproaring(attacker):
		move_status |= MOVE_STATUS_NO_PP


func _no_target() -> bool: ## `NO_TARGET`.
	return defender == BATTLER_NONE and (not _is_multi_turn(move_cur) \
			or _user().volatile & VOLATILE_CONDITION_MOVE_LOCKED != 0 or status_mask & SYSCTL_LAST_OF_MULTI_TURN != 0)


func _has_no_target() -> bool:
	if _no_target():
		_start_sub(SUB_NO_TARGET, CONTROL_UPDATE_MOVE_BUFFERS)
		return true
	var solar: bool = _weather_counts() and _effect_of(move_cur) == BATTLE_EFFECT_SKIP_CHARGE_TURN_IN_SUN and field_mask & FIELD_CONDITION_SUNNY != 0
	if defender == BATTLER_NONE and _is_multi_turn(move_cur) and not solar and _item_effect(attacker) != HOLD_EFFECT_CHARGE_SKIP \
			and _user().volatile & VOLATILE_CONDITION_MOVE_LOCKED == 0:
		defender = attacker
	return false


func _move_stolen() -> bool: ## Magic Coat and Snatch.
	if defender == BATTLER_NONE:
		return false
	var flags: int = _move(move_cur).flags
	if move_status & MOVE_STATUS_NO_EFFECTS != 0:
		return false
	if _target().turn.magic_coat and flags & MOVE_FLAG_CAN_MAGIC_COAT != 0:
		_target().turn.magic_coat = false
		_forget_as_reused()
		_interject(SUB_MAGIC_COAT)
		_dec_pp_for_pressure(defender, attacker)
		return true
	for battler: int in speed_order.slice(0, battler_count):
		if mons[battler].turn.snatching and flags & MOVE_FLAG_CAN_SNATCH != 0:
			msg_battler = battler
			mons[battler].turn.snatching = false
			if status_mask & SYSCTL_REUSE_LAST_MOVE == 0:
				_forget_as_reused()
			_interject(SUB_SNATCH)
			_dec_pp_for_pressure(battler, attacker)
			return true
	return false


func _forget_as_reused() -> void:
	_user().move_protect = 0
	_user().last_move = move_temp
	move_prev = move_temp
	status_mask |= SYSCTL_REUSE_LAST_MOVE


func _control_try_move() -> void:
	if try_move_state == 0:
		try_move_state = 1
		if _has_no_target():
			return
	if try_move_state == 1:
		try_move_state = 2
		if _trigger_redirection_abilities():
			return
	if try_move_state == 2 and defender != BATTLER_NONE:
		if multi_hit_checks & SYSCTL_SKIP_ACCURACY_CHECK == 0:
			_check_accuracy(attacker, defender, move_cur)
		if multi_hit_checks & SYSCTL_SKIP_ACCURACY_OVERRIDES == 0:
			_check_accuracy_overrides(attacker, defender, move_cur)
		if multi_hit_checks & SYSCTL_SKIP_TYPE_CHART_CHECK == 0:
			_check_type_chart()
		try_move_state = 3
	if try_move_state == 3 and defender != BATTLER_NONE and multi_hit_checks & SYSCTL_SKIP_IMMUNITY_TRIGGERS == 0 and _trigger_immunity_abilities():
		return
	try_move_state = 0
	command = CONTROL_PRIMARY_EFFECT


func _check_type_chart() -> void:
	var move: Gen4BattleMove = _move(move_cur)
	var counted: bool = move.range != RANGE_USER and move.range != RANGE_USER_SIDE and move.power != 0 \
			and status_mask & (SYSCTL_IGNORE_IMMUNITIES | SYSCTL_FIRST_OF_MULTI_TURN) == 0
	if counted or move_cur == MOVE_THUNDER_WAVE:
		damage = _apply_type_chart(move_cur, move_type, attacker, defender, damage)
		if move_status & MOVE_STATUS_INEFFECTIVE != 0:
			_user().failed = true


func _trigger_immunity_abilities() -> bool:
	if ability_check_state != 0:
		ability_check_state = 0
		return false
	var script: int = _immunity_ability_script(attacker, defender)
	if script != 0 and move_status & MOVE_STATUS_DID_NOT_HIT == 0 or script == SUB_BLOCKED_BY_SOUNDPROOF:
		_interject(script)
		move_status |= MOVE_STATUS_NO_MORE_WORK
		ability_check_state = 1
		return true
	return false


func check_move_hit(from: int, to: int, move: int) -> void: ## `BattleControllerPlayer_CheckMoveHit`.
	_check_accuracy(from, to, move)
	_check_accuracy_overrides(from, to, move)


func _accuracy_stage(from: int, to: int) -> int:
	var hits: int = mons[from].stages[BATTLE_STAT_ACCURACY] - 6
	var evades: int = 6 - mons[to].stages[BATTLE_STAT_EVASION]
	if _ability(from) == ABILITY_SIMPLE:
		hits *= 2
	if _ignorable_ability(from, to, ABILITY_SIMPLE):
		evades *= 2
	if _ignorable_ability(from, to, ABILITY_UNAWARE):
		hits = 0
	if _ability(from) == ABILITY_UNAWARE:
		evades = 0
	if evades < 0 and _is_identified(to):
		evades = 0
	return clampi(6 + evades + hits, 0, 12)


func _check_accuracy(from: int, to: int, number: int) -> void: ## `CheckMoveHitAccuracy`.
	if battle_type & BATTLE_TYPE_CATCH_TUTORIAL != 0:
		return
	var move: Gen4BattleMove = _move(number)
	if move.accuracy == 0 or status_mask & (SYSCTL_FIRST_OF_MULTI_TURN | SYSCTL_NONSTANDARD_ACC_CHECK) != 0:
		return
	var rate: int = move.accuracy
	if move.effect == BATTLE_EFFECT_THUNDER and field_mask & FIELD_CONDITION_SUNNY != 0 and _weather_counts():
		rate = 50
	var stage: Array = HIT_RATES[_accuracy_stage(from, to)]
	rate = rate * int(stage[0]) / int(stage[1])
	if _ability(from) == ABILITY_COMPOUND_EYES:
		rate = rate * 130 / 100
	rate = _accuracy_in_weather(rate, from, to)
	if _ability(from) == ABILITY_HUSTLE and move.kind == CLASS_PHYSICAL:
		rate = rate * 80 / 100
	if _ignorable_ability(from, to, ABILITY_TANGLED_FEET) and mons[to].volatile & VOLATILE_CONDITION_CONFUSION != 0:
		rate = rate * 50 / 100
	rate = _accuracy_with_items(rate, from, to)
	if field_mask & FIELD_CONDITION_GRAVITY != 0:
		rate = rate * 10 / 6
	if _next() % 100 + 1 > rate:
		move_status |= MOVE_STATUS_MISSED


func _accuracy_in_weather(rate: int, from: int, to: int) -> int:
	if not _weather_counts():
		return rate
	if field_mask & FIELD_CONDITION_SANDSTORM != 0 and _ignorable_ability(from, to, ABILITY_SAND_VEIL):
		rate = rate * 80 / 100
	if field_mask & FIELD_CONDITION_HAILING != 0 and _ignorable_ability(from, to, ABILITY_SNOW_CLOAK):
		rate = rate * 80 / 100
	return rate * 6 / 10 if field_mask & FIELD_CONDITION_DEEP_FOG != 0 else rate


func _accuracy_with_items(rate: int, from: int, to: int) -> int:
	if _item_effect(to) == HOLD_EFFECT_ACC_REDUCE:
		rate = rate * (100 - _item_power(to)) / 100
	var held: int = _item_effect(from)
	if held == HOLD_EFFECT_ACCURACY_UP or held == HOLD_EFFECT_ACCURACY_UP_SLOWER and _has_moved(to):
		rate = rate * (100 + _item_power(from)) / 100
	if mons[from].fx.micle_berry:
		mons[from].fx.micle_berry = false
		rate = rate * 120 / 100
	return rate


func _check_accuracy_overrides(from: int, to: int, number: int) -> void: ## `CheckMoveHitOverrides`: Protect, Lock-On, No Guard, the weather, and who is out of reach.
	if status_mask & SYSCTL_FIRST_OF_MULTI_TURN != 0:
		return
	var move: Gen4BattleMove = _move(number)
	if mons[to].turn.protecting and move.flags & MOVE_FLAG_CAN_PROTECT != 0 and (number != MOVE_CURSE or _is_ghost_curse(number, from)) \
			and (not _is_multi_turn(number) or status_mask & SYSCTL_LAST_OF_MULTI_TURN != 0):
		_unlock_move(from)
		move_status |= MOVE_STATUS_PROTECTED
		return
	if status_mask & SYSCTL_NONSTANDARD_ACC_CHECK == 0 \
			and (_is_locked_onto(from, to) or _ability(from) == ABILITY_NO_GUARD or _ability(to) == ABILITY_NO_GUARD):
		move_status &= ~MOVE_STATUS_MISSED
		return
	if _weather_counts() and (field_mask & FIELD_CONDITION_RAINING != 0 and move.effect == BATTLE_EFFECT_THUNDER \
			or field_mask & FIELD_CONDITION_HAILING != 0 and move.effect == BATTLE_EFFECT_BLIZZARD):
		move_status &= ~MOVE_STATUS_MISSED
	if move_status & MOVE_STATUS_BYPASSED_ACCURACY == 0 and _move(move_cur).range != RANGE_OPPONENT_SIDE and _is_out_of_reach(to):
		move_status |= MOVE_STATUS_SEMI_INVULNERABLE


func _is_out_of_reach(battler: int) -> bool:
	var where: int = mons[battler].effects
	return where & MOVE_EFFECT_AIRBORNE != 0 and status_mask & SYSCTL_HIT_DURING_FLY == 0 \
			or where & MOVE_EFFECT_SHADOW_FORCE != 0 and status_mask & SYSCTL_HIT_DURING_SHADOW_FORCE == 0 \
			or where & MOVE_EFFECT_UNDERGROUND != 0 and status_mask & SYSCTL_HIT_DURING_DIG == 0 \
			or where & MOVE_EFFECT_UNDERWATER != 0 and status_mask & SYSCTL_HIT_DURING_DIVE == 0
