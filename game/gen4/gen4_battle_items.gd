class_name Gen4BattleItems
extends Gen4BattleTypes

## Held items: eaten or worn, stolen with Pluck, thrown with Fling, or acting on whoever hits their holder.

enum {HELD, PLUCKED, FLUNG}

const FIRST_BERRY: int = 149
const LAST_BERRY: int = 212
const MAX_STAGE: int = 12
const MAX_METRONOME: int = 10
const HELD_KINDS: Dictionary = { ## What a held item does, under the name Pluck and Fling have for the same thing.
	HOLD_EFFECT_HP_RESTORE: FLING_EFFECT_HP_RESTORE, HOLD_EFFECT_HP_PCT_RESTORE: FLING_EFFECT_HP_PCT_RESTORE, HOLD_EFFECT_PRZ_RESTORE: FLING_EFFECT_PRZ_RESTORE,
	HOLD_EFFECT_SLP_RESTORE: FLING_EFFECT_SLP_RESTORE, HOLD_EFFECT_PSN_RESTORE: FLING_EFFECT_PSN_RESTORE, HOLD_EFFECT_BRN_RESTORE: FLING_EFFECT_BRN_RESTORE,
	HOLD_EFFECT_FRZ_RESTORE: FLING_EFFECT_FRZ_RESTORE, HOLD_EFFECT_PP_RESTORE: FLING_EFFECT_PP_RESTORE, HOLD_EFFECT_CONFUSE_RESTORE: FLING_EFFECT_CNF_RESTORE,
	HOLD_EFFECT_STATUS_RESTORE: FLING_EFFECT_ALL_RESTORE, HOLD_EFFECT_HP_RESTORE_SPICY: FLING_EFFECT_HP_RESTORE_SPICY,
	HOLD_EFFECT_HP_RESTORE_DRY: FLING_EFFECT_HP_RESTORE_DRY, HOLD_EFFECT_HP_RESTORE_SWEET: FLING_EFFECT_HP_RESTORE_SWEET,
	HOLD_EFFECT_HP_RESTORE_BITTER: FLING_EFFECT_HP_RESTORE_BITTER, HOLD_EFFECT_HP_RESTORE_SOUR: FLING_EFFECT_HP_RESTORE_SOUR,
	HOLD_EFFECT_PINCH_ATK_UP: FLING_EFFECT_ATK_UP, HOLD_EFFECT_PINCH_DEF_UP: FLING_EFFECT_DEF_UP, HOLD_EFFECT_PINCH_SPEED_UP: FLING_EFFECT_SPEED_UP,
	HOLD_EFFECT_PINCH_SPATK_UP: FLING_EFFECT_SPATK_UP, HOLD_EFFECT_PINCH_SPDEF_UP: FLING_EFFECT_SPDEF_UP, HOLD_EFFECT_PINCH_CRITRATE_UP: FLING_EFFECT_CRIT_UP,
	HOLD_EFFECT_PINCH_RANDOM_UP: FLING_EFFECT_RANDOM_UP2, HOLD_EFFECT_PINCH_ACC_UP: FLING_EFFECT_TEMP_ACC_UP,
	HOLD_EFFECT_STATDOWN_RESTORE: FLING_EFFECT_STATDOWN_RESTORE, HOLD_EFFECT_HEAL_INFATUATION: FLING_EFFECT_HEAL_INFATUATION,
}
const PINCH_KINDS: Array[int] = [FLING_EFFECT_ATK_UP, FLING_EFFECT_DEF_UP, FLING_EFFECT_SPEED_UP, FLING_EFFECT_SPATK_UP, FLING_EFFECT_SPDEF_UP, FLING_EFFECT_CRIT_UP,
	FLING_EFFECT_RANDOM_UP2, FLING_EFFECT_TEMP_ACC_UP]
