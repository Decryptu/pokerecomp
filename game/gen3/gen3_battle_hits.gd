class_name Gen3BattleHits
extends Gen3BattleEffects # One use of a move, from the checks before it to `moveend`: accuracy, damage, results, faints.

const MOVE_ENDS: Array[StringName] = [ # `MOVEEND_*`, in the order they run.
	&"_end_rage", &"_end_defrost", &"_end_synchronize", &"_end_contact", &"_end_immunity", &"_end_synchronize_user", &"_end_choice", &"_end_changed_items", &"_end_held_items",
	&"_end_kings_rock", &"_end_user_hidden", &"_end_user_shown", &"_end_target_shown", &"_end_substitute", &"_end_last_moves", &"_end_mirror_move", &"_end_next_target",
]
const ENDS_NEXT: int = 0 # Goes on to the next step.
const ENDS_IN_SCRIPT: int = 1 # A script runs, then `moveend` again.
const ENDS_STAYS: int = 2 # As 1, and the same step runs again.
const ENDS_RETURNS: int = 3 # Left the command for a frame, past the check of how far it may go.
const FAILED_OR_HUNG: int = 0x29 # Ruby's test for a failed Baton Pass.
const MISS_STRINGS: Array[int] = [STRINGID_ATTACKMISSED, STRINGID_PKMNPROTECTEDITSELF, STRINGID_PKMNAVOIDEDATTACK, STRINGID_AVOIDEDDAMAGE, STRINGID_PKMNMAKESGROUNDMISS] # `gMissStringIds`.
const RESULT_STRINGS: Dictionary = {MOVE_RESULT_SUPER_EFFECTIVE: STRINGID_SUPEREFFECTIVE, MOVE_RESULT_NOT_VERY_EFFECTIVE: STRINGID_NOTVERYEFFECTIVE, MOVE_RESULT_ONE_HIT_KO: STRINGID_ONEHITKO,
	MOVE_RESULT_FOE_ENDURED: STRINGID_PKMNENDUREDHIT, MOVE_RESULT_FAILED: STRINGID_BUTITFAILED, MOVE_RESULT_DOESNT_AFFECT_FOE: STRINGID_ITDOESNTAFFECT}
const FRIENDSHIP_GAP: int = 30 # Levels by which a stronger foe hurts friendship more.


func _c_attackcanceler(_args: Array[int]) -> bool:
	var from: Gen3Battler = mons[attacker]
	if battle_outcome != 0:
		action = B_ACTION_FINISHED
		return false
	if from.hp == 0 and hit_marker & HITMARKER_NO_ATTACKSTRING == 0:
		hit_marker |= HITMARKER_UNABLE_TO_USE_MOVE
		return _go("MoveEnd")
	if _cancels_move() or _soundproofed(target, current_move):
		return false
	var going_on: bool = from.status2 & STATUS2_MULTIPLETURNS != 0
	if from.pp[move_slot] == 0 and current_move != MOVE_STRUGGLE and hit_marker & (HITMARKER_ALLOW_NO_PP | HITMARKER_NO_ATTACKSTRING) == 0 and not going_on:
		move_result |= MOVE_RESULT_MISSED
		return _go("NoPPForMove")
	hit_marker &= ~HITMARKER_ALLOW_NO_PP
	if hit_marker & HITMARKER_OBEYS == 0 and not going_on:
		var disobeyed: int = _disobeys()
		if disobeyed == 2:
			hit_marker |= HITMARKER_OBEYS
			return false
		if disobeyed == 1:
			move_result |= MOVE_RESULT_MISSED
			return false
	hit_marker |= HITMARKER_OBEYS
	return not _move_taken() and _meets_target()


