class_name Gen3BattleRules
extends Gen3BattleAbilities # `battle_util.c`'s questions about a move: whom it hits, whether it may be picked, whether it is obeyed, and what stops it.

const CANCELERS: Array[StringName] = [ # `AtkCanceler_UnableToUseMove`, in its order.
	&"_clear_bonds", &"_asleep", &"_frozen", &"_loafing", &"_recharging", &"_flinching", &"_disabled", &"_taunted", &"_imprisoned", &"_confused", &"_paralysed", &"_haunted",
	&"_in_love", &"_biding", &"_thawing",
]
const FINE: int = 0
const STOPPED: int = 1
const STATUS_CHANGED: int = 2
const CONFUSION_POWER: int = 40
const OBEDIENCE: Array = [[6, 70], [4, 50], [2, 30]] # Badge number and the level it makes others' Pokémon obey to.


func _set_move_effect(_primary: bool, _certain: int) -> void: # `SetMoveEffect`, which only the script half can run.
	push_error("Move effects need the script machine.")


func _is_imprisoned(battler: int, move: int) -> bool: # `GetImprisonedMovesCount`.
	for other: int in battler_count:
		if _side(other) != _side(battler) and mons[other].status3 & STATUS3_IMPRISONED_OTHERS != 0 and move in mons[other].moves:
			return true
	return false


func _unusable_moves(battler: int, unusable: int = 0, with_pp: bool = true) -> int: # `CheckMoveLimitations`, a bit a slot; only the calls over a known slot leave its PP out.
	var from: Gen3Battler = mons[battler]
	potential_item_battler = battler
	for slot: int in 4:
		var move: int = from.moves[slot]
		var stopped: bool = move == 0 or with_pp and from.pp[slot] == 0 or move == from.disable.disabled_move
		stopped = stopped or move == from.last_move and from.status2 & STATUS2_TORMENT != 0
		stopped = stopped or from.disable.taunt_timer != 0 and _power_of(move) == 0
		stopped = stopped or _is_imprisoned(battler, move)
		stopped = stopped or from.disable.encore_timer != 0 and from.disable.encored_move != move
		stopped = stopped or _is_choiced(battler, move)
		unusable |= 1 << slot if stopped else 0
	return unusable


func _is_choiced(battler: int, move: int) -> bool:
	var choice: int = mons[battler].choice_move
	return _hold(battler) == HOLD_EFFECT_CHOICE_BAND and choice != 0 and choice != 0xFFFF and choice != move


func _rouses(who: Gen3Battler) -> bool: # Half its HP gone, a Pokémon that is awake changes its ways.
	if who.roused or not _is(Type.PALACE) or who.max_hp() / 2 < who.hp or who.hp == 0 or who.status1 & STATUS1_SLEEP != 0:
		return false
	who.roused = true
	return true


func _selection_refusals(battler: int, slot: int) -> Array[String]: # `TrySetCantSelectMoveBattleScript`: the scripts that say why a move cannot be picked, of which the last is told.
	var from: Gen3Battler = mons[battler]
	var move: int = from.moves[slot]
	var refusals: Array[String] = []
	if from.disable.disabled_move == move and move != 0:
		script_battler = battler
		current_move = move
		refusals.append("SelectingDisabledMove")
	if move == from.last_move and move != MOVE_STRUGGLE and from.status2 & STATUS2_TORMENT != 0:
		_cancel_multi_turn(battler)
		refusals.append("SelectingTormentedMove")
	if from.disable.taunt_timer != 0 and _power_of(move) == 0:
		current_move = move
		refusals.append("SelectingNotAllowedMoveTaunt")
	if _is_imprisoned(battler, move):
		current_move = move
		refusals.append("SelectingImprisonedMove")
	potential_item_battler = battler
	if _is_choiced(battler, move):
		current_move = from.choice_move
		last_item = from.item
		refusals.append("SelectingNotAllowedMoveChoiceItem")
	if from.pp[slot] == 0:
		refusals.append("SelectingMoveWithNoPP")
	return refusals


func _foe_at(battler: int) -> int: # The first foe across the field, or its partner when it is gone.
	var foe: int = _side(battler) ^ 1
	return foe ^ 2 if _gone(foe) else foe


func _random_foe() -> int:
	var foes: Array[int] = []
	for battler: int in battler_count:
		if _side(battler) != _side(attacker) and not _gone(battler):
			foes.append(battler)
	if foes.is_empty():
		return _side(attacker) ^ 1
	var found: int = _next() % battler_count
	while not found in foes:
		found = _next() % battler_count
	return found