const CURES: Dictionary = {
	FLING_EFFECT_PRZ_RESTORE: [MON_CONDITION_PARALYSIS, SUB_HELD_ITEM_PRZ_RESTORE], FLING_EFFECT_SLP_RESTORE: [MON_CONDITION_SLEEP, SUB_HELD_ITEM_SLP_RESTORE],
	FLING_EFFECT_PSN_RESTORE: [MON_CONDITION_ANY_POISON, SUB_HELD_ITEM_PSN_RESTORE], FLING_EFFECT_BRN_RESTORE: [MON_CONDITION_BURN, SUB_HELD_ITEM_BRN_RESTORE],
	FLING_EFFECT_FRZ_RESTORE: [MON_CONDITION_FREEZE, SUB_HELD_ITEM_FRZ_RESTORE],
}
const FLUNG_STATUS: Dictionary = {
	FLING_EFFECT_FLINCH: SUB_FLINCH_MON, FLING_EFFECT_PARALYZE: SUB_PARALYZE, FLING_EFFECT_POISON: SUB_POISON, FLING_EFFECT_BADLY_POISON: SUB_BADLY_POISON,
	FLING_EFFECT_BURN: SUB_BURN,
}

var _item_heals: int = 0 ## The HP the last [method _item_script] gives back.


func _raw_power(battler: int) -> int: ## `ITEM_POWER_CHECK_NONE`.
	return _hold_effect_of(mons[battler].item).y


static func _is_berry(item: int) -> bool:
	return item >= FIRST_BERRY and item <= LAST_BERRY


func _add_value(who: Gen4Battler, param: int, amount: int) -> void: ## `BattleMon_AddVal`: stages, PP, HP and friendship stay within their bounds.
	var most: int = 0x7FFFFFFF
	if param >= PARAM_HP_STAGE and param <= PARAM_EVASION_STAGE:
		most = MAX_STAGE
	elif param >= PARAM_CUR_PP_1 and param <= PARAM_CUR_PP_4:
		most = _max_pp(who, param - PARAM_CUR_PP_1)
	elif param == PARAM_CUR_HP:
		most = who.max_hp()
	elif param == PARAM_FRIENDSHIP:
		most = 255
	who.write(param, clampi(who.read(param) + amount, 0, most))


func _max_pp(who: Gen4Battler, slot: int) -> int: ## `MoveTable_CalcMaxPP`.
	return Gen4Mon.max_pp(data, who.moves[slot], who.pp_ups[slot])


## The script of what an item does to [param who], or 0 when it does nothing now. Leaves the healed HP in [member _item_heals].
func _item_script(who: Gen4Battler, kind: int, power: int, manner: int) -> int:
	if manner == HELD and kind in PINCH_KINDS and who.hp > who.max_hp() / (power / 2 if _ability(who.index) == ABILITY_GLUTTONY else power):
		return 0
	if CURES.has(kind):
		return CURES[kind][1] if who.status & int(CURES[kind][0]) != 0 else 0
	if kind == FLING_EFFECT_HP_RESTORE or kind >= FLING_EFFECT_HP_PCT_RESTORE and kind <= FLING_EFFECT_HP_RESTORE_SOUR:
		return _healing_script(who, kind, power, manner)
	if kind >= FLING_EFFECT_ATK_UP and kind <= FLING_EFFECT_SPDEF_UP:
		var stat: int = BATTLE_STAT_ATTACK + kind - FLING_EFFECT_ATK_UP
		if who.stages[stat] >= MAX_STAGE:
			return 0
		msg_temp = stat
		return SUB_HELD_ITEM_RAISE_STAT
	return _rare_item_script(who, kind, power, manner)