func _move_taken() -> bool: # Magic Coat and Snatch.
	var flags: int = int(_move(current_move)["flags"])
	if mons[target].protect.bounce_move and flags & FLAG_MAGIC_COAT_AFFECTED != 0:
		_press(target, MOVE_MAGIC_COAT, 1 if mons[attacker].ability == ABILITY_PRESSURE else 0)
		mons[target].protect.bounce_move = false
		_detour("MagicCoatBounce")
		return true
	for at: int in battler_count:
		var thief: Gen3Battler = mons[turn_order[at]]
		if thief.protect.steal_move and flags & FLAG_SNATCH_AFFECTED != 0:
			_press(thief.index, MOVE_SNATCH, 1 if mons[attacker].ability == ABILITY_PRESSURE else 0)
			thief.protect.steal_move = false
			script_battler = thief.index
			_detour("SnatchedMove")
			return true
	return false


func _meets_target() -> bool: # Lightning Rod's word, or a protected target.
	var to: Gen3Battler = mons[target]
	if to.special.lightning_rod:
		to.special.lightning_rod = false
		last_ability = ABILITY_LIGHTNING_ROD
		_detour("TookAttack")
		_record_ability(target, last_ability)
		return false
	var cursing: bool = current_move == MOVE_CURSE and not mons[attacker].has_type(TYPE_GHOST)
	var preparing: bool = _effect_of(current_move) in CHARGING_EFFECTS and mons[attacker].status2 & STATUS2_MULTIPLETURNS == 0
	if _defender_protected() and not cursing and not preparing:
		_cancel_multi_turn(attacker)
		move_result |= MOVE_RESULT_MISSED
		to.last_landed_move = 0
		to.last_hit_type = 0
		communication[MISS] = B_MSG_PROTECTED
	return true


func _land(move: int, failure: int) -> bool: # `JumpIfMoveFailed`.
	var to: Gen3Battler = mons[target]
	if move_result & MOVE_RESULT_NO_EFFECT != 0:
		to.last_landed_move = 0
		to.last_hit_type = 0
		return _jump(failure)
	_try_destiny_bond()
	return not _absorbs(target, move)


func _try_destiny_bond() -> void: # `TrySetDestinyBondToHappen`.
	if mons[target].status2 & STATUS2_DESTINY_BOND != 0 and _side(attacker) != _side(target) and hit_marker & HITMARKER_GRUDGE == 0:
		hit_marker |= HITMARKER_DESTINYBOND


func _protected_fails(move: int, failure: int) -> bool:
	move_result |= MOVE_RESULT_MISSED
	_land(move, failure)
	communication[MISS] = B_MSG_PROTECTED
	return false


func _c_jumpifaffectedbyprotect(args: Array[int]) -> bool:
	return _protected_fails(0, args[0]) if _defender_protected() else true


func _locked_on() -> bool:
	return mons[target].status3 & STATUS3_ALWAYS_HITS != 0 and mons[target].disable.sure_hit == attacker


func _c_accuracycheck(args: Array[int]) -> bool:
	var move: int = args[1]
	var to: Gen3Battler = mons[target]
	if _tutorial_hits(move):
		return _land(move, args[0])
	if move == NO_ACC_CALC or move == NO_ACC_CALC_CHECK_LOCK_ON:
		if move == NO_ACC_CALC_CHECK_LOCK_ON and _locked_on():
			return true
		if to.status3 & (STATUS3_ON_AIR | STATUS3_UNDERGROUND | STATUS3_UNDERWATER) != 0:
			return _jump(args[0])
		return _protected_fails(0, args[0]) if _defender_protected() else true
	if move == ACC_CURR_MOVE:
		move = current_move
	if _defender_protected():
		return _protected_fails(move, args[0])
	if _locked_on():
		return _land(move, args[0])
	if _out_of_reach():
		move_result |= MOVE_RESULT_MISSED
		return _land(move, args[0])
	var effect: int = _effect_of(move)
	if effect == EFFECT_THUNDER and _weather_is(B_WEATHER_RAIN) or effect == EFFECT_ALWAYS_HIT or effect == EFFECT_VITAL_THROW:
		return _land(move, args[0])
	if _next() % 100 + 1 > _accuracy(move):
		var kind: int = int(_move(move)["target"])
		move_result |= MOVE_RESULT_MISSED
		communication[MISS] = B_MSG_AVOIDED_ATK if _is_double() and (kind == MOVE_TARGET_BOTH or kind == MOVE_TARGET_FOES_AND_ALLY) else B_MSG_MISSED
		_explain_miss()
	return _land(move, args[0])