func _pick_target(move: int, kind: int = -1) -> int: # `GetMoveTarget`; [param kind] overrides the move's own `MOVE_TARGET_*`.
	kind = int(_move(move)["target"]) if kind < 0 else kind
	var guard: SideTimers = sides[_side(attacker) ^ 1]
	var followed: bool = guard.follow_me_timer != 0 and mons[guard.follow_me_target].hp != 0
	var found: int = 0
	match kind:
		MOVE_TARGET_SELECTED:
			found = guard.follow_me_target if followed else _random_foe()
			if not followed and int(_move(move)["type"]) == TYPE_ELECTRIC and _ability_on_side(_side(attacker) ^ 1, ABILITY_LIGHTNING_ROD) >= 0 and mons[found].ability != ABILITY_LIGHTNING_ROD:
				found ^= 2
				_record_ability(found, mons[found].ability)
				mons[found].special.lightning_rod = true
		MOVE_TARGET_DEPENDS, MOVE_TARGET_BOTH, MOVE_TARGET_FOES_AND_ALLY, MOVE_TARGET_OPPONENTS_FIELD:
			found = _foe_at(attacker)
		MOVE_TARGET_RANDOM:
			if followed:
				found = guard.follow_me_target
			elif _is_double():
				found = _side(attacker) ^ 1 if _next() & 1 != 0 else (_side(attacker) ^ 1) + 2
				found = found ^ 2 if _gone(found) else found
			else:
				found = _side(attacker) ^ 1
		MOVE_TARGET_USER_OR_SELECTED, MOVE_TARGET_USER:
			found = attacker
	mons[attacker].move_target = found
	return found


func _cancel_multi_turn(battler: int) -> void: # `CancelMultiTurnMoves`.
	var from: Gen3Battler = mons[battler]
	from.status2 &= ~(STATUS2_MULTIPLETURNS | STATUS2_LOCK_CONFUSE | STATUS2_UPROAR | STATUS2_BIDE)
	from.status3 &= ~STATUS3_SEMI_INVULNERABLE
	from.disable.rollout_timer = 0
	from.disable.fury_cutter = 0


func _was_unable(battler: int) -> bool: # `WasUnableToUseMove`.
	var turn: Gen3Battler.Protect = mons[battler].protect
	return turn.paralysed or turn.target_not_affected or turn.used_imprisoned or turn.love_immobile or turn.used_disabled or turn.used_taunted or turn.flinched or turn.confusion_damage


func _uproar_wakes(battler: int) -> bool: # `UproarWakeUpCheck`.
	for other: int in battler_count:
		if mons[other].status2 & STATUS2_UPROAR == 0 or mons[battler].ability == ABILITY_SOUNDPROOF:
			continue
		script_battler = other
		if target == Gen3Battler.NO_BATTLER:
			target = other
		else:
			communication[CHOOSER] = B_MSG_CANT_SLEEP_UPROAR if target == other else B_MSG_UPROAR_KEPT_AWAKE
		return true
	return false


func _press(battler: int, move: int, count: int) -> void: # `PressurePPLose` and its two kin: [param count] Pressures weigh on one move.
	var slot: int = mons[battler].slot_of(move)
	if slot == 4 or count == 0:
		return
	mons[battler].pp[slot] = maxi(0, mons[battler].pp[slot] - count)
	if _is_permanent(battler, slot):
		active = battler
		_store_pp(battler, slot)


func _pressures(battler: int, foes_only: bool) -> int:
	var count: int = 0
	for other: int in battler_count:
		if other != battler and mons[other].ability == ABILITY_PRESSURE and (not foes_only or _side(other) != _side(battler)):
			count += 1
	return count


func _disobeys() -> int: # `IsMonDisobedient`: 0 obeys, 1 ignores the order, 2 does something else.
	var from: Gen3Battler = mons[attacker]
	var limit: int = _obedience_limit(from)
	if limit < 0 or from.level <= limit or (from.level + limit) * (_next() & 0xFF) >> 8 < limit:
		return 0
	if current_move == MOVE_RAGE:
		from.status2 &= ~STATUS2_RAGE
	if from.status1 & STATUS1_SLEEP != 0 and current_move in [MOVE_SNORE, MOVE_SLEEP_TALK]:
		script_at = _script("IgnoresWhileAsleep")
		return 1
	var roll: int = (from.level + limit) * (_next() & 0xFF) >> 8
	if roll < limit and (engine != &"firered" or current_move != MOVE_FOCUS_PUNCH):
		return _uses_another_move(from)
	var excess: int = from.level - limit
	roll = _next() & 0xFF
	if roll < excess and from.status1 & STATUS1_ANY == 0 and not from.ability in [ABILITY_VITAL_SPIRIT, ABILITY_INSOMNIA] and not _uproar():
		script_at = _script("IgnoresAndFallsAsleep")
		return 1
	if roll - excess < excess:
		_hurt_itself()
		script_at = _script("IgnoresAndHitsItself")
		return 2
	return _loafs()


