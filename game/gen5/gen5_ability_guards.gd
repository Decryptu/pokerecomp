class_name Gen5AbilityGuards
extends Gen5BattleIds

## The abilities that keep something from happening: ailments, lowered stats, types, critical hits, leaving
## (`hand_tokusei.c`).

const DOES_NOT_AFFECT: int = 0xD2
const RAN_AWAY_SOUND: int = 1386
const KLUTZ_ITEMS: Array[int] = [ ## What even the clumsy can hold.
	Item.MACHO_BRACE, Item.EXP_SHARE, Item.AMULET_COIN, Item.LUCK_INCENSE, Item.CLEANSE_TAG, Item.EVERSTONE, Item.LUCKY_EGG, Item.POWER_BRACER,
	Item.POWER_BELT, Item.POWER_LENS, Item.POWER_BAND, Item.POWER_ANKLET, Item.POWER_WEIGHT,
]
const BREAKER_TEXTS: Dictionary = {Ability.TURBOBLAZE: 0x1F9, Ability.TERAVOLT: 0x1F6, Ability.MOLD_BREAKER: 0x1BA}
const SCREENS: Array[int] = [REFLECT, LIGHT_SCREEN, SAFEGUARD, MIST]

static var rules: Dictionary = {
	Ability.INNER_FOCUS: {ON_CHECK_FLINCH: _fails}, Ability.BATTLE_ARMOR: {ON_CHECK_CRITICAL: _fails}, Ability.SHELL_ARMOR: {ON_CHECK_CRITICAL: _fails},
	Ability.HYPER_CUTTER: _no_drop(ATTACK_STAGE, 0xC9), Ability.KEEN_EYE: _no_drop(ACCURACY_STAGE, 0xCF), Ability.BIG_PECKS: _no_drop(DEFENSE_STAGE, 0xCC),
	Ability.CLEAR_BODY: _no_drop(0, 0xC6), Ability.WHITE_SMOKE: _no_drop(0, 0xC6),
	Ability.LIMBER: _no_ailment(PARALYSIS), Ability.MAGMA_ARMOR: _no_ailment(FREEZE), Ability.IMMUNITY: _no_ailment(POISON),
	Ability.WATER_VEIL: _no_ailment(BURN), Ability.INSOMNIA: _sleepless(), Ability.VITAL_SPIRIT: _sleepless(), Ability.OWN_TEMPO: _no_confusion(),
	Ability.OBLIVIOUS: _no_attraction(),
	Ability.LEAF_GUARD: {ON_MOVE_CONDITION_CHECK_FAIL: _leaf_guard, ON_ADD_CONDITION_FAILED: _guard_says, ON_CHECK_SLEEP_PREVENTED: _leaf_guard_sleep},
	Ability.SHIELD_DUST: {
		ON_CHECK_MOVE_ADD_CONDITION: _shield_dust, ON_STAT_CHANGE_CHANCE: _shield_dust_stats, ON_CHECK_FLINCH: _fails, ON_DAMAGE_REACTION_PRE: _shield_dust_blocks,
		ON_DAMAGE_END_1: _shield_dust_quiet,
	},
	Ability.STURDY: {ON_CHECK_OHKO_HIT: _sturdy, ON_CHECK_ENDURE: _sturdy_endures, ON_ENDURE_USED: _sturdy_says},
	Ability.WATER_ABSORB: {ON_CHECK_NO_EFFECT_3: _drinks.bind(Type.WATER)}, Ability.VOLT_ABSORB: {ON_CHECK_NO_EFFECT_3: _drinks.bind(Type.ELECTRIC)},
	Ability.DRY_SKIN: {ON_CHECK_WEATHER_DAMAGE: _dry_skin, ON_MOVE_POWER: _dry_skin_burns, ON_CHECK_NO_EFFECT_3: _drinks.bind(Type.WATER)},
	Ability.MOTOR_DRIVE: {ON_CHECK_NO_EFFECT_3: _feeds_on.bind(Type.ELECTRIC, SPEED_STAGE)},
	Ability.SAP_SIPPER: {ON_CHECK_NO_EFFECT_3: _feeds_on.bind(Type.GRASS, ATTACK_STAGE)},
	Ability.STORM_DRAIN: {
		ON_BAIT_MOVE_TARGET: _draws.bind(Type.WATER), ON_MOVE_EXECUTE_START: _drew, ON_CHECK_NO_EFFECT_3: _feeds_on.bind(Type.WATER, SP_ATTACK_STAGE),
	},
	Ability.LIGHTNINGROD: {
		ON_BAIT_MOVE_TARGET: _draws.bind(Type.ELECTRIC), ON_MOVE_EXECUTE_START: _drew, ON_CHECK_NO_EFFECT_3: _feeds_on.bind(Type.ELECTRIC, SP_ATTACK_STAGE),
	},
	Ability.FLASH_FIRE: {ON_CHECK_NO_EFFECT_3: _flash_fire, ON_ATTACK_POWER: _flash_fire_power, ON_CHANGE_ABILITY_BEFORE: _flash_fire_out},
	Ability.SOUNDPROOF: {ON_CHECK_NO_EFFECT_3: _soundproof}, Ability.WONDER_GUARD: {ON_CHECK_NO_EFFECT_3: _wonder_guard},
	Ability.TELEPATHY: {ON_CHECK_NO_EFFECT_3: _telepathy},
	Ability.LEVITATE: {ON_CHECK_FLOATING: _levitate, ON_FLOATING_IMMUNE: _levitate_says, ON_TURN_CHECK_BEGIN: _levitate_forgets},
	Ability.TRUANT: {ON_CHECK_MOVE_FAIL: _truant, ON_CHANGE_ABILITY_AFTER: _truant_begins, ON_MOVE_EXECUTE_FAIL: _truant_says, ON_ACTION_END: _truant_passed},
	Ability.DAMP: {
		ON_CHECK_MOVE_FAIL_LATE: _damp, ON_MOVE_EXECUTE_FAIL: _damp_says, ON_MOVE_SEQUENCE_START: _damp_on, ON_MOVE_SEQUENCE_END: _stops_silencing,
		ON_GASTRO_ACID_CONFIRMED: _stops_silencing_own,
	},
	Ability.MOLD_BREAKER: _breaker(), Ability.TURBOBLAZE: _breaker(), Ability.TERAVOLT: _breaker(),
	Ability.INFILTRATOR: {ON_MOVE_SEQUENCE_START: _infiltrator, ON_MOVE_SEQUENCE_END: _stops_silencing_own},
	Ability.UNNERVE: {ON_MEMBER_IN: _unnerve_enters, ON_ROTATION_IN: _unnerve, ON_MEMBER_IN_PREVIOUS: _unnerve},
	Ability.KLUTZ: {
		ON_MEMBER_IN_PREVIOUS: _klutz, ON_ROTATION_IN: _klutz, ON_CHANGE_ABILITY_AFTER: _klutz_gained, ON_CHANGE_ABILITY_BEFORE: _stops_silencing_own,
		ON_GASTRO_ACID_CONFIRMED: _klutz_lost, ON_CHECK_MOVE_FAIL_LATE: _klutz_fails, ON_MOVE_EXECUTE_FAIL: _klutz_says,
	},
	Ability.STICKY_HOLD: {ON_CHECK_NO_EFFECT_3: _sticky_trick, ON_CHECK_ITEM_SET: _sticky_hold, ON_ITEM_SET_FAILED: _sticky_says},
	Ability.SUCTION_CUPS: {ON_CHECK_FORCE_SWITCH_BLOCKED: _suction_cups},
	Ability.LIQUID_OOZE: {ON_CALCULATION_DRAIN_END: _liquid_ooze, ON_BEFORE_FAINT: _ooze_stays}, Ability.MAGIC_GUARD: {ON_CHECK_SIMPLE_DAMAGE_ENABLED: _magic_guard},
	Ability.SHADOW_TAG: {ON_CHECK_ESCAPE_BLOCKED: _shadow_tag}, Ability.ARENA_TRAP: {ON_CHECK_ESCAPE_BLOCKED: _arena_trap},
	Ability.MAGNET_PULL: {ON_CHECK_ESCAPE_BLOCKED: _magnet_pull}, Ability.RUN_AWAY: {ON_CHECK_SURE_ESCAPE: _run_away, ON_ESCAPE_MESSAGE: _run_away_says},
	Ability.MAGIC_BOUNCE: {ON_CHECK_MOVE_FAIL_LATE: bounces_side_move, ON_CHECK_NO_EFFECT_3: bounces_move, ON_REFLECT_MOVE: _magic_bounce_says},
}