func _rare_item_script(who: Gen4Battler, kind: int, power: int, manner: int) -> int:
	match kind:
		FLING_EFFECT_PP_RESTORE:
			return _pp_script(who, power, manner)
		FLING_EFFECT_CNF_RESTORE:
			return SUB_HELD_ITEM_CNF_RESTORE if who.volatile & VOLATILE_CONDITION_CONFUSION != 0 else 0
		FLING_EFFECT_ALL_RESTORE:
			return _cure_all_script(who)
		FLING_EFFECT_CRIT_UP:
			return SUB_HELD_ITEM_RAISE_CRIT if who.volatile & VOLATILE_CONDITION_FOCUS_ENERGY == 0 else 0
		FLING_EFFECT_RANDOM_UP2:
			return _random_raise_script(who)
		FLING_EFFECT_TEMP_ACC_UP:
			return SUB_HELD_ITEM_TEMP_ACC_UP
		FLING_EFFECT_STATDOWN_RESTORE:
			return _restore_stages_script(who)
		FLING_EFFECT_HEAL_INFATUATION:
			if who.volatile & VOLATILE_CONDITION_ATTRACT != 0:
				msg_temp = MSGCOND_INFATUATION
				return SUB_HELD_ITEM_HEAL_INFATUATION
	return 0


func _healing_script(who: Gen4Battler, kind: int, power: int, manner: int) -> int:
	if manner == HELD and who.hp > who.max_hp() / 2 or manner == PLUCKED and who.hp == who.max_hp():
		return 0
	if kind == FLING_EFFECT_HP_RESTORE:
		_item_heals = power
	elif kind == FLING_EFFECT_HP_PCT_RESTORE:
		_item_heals = _divide(who.max_hp() * power, 100)
	else:
		_item_heals = _divide(who.max_hp(), power)
		msg_temp = kind - FLING_EFFECT_HP_RESTORE_SPICY
		if Gen4Mon.flavor_affinity(who.personality, msg_temp) < 0:
			return SUB_HELD_ITEM_DISLIKE_FLAVOR
	return SUB_HELD_ITEM_HP_RESTORE


func _pp_script(who: Gen4Battler, power: int, manner: int) -> int: ## Held, it waits for a move to run dry; otherwise it goes to the move that lacks most.
	var slot: int = -1
	var most: int = 0
	for place: int in 4:
		if who.moves[place] == 0:
			continue
		if manner == HELD:
			if who.pp[place] == 0:
				slot = place
				break
		elif _max_pp(who, place) - who.pp[place] > most:
			most = _max_pp(who, place) - who.pp[place]
			slot = place
	if slot < 0:
		if manner != PLUCKED:
			return 0
		slot = 0
	_add_value(who, PARAM_CUR_PP_1 + slot, power)
	_copy_to_party(who.index)
	msg_move = who.moves[slot]
	return SUB_HELD_ITEM_PP_RESTORE


func _cure_all_script(who: Gen4Battler) -> int:
	var confused: bool = who.volatile & VOLATILE_CONDITION_CONFUSION != 0
	if confused:
		return SUB_HELD_ITEM_MULTI_RESTORE if who.status & MON_CONDITION_ANY != 0 else SUB_HELD_ITEM_CNF_RESTORE
	for kind: int in [FLING_EFFECT_FRZ_RESTORE, FLING_EFFECT_BRN_RESTORE, FLING_EFFECT_PSN_RESTORE, FLING_EFFECT_SLP_RESTORE, FLING_EFFECT_PRZ_RESTORE]:
		if who.status & int(CURES[kind][0]) != 0:
			return CURES[kind][1]
	return 0


func _random_raise_script(who: Gen4Battler) -> int:
	if who.stages.slice(BATTLE_STAT_ATTACK, BATTLE_STAT_ATTACK + 5).min() >= MAX_STAGE:
		return 0
	msg_temp = BATTLE_STAT_ATTACK + _next() % 5
	while who.stages[msg_temp] == MAX_STAGE:
		msg_temp = BATTLE_STAT_ATTACK + _next() % 5
	return SUB_HELD_ITEM_SHARPLY_RAISE_STAT