func _tutorial_hits(move: int) -> bool: # Until Oak has explained damage and stats, the player's first battle in FireRed cannot miss; the Poké Dude never does.
	if engine != &"firered":
		return false
	var lesson: int = 1 if _power_of(move if move != MOVE_UNAVAILABLE else 0) != 0 else 2
	return _is(Type.POKEDUDE) or _is(Type.FIRST_BATTLE) and tutorial_flags & lesson == 0 and _side(attacker) == PLAYER


func _out_of_reach() -> bool: # Each `HITMARKER_IGNORE_*` lasts for the one check it was set for.
	var status: int = mons[target].status3
	for row: Array in [[HITMARKER_IGNORE_ON_AIR, STATUS3_ON_AIR], [HITMARKER_IGNORE_UNDERGROUND, STATUS3_UNDERGROUND], [HITMARKER_IGNORE_UNDERWATER, STATUS3_UNDERWATER]]:
		if hit_marker & int(row[0]) == 0 and status & int(row[1]) != 0:
			return true
		hit_marker &= ~int(row[0])
	return false


func _accuracy(move: int) -> int: # The chance in a hundred of a move that can miss.
	var from: Gen3Battler = mons[attacker]
	var to: Gen3Battler = mons[target]
	var stage: int = from.stages[STAT_ACC]
	if to.status2 & STATUS2_FORESIGHT == 0:
		stage += Gen3Battler.DEFAULT_STAGE - to.stages[STAT_EVASION]
	stage = clampi(stage, MIN_STAGE, MAX_STAGE)
	var chance: int = int(_move(move)["accuracy"])
	if _effect_of(move) == EFFECT_THUNDER and _weather_is(B_WEATHER_SUN):
		chance = 50
	chance = _table("accuracy_ratios", stage * 4) * chance / _table("accuracy_ratios", stage * 4 + 1)
	if from.ability == ABILITY_COMPOUND_EYES:
		chance = chance * 130 / 100
	if to.ability == ABILITY_SAND_VEIL and _weather_is(B_WEATHER_SANDSTORM):
		chance = chance * 80 / 100
	if from.ability == ABILITY_HUSTLE and _physical(_type_of(move)):
		chance = chance * 80 / 100
	potential_item_battler = target
	if _hold(target) == HOLD_EFFECT_EVASION_UP:
		chance = chance * (100 - _hold_parameter(target)) / 100
	return chance


func _explain_miss() -> void: # `CheckWonderGuardAndLevitate`: a miss that would have done nothing anyway says so.
	var to: Gen3Battler = mons[target]
	var type: int = _move_type()
	if current_move == MOVE_STRUGGLE or _power_of(current_move) == 0:
		return
	if to.ability == ABILITY_LEVITATE and type == TYPE_GROUND:
		_ward_off(ABILITY_LEVITATE, B_MSG_GROUND_MISS)
		return
	var multipliers: Array[int] = _chart(type, to.types, to.status2 & STATUS2_FORESIGHT != 0, to.types[0] != to.types[1])
	if 0 in multipliers:
		move_result |= MOVE_RESULT_DOESNT_AFFECT_FOE
		mons[attacker].protect.target_not_affected = true
	if to.ability == ABILITY_WONDER_GUARD and _attacks_this_turn(current_move) and (multipliers.any(func(row: int) -> bool: return row > 0 and row < 10) or not multipliers.any(func(row: int) -> bool: return row > 10)):
		_ward_off(ABILITY_WONDER_GUARD, B_MSG_AVOIDED_DMG)


func _ward_off(ability: int, message: int) -> void:
	last_ability = ability
	communication[MISS] = message
	_record_ability(target, ability)


func _c_attackstring(_args: Array[int]) -> bool:
	if hit_marker & (HITMARKER_NO_ATTACKSTRING | HITMARKER_ATTACKSTRING_PRINTED) == 0:
		_message(STRINGID_USEDMOVE, attacker)
		hit_marker |= HITMARKER_ATTACKSTRING_PRINTED
	communication[DISPLAY] = 0
	return true


