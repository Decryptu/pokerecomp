class_name Gen3BattleEffects
extends Gen3BattleScript # Secondary effects and stat changes: `SetMoveEffect` and `ChangeStatBuffs`, with the commands that call them.

const ABILITY_WARDS: Dictionary = { # The ability that keeps a status off, and the script that says so.
	MOVE_EFFECT_POISON: [ABILITY_IMMUNITY, "PSNPrevention"], MOVE_EFFECT_TOXIC: [ABILITY_IMMUNITY, "PSNPrevention"],
	MOVE_EFFECT_BURN: [ABILITY_WATER_VEIL, "BRNPrevention"], MOVE_EFFECT_PARALYSIS: [ABILITY_LIMBER, "PRLZPrevention"],
}
const TYPE_WARDS: Dictionary = {MOVE_EFFECT_POISON: [TYPE_POISON, TYPE_STEEL], MOVE_EFFECT_TOXIC: [TYPE_POISON, TYPE_STEEL], MOVE_EFFECT_BURN: [TYPE_FIRE], MOVE_EFFECT_FREEZE: [TYPE_ICE]}
const EFFECTS: Dictionary = { # What each `MOVE_EFFECT_*` past the main statuses does.
	MOVE_EFFECT_CONFUSION: &"_confuse", MOVE_EFFECT_FLINCH: &"_flinch", MOVE_EFFECT_UPROAR: &"_start_uproar", MOVE_EFFECT_PAYDAY: &"_pay_day", MOVE_EFFECT_TRI_ATTACK: &"_tri_attack",
	MOVE_EFFECT_CHARGING: &"_charge", MOVE_EFFECT_WRAP: &"_wrap_up", MOVE_EFFECT_RECOIL_25: &"_recoil", MOVE_EFFECT_RECOIL_33: &"_recoil", MOVE_EFFECT_RECHARGE: &"_recharge",
	MOVE_EFFECT_RAGE: &"_rage", MOVE_EFFECT_STEAL_ITEM: &"_steal_item", MOVE_EFFECT_PREVENT_ESCAPE: &"_trap", MOVE_EFFECT_NIGHTMARE: &"_give_nightmare",
	MOVE_EFFECT_REMOVE_PARALYSIS: &"_heal_paralysis", MOVE_EFFECT_THRASH: &"_start_thrash", MOVE_EFFECT_KNOCK_OFF: &"_knock_off",
}
const EFFECT_SCRIPTS: Dictionary = {MOVE_EFFECT_ALL_STATS_UP: "AllStatsUp", MOVE_EFFECT_RAPIDSPIN: "RapidSpinAway", MOVE_EFFECT_ATK_DEF_DOWN: "AtkDefDown", MOVE_EFFECT_SP_ATK_TWO_DOWN: "SAtkDown2"}
const STAT_EFFECTS: Array = [[MOVE_EFFECT_ATK_PLUS_1, 1], [MOVE_EFFECT_ATK_MINUS_1, -1], [MOVE_EFFECT_ATK_PLUS_2, 2], [MOVE_EFFECT_ATK_MINUS_2, -2]] # Seven stats follow each.
const STAT_EFFECT_COUNT: int = 7
const SYNCHRONIZED: Array[int] = [MOVE_EFFECT_POISON, MOVE_EFFECT_TOXIC, MOVE_EFFECT_PARALYSIS, MOVE_EFFECT_BURN]
const MIN_STAGE: int = 0
const MAX_STAGE: int = 12
const MOST_MONEY: int = 0xFFFF
const LAST_SHIELDED: int = 9 # Shield Dust stops the effects up to here, Safeguard those up to confusion.


func _defender_protected() -> bool: # `DEFENDER_IS_PROTECTED`.
	return mons[target].protect.protected and int(_move(current_move)["flags"]) & FLAG_PROTECT_AFFECTED != 0


