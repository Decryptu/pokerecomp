class_name Gen5BattleMath
extends Gen5BattleShow

## The figures of a battle (`btl_calc.c` and the `ServerEvent_*` of `server_flow.c`): what a move is for
## whoever uses it, its accuracy, power and damage, speeds and weather, each open to the rules.

const CRITICAL_ODDS: Array[int] = [16, 8, 4, 3, 2] ## One chance in this, by stage.
const HIT_ODDS: Array[int] = [0, 0, 35, 70, 85, 100] ## The roll below which a move that strikes two to five times strikes so many.
const SAND_IMMUNE: Array[int] = [Type.ROCK, Type.STEEL, Type.GROUND]
const STAGES: int = 12
const LEAST_ROLL: int = 85
const POWER_MIN: int = 0x29
const POWER_MAX: int = 0x200000
const TIERS: Array[int] = [0, 1, 2, 4, 8, 16] ## Each effectiveness in quarters.
const SLOWEST: int = 10000


class Act: ## A move as somebody uses it (`BattleFlowMoveParam`).
	var move: int = 0
	var original: int = 0
	var type: int = 0
	var user_types: Array = []
	var category: int = 0
	var target: int = 0 ## One of `TO_*`.
	var reflected: bool = false


var simulating: int = 0 ## The trainers' own reckoning, which must change nothing.

var _chart: PackedByteArray = []


func act_of(number: int, mon: Gen5Battler) -> Act:
	var spec: Gen5MoveSpec = move(number)
	var event := Gen5BattleEvent.of(mon.id)
	event.move = number
	event.type = spec.type
	event.user_types = mon.current_types()
	event.category = spec.category
	event.target_type = spec.target
	tell(ON_GET_MOVE_PARAM, event)
	var out := Act.new()
	out.move = number
	out.original = number
	out.type = Type.NONE if event.ignored != 0 else event.type
	out.user_types = event.user_types
	out.category = event.category
	out.target = event.target_type
	return out


func _by(attacker: Gen5Battler, defender: Gen5Battler, act: Act) -> Gen5BattleEvent:
	var out := Gen5BattleEvent.by(attacker.id, defender.id, act.move)
	out.type = act.type
	out.category = act.category
	return out


func ask(moment: int, event: Gen5BattleEvent, field_read: StringName = &"flag") -> int: ## Tells the rules and reads one answer.
	tell(moment, event)
	return event.get(field_read)


func weather_now() -> int: ## None while a rule holds it back.
	return NO_WEATHER if weather == NO_WEATHER or ask(ON_GET_WEATHER, Gen5BattleEvent.new(), &"fail") != 0 else weather


func weather_damage(mon: Gen5Battler, kind: int) -> int:
	if kind not in [SANDSTORM, HAIL]:
		return 0
	var immune: Array = SAND_IMMUNE if kind == SANDSTORM else [Type.ICE]
	return 0 if immune.any(mon.is_type) else mon.part_of_hp(16)


static func weather_ratio(kind: int, move_type: int) -> int:
	if kind not in [SUN, RAIN] or move_type not in [Type.FIRE, Type.WATER]:
		return X1
	return X1_5 if (kind == SUN) == (move_type == Type.FIRE) else X0_5


func chart(attacking: int, defending: int) -> int: ## One of [constant IMMUNE] and the others.
	if attacking >= Type.NONE or defending >= Type.NONE:
		return NORMAL_DAMAGE
	if _chart.is_empty():
		_chart = Gen5Tables.of(data.gen4_files(), &"type_chart")
	return TIERS.find(_chart[attacking * Type.NONE + defending])


static func both(first: int, second: int) -> int:
	return maxi(IMMUNE, TIERS.find(TIERS[first] * TIERS[second] / 4))


func type_worth(attacking: int, own: Array) -> int: ## Against someone of these types, whatever else weighs on it.
	var out: int = chart(attacking, own[0])
	return out if own[0] == own[1] else both(out, chart(attacking, own[1]))


static func with_effectiveness(damage: int, effectiveness: int) -> int:
	return damage * TIERS[effectiveness] / 4


func effectiveness_of(attacker: Gen5Battler, target: Gen5Battler, act: Act, shows: bool) -> int:
	if act.type == Type.NONE:
		return NORMAL_DAMAGE
	var own: Array = target.current_types()
	var out: int = _type_effectiveness(attacker, target, act.type, own[0])
	if own[0] != own[1]:
		out = both(out, _type_effectiveness(attacker, target, act.type, own[1]))
	var floats: bool = false
	if out != IMMUNE:
		if act.type != Type.GROUND or not is_floating(target, false):
			return out
		floats = true
	elif act.type == Type.GROUND and not is_floating(target, true):
		return NORMAL_DAMAGE
	if shows:
		if floats:
			_float_over(target)
		else:
			_say_no_effect(target)
	return IMMUNE