func _c_ppreduce(_args: Array[int]) -> bool:
	var from: Gen3Battler = mons[attacker]
	var spent: int = 1
	if not from.special.no_pressure:
		match int(_move(current_move)["target"]):
			MOVE_TARGET_FOES_AND_ALLY:
				spent += _pressures(attacker, false)
			MOVE_TARGET_BOTH, MOVE_TARGET_OPPONENTS_FIELD:
				spent += _pressures(attacker, true)
			_:
				spent += 1 if attacker != target and mons[target].ability == ABILITY_PRESSURE else 0
	if hit_marker & (HITMARKER_NO_PPDEDUCT | HITMARKER_NO_ATTACKSTRING) == 0 and from.pp[move_slot] != 0:
		from.protect.not_first_strike = true
		from.pp[move_slot] = maxi(0, from.pp[move_slot] - spent)
		if _is_permanent(attacker, move_slot):
			active = attacker
			_store_pp(attacker, move_slot)
	hit_marker &= ~HITMARKER_NO_PPDEDUCT
	return true


func _c_critcalc(_args: Array[int]) -> bool:
	var odds: int = _critical_odds(attacker)
	var guarded: bool = mons[target].ability in [ABILITY_BATTLE_ARMOR, ABILITY_SHELL_ARMOR] or mons[attacker].status3 & STATUS3_CANT_SCORE_A_CRIT != 0 or _is(Type.WALLY_TUTORIAL)
	var taught: bool = _is(Type.FIRST_BATTLE)
	if engine == &"firered":
		taught = _is(Type.POKEDUDE) or taught and tutorial_flags & 1 == 0
	crit_multiplier = 2 if not guarded and not taught and _next() % odds == 0 else 1
	return true


func _c_damagecalc(_args: Array[int]) -> bool:
	move_damage = _base_damage(attacker, target, current_move, side_statuses[_side(target)], dynamic_power, dynamic_type)
	_scale_damage(attacker)
	return true


func _c_typecalc(_args: Array[int]) -> bool:
	if current_move == MOVE_STRUGGLE:
		return true
	var type: int = _move_type()
	var to: Gen3Battler = mons[target]
	if mons[attacker].has_type(type):
		move_damage = move_damage * 15 / 10
	if to.ability == ABILITY_LEVITATE and type == TYPE_GROUND:
		_levitates(true)
	else:
		for multiplier: int in _chart(type, to.types, to.status2 & STATUS2_FORESIGHT != 0, to.types[0] != to.types[1]):
			move_result = _modulate(multiplier, _power_of(current_move), move_result)
	if to.ability == ABILITY_WONDER_GUARD and _attacks_this_turn(current_move) and _wonder_guards(move_result, current_move):
		_wonder_guard_blocks()
		to.last_hit_type = 0
	if move_result & MOVE_RESULT_DOESNT_AFFECT_FOE != 0:
		mons[attacker].protect.target_not_affected = true
	return true


func _levitates(forgets_type: bool) -> void:
	move_result |= MOVE_RESULT_MISSED | MOVE_RESULT_DOESNT_AFFECT_FOE
	mons[target].last_landed_move = 0
	mons[target].last_hit_type = 0 if forgets_type else mons[target].last_hit_type
	_ward_off(ABILITY_LEVITATE, B_MSG_GROUND_MISS)


func _wonder_guard_blocks() -> void:
	move_result |= MOVE_RESULT_MISSED
	mons[target].last_landed_move = 0
	_ward_off(ABILITY_WONDER_GUARD, B_MSG_AVOIDED_DMG)


func _c_typecalc2(_args: Array[int]) -> bool: # Only whether the move can touch the target: no damage is scaled.
	var type: int = int(_move(current_move)["type"])
	var to: Gen3Battler = mons[target]
	var flags: int = 0
	if to.ability == ABILITY_LEVITATE and type == TYPE_GROUND:
		_levitates(false)
	else:
		for multiplier: int in _chart(type, to.types, to.status2 & STATUS2_FORESIGHT != 0, to.types[0] != to.types[1]):
			if multiplier == 0:
				move_result |= MOVE_RESULT_DOESNT_AFFECT_FOE
				break
			flags |= MOVE_RESULT_SUPER_EFFECTIVE if multiplier > 10 else MOVE_RESULT_NOT_VERY_EFFECTIVE
	if to.ability == ABILITY_WONDER_GUARD and _attacks_this_turn(current_move) and _wonder_guards(flags, current_move):
		_wonder_guard_blocks()
	if move_result & MOVE_RESULT_DOESNT_AFFECT_FOE != 0:
		mons[attacker].protect.target_not_affected = true
	return true