func _restore_stages_script(who: Gen4Battler) -> int:
	var script: int = 0
	for stat: int in who.stages.size():
		if who.stages[stat] < NEUTRAL:
			who.stages[stat] = NEUTRAL
			script = SUB_HELD_ITEM_STATDOWN_RESTORE
	return script


func _held_item_on_status(battler: int) -> int: ## `BattleSystem_TriggerHeldItemOnStatus`: what the item of [param battler] would do now; 0 for nothing.
	if mons[battler].hp == 0:
		return 0
	var kind: int = HELD_KINDS.get(_item_effect(battler), FLING_EFFECT_NONE)
	if kind == FLING_EFFECT_NONE:
		return 0
	var script: int = _item_script(mons[battler], kind, _item_power(battler), HELD)
	if script == SUB_HELD_ITEM_HP_RESTORE or script == SUB_HELD_ITEM_DISLIKE_FLAVOR:
		hp_calc = _item_heals
	if script != 0:
		msg_item = _usable_item(battler)
	return script


func _use_held(battler: int, script: int) -> bool:
	if script == 0:
		return false
	msg_battler = battler
	msg_item = _usable_item(battler)
	_interject(script)
	return true


func _trigger_held_item(battler: int) -> bool:
	return _use_held(battler, _held_item_on_status(battler))


func _trigger_leftovers(battler: int) -> bool:
	var who: Gen4Battler = mons[battler]
	var held: int = _item_effect(battler)
	if who.hp == 0 or held != HOLD_EFFECT_HP_RESTORE_GRADUAL and held != HOLD_EFFECT_HP_RESTORE_PSN_TYPE:
		return false
	if held == HOLD_EFFECT_HP_RESTORE_PSN_TYPE and not _has_type(battler, TYPE_POISON):
		if _ability(battler) == ABILITY_MAGIC_GUARD:
			return false
		hp_calc = _divide(-who.max_hp(), 8)
		return _use_held(battler, SUB_LOSE_HP_FROM_ITEM_WITH_MESSAGE)
	if who.hp >= who.max_hp():
		return false
	hp_calc = _divide(who.max_hp(), 16)
	return _use_held(battler, SUB_RESTORE_A_LITTLE_HP)


func _trigger_detrimental_item(battler: int) -> bool: ## `BattleSystem_TriggerDetrimentalHeldItem`: the orbs and the barb.
	if mons[battler].hp == 0:
		return false
	match _item_effect(battler):
		HOLD_EFFECT_PSN_USER, HOLD_EFFECT_BRN_USER:
			side_effect_mon = battler
			side_effect_type = SIDE_EFFECT_TYPE_HELD_ITEM
			return _use_held(battler, SUB_BADLY_POISON if _item_effect(battler) == HOLD_EFFECT_PSN_USER else SUB_BURN)
		HOLD_EFFECT_DMG_USER_CONTACT_XFR:
			if _ability(battler) != ABILITY_MAGIC_GUARD:
				hp_calc = _divide(-mons[battler].max_hp(), _item_power(battler))
				return _use_held(battler, SUB_LOSE_HP_FROM_ITEM_WITH_MESSAGE)
	return false


func _barb_sticks() -> bool:
	return _user().hp != 0 and _user().item == 0 and sides[_side(attacker)].knocked_off & 1 << _user().party_slot == 0 \
			and (_target().self_turn.physical_taken != 0 or _target().self_turn.special_taken != 0) and _move(move_cur).flags & MOVE_FLAG_MAKES_CONTACT != 0


func _recoils(taken: int, part: int) -> bool: ## The Jaboca and Rowap Berries.
	if _user().hp == 0 or _ability(attacker) == ABILITY_MAGIC_GUARD or taken == 0:
		return false
	hp_calc = _divide(-_user().max_hp(), part)
	return true