func _obedience_limit(from: Gen3Battler) -> int: # The level obeyed without question; -1 when nothing is.
	if _side(attacker) == OPPONENT or _is(Type.LINK) or _is(Type.POKEDUDE):
		return -1
	if engine != &"ruby" and int(_row(attacker)["species"]) in [SPECIES_MEW, SPECIES_DEOXYS] and not bool(_row(attacker).get("fateful", false)): # `IsBattlerModernFatefulEncounter`.
		return 0
	if _in_frontier() or _is(Type.INGAME_PARTNER) and attacker == 2:
		return -1
	if not setup.has("ot_id") or from.ot_id == int(setup["ot_id"]) and from.ot_name == String(setup.get("player_name", from.ot_name)) or _has_badge(8):
		return -1
	for row: Array in OBEDIENCE:
		if _has_badge(row[0]):
			return row[1]
	return 10


func _uproar() -> bool:
	for battler: int in battler_count:
		if mons[battler].status2 & STATUS2_UPROAR != 0:
			return true
	return false


func _hurt_itself() -> void:
	move_damage = _base_damage(attacker, attacker, MOVE_POUND, 0, CONFUSION_POWER)
	target = attacker
	hit_marker |= HITMARKER_UNABLE_TO_USE_MOVE


func _loafs() -> int:
	communication[CHOOSER] = _next() & 3
	script_at = _script("MoveUsedLoafingAround")
	return 1


func _uses_another_move(from: Gen3Battler) -> int:
	var unusable: int = _unusable_moves(attacker, 1 << move_slot)
	if unusable == 0xF:
		return _loafs()
	move_slot = _next() & 3
	while unusable & 1 << move_slot != 0:
		move_slot = _next() & 3
	chosen_slot = move_slot
	called_move = from.moves[move_slot]
	if engine == &"ruby":
		communication[EFFECT_BYTE] = 0
		dynamic_power = 0
		dynamic_type = 0
	script_at = _script("IgnoresAndUsesRandomMove")
	target = _pick_target(called_move)
	hit_marker |= HITMARKER_DISOBEDIENT_MOVE
	return 2


func _cancels_move() -> bool: # `AtkCanceler_UnableToUseMove`: true when the script was sent elsewhere; it goes on from the next check when it comes back.
	while canceler_state < CANCELERS.size():
		var effect: int = call(CANCELERS[canceler_state])
		canceler_state += 1
		if effect == STATUS_CHANGED:
			active = attacker
			_store_status(attacker)
		if effect != FINE:
			return true
	return false


func _stop(script: String, cancels: bool = true) -> int:
	if cancels:
		_cancel_multi_turn(attacker)
	script_at = _script(script)
	hit_marker |= HITMARKER_UNABLE_TO_USE_MOVE
	return STOPPED


func _clear_bonds() -> int:
	mons[attacker].status2 &= ~STATUS2_DESTINY_BOND
	mons[attacker].status3 &= ~STATUS3_GRUDGE
	return FINE


func _asleep() -> int:
	var from: Gen3Battler = mons[attacker]
	if from.status1 & STATUS1_SLEEP == 0:
		return FINE
	var woken: bool = _uproar_wakes(attacker)
	var turns: int = 2 if from.ability == ABILITY_EARLY_BIRD else 1
	from.status1 -= from.status1 & STATUS1_SLEEP if woken else mini(turns, from.status1 & STATUS1_SLEEP)
	if from.status1 & STATUS1_SLEEP != 0:
		if current_move in [MOVE_SNORE, MOVE_SLEEP_TALK]:
			return FINE
		_stop("MoveUsedIsAsleep", false)
		return STATUS_CHANGED
	from.status2 &= ~STATUS2_NIGHTMARE
	communication[CHOOSER] = B_MSG_WOKE_UP_UPROAR if woken else B_MSG_WOKE_UP
	_detour("MoveUsedWokeUp")
	return STATUS_CHANGED


func _frozen() -> int:
	if mons[attacker].status1 & STATUS1_FREEZE == 0:
		return FINE
	if _next() % 5 != 0:
		if _effect_of(current_move) == EFFECT_THAW_HIT:
			return FINE
		script_at = _script("MoveUsedIsFrozen")
		hit_marker |= HITMARKER_NO_ATTACKSTRING
		return STATUS_CHANGED
	return _thaws(B_MSG_DEFROSTED)