func _c_adjustnormaldamage(_args: Array[int]) -> bool:
	_randomize_damage()
	_hold_on(_effect_of(current_move) == EFFECT_FALSE_SWIPE)
	return true


func _c_adjustnormaldamage2(_args: Array[int]) -> bool:
	_randomize_damage()
	_hold_on(false)
	return true


func _c_adjustsetdamage(_args: Array[int]) -> bool:
	_hold_on(_effect_of(current_move) == EFFECT_FALSE_SWIPE)
	return true


func _c_critmessage(_args: Array[int]) -> bool:
	if crit_multiplier == 2 and move_result & MOVE_RESULT_NO_EFFECT == 0:
		_message(STRINGID_CRITICALHIT, attacker)
		communication[DISPLAY] = 1
	return true


func _c_resultmessage(_args: Array[int]) -> bool:
	var result: int = move_result & ~MOVE_RESULT_MISSED
	communication[DISPLAY] = 1
	if move_result & MOVE_RESULT_MISSED != 0 and (result & MOVE_RESULT_DOESNT_AFFECT_FOE == 0 or communication[MISS] > B_MSG_AVOIDED_ATK):
		_message(MISS_STRINGS[communication[MISS]], attacker)
	elif RESULT_STRINGS.has(result):
		_message(RESULT_STRINGS[result], attacker)
	elif result & MOVE_RESULT_DOESNT_AFFECT_FOE != 0:
		_message(STRINGID_ITDOESNTAFFECT, attacker)
	elif result & MOVE_RESULT_ONE_HIT_KO != 0:
		move_result &= ~(MOVE_RESULT_ONE_HIT_KO | MOVE_RESULT_SUPER_EFFECTIVE | MOVE_RESULT_NOT_VERY_EFFECTIVE)
		return _interrupt("OneHitKOMsg")
	elif result & (MOVE_RESULT_FOE_ENDURED | MOVE_RESULT_FOE_HUNG_ON) != 0:
		move_result &= ~(MOVE_RESULT_FOE_ENDURED | MOVE_RESULT_FOE_HUNG_ON)
		if result & MOVE_RESULT_FOE_ENDURED != 0:
			return _interrupt("EnduredMsg")
		last_item = mons[target].item
		potential_item_battler = target
		return _interrupt("FocusBandActivates")
	elif result & MOVE_RESULT_FAILED != 0:
		_message(STRINGID_BUTITFAILED, attacker)
	else:
		communication[DISPLAY] = 0
	return true


func _c_movevaluescleanup(_args: Array[int]) -> bool:
	_clean_move_values()
	return true


func _clean_move_values() -> void: # `MoveValuesCleanUp`.
	move_result = 0
	damage_multiplier = 1
	crit_multiplier = 1
	communication[EFFECT_BYTE] = 0
	communication[MISS] = 0
	hit_marker &= ~(HITMARKER_DESTINYBOND | HITMARKER_SYNCHRONIZE_EFFECT)


func _c_swapattackerwithtarget(_args: Array[int]) -> bool:
	_swap_sides()
	hit_marker ^= HITMARKER_SWAP_ATTACKER_TARGET
	return true


func _c_incrementgamestat(args: Array[int]) -> bool: # A catch, a Splash or a Struggle of the player's.
	if _side(attacker) == PLAYER:
		results["counted"].append(args[0])
	return true


func _swap_sides() -> void:
	active = attacker
	attacker = target
	target = active