func _held_item_on_hit_script() -> int: ## `BattleSystem_TriggerHeldItemOnHit`: what the target's item does to whoever just hit it.
	if defender == BATTLER_NONE or _substitute_hit(defender):
		return 0
	var power: int = _item_power(defender)
	var turned: bool = status_mask_2 & SYSCTL_UTURN_ACTIVE != 0
	match _item_effect(defender):
		HOLD_EFFECT_DMG_USER_CONTACT_XFR:
			return SUB_TRANSFER_STICKY_BARB if not turned and move_cur != MOVE_KNOCK_OFF and _barb_sticks() else 0
		HOLD_EFFECT_RECOIL_PHYSICAL:
			return SUB_HELD_ITEM_RECOIL_WHEN_HIT if not turned and _recoils(_target().self_turn.physical_taken, power) else 0
		HOLD_EFFECT_RECOIL_SPECIAL:
			return SUB_HELD_ITEM_RECOIL_WHEN_HIT if _recoils(_target().self_turn.special_taken, power) else 0
		HOLD_EFFECT_HP_RESTORE_SE:
			if _target().hp != 0 and move_status & MOVE_STATUS_SUPER_EFFECTIVE != 0:
				hp_calc = _divide(_target().max_hp(), power)
				msg_battler = defender
				msg_item = _target().item
				return SUB_HELD_ITEM_HP_RESTORE
	return 0


func _pivot_item_script() -> int: ## `BattleSystem_TriggerHeldItemOnPivotMove`: the items U-turn's user does not wait for; the last that applies wins.
	var script: int = 0
	var who: Gen4Battler = _user()
	var held: int = _item_effect(attacker)
	var hit: bool = status_mask & SYSCTL_MOVE_HIT != 0
	if held == HOLD_EFFECT_HP_RESTORE_ON_DMG and hit and who.self_turn.shell_bell_damage != 0 and attacker != defender and who.hp < who.max_hp() and who.hp != 0:
		hp_calc = _divide(-who.self_turn.shell_bell_damage, _item_power(attacker))
		msg_battler = attacker
		script = SUB_RESTORE_A_LITTLE_HP
	if held == HOLD_EFFECT_HP_DRAIN_ON_ATK and _ability(attacker) != ABILITY_MAGIC_GUARD and hit and _move(move_cur).kind != CLASS_STATUS and who.hp != 0:
		hp_calc = _divide(-who.max_hp(), 10)
		msg_battler = attacker
		script = SUB_LOSE_HP_FROM_ITEM
	if _item_effect(defender) == HOLD_EFFECT_RECOIL_PHYSICAL and _recoils(_target().self_turn.physical_taken, _item_power(defender)):
		script = SUB_HELD_ITEM_RECOIL_WHEN_HIT
	if _item_effect(defender) == HOLD_EFFECT_DMG_USER_CONTACT_XFR and _barb_sticks():
		script = SUB_TRANSFER_STICKY_BARB
	return script


func _pluck(battler: int) -> bool: ## `BattleSystem_PluckBerry`: the attacker eats what [param battler] holds; its script goes to [member script_temp].
	if _substitute_hit(defender):
		return false
	var who: Gen4Battler = _user()
	var item: int = mons[battler].item
	var effect: int = int(data.item(item).get("pluck_effect", 0)) if item != 0 else 0
	if effect == PLUCK_EFFECT_NONE and not _is_berry(item):
		return false
	var power: int = 0 if mons[battler].fx.embargo_turns != 0 else _raw_power(battler)
	var script: int = _item_script(who, effect, power, PLUCKED)
	if script == SUB_HELD_ITEM_HP_RESTORE or script == SUB_HELD_ITEM_DISLIKE_FLAVOR:
		hp_calc = _item_heals
	script_temp = 0 if _ability(attacker) == ABILITY_KLUTZ or who.effects & MOVE_EFFECT_EMBARGO != 0 else script
	msg_item = item
	who.self_turn.flags |= SELF_TURN_FLAG_PLUCK_BERRY
	return true