func _effect_ignored(primary: bool, by_user: bool) -> bool:
	var to: Gen3Battler = mons[effect_battler]
	var effect: int = communication[EFFECT_BYTE]
	var own_move: bool = hit_marker & HITMARKER_STATUS_ABILITY_EFFECT == 0 and not primary
	if engine == &"firered" and _is(Type.POKEDUDE) and effect != MOVE_EFFECT_SLEEP and _side(effect_battler) == OPPONENT:
		return true
	if own_move and to.ability == ABILITY_SHIELD_DUST and effect <= LAST_SHIELDED:
		return true
	if own_move and side_statuses[to.side()] & SIDE_STATUS_SAFEGUARD != 0 and effect <= MOVE_EFFECT_CONFUSION:
		return true
	if to.hp == 0 and effect != MOVE_EFFECT_PAYDAY and effect != MOVE_EFFECT_STEAL_ITEM:
		return true
	return to.status2 & STATUS2_SUBSTITUTE != 0 and not by_user


func _set_move_effect(primary: bool, certain: int) -> void: # `SetMoveEffect`: leaves the script where it goes on, for a caller one byte long.
	var by_user: bool = communication[EFFECT_BYTE] & MOVE_EFFECT_AFFECTS_USER != 0
	communication[EFFECT_BYTE] &= ~MOVE_EFFECT_AFFECTS_USER
	effect_battler = attacker if by_user else target
	script_battler = target if by_user else attacker
	var effect: int = communication[EFFECT_BYTE]
	var back: int = script_at + 1
	if _effect_ignored(primary, by_user):
		script_at = back
		communication[EFFECT_BYTE] = 0 if engine != &"ruby" else effect
	elif effect <= PRIMARY_STATUS_MOVE_EFFECT:
		_set_main_status(effect, primary or certain == MOVE_EFFECT_CERTAIN)
	else:
		if mons[effect_battler].status2 & _effect_status(effect) != 0:
			script_at = back
		else:
			_apply_effect(effect, by_user, primary or certain == MOVE_EFFECT_CERTAIN)
		communication[EFFECT_BYTE] = 0 if engine == &"emerald" else communication[EFFECT_BYTE]


func _effect_status(effect: int) -> int:
	return _assets.bytes("effect_statuses").decode_u32(effect * 4)


func _enter_effect(effect: int) -> void:
	_push(script_at + 1)
	script_at = _assets.bytes("effect_scripts").decode_u32(effect * 4)


func _enter_after(name: String) -> void:
	_push(script_at + 1)
	script_at = _script(name)


func _set_main_status(effect: int, announced: bool) -> void:
	var to: Gen3Battler = mons[effect_battler]
	if announced and _status_warded(effect, to):
		communication[EFFECT_BYTE] = 0
		return
	if not _can_be_given(effect, to):
		script_at += 1
		communication[EFFECT_BYTE] = 0 if engine == &"emerald" else effect
		return
	if effect == MOVE_EFFECT_SLEEP or effect == MOVE_EFFECT_FREEZE:
		_cancel_multi_turn(effect_battler)
	to.status1 |= (_next() & 3) + 2 if effect == MOVE_EFFECT_SLEEP else _effect_status(effect)
	_enter_effect(effect)
	active = effect_battler
	_store_status(effect_battler)
	communication[CHOOSER] = B_MSG_STATUSED_BY_ABILITY if hit_marker & HITMARKER_STATUS_ABILITY_EFFECT != 0 else B_MSG_STATUSED
	hit_marker &= ~HITMARKER_STATUS_ABILITY_EFFECT
	if effect in SYNCHRONIZED:
		synchronize_effect = effect
		hit_marker |= HITMARKER_SYNCHRONIZE_EFFECT


func _status_warded(effect: int, to: Gen3Battler) -> bool: # The statuses kept off with a word about it.
	var by_ability: bool = hit_marker & HITMARKER_STATUS_ABILITY_EFFECT != 0
	var ward: Array = ABILITY_WARDS.get(effect, [])
	if ward.is_empty():
		return false
	if to.ability == ward[0]:
		last_ability = to.ability
		_record_ability(effect_battler, to.ability)
		_enter_after(ward[1])
		communication[CHOOSER] = B_MSG_ABILITY_PREVENTS_ABILITY_STATUS if by_ability else B_MSG_ABILITY_PREVENTS_MOVE_STATUS
		hit_marker &= ~HITMARKER_STATUS_ABILITY_EFFECT
		return true
	if by_ability and _type_warded(effect, to):
		_enter_after(ward[1])
		communication[CHOOSER] = B_MSG_STATUS_HAD_NO_EFFECT
		return true
	return false