static func _fails(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon:
		e.claim(&"fail")


static func _no_drop(stat: int, text: int) -> Dictionary: ## [param stat] 0 for all of them.
	return {ON_CHECK_STAT_CHANGE: _keeps_stat.bind(stat), ON_STAT_CHANGE_FAILED: _kept_stat.bind(text)}


static func _keeps_stat(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, stat: int) -> void:
	if e.mon == mon and e.attacker != mon and stat in [0, e.stat] and e.amount < 0:
		hook.work[0] = int(e.claim(&"fail"))


static func _kept_stat(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, text: int) -> void:
	if e.mon != mon or hook.work[0] == 0:
		return
	if e.serial == 0 or hook.work[1] != e.serial:
		b.announce([b.SET, text, mon], mon)
		hook.work[1] = e.serial
	hook.work[0] = 0


static func _no_ailment(condition: int) -> Dictionary:
	return {
		ON_MOVE_CONDITION_CHECK_FAIL: _guards.bind([condition]), ON_ADD_CONDITION_FAILED: _guard_says, ON_CHANGE_ABILITY_AFTER: _cures_own.bind(condition),
		ON_MEMBER_IN: _cures_own.bind(condition), ON_ACTION_END: _cures.bind(condition),
	}


static func _sleepless() -> Dictionary:
	var out: Dictionary = _no_ailment(SLEEP)
	out[ON_MOVE_CONDITION_CHECK_FAIL] = _guards.bind([SLEEP, YAWN])
	out[ON_CHECK_SLEEP_PREVENTED] = _never_sleeps
	return out


static func _no_confusion() -> Dictionary:
	var out: Dictionary = _no_ailment(CONFUSION)
	out[ON_ADD_CONDITION_FAILED] = _guard_says.bind(0x165)
	out.erase(ON_MEMBER_IN)
	return out


static func _no_attraction() -> Dictionary:
	var out: Dictionary = _no_ailment(ATTRACT)
	out[ON_CHECK_NO_EFFECT_3] = _captivate
	out.erase(ON_MEMBER_IN)
	return out


static func _guards(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, conditions: Array) -> void:
	hook.work[0] = int(e.defender == mon and e.condition in conditions and e.claim(&"fail"))


static func _guard_says(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, text: int = DOES_NOT_AFFECT) -> void:
	if e.defender == mon and hook.work[0] == 1:
		b.announce([b.SET, text, mon], mon)
		hook.work[0] = 0


static func _cures_own(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, condition: int) -> void:
	if e.mon == mon:
		_cures(b, e, mon, hook, condition)


static func _cures(b: Gen5Battle, _e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, condition: int) -> void:
	if b.mons[mon].has(condition):
		b.pop(mon, true)
		b.cure([mon], condition)
		b.pop(mon, false)


static func _never_sleeps(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		e.claim(&"fail")


static func _leaf_guard(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.defender == mon and b.weather_now() == SUN and (e.condition < b.AILMENTS or e.condition == YAWN):
		hook.work[0] = int(e.claim(&"fail"))


static func _leaf_guard_sleep(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.weather_now() == SUN:
		e.claim(&"fail")


static func _says_no_effect(b: Gen5Battle, e: Gen5BattleEvent, mon: int, text: int = DOES_NOT_AFFECT) -> void:
	if e.claim(&"no_effect"):
		b.announce([b.SET, text, mon], mon)


static func _captivate(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.move == Move.CAPTIVATE:
		_says_no_effect(b, e, mon)


static func _shield_dust(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.attacker != mon and e.condition != BIND:
		e.claim(&"fail")


static func _shield_dust_stats(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.attacker != mon:
		e.claim(&"fail")


static func _shield_dust_blocks(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon:
		e.blocked = 1


static func _shield_dust_quiet(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.targets == [mon]:
		e.blocked = 1


static func _sturdy(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.claim(&"fail"):
		b.announce([b.SET, DOES_NOT_AFFECT, mon], mon)


static func _sturdy_endures(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.defender == mon:
		hook.work[0] = int(b.mons[mon].is_full() and e.claim(&"endure", 4))


static func _sturdy_says(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and hook.work[0] != 0:
		b.announce([b.SET, 0x202, mon], mon)
		hook.work[0] = 0


static func _takes_in(e: Gen5BattleEvent, mon: int, type: int) -> bool:
	return e.defender == mon and e.attacker != mon and e.type == type and e.claim(&"no_effect")


static func _drinks(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, type: int) -> void:
	if not _takes_in(e, mon, type):
		return
	var own: Gen5Battler = b.mons[mon]
	if own.is_full():
		b.announce([b.SET, DOES_NOT_AFFECT, mon], mon)
	else:
		b.heal(mon, own.part_of_hp(4), [b.SET, 0x183, mon], mon)
	e.flag = 1


static func _feeds_on(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, type: int, stat: int) -> void:
	if not _takes_in(e, mon, type):
		return
	if b.mons[mon].can_change(stat, 1):
		b.change_stat(mon, [mon], stat, 1, {"popup": mon, "shows": true})
	else:
		b.announce([b.SET, DOES_NOT_AFFECT, mon], mon)


static func _dry_skin(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		return
	if e.weather == SUN:
		b.pop(mon, true)
		b.hurt(mon, b.mons[mon].part_of_hp(8))
		b.pop(mon, false)
	elif e.weather == RAIN:
		b.heal(mon, b.mons[mon].part_of_hp(8), [], mon)


static func _dry_skin_burns(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.type == Type.FIRE:
		e.scale(0x1400)


static func _draws(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, type: int) -> void:
	hook.work[0] = int(draws_to(b, e, mon, type))


static func draws_to(b: Gen5Battle, e: Gen5BattleEvent, mon: int, type: int) -> bool: ## Whether a move now goes to [param mon] instead.
	if e.attacker == mon or e.type != type or b.is_beyond(b.mons[e.attacker], b.mons[mon], e.move) or b.lists.has(&"pledges", e.move):
		return false
	var was: int = e.defender
	return e.claim(&"defender", mon) and was != mon


static func _drew(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if hook.work[0] != 0:
		if mon in e.targets:
			b.announce([b.SET, 0x1C0, mon], mon)
		hook.work[0] = 0


static func _flash_fire(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if not _takes_in(e, mon, Type.FIRE):
		return
	b.pop(mon, true)
	if b.mons[mon].has_flag(STAYS_FLASH_FIRE):
		b.announce([b.SET, DOES_NOT_AFFECT, mon])
	else:
		b.announce([b.SET, 0x1AB, mon])
		b.flag_stay(mon, STAYS_FLASH_FIRE)
	b.pop(mon, false)


static func _flash_fire_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[mon].has_flag(STAYS_FLASH_FIRE) and e.type == Type.FIRE:
		e.scale(X1_5)


static func _flash_fire_out(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.mons[mon].has_flag(STAYS_FLASH_FIRE):
		b.flag_stay(mon, STAYS_FLASH_FIRE, false)


static func _soundproof(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and b.has_move_flag(e.move, SOUND):
		_says_no_effect(b, e, mon)


static func _wonder_guard(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.attacker != mon and b.move(e.move).power != 0 and e.move != Move.STRUGGLE and e.effectiveness <= NORMAL_DAMAGE:
		_says_no_effect(b, e, mon)


static func _telepathy(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.attacker != mon and b.are_allies(mon, e.attacker) and b.move(e.move).power != 0:
		_says_no_effect(b, e, mon, 0x1D5)


static func _levitate(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.flag == 0:
		e.flag = 1
		hook.work[0] = 1


static func _levitate_says(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and hook.work[0] != 0:
		b.announce([b.SET, DOES_NOT_AFFECT, mon], mon)
		hook.work[0] = 0


static func _levitate_forgets(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		hook.work[0] = 0


static func _truant(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void: ## [member Gen5BattleHook.work]: whether it loafs next, whether it does.
	if e.mon != mon:
		return
	if hook.work[0] != 0:
		hook.work[1] = int(e.claim(&"cause", Gen5BattleMoves.SAID))
		hook.work[0] = 0
	else:
		hook.work[0] = 1


static func _truant_begins(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.mons[mon].has_turn_flag(TURN_BEGUN):
		hook.work[0] = 1


static func _truant_says(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and hook.work[1] != 0:
		b.announce([b.SET, 0x1BD, mon], mon)
		hook.work[1] = 0


static func _truant_passed(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.action == Gen5BattleOrder.ACT_SKIP:
		hook.work[0] = 0


static func _damp(_b: Gen5Battle, e: Gen5BattleEvent, _mon: int, hook: Gen5BattleHook) -> void:
	hook.work[0] = 0
	if e.move in [Move.EXPLOSION, Move.SELFDESTRUCT] and e.cause == 0:
		hook.work[0] = int(e.claim(&"cause", Gen5BattleMoves.SAID))
		hook.work[1] = e.move


static func _damp_says(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if hook.work[0] != 0:
		b.announce([b.SET, 0x389, e.mon, hook.work[1]], mon)
		hook.work[0] = 0


static func _damp_on(b: Gen5Battle, _e: Gen5BattleEvent, _mon: int, hook: Gen5BattleHook) -> void:
	b.silence_with(hook, _silences_aftermath)


static func _silences_aftermath(_b: Gen5Battle, _own: Gen5BattleHook, other: Gen5BattleHook, _moment: int) -> bool:
	return other.factor == OF_ABILITY and other.id == Ability.AFTERMATH


static func _stops_silencing(b: Gen5Battle, _e: Gen5BattleEvent, _mon: int, hook: Gen5BattleHook) -> void:
	b.stop_silencing(hook)


static func _stops_silencing_own(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.stop_silencing(hook)


static func _breaker() -> Dictionary:
	return {
		ON_MEMBER_IN: _breaker_enters, ON_CHANGE_ABILITY_AFTER: _breaker_enters, ON_MOVE_SEQUENCE_START: _breaks, ON_MOVE_SEQUENCE_END: _stops_silencing_own,
		ON_GASTRO_ACID_CONFIRMED: _stops_silencing_own,
	}


static func _breaker_enters(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.announce([b.SET, BREAKER_TEXTS[hook.id], mon], mon)


static func _breaks(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.silence_with(hook, _silences_abilities)


static func _silences_abilities(b: Gen5Battle, _own: Gen5BattleHook, other: Gen5BattleHook, _moment: int) -> bool:
	return other.factor == OF_ABILITY and b.lists.has(&"mold_breaker", other.id)


static func _infiltrator(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.silence_with(hook, _silences_screens)


static func _silences_screens(b: Gen5Battle, own: Gen5BattleHook, other: Gen5BattleHook, _moment: int) -> bool:
	return other.factor == OF_SIDE and other.mon != b.side_of(own.mon) and other.id in SCREENS


static func _unnerve_enters(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		_unnerve(b, e, mon, hook)


static func _unnerve(b: Gen5Battle, _e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if hook.work[0] == 0:
		b.announce([b.STD, 0xB0, 1 - b.side_of(mon)], mon)
		b.silence_with(hook, _silences_berries)
		hook.work[0] = 1


static func _silences_berries(b: Gen5Battle, own: Gen5BattleHook, other: Gen5BattleHook, _moment: int) -> bool:
	return other.factor == OF_ITEM and not b.are_allies(other.mon, own.mon) and b.is_berry(other.id)


static func _klutz(b: Gen5Battle, _e: Gen5BattleEvent, _mon: int, hook: Gen5BattleHook) -> void:
	if hook.work[0] == 0:
		b.silence_with(hook, _silences_item)
		hook.work[0] = 1


static func _silences_item(b: Gen5Battle, own: Gen5BattleHook, other: Gen5BattleHook, _moment: int) -> bool:
	return other.factor == OF_ITEM and other.mon == own.mon and not b.mons[own.mon].has(GASTRO_ACID) and other.id not in KLUTZ_ITEMS


static func _klutz_gained(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		_klutz(b, e, mon, hook)


static func _klutz_lost(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.mons[mon].item != 0:
		b.check_item(mon, b.REACT_ANY)


static func _klutz_fails(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		hook.work[2] = int(e.move == Move.NATURAL_GIFT and e.claim(&"cause", Gen5BattleMoves.SAID))


static func _klutz_says(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and hook.work[2] != 0:
		b.announce([b.SET, 0x389, mon, e.move], mon)
		hook.work[2] = 0


static func _sticky_trick(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.move in [Move.TRICK, Move.SWITCHEROO]:
		_says_no_effect(b, e, mon)


static func _sticky_hold(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.item == 0:
		hook.work[0] = int(e.claim(&"fail"))


static func _sticky_says(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and hook.work[0] != 0:
		b.announce([b.SET, 0x1ED, mon], mon)
		hook.work[0] = 0


static func _suction_cups(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.claim(&"fail"):
		b.announce([b.SET, 0x1C6, mon], mon)


static func _liquid_ooze(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender != mon:
		return
	var amount: int = e.amount
	e.amount = 0
	if amount != 0:
		b.hurt(e.attacker, amount, [b.SET, 0x1C9, e.attacker], mon)


static func _ooze_stays(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void: ## Though who had it has fainted.
	if e.mon == mon:
		hook.factor = OF_NOTHING


static func _magic_guard(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon:
		e.flag = 0


static func _near_foes(b: Gen5Battle, mon: int) -> Array[int]:
	return b.standing(b.NEAR_FOES, b.place_of(mon))


static func _shadow_tag(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if not b.are_allies(e.mon, mon) and not _near_foes(b, mon).any(func(foe: int) -> bool: return b.mons[foe].active_ability() == Ability.SHADOW_TAG):
		e.claim(&"fail")


static func _arena_trap(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if not b.are_allies(e.mon, mon) and _near_foes(b, mon).any(func(foe: int) -> bool: return not b.is_floating(b.mons[foe], true)):
		e.claim(&"fail")


static func _magnet_pull(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if not b.are_allies(e.mon, mon) and _near_foes(b, mon).any(func(foe: int) -> bool: return b.mons[foe].is_type(Type.STEEL)):
		e.claim(&"fail")


static func _run_away(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if b.are_allies(e.mon, mon):
		e.flag = 1


static func _run_away_says(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if b.are_allies(e.mon, mon) and e.claim(&"flag"):
		b.pop(mon, true)
		b.say_with_sound([b.STD, 0x48], RAN_AWAY_SOUND)
		b.pop(mon, false)


static func bounces_side_move(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if b.are_allies(e.mon, mon) or b.move(e.move).quality != SIDE_MOVE or not b.has_move_flag(e.move, REFLECTABLE):
		return
	if e.claim(&"cause", b.SAID_TOO):
		b.send_back(mon, e.mon)


static func bounces_move(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender != mon or e.reflected != 0 or b.mons[mon].is_hidden() or not b.has_move_flag(e.move, REFLECTABLE):
		return
	if e.claim(&"no_effect"):
		b.send_back(mon, e.attacker)
		e.flag = 1


static func says_bounced(b: Gen5Battle, e: Gen5BattleEvent, mon: int) -> void:
	if e.mon == mon and not b.mons[mon].is_hidden():
		b.announce([b.SET, 0x2FC, mon, e.move])


static func _magic_bounce_says(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.claim(&"flag"):
		b.pop(mon, true)
		says_bounced(b, e, mon)
		b.pop(mon, false)