func _thaws(message: int) -> int:
	mons[attacker].status1 &= ~STATUS1_FREEZE
	_detour("MoveUsedUnfroze")
	communication[CHOOSER] = message
	return STATUS_CHANGED


func _thawing() -> int:
	return FINE if mons[attacker].status1 & STATUS1_FREEZE == 0 else _thaws(B_MSG_DEFROSTED_BY_MOVE)


func _loafing() -> int:
	if mons[attacker].ability != ABILITY_TRUANT or mons[attacker].disable.truant == 0:
		return FINE
	communication[CHOOSER] = B_MSG_LOAFING
	move_result |= MOVE_RESULT_MISSED
	return _stop("MoveUsedLoafingAround")


func _recharging() -> int:
	if mons[attacker].status2 & STATUS2_RECHARGE == 0:
		return FINE
	mons[attacker].status2 &= ~STATUS2_RECHARGE
	mons[attacker].disable.recharge_timer = 0
	return _stop("MoveUsedMustRecharge")


func _flinching() -> int:
	if mons[attacker].status2 & STATUS2_FLINCHED == 0:
		return FINE
	mons[attacker].status2 &= ~STATUS2_FLINCHED
	mons[attacker].protect.flinched = true
	return _stop("MoveUsedFlinched")


func _disabled() -> int:
	if current_move == 0 or mons[attacker].disable.disabled_move != current_move:
		return FINE
	mons[attacker].protect.used_disabled = true
	script_battler = attacker
	return _stop("MoveUsedIsDisabled")


func _taunted() -> int:
	if mons[attacker].disable.taunt_timer == 0 or _power_of(current_move) != 0:
		return FINE
	mons[attacker].protect.used_taunted = true
	return _stop("MoveUsedIsTaunted")


func _imprisoned() -> int:
	if not _is_imprisoned(attacker, current_move):
		return FINE
	mons[attacker].protect.used_imprisoned = true
	return _stop("MoveUsedIsImprisoned")


func _confused() -> int:
	var from: Gen3Battler = mons[attacker]
	if from.status2 & STATUS2_CONFUSION == 0:
		return FINE
	from.status2 -= 1
	if from.status2 & STATUS2_CONFUSION == 0:
		_detour("MoveUsedIsConfusedNoMore")
		return STOPPED
	if _next() & 1 != 0:
		communication[CHOOSER] = 0
		_push()
	else:
		communication[CHOOSER] = 1
		_hurt_itself()
		from.protect.confusion_damage = true
	script_at = _script("MoveUsedIsConfused")
	return STOPPED


func _paralysed() -> int:
	if mons[attacker].status1 & STATUS1_PARALYSIS == 0 or _next() % 4 != 0:
		return FINE
	mons[attacker].protect.paralysed = true
	return _stop("MoveUsedIsParalyzed", engine == &"ruby")


func _haunted() -> int: # The Pokémon Tower's ghosts, without the Silph Scope.
	if not _is(Type.GHOST) or _is(Type.GHOST_UNVEILED):
		return FINE
	script_at = _script("TooScaredToMove" if _side(attacker) == PLAYER else "GhostGetOutGetOut")
	communication[CHOOSER] = 0
	return STOPPED


func _in_love() -> int:
	var charmer: int = (mons[attacker].status2 & STATUS2_INFATUATION) >> 16
	if charmer == 0:
		return FINE
	script_battler = 0
	while charmer & 1 << script_battler == 0:
		script_battler += 1
	if _next() & 1 != 0:
		_push()
	else:
		_push(_script("MoveUsedIsInLoveCantAttack"))
		mons[attacker].protect.love_immobile = true
		_stop("MoveUsedIsInLove")
	script_at = _script("MoveUsedIsInLove")
	return STOPPED


func _biding() -> int:
	var from: Gen3Battler = mons[attacker]
	if from.status2 & STATUS2_BIDE == 0:
		return FINE
	from.status2 -= BIDE_TURN
	if from.status2 & STATUS2_BIDE != 0:
		script_at = _script("BideStoringEnergy")
		return STOPPED
	if engine == &"ruby":
		from.status2 &= ~STATUS2_MULTIPLETURNS
	if from.bide_damage == 0:
		script_at = _script("BideNoEnergyToAttack")
		return STOPPED
	current_move = MOVE_BIDE
	bide_damage = from.bide_damage * 2
	target = from.bide_target
	if _gone(target):
		target = _pick_target(MOVE_BIDE, MOVE_TARGET_SELECTED)
	script_at = _script("BideAttack")
	return STOPPED