func _type_warded(effect: int, to: Gen3Battler) -> bool:
	return (TYPE_WARDS.get(effect, []) as Array).any(func(type: int) -> bool: return to.has_type(type))


func _can_be_given(effect: int, to: Gen3Battler) -> bool:
	if effect == 0 or to.status1 != 0:
		return false
	if _type_warded(effect, to):
		move_result |= MOVE_RESULT_DOESNT_AFFECT_FOE if effect == MOVE_EFFECT_TOXIC else 0
		return false
	if to.ability == (ABILITY_WARDS.get(effect, [-1]) as Array)[0]:
		return false
	if effect == MOVE_EFFECT_FREEZE:
		return to.ability != ABILITY_MAGMA_ARMOR and not _weather_is(B_WEATHER_SUN)
	if effect != MOVE_EFFECT_SLEEP:
		return true
	return not to.ability in [ABILITY_VITAL_SPIRIT, ABILITY_INSOMNIA] and (to.ability == ABILITY_SOUNDPROOF or not _uproar())


func _apply_effect(effect: int, by_user: bool, announced: bool) -> void:
	if EFFECTS.has(effect):
		call(EFFECTS[effect], mons[effect_battler], announced)
		return
	if EFFECT_SCRIPTS.has(effect):
		_enter_after(EFFECT_SCRIPTS[effect])
		return
	for row: Array in STAT_EFFECTS:
		var stat: int = effect - int(row[0]) + 1
		if stat < 1 or stat > STAT_EFFECT_COUNT:
			continue
		if not _change_stat(row[1], stat, MOVE_EFFECT_AFFECTS_USER if by_user else 0, 0):
			script_at += 1
			return
		anim_arg_1 = effect
		anim_arg_2 = 0
		_enter_after("StatUp" if int(row[1]) > 0 else "StatDown")
		return
	script_at += 1


func _confuse(to: Gen3Battler, _announced: bool) -> void:
	if to.ability == ABILITY_OWN_TEMPO or to.status2 & STATUS2_CONFUSION != 0:
		script_at += 1
		return
	to.status2 |= _next() % 4 + 2
	_enter_effect(MOVE_EFFECT_CONFUSION)


func _flinch(to: Gen3Battler, announced: bool) -> void:
	if to.ability == ABILITY_INNER_FOCUS and announced:
		last_ability = ABILITY_INNER_FOCUS
		_record_ability(effect_battler, ABILITY_INNER_FOCUS)
		script_at = _script("FlinchPrevention")
		return
	if to.ability != ABILITY_INNER_FOCUS and _by_turn_order(effect_battler) > turn_action:
		to.status2 |= STATUS2_FLINCHED
	script_at += 1


func _start_uproar(to: Gen3Battler, _announced: bool) -> void:
	to.status2 |= STATUS2_MULTIPLETURNS
	to.locked_move = current_move
	to.status2 |= ((_next() & 3) + 2) * UPROAR_TURN
	_enter_effect(MOVE_EFFECT_UPROAR)


func _pay_day(_to: Gen3Battler, _announced: bool) -> void:
	if _side(attacker) == PLAYER:
		payday_money = mini(payday_money + mons[attacker].level * 5, MOST_MONEY)
	_enter_effect(MOVE_EFFECT_PAYDAY)


func _tri_attack(to: Gen3Battler, _announced: bool) -> void:
	if to.status1 != 0:
		script_at += 1
		return
	communication[EFFECT_BYTE] = _next() % 3 + 3
	_set_move_effect(false, 0)


func _charge(to: Gen3Battler, _announced: bool) -> void:
	to.status2 |= STATUS2_MULTIPLETURNS
	to.locked_move = current_move
	to.protect.charging_turn = true
	script_at += 1


