class_name Gen5MoveEffects
extends Gen5BattleIds

## The moves that do something of their own to whoever they hit or to their user: ailments, stats, HP, PP,
## types and abilities (`hand_waza.c`). [Gen5MoveGoods] has those that move items about.

const BIND_TEXTS: Dictionary = {
	Move.WRAP: 0x32A, Move.BIND: 0x323, Move.FIRE_SPIN: 0x33B, Move.CLAMP: 0x331, Move.SAND_TOMB: 0x341, Move.MAGMA_STORM: 0x33E, Move.WHIRLPOOL: 0x338,
}
const ACUPRESSURE_STATS: Array[int] = [ATTACK_STAGE, DEFENSE_STAGE, SPEED_STAGE, SP_ATTACK_STAGE, SP_DEFENSE_STAGE, ACCURACY_STAGE, EVASION_STAGE]
const EVERY_STAGE: Array[int] = [ATTACK_STAGE, DEFENSE_STAGE, SP_ATTACK_STAGE, SP_DEFENSE_STAGE, SPEED_STAGE, ACCURACY_STAGE, EVASION_STAGE]
const SMASHED: Array[Array] = [[DEFENSE_STAGE, -1], [SP_DEFENSE_STAGE, -1], [ATTACK_STAGE, 2], [SP_ATTACK_STAGE, 2], [SPEED_STAGE, 2]]
const STORED: int = 0 ## The counter of Stockpile, then those of the stages it gave.
const STORED_STAGES: Array[Array] = [[DEFENSE_STAGE, 1], [SP_DEFENSE_STAGE, 2]]
const MOST_STORED: int = 3
const LIGHTER_BY: int = 1000
const CHATOT: int = 441
const MELOETTA: int = 648
const UNLIFTED: Array[int] = [50, 51] ## Diglett and Dugtrio, whom Telekinesis leaves on the ground.
const CIRCLE_THROW_EFFECT: int = 0x28B
const DRAGON_TAIL_EFFECT: int = 0x28C

static var rules: Dictionary = _made()