func _fling(battler: int) -> bool: ## `BattleSystem_FlingItem`.
	var item: int = mons[battler].item
	var row: Dictionary = data.item(item) if item != 0 and mons[battler].fx.embargo_turns == 0 else {}
	move_power = int(row.get("fling_power", 0))
	fling_script = 0
	side_effect_type = SIDE_EFFECT_TYPE_NONE
	if move_power == 0:
		return false
	var effect: int = int(row.get("fling_effect", 0))
	if FLUNG_STATUS.has(effect):
		side_effect_mon = battler
		side_effect_type = SIDE_EFFECT_TYPE_INDIRECT
		fling_script = FLUNG_STATUS[effect]
	elif effect != FLING_EFFECT_NONE:
		fling_script = _item_script(_target(), effect, _raw_power(battler), FLUNG)
		if fling_script == SUB_HELD_ITEM_HP_RESTORE or fling_script == SUB_HELD_ITEM_DISLIKE_FLAVOR:
			fling_temp = _item_heals
	if _target().effects & MOVE_EFFECT_EMBARGO != 0:
		fling_script = 0
		return true
	msg_item = item
	if side_effect_type == SIDE_EFFECT_TYPE_NONE and fling_script != 0:
		_user().self_turn.flags |= SELF_TURN_FLAG_PLUCK_BERRY
	msg_battler = defender
	return true


func _repeats_freely() -> bool:
	return _user().volatile & (VOLATILE_CONDITION_THRASH | VOLATILE_CONDITION_UPROAR | VOLATILE_CONDITION_MOVE_LOCKED) == 0 \
			and status_mask & SYSCTL_LAST_OF_MULTI_TURN == 0


func _update_metronome_count() -> void: ## The item called Metronome.
	var who: Gen4Battler = _user()
	if _item_effect(attacker) != HOLD_EFFECT_BOOST_REPEATED:
		who.fx.metronome_turns = 0
	elif _repeats_freely():
		who.fx.metronome_turns = mini(who.fx.metronome_turns + 1, MAX_METRONOME) if who.metronome_move == move_temp else 0
		who.metronome_move = move_temp


func _verify_metronome_count() -> void:
	var who: Gen4Battler = _user()
	if _item_effect(attacker) != HOLD_EFFECT_BOOST_REPEATED:
		who.fx.metronome_turns = 0
	elif move_status & MOVE_STATUS_NO_EFFECTS != 0 and who.metronome_move == move_temp and who.fx.metronome_turns != 0 \
			and who.self_turn.repeated_count == 0 and _repeats_freely():
		who.fx.metronome_turns -= 1


func _copy_to_party(battler: int) -> void: ## `BattleMon_CopyToParty`: moves copied for the battle only stay out of the record, as does a knocked off item.
	var who: Gen4Battler = mons[battler]
	var mon: Dictionary = _party_mon(battler, who.party_slot)
	if mon.is_empty():
		return
	if who.volatile & VOLATILE_CONDITION_TRANSFORM == 0:
		for slot: int in mini((mon["moves"] as Array).size(), 4):
			if who.fx.mimicked_slots & 1 << slot == 0:
				mon["moves"][slot] = who.moves[slot]
				mon["pp"][slot] = who.pp[slot]
	if sides[_side(battler)].knocked_off & 1 << who.party_slot == 0:
		mon["item"] = who.item
	mon["hp"] = who.hp
	mon["status"] = who.status & ~MON_CONDITION_TOXIC_COUNTER if who.hp != 0 else 0
	if status_mask_2 & (SYSCTL_FORM_CHANGE | SYSCTL_RECALC_MON_STATS) != 0:
		mon["form"] = who.form
	if status_mask_2 & SYSCTL_RECALC_MON_STATS != 0:
		mon["ability"] = who.ability
		Gen4Mon.calculate_stats(data, mon)
	status_mask_2 &= ~(SYSCTL_FORM_CHANGE | SYSCTL_RECALC_MON_STATS)