func _wrap_up(to: Gen3Battler, _announced: bool) -> void:
	to.status2 |= ((_next() & 3) + 3) * WRAPPED_TURN
	to.wrapped_move = current_move
	to.wrapped_by = attacker
	_enter_effect(MOVE_EFFECT_WRAP)
	communication[CHOOSER] = 0
	while communication[CHOOSER] < 5 and _table_word("trapping_moves", communication[CHOOSER]) != current_move:
		communication[CHOOSER] += 1


func _recoil(_to: Gen3Battler, _announced: bool) -> void:
	var effect: int = communication[EFFECT_BYTE]
	move_damage = maxi(1, hp_dealt / (4 if effect == MOVE_EFFECT_RECOIL_25 else 3))
	_enter_effect(effect)


func _recharge(to: Gen3Battler, _announced: bool) -> void:
	to.status2 |= STATUS2_RECHARGE
	to.disable.recharge_timer = 2
	to.locked_move = current_move
	script_at += 1


func _rage(_to: Gen3Battler, _announced: bool) -> void:
	mons[attacker].status2 |= STATUS2_RAGE
	script_at += 1


func _trap(_to: Gen3Battler, _announced: bool) -> void:
	mons[target].status2 |= STATUS2_ESCAPE_PREVENTION
	mons[target].disable.preventing_escape = attacker
	script_at += 1


func _give_nightmare(_to: Gen3Battler, _announced: bool) -> void:
	mons[target].status2 |= STATUS2_NIGHTMARE
	script_at += 1


func _heal_paralysis(_to: Gen3Battler, _announced: bool) -> void:
	if mons[target].status1 & STATUS1_PARALYSIS == 0:
		script_at += 1
		return
	active = target
	_set_status(target, mons[target].status1 & ~STATUS1_PARALYSIS)
	_enter_after("TargetPRLZHeal")


func _start_thrash(to: Gen3Battler, _announced: bool) -> void: # Stays on its command, which then runs again with no effect left to give.
	to.status2 |= STATUS2_MULTIPLETURNS
	to.locked_move = current_move
	to.status2 |= ((_next() & 1) + 2) * LOCK_CONFUSE_TURN


func _is_mail(item: int) -> bool:
	return item >= ITEM_ORANGE_MAIL and item <= ITEM_RETRO_MAIL


func _steal_item(_to: Gen3Battler, _announced: bool) -> void:
	var from: Gen3Battler = mons[attacker]
	var to: Gen3Battler = mons[target]
	var lost: bool = knocked_off[_side(attacker)] & 1 << from.party_index != 0
	if engine != &"ruby" and _is(Type.TRAINER_TOWER) or not _keeps_items() and (_side(attacker) == OPPONENT or lost):
		script_at += 1
	elif to.item != 0 and to.ability == ABILITY_STICKY_HOLD:
		_hold_fast(to)
	elif from.item != 0 or to.item == 0 or to.item == ITEM_ENIGMA_BERRY or _is_mail(to.item) and engine != &"ruby":
		script_at += 1
	else:
		last_item = to.item
		from.changed_item = to.item
		_row(attacker)["item"] = to.item
		active = target
		_set_item(target, 0)
		_enter_after("ItemSteal")
		to.choice_move = 0


func _hold_fast(to: Gen3Battler) -> void: # Sticky Hold against Thief: each build words it its own way.
	if engine == &"emerald":
		_push()
	script_at = _script("StickyHoldActivates" if engine == &"firered" else "NoItemSteal")
	last_ability = to.ability
	_record_ability(to.index, to.ability)


func _knock_off(to: Gen3Battler, _announced: bool) -> void:
	if to.item == 0:
		script_at += 1
	elif to.ability == ABILITY_STICKY_HOLD:
		last_ability = ABILITY_STICKY_HOLD
		script_at = _script("NoItemSteal" if engine == &"ruby" else "StickyHoldActivates")
		_record_ability(effect_battler, ABILITY_STICKY_HOLD)
	else:
		last_item = to.item
		to.item = 0
		knocked_off[to.side()] |= 1 << to.party_index
		_enter_after("KnockedOff")
		to.choice_move = 0


