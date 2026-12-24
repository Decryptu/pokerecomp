class_name Gen3BattleDamage
extends Gen3BattleText # `CalculateBaseDamage`, the type chart walks, critical stages, speed order and the counts they rest on.

const PINCH_ABILITIES: Dictionary = {TYPE_GRASS: ABILITY_OVERGROW, TYPE_FIRE: ABILITY_BLAZE, TYPE_WATER: ABILITY_TORRENT, TYPE_BUG: ABILITY_SWARM}
const CHART_END: int = 0xFF
const CHART_FORESIGHT: int = 0xFE # What follows is what Foresight takes away: Ghost's two immunities.
const ALWAYS_FIRST: int = 0xFFFFFFFF
const CHARGING_EFFECTS: Array[int] = [EFFECT_SKULL_BASH, EFFECT_RAZOR_WIND, EFFECT_SKY_ATTACK, EFFECT_SOLAR_BEAM, EFFECT_SEMI_INVULNERABLE, EFFECT_BIDE]
const HIGH_CRITICAL_EFFECTS: Array[int] = [EFFECT_HIGH_CRITICAL, EFFECT_SKY_ATTACK, EFFECT_BLAZE_KICK, EFFECT_POISON_TAIL]

var move_power: int = 0 # `gBattleMovePower`.

var _type_chart := PackedInt32Array()
var _chart_rows: Dictionary = {}


func _physical(type: int) -> bool:
	return data.type_is_physical(type)


func _staged(value: int, stage: int) -> int: # `APPLY_STAT_MOD`.
	var ratios: PackedByteArray = _assets.bytes("stage_ratios")
	return value * ratios[stage * 2] / ratios[stage * 2 + 1]


func _has_badge(number: int) -> bool: # The player's badges, counted from 1.
	return int(setup.get("badges", 0)) & 1 << number - 1 != 0


func _badge_boosts(number: int, battler: int) -> bool: # `ShouldGetStatBadgeBoost`: Ruby's `BADGE_BOOST` leaves the wild out.
	if _side(battler) != PLAYER or type_flags & (Type.LINK | Type.EREADER_TRAINER) != 0 or not _has_badge(number):
		return false
	if engine == &"firered":
		return true
	if type_flags & FRONTIER != 0 or _is(Type.TRAINER) and trainer_a == Gen3TrainerBattle.TRAINER_SECRET_BASE:
		return false
	return engine == &"emerald" or _is(Type.TRAINER)


func _any_ability(ability: int) -> bool: # `ABILITYEFFECT_FIELD_SPORT`'s default case, which counts the fainted too.
	for battler: int in battler_count:
		if mons[battler].ability == ability:
			return true
	return false


func _any_status3(bits: int) -> bool:
	for battler: int in battler_count:
		if mons[battler].status3 & bits != 0:
			return true
	return false


func _alive_on_side(battler: int) -> int: # `CountAliveMonsInBattle` for one side.
	var count: int = 0
	for other: int in BATTLERS:
		count += 1 if _side(other) == _side(battler) and not _gone(other) else 0
	return count


func _alive_except(battler: int) -> int:
	var count: int = 0
	for other: int in BATTLERS:
		count += 1 if other != battler and not _gone(other) else 0
	return count


func _raw_stats(from: Gen3Battler, to: Gen3Battler, type: int) -> Array[int]: # Attack, Defense, Sp. Atk, Sp. Def after badges, items and abilities, before stages.
	var out: Array[int] = [from.stats[1], to.stats[2], from.stats[4], to.stats[5]]
	if from.ability == ABILITY_HUGE_POWER or from.ability == ABILITY_PURE_POWER:
		out[0] *= 2
	var badges: Array = [[1, from.index], [5, to.index], [7, from.index], [7, to.index]]
	for stat: int in 4:
		if _badge_boosts(badges[stat][0], badges[stat][1]):
			out[stat] = 110 * out[stat] / 100
	var held: Dictionary = _item(from.item)
	var typed: PackedByteArray = _assets.bytes("type_items")
	for at: int in range(0, typed.size(), 2):
		if held["effect"] == typed[at] and type == typed[at + 1] and int(held["effect"]) != HOLD_EFFECT_NONE:
			var stat: int = 0 if _physical(type) else 2
			out[stat] = out[stat] * (int(held["parameter"]) + 100) / 100
			break
	if held["effect"] == HOLD_EFFECT_CHOICE_BAND:
		out[0] = 150 * out[0] / 100
	_species_items(out, from, to)
	_stat_abilities(out, from, to, type)
	if _effect_of(current_move) == EFFECT_EXPLOSION:
		out[1] /= 2
	return out