func _c_tryfaintmon(args: Array[int]) -> bool:
	if args[1] != 0:
		active = _battler_for(args[0])
		if hit_marker & _faint_marker(active) == 0:
			return true
		_pop()
		side_statuses[_side(active)] &= ~SIDE_STATUS_SPIKES_DAMAGED
		return _jump(args[2])
	active = attacker if args[0] == BS_ATTACKER else target
	var other: int = target if args[0] == BS_ATTACKER else attacker
	if _gone(active) or mons[active].hp != 0:
		return true
	hit_marker |= _faint_marker(active)
	_enter("FaintAttacker" if args[0] == BS_ATTACKER else "FaintTarget")
	_note_faint(other)
	if target < battler_count:
		_avenge(other)
	return false


func _note_faint(other: int) -> void: # A move that strikes all leaves `gBattlerTarget` past the last battler once it is done.
	var stray: bool = other >= BATTLERS
	if stray and engine == &"ruby":
		given_exp = 0 # Which lies where Ruby then clears the last moves taken.
	elif engine == &"ruby":
		mons[other].last_taken_move = 0
		mons[other].last_taken_from.fill(0)
	if _side(active) == OPPONENT:
		return
	hit_marker |= HITMARKER_PLAYER_FAINTED
	results["lost"] = 1
	if _in_frontier(): # `ShouldSkipFriendshipChange`.
		return
	var foe: Gen3Battler = mons[other] if not stray else mons[active]
	if engine != &"ruby":
		foe = mons[3] if _is_double() and mons[3].level > mons[1].level else mons[1]
	var gap: int = foe.level - mons[active].level
	if engine == &"ruby" and gap <= 0:
		return
	var event: Gen3Mon.Friendship = Gen3Mon.Friendship.FAINT_LARGE if gap >= FRIENDSHIP_GAP else Gen3Mon.Friendship.FAINT_SMALL
	Gen3Mon.adjust_friendship(data, _row(active), event, map_section, random)


func _avenge(other: int) -> void: # Destiny Bond, then Grudge.
	if hit_marker & HITMARKER_DESTINYBOND != 0 and mons[attacker].hp != 0:
		hit_marker &= ~HITMARKER_DESTINYBOND if engine != &"ruby" else -1
		_push()
		move_damage = mons[other].hp
		script_at = _script("DestinyBondTakesLife")
	var from: Gen3Battler = mons[attacker]
	if mons[target].status3 & STATUS3_GRUDGE == 0 or hit_marker & HITMARKER_GRUDGE != 0 or _side(attacker) == _side(target) or from.hp == 0 or current_move == MOVE_STRUGGLE:
		return
	from.pp[from.chosen_slot] = 0
	_push()
	script_at = _script("GrudgeTakesPP")
	active = attacker
	_store_pp(attacker, from.chosen_slot)
	_buff_move(text_buffer_1, from.moves[from.chosen_slot])


func _c_moveend(args: Array[int]) -> bool: # Modes: 0 every step, 1 only the present one, 2 up to but not including the second argument.
	while moveend_state < MOVE_ENDS.size():
		var result: int = call(MOVE_ENDS[moveend_state])
		moveend_state += 0 if result == ENDS_STAYS else 1
		if result == ENDS_IN_SCRIPT or result == ENDS_STAYS:
			if args[0] == 2 and args[1] == moveend_state:
				moveend_state = MOVE_ENDS.size()
			return false
		if result == ENDS_NEXT and (args[0] == 1 or args[0] == 2 and args[1] == moveend_state):
			moveend_state = MOVE_ENDS.size()
	return true


func _end_rage() -> int:
	var to: Gen3Battler = mons[target]
	if to.status2 & STATUS2_RAGE == 0 or to.hp == 0 or _side(attacker) == _side(target) or move_result & MOVE_RESULT_NO_EFFECT != 0:
		return ENDS_NEXT
	if not _turn_damaged(target) or _power_of(current_move) == 0 or to.stages[STAT_ATK] >= MAX_STAGE:
		return ENDS_NEXT
	to.stages[STAT_ATK] += 1
	_detour("RageIsBuilding")
	return ENDS_IN_SCRIPT