func _change_stat(amount: int, stat: int, flags: int, refused: int) -> bool: # `ChangeStatBuffs`: false when nothing changed; [param refused] is where the script goes then, if it is told.
	active = attacker if flags & MOVE_EFFECT_AFFECTS_USER != 0 else target
	var certain: bool = flags & MOVE_EFFECT_CERTAIN != 0
	var past_protect: bool = flags & STAT_CHANGE_NOT_PROTECT_AFFECTED != 0
	flags &= ~(MOVE_EFFECT_AFFECTS_USER | MOVE_EFFECT_CERTAIN | STAT_CHANGE_NOT_PROTECT_AFFECTED)
	_buff_stat(text_buffer_1, stat)
	var who: Gen3Battler = mons[active]
	if amount < 0 and _keeps_stat(who, stat, certain, past_protect, flags, refused):
		return false
	var strongly: int = STRINGID_STATSHARPLY if amount > 0 else STRINGID_STATHARSHLY
	var moved: int = STRINGID_STATROSE if amount > 0 else STRINGID_STATFELL
	if absi(amount) == 2:
		_buff_string(text_buffer_2, strongly, moved)
	else:
		_buff_string(text_buffer_2, moved)
	var stuck: bool = who.stages[stat] == (MAX_STAGE if amount > 0 else MIN_STAGE)
	communication[CHOOSER] = B_MSG_STAT_WONT_INCREASE if stuck else (1 if target == active else 0)
	who.stages[stat] = clampi(who.stages[stat] + amount, MIN_STAGE, MAX_STAGE)
	if stuck and flags & STAT_CHANGE_ALLOW_PTR != 0:
		move_result |= MOVE_RESULT_MISSED
	return not stuck or flags & STAT_CHANGE_ALLOW_PTR != 0


func _keeps_stat(who: Gen3Battler, stat: int, certain: bool, past_protect: bool, flags: int, refused: int) -> bool: # Mist, protection and the abilities that hold stats up.
	var cursed: bool = current_move == MOVE_CURSE
	if sides[who.side()].mist_timer != 0 and not certain and not cursed:
		_word_stat(who, "MistProtected", flags, refused, true)
		return true
	if not cursed and not past_protect and _defender_protected():
		move_result |= MOVE_RESULT_MISSED
		mons[target].last_landed_move = 0
		mons[target].last_hit_type = 0
		communication[MISS] = B_MSG_PROTECTED
		script_at = _script("ButItFailed")
		return true
	if who.ability in [ABILITY_CLEAR_BODY, ABILITY_WHITE_SMOKE] and not certain and not cursed:
		_word_stat(who, "AbilityNoStatLoss", flags, refused, true)
		return true
	if not certain and (who.ability == ABILITY_KEEN_EYE and stat == STAT_ACC or who.ability == ABILITY_HYPER_CUTTER and stat == STAT_ATK):
		_word_stat(who, "AbilityNoSpecificStatLoss", flags, refused, false)
		return true
	return who.ability == ABILITY_SHIELD_DUST and flags == 0


func _word_stat(who: Gen3Battler, script: String, flags: int, refused: int, once: bool) -> void:
	if flags != STAT_CHANGE_ALLOW_PTR:
		return
	if once and who.special.stat_lowered:
		script_at = refused
		return
	_push(refused)
	script_battler = active
	script_at = _script(script)
	if script != "MistProtected":
		last_ability = who.ability
		_record_ability(active, last_ability)
	who.special.stat_lowered = who.special.stat_lowered or once