func _species_items(out: Array[int], from: Gen3Battler, to: Gen3Battler) -> void:
	var held: int = int(_item(from.item)["effect"])
	var guard: int = int(_item(to.item)["effect"])
	if type_flags & FRONTIER == 0:
		if held == HOLD_EFFECT_SOUL_DEW and from.species in [SPECIES_LATIAS, SPECIES_LATIOS]:
			out[2] = 150 * out[2] / 100
		if guard == HOLD_EFFECT_SOUL_DEW and to.species in [SPECIES_LATIAS, SPECIES_LATIOS]:
			out[3] = 150 * out[3] / 100
	if held == HOLD_EFFECT_DEEP_SEA_TOOTH and from.species == SPECIES_CLAMPERL:
		out[2] *= 2
	if guard == HOLD_EFFECT_DEEP_SEA_SCALE and to.species == SPECIES_CLAMPERL:
		out[3] *= 2
	if held == HOLD_EFFECT_LIGHT_BALL and from.species == SPECIES_PIKACHU:
		out[2] *= 2
	if guard == HOLD_EFFECT_METAL_POWDER and to.species == SPECIES_DITTO:
		out[1] *= 2
	if held == HOLD_EFFECT_THICK_CLUB and from.species in [SPECIES_CUBONE, SPECIES_MAROWAK]:
		out[0] *= 2


func _stat_abilities(out: Array[int], from: Gen3Battler, to: Gen3Battler, type: int) -> void:
	if to.ability == ABILITY_THICK_FAT and type in [TYPE_FIRE, TYPE_ICE]:
		out[2] /= 2
	if from.ability == ABILITY_HUSTLE:
		out[0] = 150 * out[0] / 100
	if from.ability == ABILITY_PLUS and _any_ability(ABILITY_MINUS) or from.ability == ABILITY_MINUS and _any_ability(ABILITY_PLUS):
		out[2] = 150 * out[2] / 100
	if from.ability == ABILITY_GUTS and from.status1 != 0:
		out[0] = 150 * out[0] / 100
	if to.ability == ABILITY_MARVEL_SCALE and to.status1 != 0:
		out[1] = 150 * out[1] / 100


func _power_for(from: Gen3Battler, power: int, type: int) -> int:
	if type == TYPE_ELECTRIC and _any_status3(STATUS3_MUDSPORT):
		power /= 2
	if type == TYPE_FIRE and _any_status3(STATUS3_WATERSPORT):
		power /= 2
	if PINCH_ABILITIES.get(type, -1) == from.ability and from.hp <= from.max_hp() / 3:
		power = 150 * power / 100
	return power


func _base_damage(attacking: int, defending: int, move: int, side_status: int, power: int = 0, type_override: int = 0) -> int: # `CalculateBaseDamage`.
	var from: Gen3Battler = mons[attacking]
	var to: Gen3Battler = mons[defending]
	var type: int = type_override & 0x3F if type_override != 0 else int(_move(move)["type"])
	var stats: Array[int] = _raw_stats(from, to, type)
	move_power = _power_for(from, power if power != 0 else _power_of(move), type)
	if type == TYPE_MYSTERY:
		return 2
	var physical: bool = _physical(type)
	var critical: bool = crit_multiplier == 2
	var damage: int = _critical_stage(stats[0 if physical else 2], from.stages[STAT_ATK if physical else STAT_SPATK], critical, 1)
	damage = damage * move_power * (2 * from.level / 5 + 2)
	damage = damage / maxi(1, _critical_stage(stats[1 if physical else 3], to.stages[STAT_DEF if physical else STAT_SPDEF], critical, -1)) / 50
	if physical and from.status1 & STATUS1_BURN != 0 and from.ability != ABILITY_GUTS:
		damage /= 2
	damage = _screened(damage, side_status & (SIDE_STATUS_REFLECT if physical else SIDE_STATUS_LIGHTSCREEN) != 0, int(_move(move)["target"]))
	if physical:
		return maxi(damage, 1) + 2
	damage = _weather_damage(damage, type)
	if from.flash_fire and type == TYPE_FIRE:
		damage = 15 * damage / 10
	return damage + 2