func _end_defrost() -> int:
	var to: Gen3Battler = mons[target]
	if to.status1 & STATUS1_FREEZE == 0 or to.hp == 0 or attacker == target or to.special.special_damage == 0 or move_result & MOVE_RESULT_NO_EFFECT != 0 or _move_type() != TYPE_FIRE:
		return ENDS_NEXT
	active = target
	_set_status(target, to.status1 & ~STATUS1_FREEZE)
	_detour("DefrostedViaFireMove")
	return ENDS_IN_SCRIPT


func _end_synchronize() -> int:
	return ENDS_IN_SCRIPT if _synchronizes(target, true) else ENDS_NEXT


func _end_contact() -> int:
	return ENDS_IN_SCRIPT if _ability_after_hit(target) else ENDS_NEXT


func _end_immunity() -> int:
	return ENDS_STAYS if _immunity_cures() else ENDS_NEXT


func _end_synchronize_user() -> int:
	return ENDS_IN_SCRIPT if _synchronizes(attacker, false) else ENDS_NEXT


func _end_choice() -> int:
	var from: Gen3Battler = mons[attacker]
	var free: bool = from.choice_move == 0 or from.choice_move == MOVE_UNAVAILABLE
	if hit_marker & HITMARKER_OBEYS != 0 and _hold(attacker) == HOLD_EFFECT_CHOICE_BAND and chosen_move != MOVE_STRUGGLE and free:
		if chosen_move == MOVE_BATON_PASS and move_result & MOVE_RESULT_FAILED == 0:
			return ENDS_NEXT
		from.choice_move = chosen_move
	if from.slot_of(from.choice_move) == 4:
		from.choice_move = 0
	return ENDS_NEXT


func _end_changed_items() -> int:
	for battler: Gen3Battler in mons:
		if battler.changed_item != 0:
			battler.item = battler.changed_item
			battler.changed_item = 0
	return ENDS_NEXT


func _end_held_items() -> int:
	return ENDS_STAYS if _items_after_move() else ENDS_NEXT


func _end_kings_rock() -> int: # `ITEMEFFECT_KINGSROCK_SHELLBELL`.
	var held: int = _hold(attacker)
	if move_damage == 0 or move_result & MOVE_RESULT_NO_EFFECT != 0:
		return ENDS_NEXT
	if held == HOLD_EFFECT_FLINCH and _turn_damaged(target):
		var chance: int = _hold_parameter(attacker if engine == &"emerald" else 0)
		if _next() % 100 < chance and int(_move(current_move)["flags"]) & FLAG_KINGS_ROCK_AFFECTED != 0 and mons[target].hp != 0:
			communication[EFFECT_BYTE] = MOVE_EFFECT_FLINCH
			_push()
			_set_move_effect(false, 0)
			_pop()
		return ENDS_NEXT
	return ENDS_IN_SCRIPT if held == HOLD_EFFECT_SHELL_BELL and _shell_bell_rings() else ENDS_NEXT


func _shell_bell_rings() -> bool:
	var dealt: int = mons[target].special.shell_bell_damage
	var from: Gen3Battler = mons[attacker]
	if dealt == 0 or dealt == NO_SHELL_BELL or attacker == target or from.hp == from.max_hp() or from.hp == 0:
		return false
	last_item = from.item
	potential_item_battler = attacker
	script_battler = attacker
	move_damage = -maxi(1, dealt / _hold_parameter(attacker))
	mons[target].special.shell_bell_damage = 0
	_detour("ItemHealHP_Ret")
	return true


func _end_user_hidden() -> int:
	if mons[attacker].status3 & STATUS3_SEMI_INVULNERABLE != 0 and hit_marker & HITMARKER_NO_ANIMATIONS != 0:
		active = attacker
		_set_hidden(attacker, true)
		return ENDS_RETURNS if engine != &"ruby" else ENDS_NEXT
	return ENDS_NEXT


func _end_user_shown() -> int:
	var from: Gen3Battler = mons[attacker]
	if move_result & MOVE_RESULT_NO_EFFECT != 0 or from.status3 & STATUS3_SEMI_INVULNERABLE == 0 or _was_unable(attacker):
		active = attacker
		_set_hidden(attacker, false)
		from.status3 &= ~STATUS3_SEMI_INVULNERABLE
		from.special.restored_sprite = true
		return ENDS_RETURNS if engine != &"ruby" else ENDS_NEXT
	return ENDS_NEXT