func _c_seteffectwithchance(_args: Array[int]) -> bool:
	var chance: int = int(_move(current_move)["effect_chance"]) * (2 if mons[attacker].ability == ABILITY_SERENE_GRACE else 1)
	var lands: bool = move_result & MOVE_RESULT_NO_EFFECT == 0
	if communication[EFFECT_BYTE] & MOVE_EFFECT_CERTAIN != 0 and lands:
		communication[EFFECT_BYTE] &= ~MOVE_EFFECT_CERTAIN
		_set_move_effect(false, MOVE_EFFECT_CERTAIN)
	elif _next() % 100 < chance + (0 if engine == &"emerald" else 1) and communication[EFFECT_BYTE] != 0 and lands:
		_set_move_effect(false, MOVE_EFFECT_CERTAIN if chance >= 100 else 0)
	else:
		script_at = after
	communication[EFFECT_BYTE] = 0
	multihit_effect = 0
	return false


func _c_seteffectprimary(_args: Array[int]) -> bool:
	_set_move_effect(true, 0)
	return false


func _c_seteffectsecondary(_args: Array[int]) -> bool:
	_set_move_effect(false, 0)
	return false


func _c_clearstatusfromeffect(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	var status: int = _effect_status(communication[EFFECT_BYTE])
	if communication[EFFECT_BYTE] <= PRIMARY_STATUS_MOVE_EFFECT:
		mons[active].status1 &= ~status
	else:
		mons[active].status2 &= ~status
	communication[EFFECT_BYTE] = 0
	multihit_effect = 0
	return true


func _stat_change() -> int: # `sSTATCHANGER` as a signed number of stages.
	var amount: int = stat_changer >> 4 & 7
	return -amount if stat_changer & 0x80 != 0 else amount


func _c_statbuffchange(args: Array[int]) -> bool:
	return _change_stat(_stat_change(), stat_changer & 0xF, args[0], args[1])


func _c_normalisebuffs(_args: Array[int]) -> bool:
	for battler: int in battler_count:
		mons[battler].reset_stages()
	return true


func _c_setgraphicalstatchangevalues(_args: Array[int]) -> bool:
	var starts: Dictionary = {1: STAT_ANIM_PLUS1, 2: STAT_ANIM_PLUS2, -1: STAT_ANIM_MINUS1, -2: STAT_ANIM_MINUS2}
	anim_arg_1 = (stat_changer & 0xF) + int(starts.get(_stat_change(), -1))
	anim_arg_2 = 0
	return true


func _stat_can_move(who: Gen3Battler, stat: int, flags: int) -> bool:
	if flags & STAT_CHANGE_NEGATIVE == 0:
		return who.stages[stat] < MAX_STAGE
	if who.stages[stat] <= MIN_STAGE:
		return false
	if flags & STAT_CHANGE_CANT_PREVENT != 0:
		return true
	if sides[who.side()].mist_timer != 0 or who.ability in [ABILITY_CLEAR_BODY, ABILITY_WHITE_SMOKE]:
		return false
	return not (who.ability == ABILITY_KEEN_EYE and stat == STAT_ACC or who.ability == ABILITY_HYPER_CUTTER and stat == STAT_ATK)


func _c_playstatchangeanimation(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	var falls: bool = args[2] & STAT_CHANGE_NEGATIVE != 0
	var twice: bool = args[2] & STAT_CHANGE_BY_TWO != 0
	var moved: Array = range(Gen3Battler.STAT_COUNT).filter(func(stat: int) -> bool: return args[1] & 1 << stat != 0 and _stat_can_move(mons[active], stat, args[2]))
	var several: bool = args[2] & STAT_CHANGE_MULTIPLE_STATS != 0
	if moved.is_empty() or stat_anim_played != 0 or several and moved.size() < 2:
		return true
	var id: int = (STAT_ANIM_MINUS2 if twice else STAT_ANIM_MINUS1) if falls else (STAT_ANIM_PLUS2 if twice else STAT_ANIM_PLUS1)
	id += moved[0]
	if moved.size() > 1:
		id = (STAT_ANIM_MULTIPLE_MINUS2 if twice else STAT_ANIM_MULTIPLE_MINUS1) if falls else (STAT_ANIM_MULTIPLE_PLUS2 if twice else STAT_ANIM_MULTIPLE_PLUS1)
	_animate(active, B_ANIM_STATS_CHANGE, id)
	stat_anim_played = 1 if several else stat_anim_played
	return true