func _screened(damage: int, screened: bool, aim: int) -> int: # Reflect or Light Screen, then a move spread over both foes.
	var both: bool = _is_double() and _alive_on_side(target) == 2
	if screened and crit_multiplier == 1:
		damage = 2 * (damage / 3) if both else damage / 2
	return damage / 2 if both and aim == MOVE_TARGET_BOTH else damage


func _critical_stage(value: int, stage: int, critical: bool, helpful: int) -> int: # A critical hit ignores the attacker's drops and the defender's rises.
	return value if critical and (stage - DEFAULT_STAT_STAGE) * helpful <= 0 else _staged(value, stage)


func _weather_damage(damage: int, type: int) -> int:
	if _any_ability(ABILITY_CLOUD_NINE) or _any_ability(ABILITY_AIR_LOCK):
		return damage
	if weather & B_WEATHER_RAIN_TEMPORARY != 0:
		damage = damage / 2 if type == TYPE_FIRE else (15 * damage / 10 if type == TYPE_WATER else damage)
	if weather & (B_WEATHER_RAIN | B_WEATHER_SANDSTORM | B_WEATHER_HAIL) != 0 and current_move == MOVE_SOLAR_BEAM:
		damage /= 2
	if weather & B_WEATHER_SUN != 0:
		damage = 15 * damage / 10 if type == TYPE_FIRE else (damage / 2 if type == TYPE_WATER else damage)
	return damage


func _scale_damage(battler: int) -> void: # What `Cmd_damagecalc` and `AI_CalcDmg` multiply the base by.
	move_damage = move_damage * crit_multiplier * damage_multiplier
	if mons[battler].status3 & STATUS3_CHARGED_UP != 0 and int(_move(current_move)["type"]) == TYPE_ELECTRIC:
		move_damage *= 2
	if mons[battler].protect.helping_hand:
		move_damage = move_damage * 15 / 10


func _ai_damage(attacking: int, defending: int) -> void: # `AI_CalcDmg`.
	move_damage = _base_damage(attacking, defending, current_move, side_statuses[_side(defending)], dynamic_power, dynamic_type)
	dynamic_power = 0
	_scale_damage(attacking)


func _chart(type: int, types: Array[int], foresight: bool, second: bool) -> Array[int]: # The chart's multipliers in tenths for one attack, in the table's order.
	var key := Vector4i(type, types[0], types[1], int(foresight) << 1 | int(second))
	if _chart_rows.has(key):
		return _chart_rows[key]
	var out: Array[int] = []
	var chart: PackedInt32Array = _type_rows()
	for at: int in range(0, chart.size() - 2, 3):
		if chart[at] == CHART_END or chart[at] == CHART_FORESIGHT and foresight:
			break
		if chart[at] == type and chart[at + 1] == types[0]:
			out.append(chart[at + 2])
		if chart[at] == type and chart[at + 1] == types[1] and second:
			out.append(chart[at + 2])
	_chart_rows[key] = out
	return out


func _type_rows() -> PackedInt32Array:
	if _type_chart.is_empty():
		_type_chart = data.gen3_type_chart()
	return _type_chart