func _end_target_shown() -> int:
	if target < battler_count and not mons[target].special.restored_sprite and mons[target].status3 & STATUS3_SEMI_INVULNERABLE == 0:
		active = target
		_set_hidden(target, false)
		return ENDS_RETURNS if engine != &"ruby" else ENDS_NEXT
	return ENDS_NEXT


func _end_substitute() -> int:
	for battler: Gen3Battler in mons:
		if battler.disable.substitute_hp == 0:
			battler.status2 &= ~STATUS2_SUBSTITUTE
	return ENDS_NEXT


func _still_there(battler: int) -> bool: # Neither gone now nor when the turn began.
	return (absent | absent_at_start) & _bit(battler) == 0


func _end_last_moves() -> int:
	if hit_marker & HITMARKER_SWAP_ATTACKER_TARGET != 0:
		_swap_sides()
		hit_marker &= ~HITMARKER_SWAP_ATTACKER_TARGET
	var from: Gen3Battler = mons[attacker]
	var to: Gen3Battler = mons[target]
	var passed: bool = chosen_move != MOVE_UNAVAILABLE and _effect_of(chosen_move) == EFFECT_BATON_PASS
	var printed: bool = hit_marker & HITMARKER_ATTACKSTRING_PRINTED != 0
	if engine == &"ruby":
		printed = not passed or move_result & FAILED_OR_HUNG != 0
	if printed:
		from.last_printed_move = chosen_move
	if not _still_there(attacker) or passed:
		return ENDS_NEXT
	var obeyed: bool = hit_marker & HITMARKER_OBEYS != 0
	from.last_move = chosen_move if obeyed else MOVE_UNAVAILABLE
	from.last_resulting_move = current_move if obeyed else MOVE_UNAVAILABLE
	if hit_marker & _faint_marker(target) == 0:
		to.last_hit_by = attacker
	to.last_landed_move = MOVE_UNAVAILABLE
	if obeyed and move_result & MOVE_RESULT_NO_EFFECT == 0 and chosen_move != MOVE_UNAVAILABLE:
		to.last_landed_move = current_move
		to.last_hit_type = _move_type()
	return ENDS_NEXT


func _taken_index(battler: int) -> int: # Ruby remembers a move by its user's side of the pair, the others by the user.
	return battler >> 1 if engine == &"ruby" else battler


func _end_mirror_move() -> int:
	if not _still_there(attacker) or attacker == target:
		return ENDS_NEXT
	var to: Gen3Battler = mons[target]
	var copied: bool = chosen_move != MOVE_UNAVAILABLE and int(_move(chosen_move)["flags"]) & FLAG_MIRROR_MOVE_AFFECTED != 0 and hit_marker & HITMARKER_OBEYS != 0
	if copied and hit_marker & _faint_marker(target) == 0 and move_result & MOVE_RESULT_NO_EFFECT == 0:
		to.last_taken_move = chosen_move
		to.last_taken_from[_taken_index(attacker)] = chosen_move
	elif engine == &"ruby":
		to.last_taken_move = 0
		to.last_taken_from[_taken_index(attacker)] = 0
	return ENDS_NEXT


func _end_next_target() -> int: # A move at both foes runs its script again for the second.
	if hit_marker & (HITMARKER_UNABLE_TO_USE_MOVE | HITMARKER_NO_ATTACKSTRING) != 0 or not _is_double() or mons[attacker].protect.charging_turn or int(_move(current_move)["target"]) != MOVE_TARGET_BOTH:
		return ENDS_NEXT
	hit_marker |= HITMARKER_NO_ATTACKSTRING
	var other: int = target ^ 2
	if mons[other].hp == 0:
		return ENDS_NEXT
	target = other
	moveend_state = -1
	_clean_move_values()
	_push(_effect_script(current_move))
	script_at = _script("FlushMessageBox")
	return ENDS_IN_SCRIPT