static func _made() -> Dictionary:
	var out: Dictionary = _on_uncategorized()
	out.merge({
		Move.JUMP_KICK: {ON_MOVE_EXECUTE_NO_EFFECT: _crash}, Move.HI_JUMP_KICK: {ON_MOVE_EXECUTE_NO_EFFECT: _crash},
		Move.CURSE: {ON_GET_MOVE_PARAM: _curse_aims, ON_UNCATEGORIZED_MOVE: _curse},
		Move.WORRY_SEED: {ON_CHECK_NO_EFFECT_2: _worry_seed_fails, ON_UNCATEGORIZED_MOVE: _worry_seed},
		Move.DREAM_EATER: {ON_CHECK_NO_EFFECT_2: _only_asleep},
		Move.NIGHTMARE: {ON_CHECK_NO_EFFECT_2: _only_asleep}, Move.CAPTIVATE: {ON_CHECK_NO_EFFECT_2: _only_other_gender},
		Move.ATTRACT: {ON_CHECK_NO_EFFECT_2: _only_other_gender}, Move.TRI_ATTACK: {ON_CHECK_MOVE_ADD_CONDITION: _tri_attack},
		Move.SECRET_POWER: {ON_MOVE_EXECUTE_START: _secret_power_shows, ON_DAMAGE_END_2: _secret_power}, Move.CHATTER: {ON_CHECK_MOVE_ADD_CONDITION: _chatter},
		Move.LEECH_SEED: {ON_MOVE_CONDITION_CONTINUE: _leech_seed}, Move.PAY_DAY: {ON_DAMAGE_DETERMINE: _pay_day}, Move.RAPID_SPIN: {ON_AFTER_DAMAGE: _rapid_spin},
		Move.REST: {ON_CHECK_MOVE_FAIL_LATE: _rest_fails, ON_UNCATEGORIZED_MOVE: _rest},
		Move.MAGNET_RISE: {ON_CHECK_MOVE_FAIL_LATE: _magnet_rise_fails, ON_UNCATEGORIZED_MOVE: _magnet_rise},
		Move.MINIMIZE: {ON_MOVE_EXECUTE_START: _flags_itself.bind(STAYS_MINIMIZED)}, Move.DEFENSE_CURL: {ON_MOVE_EXECUTE_START: _flags_itself.bind(STAYS_CURLED)},
		Move.ROOST: {ON_MOVE_EXECUTE_EFFECTIVE: _roost}, Move.CLEAR_SMOG: {ON_DAMAGE_REACTION: _clear_smog}, Move.RELIC_SONG: {ON_DAMAGE_END_4: _relic_song},
		Move.CIRCLE_THROW: {ON_DAMAGE_END_2: _throws_out.bind(CIRCLE_THROW_EFFECT)}, Move.DRAGON_TAIL: {ON_DAMAGE_END_2: _throws_out.bind(DRAGON_TAIL_EFFECT)},
		Move.SMACK_DOWN: Gen5MovePowers.finds(STAYS_FLYING).merged({ON_DAMAGE_END_2: _smack_down}), Move.AUTOTOMIZE: {ON_MOVE_STAT_CHANGE_APPLIED: _autotomize},
		Move.FLAME_BURST: {ON_DAMAGE_REACTION: _flame_burst}, Move.SYNCHRONOISE: {ON_CHECK_NO_EFFECT_2: _synchronoise},
		Move.TELEKINESIS: {ON_CHECK_NO_EFFECT_3: _telekinesis_fails, ON_DECIDE_SPECIAL_MOVE_CONDITION: _telekinesis},
		Move.FORESIGHT: {ON_MOVE_CONDITION_CONTINUE: _sees_through.bind(Type.GHOST)}, Move.ODOR_SLEUTH: {ON_MOVE_CONDITION_CONTINUE: _sees_through.bind(Type.GHOST)},
		Move.MIRACLE_EYE: {ON_MOVE_CONDITION_CONTINUE: _sees_through.bind(Type.DARK)},
		Move.STOCKPILE: {ON_CHECK_MOVE_FAIL_LATE: _store_full, ON_UNCATEGORIZED_MOVE: _stockpile},
		Move.SPIT_UP: {ON_CHECK_MOVE_FAIL_LATE: _nothing_stored, ON_MOVE_BASE_POWER: _spit_up, ON_MOVE_EXECUTE_END: _spends_store},
		Move.SWALLOW: {ON_CHECK_MOVE_FAIL_LATE: _nothing_stored, ON_CALCULATION_MOVE_HEAL: _swallow, ON_MOVE_EXECUTE_END: _spends_store},
	})
	for move: int in BIND_TEXTS:
		out[move] = {ON_CHECK_MOVE_ADD_CONDITION: _binds, ON_ADD_MOVE_CONDITION_STRING: _binds_says}
	(out[Move.WHIRLPOOL] as Dictionary).merge(Gen5MovePowers.finds(STAYS_DIVING, ON_CALCULATION_DAMAGE))
	for move: int in [Move.MORNING_SUN, Move.MOONLIGHT, Move.SYNTHESIS]:
		out[move] = {ON_CALCULATION_MOVE_HEAL: _morning_sun}
	for move: int in [Move.ANCIENT_POWER, Move.OMINOUS_WIND, Move.SILVER_WIND]:
		out[move] = {ON_MOVE_STAT_CHANGE_VALUE: _every_stat}
	return out