func _modulate(multiplier: int, power: int, flags: int) -> int: # `ModulateDmgByType`: scales the damage, returns the result flags.
	move_damage = move_damage * multiplier / 10
	if move_damage == 0 and multiplier != 0:
		move_damage = 1
	if multiplier == 0:
		return (flags | MOVE_RESULT_DOESNT_AFFECT_FOE) & ~(MOVE_RESULT_NOT_VERY_EFFECTIVE | MOVE_RESULT_SUPER_EFFECTIVE)
	if power == 0 or flags & MOVE_RESULT_NO_EFFECT != 0:
		return flags
	var gained: int = MOVE_RESULT_SUPER_EFFECTIVE if multiplier > 10 else MOVE_RESULT_NOT_VERY_EFFECTIVE
	var cancelled: int = MOVE_RESULT_NOT_VERY_EFFECTIVE if multiplier > 10 else MOVE_RESULT_SUPER_EFFECTIVE
	return flags & ~cancelled if flags & cancelled != 0 else flags | gained


func _attacks_this_turn(move: int) -> bool: # `AttacksThisTurn`: false on the turn a move only charges.
	if _effect_of(move) == EFFECT_SOLAR_BEAM and weather & B_WEATHER_SUN != 0:
		return true
	return not (_effect_of(move) in CHARGING_EFFECTS and hit_marker & HITMARKER_CHARGING != 0)


func _wonder_guards(flags: int, move: int) -> bool: # Whether Wonder Guard's rule holds for these result flags.
	var both: int = MOVE_RESULT_SUPER_EFFECTIVE | MOVE_RESULT_NOT_VERY_EFFECTIVE
	return (flags & MOVE_RESULT_SUPER_EFFECTIVE == 0 or flags & both == both) and _power_of(move) != 0


func _type_calc(move: int, attacking: int, defending: int) -> int: # `TypeCalc`: scales the damage by the move's own type and returns the result flags.
	if move == MOVE_STRUGGLE:
		return 0
	var type: int = int(_move(move)["type"])
	var to: Gen3Battler = mons[defending]
	var flags: int = 0
	if mons[attacking].has_type(type):
		move_damage = move_damage * 15 / 10
	if to.ability == ABILITY_LEVITATE and type == TYPE_GROUND:
		flags = MOVE_RESULT_MISSED | MOVE_RESULT_DOESNT_AFFECT_FOE
	else:
		for multiplier: int in _chart(type, to.types, to.status2 & STATUS2_FORESIGHT != 0, _second_counts(to.types)):
			flags = _modulate(multiplier, _power_of(move), flags)
	if to.ability == ABILITY_WONDER_GUARD and flags & MOVE_RESULT_MISSED == 0 and _attacks_this_turn(move) and _wonder_guards(flags, move):
		flags |= MOVE_RESULT_MISSED
	return flags


func _second_counts(types: Array[int]) -> bool: # Whether a second type is another; Ruby compares it with the current target's first, whoever is asked about.
	if engine != &"ruby":
		return types[0] != types[1]
	return types[1] != (mons[target].types[0] if target < BATTLERS else 0) # Past the last battler lies damage taken, less than 256.


func _ai_type_calc(move: int, species: int, ability: int) -> int: # `AI_TypeCalc`, against a species rather than a battler.
	if move == MOVE_STRUGGLE:
		return 0
	var type: int = int(_move(move)["type"])
	var flags: int = 0
	if ability == ABILITY_LEVITATE and type == TYPE_GROUND:
		flags = MOVE_RESULT_MISSED | MOVE_RESULT_DOESNT_AFFECT_FOE
	else:
		for multiplier: int in _chart(type, _types_of(species), false, _second_counts(_types_of(species))):
			flags = _modulate(multiplier, _power_of(move), flags)
	if ability == ABILITY_WONDER_GUARD and _wonder_guards(flags, move):
		flags |= MOVE_RESULT_DOESNT_AFFECT_FOE
	return flags