func _float_over(_target: Gen5Battler) -> void:
	pass


func _say_no_effect(_target: Gen5Battler) -> void:
	pass


func _type_effectiveness(attacker: Gen5Battler, target: Gen5Battler, move_type: int, own: int) -> int:
	var event := Gen5BattleEvent.by(attacker.id, target.id)
	event.defender_type = own
	event.type = move_type
	Gen5ConditionRules.check_type(target, event)
	tell(ON_CHECK_TYPE_EFFECTIVENESS, event)
	if event.force_normal != 0:
		return NORMAL_DAMAGE
	var out: int = chart(move_type, own)
	return NORMAL_DAMAGE if out == IMMUNE and event.ignored != 0 else out


func is_floating(mon: Gen5Battler, counts_type: bool) -> bool:
	return not has_field(GRAVITY) and is_lifted(mon, counts_type)


func is_lifted(mon: Gen5Battler, counts_type: bool = true) -> bool: ## Whatever Gravity does.
	var event := Gen5BattleEvent.of(mon.id)
	event.flag = int(counts_type and mon.is_type(Type.FLYING))
	tell(ON_CHECK_FLOATING, event)
	Gen5ConditionRules.check_floating(mon, event)
	return event.flag != 0 and event.fail == 0


func speed_of(mon: Gen5Battler, with_room: bool) -> int:
	var event := Gen5BattleEvent.of(mon.id)
	event.speed = mon.stat(SPEED)
	event.flag = 1
	tell(ON_CALCULATION_SPEED, event)
	var out: int = fixed_round(event.speed, event.ratio)
	if mon.status() == PARALYSIS and event.flag != 0:
		out = out * 25 / 100
	out = mini(out, SLOWEST)
	return SLOWEST - out if with_room and event.trick_room != 0 else out


func weight_of(mon: Gen5Battler) -> int: ## In tenths of a kilogram.
	return maxi(1, fixed_round(mon.weight, ask(ON_GET_WEIGHT_RATIO, Gen5BattleEvent.of(mon.id), &"ratio")))


func is_sure_between(attacker: Gen5Battler, target: Gen5Battler) -> bool: ## Nothing hides either from the other.
	if attacker.active_ability() == Ability.NO_GUARD or target.active_ability() == Ability.NO_GUARD or attacker.has(ALWAYS_HIT):
		return true
	return attacker.has(LOCK_ON) and attacker.condition_param(LOCK_ON) == target.id


func avoids_hidden(attacker: Gen5Battler, target: Gen5Battler, number: int) -> bool: ## Out of reach, unless the move finds it there.
	if not target.is_hidden():
		return false
	var event := Gen5BattleEvent.by(attacker.id, target.id, number)
	event.hidden = target.hidden_flag()
	event.avoided = 1
	return ask(ON_CHECK_SEMI_INVULN_AVOID, event, &"avoided") != 0


func hits(attacker: Gen5Battler, target: Gen5Battler, act: Act) -> bool:
	if is_sure_between(attacker, target) or move(act.move).sure or target.has(TELEKINESIS):
		return true
	if ask(ON_CHECK_ALWAYS_HIT, Gen5BattleEvent.by(attacker.id, target.id, act.move)) != 0:
		return true
	return random.below(100) < _hit_chance(attacker, target, act)


func _hit_chance(attacker: Gen5Battler, target: Gen5Battler, act: Act) -> int:
	var event: Gen5BattleEvent = _by(attacker, target, act)
	event.accuracy = move(act.move).accuracy
	tell(ON_GET_MOVE_ACCURACY, event)
	var accuracy: int = fixed_round(event.accuracy, event.ratio)
	event = Gen5BattleEvent.by(attacker.id, target.id, act.move)
	event.accuracy_stage = attacker.stat(ACCURACY_STAGE)
	event.evasion_stage = target.stat(EVASION_STAGE)
	event.ratio_min = POWER_MIN
	tell(ON_CHECK_HIT, event)
	if target.has(FORESIGHT) and event.evasion_stage > NEUTRAL or event.ignores_evasion != 0:
		event.evasion_stage = NEUTRAL
	if attacker.has_turn_flag(TURN_SURE):
		event.scale(X1_2)
	var stage: int = clampi(event.accuracy_stage + NEUTRAL - event.evasion_stage, 0, STAGES)
	var staged: int = accuracy * (stage * 2 - 6) / 6 if stage > NEUTRAL else accuracy * 6 / (18 - stage * 2)
	return mini(100, fixed_round(mini(100, staged), event.ratio))