static func _on_uncategorized() -> Dictionary: ## Those with that one answer.
	var answers: Dictionary = {
		Move.CONVERSION: _conversion, Move.CONVERSION_2: _conversion_2, Move.MIMIC: _mimic, Move.SKETCH: _sketch, Move.REFRESH: _refresh, Move.SPIDER_WEB: _holds,
		Move.MEAN_LOOK: _holds, Move.BLOCK: _holds, Move.SPLASH: _splash, Move.FOCUS_ENERGY: _focus_energy, Move.AQUA_RING: _aqua_ring,
		Move.PSYCHO_SHIFT: _psycho_shift, Move.PAIN_SPLIT: _pain_split, Move.BELLY_DRUM: _belly_drum, Move.ACUPRESSURE: _acupressure, Move.ENCORE: _encore,
		Move.TAUNT: _taunt, Move.TORMENT: _torment, Move.DISABLE: _disable, Move.MEMENTO: _memento, Move.SPITE: _spite, Move.PSYCH_UP: _psych_up,
		Move.HEART_SWAP: _swaps_stages.bind(EVERY_STAGE, 0x2A1), Move.POWER_SWAP: _swaps_stages.bind([ATTACK_STAGE, SP_ATTACK_STAGE], 0x2A4),
		Move.GUARD_SWAP: _swaps_stages.bind([DEFENSE_STAGE, SP_DEFENSE_STAGE], 0x2A7), Move.POWER_TRICK: _power_trick,
		Move.POWER_SPLIT: _splits.bind(ATTACK, SP_ATTACK, 0x448), Move.GUARD_SPLIT: _splits.bind(DEFENSE, SP_DEFENSE, 0x44B), Move.LOCK_ON: _lock_on,
		Move.MIND_READER: _lock_on, Move.TRANSFORM: _transform, Move.GASTRO_ACID: _gastro_acid, Move.ROLE_PLAY: _role_play, Move.SOAK: _soak,
		Move.SIMPLE_BEAM: _simple_beam, Move.ENTRAINMENT: _entrainment, Move.SHELL_SMASH: _shell_smash, Move.REFLECT_TYPE: _reflect_type,
	}
	var out: Dictionary = {}
	for move: int in answers:
		out[move] = {ON_UNCATEGORIZED_MOVE: answers[move]}
	return out