func _critical_odds(battler: int) -> int: # `Cmd_critcalc`'s chance, as one in this many.
	var from: Gen3Battler = mons[battler]
	var held: int = _hold(battler)
	potential_item_battler = battler
	var chance: int = 2 if from.status2 & STATUS2_FOCUS_ENERGY != 0 else 0
	chance += 1 if _effect_of(current_move) in HIGH_CRITICAL_EFFECTS else 0
	chance += 1 if held == HOLD_EFFECT_SCOPE_LENS else 0
	chance += 2 if held == HOLD_EFFECT_LUCKY_PUNCH and from.species == SPECIES_CHANSEY else 0
	chance += 2 if held == HOLD_EFFECT_STICK and from.species == SPECIES_FARFETCHD else 0
	return _table_word("critical_odds", mini(chance, 4))


func _randomize_damage() -> void: # `ApplyRandomDmgMultiplier`.
	var percent: int = 100 - _next() % 16
	if move_damage != 0:
		move_damage = move_damage * percent / 100
		if move_damage == 0:
			move_damage = 1


func _hold_on(spares: bool) -> void: # The end of the `adjust...damage` commands: False Swipe, Endure and the Focus Band leave 1 HP.
	var to: Gen3Battler = mons[target]
	potential_item_battler = target
	if _hold(target) == HOLD_EFFECT_FOCUS_BAND and _next() % 100 < _hold_parameter(target):
		_record_item(target)
		to.special.focus_banded = true
	if to.status2 & STATUS2_SUBSTITUTE != 0 or not (spares or to.protect.endured or to.special.focus_banded) or to.hp > move_damage:
		return
	move_damage = to.hp - 1
	if to.protect.endured:
		move_result |= MOVE_RESULT_FOE_ENDURED
	elif to.special.focus_banded:
		move_result |= MOVE_RESULT_FOE_HUNG_ON
		last_item = to.item


func _history(battler: int) -> Gen3Battler: # Whose `BATTLE_HISTORY` slot remembers a battler: its own in Emerald, one for its side before.
	return mons[battler if engine == &"emerald" else _side(battler)]


func _record_ability(battler: int, ability: int) -> void: # `RecordAbilityBattle`.
	if engine == &"emerald" or _side(battler) == PLAYER:
		_history(battler).known_ability = ability


func _record_item(battler: int) -> void:
	if engine == &"emerald" or _side(battler) == PLAYER:
		_history(battler).known_item = _hold(battler)


func _speed(battler: int) -> int: # A battler's speed as `GetWhoStrikesFirst` compares it.
	var from: Gen3Battler = mons[battler]
	var speed: int = from.stats[3]
	if from.ability == ABILITY_SWIFT_SWIM and _weather_is(B_WEATHER_RAIN) or from.ability == ABILITY_CHLOROPHYLL and _weather_is(B_WEATHER_SUN):
		speed *= 2
	speed = _staged(speed, from.stages[STAT_SPEED])
	if _side(battler) == PLAYER and not _is(Type.LINK) and not _in_frontier() and _has_badge(3):
		speed = speed * 110 / 100
	if _hold(battler) == HOLD_EFFECT_MACHO_BRACE:
		speed /= 2
	if from.status1 & STATUS1_PARALYSIS != 0:
		speed /= 4
	if _hold(battler) == HOLD_EFFECT_QUICK_CLAW and random_turn < 0xFFFF * _hold_parameter(battler) / 100:
		speed = ALWAYS_FIRST
	return speed


func _priority(battler: int) -> int:
	var from: Gen3Battler = mons[battler]
	if from.chosen_action != B_ACTION_USE_MOVE:
		return 0
	return int(_move(MOVE_STRUGGLE if from.protect.no_valid_moves else from.moves[from.chosen_slot])["priority"])


func _strikes_first(first: int, second: int, ignore_moves: bool) -> int: # `GetWhoStrikesFirst`: 0 the first, 1 the second, 2 a tie the second wins.
	var speeds: Array[int] = [_speed(first), _speed(second)]
	var ahead: int = 0 if ignore_moves else _priority(first) - _priority(second)
	if ahead != 0:
		return 1 if ahead < 0 else 0
	if speeds[0] == speeds[1] and _next() & 1 != 0:
		return 2
	return 1 if speeds[0] < speeds[1] else 0