func knocks_out(attacker: Gen5Battler, target: Gen5Battler, number: int) -> bool:
	if attacker.level < target.level or ask(ON_CHECK_OHKO_HIT, Gen5BattleEvent.by(attacker.id, target.id, number), &"fail") != 0:
		return false
	return is_sure_between(attacker, target) or random.below(100) < move(number).accuracy + attacker.level - target.level


func is_critical(attacker: Gen5Battler, target: Gen5Battler, number: int) -> bool:
	var spec: Gen5MoveSpec = move(number)
	var event := Gen5BattleEvent.by(attacker.id, target.id, number)
	event.crit_stage = spec.critical + attacker.critical_stage()
	tell(ON_CHECK_CRITICAL, event)
	if event.fail != 0:
		return false
	return spec.always_critical or random.below(CRITICAL_ODDS[mini(4, event.crit_stage)]) == 0


## `[damage, whether it is a set amount]` of a blow. [param spread] is less than one when it strikes several, and
## [param rolls] false for the lowest it can do.
func damage_of(attacker: Gen5Battler, target: Gen5Battler, act: Act, effectiveness: int, spread: int, critical_hit: bool, rolls: bool = true) -> Array:
	var event: Gen5BattleEvent = _by(attacker, target, act)
	event.category = move(act.move).category
	event.effectiveness = effectiveness
	event.critical = int(critical_hit)
	tell(ON_FIXED_DAMAGE, event)
	var out: int = event.fixed
	if out == 0:
		event.damage = _raw_damage(attacker, target, act, effectiveness, spread, critical_hit, rolls)
		event.ratio = X1
		event.ratio_min = POWER_MIN
		tell(ON_CALCULATION_DAMAGE, event)
		out = fixed_round(event.damage, event.ratio)
	tell(ON_CALCULATION_DAMAGE_END, event)
	return [out, event.fixed != 0]


func _raw_damage(attacker: Gen5Battler, target: Gen5Battler, act: Act, effectiveness: int, spread: int, critical_hit: bool, rolls: bool) -> int:
	var power: int = power_of(attacker, target, act)
	var attack: int = _attack_of(attacker, target, act, critical_hit)
	var defense: int = maxi(1, _defense_of(attacker, target, act, critical_hit))
	var out: int = (power * attack * (attacker.level * 2 / 5 + 2) & 0xFFFFFFFF) / defense / 50 + 2
	if spread != X1:
		out = fixed_round(out, spread)
	var in_weather: int = weather_ratio(weather_now(), act.type)
	if in_weather != X1:
		out = fixed_round(out, in_weather)
	if critical_hit:
		out *= 2
	out = out * (100 - random.below(16) if rolls else LEAST_ROLL) / 100
	if act.type != Type.NONE:
		out = fixed_round(out, _same_type_ratio(attacker, act.type))
	out = with_effectiveness(out, effectiveness)
	if move(act.move).category == PHYSICAL and attacker.status() == BURN and attacker.active_ability() != Ability.GUTS:
		out = out * 50 / 100
	return maxi(1, out)


func power_of(attacker: Gen5Battler, target: Gen5Battler, act: Act) -> int:
	var event: Gen5BattleEvent = _by(attacker, target, act)
	event.power = move(act.move).power
	tell(ON_MOVE_BASE_POWER, event)
	event.ratio_min = POWER_MIN
	event.ratio_max = POWER_MAX
	tell(ON_MOVE_POWER, event)
	return fixed_round(event.power, event.ratio)


func _attack_of(attacker: Gen5Battler, target: Gen5Battler, act: Act, critical_hit: bool) -> int:
	var which: int = SP_ATTACK if move(act.move).category == SPECIAL else ATTACK
	var event: Gen5BattleEvent = _by(attacker, target, act)
	event.stat_mon = NOBODY
	tell(ON_DECIDE_ATTACK_STAT, event)
	var source: Gen5Battler = attacker if event.stat_mon == NOBODY else mons[event.stat_mon]
	event.attack = source.raw(which) if event.flag != 0 else source.critical_stat(which) if critical_hit else source.stat(which)
	tell(ON_ATTACK_POWER, event)
	return fixed_round(event.attack, event.ratio)


func _defense_of(attacker: Gen5Battler, target: Gen5Battler, act: Act, critical_hit: bool) -> int:
	var which: int = SP_DEFENSE if move(act.move).category == SPECIAL else DEFENSE
	var event: Gen5BattleEvent = _by(attacker, target, act)
	event.defense_stat = which
	tell(ON_DECIDE_DEFENSE_STAT, event)
	if event.swaps & 1 != 0:
		which = SP_DEFENSE if which == DEFENSE else DEFENSE
		event.category = PHYSICAL if which == DEFENSE else SPECIAL
	event.defense = target.raw(which) if event.flag != 0 else target.critical_stat(which) if critical_hit else target.stat(which)
	if which == SP_DEFENSE and weather_now() == SANDSTORM and target.is_type(Type.ROCK):
		event.defense = fixed_round(event.defense, X1_5)
	tell(ON_TARGET_DEFENSE, event)
	return fixed_round(event.defense, event.ratio)