static func _conversion(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var own: Gen5Battler = b.mons[mon]
	var types: Array[int] = []
	for slot: Gen5Battler.Slot in own.slots.slice(0, own.move_count):
		if slot.id != hook.id and not own.is_type(b.move(slot.id).type):
			types.append(b.move(slot.id).type)
	if not types.is_empty():
		var type: int = types[b.roll(types.size())]
		b.change_type(mon, [type, type])


static func _conversion_2(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon or b.mons[e.targets[0]].last_type >= Type.NONE:
		return
	var against: int = b.mons[e.targets[0]].last_type
	var types: Array = range(Type.NONE).filter(func(type: int) -> bool: return b.chart(against, type) in [IMMUNE, HALF] and not b.mons[mon].is_type(type))
	if not types.is_empty():
		var type: int = types[b.roll(types.size())]
		b.change_type(mon, [type, type])


static func _crash(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.hurt(mon, b.mons[mon].part_of_hp(2), [b.SET, 0x386, mon])


static func _mimic(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker != mon or b.mons[mon].transformed:
		return
	var move: int = b.mons[e.targets[0]].last_used
	if not b.lists.has(&"mimic", move) and not b.mons[mon].knows(move):
		_learns(b, mon, hook, move, false)


static func _sketch(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker != mon or b.mons[mon].transformed:
		return
	var move: int = b.mons[e.targets[0]].last_used
	if move not in [Move.NONE, Move.SKETCH, Move.STRUGGLE, Move.CHATTER] and not b.mons[mon].knows(move):
		_learns(b, mon, hook, move, true)


static func _learns(b: Gen5Battle, mon: int, hook: Gen5BattleHook, move: int, for_good: bool) -> void:
	var slot: int = b.mons[mon].slot_of(hook.id)
	if slot != NO_SLOT:
		b.learn_for_now(mon, slot, move, 0, for_good)
		b.announce([b.SET, 0x2B0, mon, move])


static func _refresh(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[mon].status() in [POISON, PARALYSIS, BURN]:
		b.cure([mon], b.mons[mon].status())


static func _holds(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and not b.mons[e.targets[0]].has(MEAN_LOOK):
		b.afflict(mon, e.targets[0], MEAN_LOOK, Gen5Condition.with_mon(mon), {}, [b.SET, 0x368, e.targets[0]])


static func _splash(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.announce([b.STD, 0x66])


static func _curse_aims(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		e.target_type = TO_SELECTED if b.mons[mon].is_type(Type.GHOST) else TO_USER


static func _curse(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var own: Gen5Battler = b.mons[mon]
	var is_ghost: bool = own.is_type(Type.GHOST)
	if not is_ghost:
		b.change_stat(mon, [mon], SPEED_STAGE, -1)
		b.change_stat(mon, [mon], ATTACK_STAGE, 1)
		b.change_stat(mon, [mon], DEFENSE_STAGE, 1)
	elif own.hp > 0 and e.targets[0] != NOBODY:
		if b.afflict(mon, e.targets[0], CURSE, Gen5Condition.permanent(), {}, [b.SET, 0x428, mon, e.targets[0]]):
			b.change_hp({mon: -own.part_of_hp(2)})
	b.frame.anim_index = int(is_ghost)


static func _worry_seed_fails(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[e.defender].active_ability() in [Ability.TRUANT, Ability.INSOMNIA]:
		e.claim(&"no_effect")


static func _worry_seed(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.set_ability(e.targets[0], Ability.INSOMNIA, [b.SET, 0x195, e.targets[0], Ability.INSOMNIA])


static func _only_asleep(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and not b.mons[e.defender].has(SLEEP):
		e.claim(&"no_effect")


static func _only_other_gender(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and not b.can_attract(b.mons[mon], b.mons[e.defender]):
		e.claim(&"no_effect")


static func _may_afflict(b: Gen5Battle, e: Gen5BattleEvent, condition: int, chance: int) -> void:
	e.condition = condition
	e.claim(&"param", b.usual_condition(condition, e.attacker))
	e.chance = chance


static func _tri_attack(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		_may_afflict(b, e, [PARALYSIS, BURN, FREEZE][b.roll(3)], 20)


static func _secret_power_of(terrain: int) -> Array: ## Which animation, then an ailment, a stat it lowers, or neither for a flinch.
	match terrain:
		1, 2, 3, 8, 15, 17:
			return [1, HEALTHY, ACCURACY_STAGE]
		10, 19:
			return [6, HEALTHY, 0]
		0, 5:
			return [7, SLEEP, 0]
		6, 11, 12:
			return [5, HEALTHY, ATTACK_STAGE]
		9:
			return [2, HEALTHY, SPEED_STAGE]
		7, 13:
			return [3 if terrain == 7 else 4, FREEZE, 0]
	return [0, PARALYSIS, 0]


static func _secret_power_shows(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.frame.anim_index = _secret_power_of(b.terrain)[0]


static func _secret_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon or e.blocked != 0 or b.roll(100) >= 30:
		return
	var does: Array = _secret_power_of(b.terrain)
	if does[1] != HEALTHY:
		b.afflict(mon, e.targets[0], does[1], b.usual_condition(does[1], mon))
	elif does[2] != 0:
		b.change_stat(mon, [e.targets[0]], does[2], -1)
	else:
		b.flinch(e.targets[0], b.AT_ONCE)


static func _chatter(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	var loudness: int = int(b.setup.get("chatter", 0)) if e.attacker == mon and mon < PARTY_SIZE else 0
	if loudness != 0 and b.mons[mon].species == CHATOT:
		_may_afflict(b, e, CONFUSION, 30 if loudness > 2 else 10)


static func _binds(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"param", Gen5Condition.with_param(e.param, hook.id))


static func _binds_says(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.condition == BIND:
		e.text = [b.SET, BIND_TEXTS[hook.id], e.defender, mon]


static func _focus_energy(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and not b.mons[mon].has_flag(STAYS_FOCUSED):
		b.flag_stay(mon, STAYS_FOCUSED)
		b.announce([b.SET, 0x411, mon])


static func _leech_seed(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.param = Gen5Condition.permanent(0, b.place_of(mon))


static func _pay_day(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.type <= TRAINER:
		b.bonus_money += b.mons[mon].level * 5
		b.announce([b.STD, 0x7A])


static func _aqua_ring(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and not b.mons[mon].has(AQUA_RING):
		b.afflict(mon, mon, AQUA_RING, Gen5Condition.permanent(), {}, [b.SET, 0x259, mon])


static func _psycho_shift(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	var status: int = b.mons[mon].status() if e.attacker == mon else HEALTHY
	if status == HEALTHY or b.mons[e.targets[0]].status() != HEALTHY:
		return
	var worsens: bool = status == POISON and Gen5Condition.is_toxic(b.mons[mon].conditions[POISON])
	if b.afflict(mon, e.targets[0], status, Gen5Condition.toxic() if worsens else b.usual_condition(status, mon), {"shows": true}):
		b.cure([mon], status)
	e.claim(&"flag", 0)


static func _pain_split(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var own: Gen5Battler = b.mons[mon]
	var target: Gen5Battler = b.mons[e.targets[0]]
	var each: int = (own.hp + target.hp) / 2
	b.change_hp({mon: each - own.hp, target.id: each - target.hp}, true, false)
	b.announce([b.STD, 0x71])
	b.check_item(mon, b.REACT_HP)
	b.check_item(target.id, b.REACT_HP)


static func _belly_drum(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var own: Gen5Battler = b.mons[mon]
	var room: int = 2 * NEUTRAL - own.stages[ATTACK_STAGE]
	if own.hp > own.part_of_hp(2) and room != 0:
		b.change_hp({mon: -own.part_of_hp(2)}, true, false)
		b.change_stat(mon, [mon], ATTACK_STAGE, room, {"quiet": true, "shows": true})
		b.announce([b.SET, 0x265, mon])
		b.check_item(mon, b.REACT_HP)


static func _acupressure(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var target: Gen5Battler = b.mons[e.targets[0]]
	var able: Array = ACUPRESSURE_STATS.filter(func(stat: int) -> bool: return target.can_change(stat, 2))
	if not able.is_empty():
		b.change_stat(mon, [target.id], able[b.roll(able.size())], 2)


static func _rest_fails(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon or e.cause != b.WORKS:
		return
	var own: Gen5Battler = b.mons[mon]
	if own.has(SLEEP):
		e.claim(&"cause", b.NO_REASON)
	elif own.has(HEAL_BLOCK):
		e.claim(&"cause", b.HEAL_BLOCKED)
	elif own.is_full():
		e.claim(&"cause", b.FULL_HP)
	elif own.active_ability() in [Ability.INSOMNIA, Ability.VITAL_SPIRIT]:
		e.claim(&"cause", b.KEPT_AWAKE)


static func _rest(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon or b.mons[mon].is_full():
		return
	var own: Gen5Battler = b.mons[mon]
	if b.afflict(mon, mon, SLEEP, Gen5Condition.turns(3), {"shows": true, "over": 1, "still": true}, [b.SET, 0x27E, mon]):
		if b.heal(mon, own.max_hp - own.hp):
			b.check_item(mon, b.REACT_AILMENT)
	e.claim(&"flag", 0)


static func _one_more(b: Gen5Battle, target: int, turns: int) -> int: ## When it has already acted.
	return turns + int(b.mons[target].has_turn_flag(TURN_ACTED))


static func _encore(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var target: Gen5Battler = b.mons[e.targets[0]]
	var move: int = target.last_used
	if not target.has(ENCORE) and not b.lists.has(&"encore", move) and target.pp_of_move(move) != 0:
		b.afflict(mon, target.id, ENCORE, Gen5Condition.turns(_one_more(b, target.id, 3), move), {}, [b.SET, 0x22F, target.id])


static func _taunt(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and not b.mons[e.targets[0]].has(TAUNT):
		b.afflict(mon, e.targets[0], TAUNT, Gen5Condition.turns(_one_more(b, e.targets[0], 3)))


static func _torment(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and not b.mons[e.targets[0]].has(TORMENT):
		b.afflict(mon, e.targets[0], TORMENT, Gen5Condition.permanent())


static func _disable(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var target: Gen5Battler = b.mons[e.targets[0]]
	var move: int = target.last_used
	if not target.has(DISABLE) and move not in [Move.NONE, Move.STRUGGLE] and target.knows(move):
		b.afflict(mon, target.id, DISABLE, Gen5Condition.turns(_one_more(b, target.id, 4), move))


static func _memento(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		var options: Dictionary = {"serial": b.next_serial(), "shows": true}
		b.change_stat(mon, [e.targets[0]], ATTACK_STAGE, -2, options)
		b.change_stat(mon, [e.targets[0]], SP_ATTACK_STAGE, -2, options)
		b.faint_now(mon)


static func _spite(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var target: Gen5Battler = b.mons[e.targets[0]]
	var slot: int = target.slot_of(target.last_used)
	if slot != NO_SLOT and target.pp_of(slot) != 0:
		var spent: int = mini(4, target.pp_of(slot))
		b.spend_pp(target.id, slot, spent, [b.SET, 0x281, target.id, target.last_used, spent])


static func _own_stages(mon: Gen5Battler) -> Array:
	return mon.stages.slice(ATTACK_STAGE, EVASION_STAGE + 1)


static func _psych_up(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.set_stages(mon, _own_stages(b.mons[e.targets[0]]))
		b.announce([b.SET, 0x417, mon, e.targets[0]])


static func _swaps_stages(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, stats: Array, text: int) -> void:
	if e.attacker != mon:
		return
	var own: Array = _own_stages(b.mons[mon])
	var others: Array = _own_stages(b.mons[e.targets[0]])
	for stat: int in stats:
		var held: int = own[stat - ATTACK_STAGE]
		own[stat - ATTACK_STAGE] = others[stat - ATTACK_STAGE]
		others[stat - ATTACK_STAGE] = held
	b.set_stages(mon, own)
	b.set_stages(e.targets[0], others)
	b.announce([b.SET, text, mon])


static func _power_trick(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.set_stats(mon, {ATTACK: b.mons[mon].raw(DEFENSE), DEFENSE: b.mons[mon].raw(ATTACK)}, [b.SET, 0x305, mon])
		b.flag_stay(mon, STAYS_POWER_TRICK)


static func _splits(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, first: int, second: int, text: int) -> void:
	if e.attacker != mon:
		return
	var own: Gen5Battler = b.mons[mon]
	var target: Gen5Battler = b.mons[e.targets[0]]
	var shared: Dictionary = {first: (own.raw(first) + target.raw(first)) / 2, second: (own.raw(second) + target.raw(second)) / 2}
	b.set_stats(target.id, shared)
	b.set_stats(mon, shared, [b.SET, text, mon])


static func _lock_on(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.afflict(mon, mon, LOCK_ON, Gen5Condition.with_mon_turns(e.targets[0], 2), {}, [b.SET, 0x28B, mon, e.targets[0]])


static func _transform(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.transform(mon, e.targets[0], [b.SET, 0x284, mon, e.targets[0]])


static func _gastro_acid(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.afflict(mon, e.targets[0], GASTRO_ACID, Gen5Condition.permanent(), {}, [b.SET, 0x235, e.targets[0]])


static func _role_play(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var ability: int = b.mons[e.targets[0]].ability
	if ability != Ability.MULTITYPE and not b.lists.has(&"role_play", ability):
		b.set_ability(mon, ability, [b.SET, 0x26B, mon, e.targets[0], ability])


static func _rapid_spin(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	for condition: int in [LEECH_SEED, BIND]:
		if b.mons[mon].has(condition):
			b.cure([mon], condition)
	var side: int = b.side_of(mon)
	var laid: Array = [SPIKES, TOXIC_SPIKES, STEALTH_ROCK].filter(func(effect: int) -> bool: return b.has_side(side, effect))
	if not laid.is_empty():
		b.remove_sides(side, laid)


static func _magnet_rise_fails(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and (b.mons[mon].has(INGRAIN) or b.mons[mon].has(SMACK_DOWN)):
		e.claim(&"cause", b.NO_REASON)


static func _magnet_rise(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.afflict(mon, mon, MAGNET_RISE, Gen5Condition.turns(5), {}, [b.SET, 0x292, mon])


static func _morning_sun(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		var weather: int = b.weather_now()
		e.ratio = 0xAAC if weather == SUN else X0_5 if weather == NO_WEATHER else X0_5 / 2


static func _flags_itself(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, flag: int) -> void:
	if e.mon == mon:
		b.flag_stay(mon, flag)


static func _roost(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.afflict(mon, mon, ROOST, Gen5Condition.with_flag(Gen5Condition.turns(1, Type.FLYING), true), {"quiet": true})


static func _every_stat(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.defender == mon:
		e.stat = ALL_STAGES


static func _soak(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		for target: int in e.targets:
			b.change_type(target, [Type.WATER, Type.WATER])


static func _simple_beam(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		_gives_ability(b, e, Ability.SIMPLE)


static func _entrainment(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.lists.can_be_copied(b.mons[mon].ability):
		_gives_ability(b, e, b.mons[mon].ability)


static func _gives_ability(b: Gen5Battle, e: Gen5BattleEvent, ability: int) -> void:
	for target: int in e.targets:
		if b.mons[target].ability != Ability.TRUANT:
			b.set_ability(target, ability, [b.SET, 0x195, target, ability])


static func _clear_smog(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.substitute == 0:
		b.reset_stages([e.defender])
		b.announce([b.SET, 0xC3, e.defender])


static func _throws_out(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, effect: int) -> void:
	if e.attacker == mon:
		b.force_out(mon, e.targets[0], effect)


static func _shell_smash(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		for change: Array in SMASHED:
			b.change_stat(mon, [mon], change[0], change[1], {"shows": true})


static func _smack_down(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon or b.is_in_sky_drop(b.mons[e.targets[0]]):
		return
	var target: Gen5Battler = b.mons[e.targets[0]]
	var text: Array = [b.SET, 0x468, target.id]
	if b.is_floating(target, true):
		b.afflict(mon, target.id, SMACK_DOWN, Gen5Condition.permanent(), {}, text)
		text = []
		for condition: int in [MAGNET_RISE, TELEKINESIS]:
			if target.has(condition):
				b.cure([target.id], condition)
	if target.has_flag(STAYS_FLYING):
		b.come_down(target.id, STAYS_FLYING, text)


static func _reflect_type(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.change_type(mon, b.mons[e.targets[0]].current_types(), true):
		b.announce([b.SET, 0x441, mon, e.targets[0]])


static func _autotomize(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[mon].weight > 1:
		b.set_weight(mon, b.mons[mon].weight - LIGHTER_BY, [b.SET, 0x44E, mon])


static func _flame_burst(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	var place: int = b.place_of(e.defender) if e.attacker == mon else NOWHERE
	if place == NOWHERE:
		return
	for other: int in b.standing(Gen5BattleState.NEAR_ALLIES, place):
		if other != e.defender:
			b.hurt(other, b.mons[other].part_of_hp(16), [b.SET, 0x451, other], NOBODY, [], true)


static func _synchronoise(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and not b.mons[mon].current_types().any(b.mons[e.defender].is_type):
		e.claim(&"no_effect")


static func _telekinesis_fails(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var target: Gen5Battler = b.mons[e.defender]
	if target.species in UNLIFTED or target.has(SMACK_DOWN) or target.has(INGRAIN):
		e.claim(&"no_effect")


static func _telekinesis(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.condition = TELEKINESIS
		e.text = [b.SET, 0x474, e.defender]


static func _relic_song(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[mon].species == MELOETTA:
		b.change_form(mon, int(b.mons[mon].form == 0), [b.SET, 0xDE, mon])


static func _sees_through(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, type: int) -> void:
	if e.attacker == mon:
		e.param = Gen5Condition.with_param(e.param, type)


static func _store_full(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.mons[mon].counters[STORED] >= MOST_STORED:
		e.claim(&"cause", b.NO_REASON)


static func _stockpile(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	var counters: Array[int] = b.mons[mon].counters
	if e.attacker != mon or counters[STORED] >= MOST_STORED:
		return
	b.set_counter(mon, STORED, counters[STORED] + 1)
	b.announce([b.SET, 0x2D1, mon, counters[STORED]])
	for pair: Array in STORED_STAGES:
		if b.change_stat(mon, [mon], pair[0], 1, {"shows": true}):
			b.set_counter(mon, pair[1], counters[pair[1]] + 1)


static func _nothing_stored(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.mons[mon].counters[STORED] == 0:
		e.claim(&"cause", b.NO_REASON)


static func _spit_up(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"power", b.mons[mon].counters[STORED] * 100)


static func _swallow(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		e.ratio = X1 / 4 << clampi(b.mons[mon].counters[STORED] - 1, 0, 2)


static func _spends_store(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		return
	for pair: Array in STORED_STAGES:
		var raised: int = b.mons[mon].counters[pair[1]]
		if raised != 0:
			b.change_stat(mon, [mon], pair[0], -raised)
			b.set_counter(mon, pair[1], 0)
	if b.mons[mon].counters[STORED] != 0:
		b.set_counter(mon, STORED, 0)
		b.announce([b.SET, 0x2D4, mon])