func _same_type_ratio(attacker: Gen5Battler, move_type: int) -> int:
	var event := Gen5BattleEvent.of(attacker.id)
	event.type = move_type
	event.flag = int(attacker.is_type(move_type))
	tell(ON_CHECK_SAME_TYPE_BONUS, event)
	event.same_type = event.flag
	event.ratio = X1_5 if event.flag != 0 else X1
	tell(ON_SAME_TYPE_BONUS, event)
	return event.ratio


func hit_count(attacker: Gen5Battler, number: int) -> Array: ## `[how many times it strikes, whether each may miss]`, none for a move of one blow.
	var most: int = move(number).most_hits
	if most <= 1:
		return []
	var event := Gen5BattleEvent.by(attacker.id, NOBODY, number)
	event.max_hits = most
	event.hits = _rolled_hits() if most == 5 else most
	tell(ON_CHECK_MULTIHIT_HITS, event)
	return [most, false] if most <= 5 and event.flag != 0 else [event.hits, event.each_hit != 0]


func _rolled_hits() -> int:
	var rolled: int = random.below(100)
	for count: int in HIT_ODDS.size():
		if rolled < HIT_ODDS[count]:
			return count
	return 5


func recoil_of(mon: Gen5Battler, number: int, damage: int) -> Array: ## `[HP lost, whether nothing can prevent it]`.
	var spec: Gen5MoveSpec = move(number)
	if spec.quality == DAMAGE_DRAIN:
		return [0, false]
	var event := Gen5BattleEvent.by(mon.id, NOBODY, number)
	event.ratio = spec.recoil if spec.recoil != 0 else spec.cost
	tell(ON_CALCULATION_RECOIL, event)
	if event.flag == 0 and event.fail != 0:
		return [0, false]
	var share: int = event.ratio + event.amount
	var whole: int = mon.max_hp if spec.recoil == 0 and spec.cost != 0 else damage
	return [maxi(1, percent(whole, share)) if share != 0 and whole != 0 else 0, event.flag != 0]


static func percent(value: int, share: int) -> int: ## Half a point goes up.
	return (value * share + 50) / 100


func flinch_chance(attacker: Gen5Battler, number: int) -> int:
	var chance: int = move(number).flinch
	var event := Gen5BattleEvent.by(attacker.id, NOBODY, number)
	event.flinch = chance
	tell(ON_GET_FLINCH_CHANCE, event)
	if event.fail != 0 and chance != 0:
		return 0
	return (chance if chance != 0 else event.chance) * (2 if event.critical != 0 else 1)


func made_condition(spec: Gen5MoveSpec, attacker: Gen5Battler) -> int: ## What a move's own condition is worth.
	match spec.duration:
		Gen5Condition.WITH_MON:
			return Gen5Condition.with_mon(attacker.id)
		Gen5Condition.TURNS:
			return Gen5Condition.turns(between(spec.least_turns, spec.most_turns))
		Gen5Condition.PERMANENT:
			return Gen5Condition.permanent(spec.most_turns, spec.least_turns)
		Gen5Condition.WITH_MON_TURNS:
			return Gen5Condition.with_mon_turns(attacker.id, between(spec.least_turns, spec.most_turns))
	return Gen5Condition.NONE


func usual_condition(condition: int, attacker: int) -> int: ## `BattleCalculation_MakeDefaultCondition`.
	match condition:
		SLEEP:
			return Gen5Condition.turns(between(2, 4))
		CONFUSION:
			return Gen5Condition.turns(between(2, 5))
		ATTRACT:
			return Gen5Condition.with_mon(attacker)
	return Gen5Condition.permanent()


func between(low: int, high: int) -> int:
	return mini(low, high) + random.below(absi(high - low) + 1)


func drained(mon: Gen5Battler, source: int, amount: int) -> int:
	var event := Gen5BattleEvent.by(mon.id, source)
	event.amount = amount
	tell(ON_CALCULATION_DRAIN, event)
	if event.amount != 0:
		event.amount = maxi(1, fixed_round(event.amount, event.ratio))
	tell(ON_CALCULATION_DRAIN_END, event)
	return event.amount


func healed_by(mon: Gen5Battler, number: int) -> int:
	var event := Gen5BattleEvent.of(mon.id)
	event.move = number
	event.ratio = 0
	tell(ON_CALCULATION_MOVE_HEAL, event)
	var out: int = fixed_round(mon.max_hp, event.ratio) if event.ratio != 0 else percent(mon.max_hp, move(number).heal)
	return clampi(out, 1, mon.max_hp)
