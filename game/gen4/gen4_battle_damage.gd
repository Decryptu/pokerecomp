class_name Gen4BattleDamage
extends Gen4BattleAbilities

## The damage formula, critical hits, and the moves other moves may not copy.

const SCREEN_BREAKER: int = BATTLE_EFFECT_REMOVE_SCREENS
const TYPE_ITEMS: Dictionary = { ## `sTypeBoostingItems`; the plates are in [member PLATES].
	HOLD_EFFECT_STRENGTHEN_BUG: TYPE_BUG, HOLD_EFFECT_STRENGTHEN_STEEL: TYPE_STEEL, HOLD_EFFECT_STRENGTHEN_GROUND: TYPE_GROUND, HOLD_EFFECT_STRENGTHEN_ROCK: TYPE_ROCK,
	HOLD_EFFECT_STRENGTHEN_GRASS: TYPE_GRASS, HOLD_EFFECT_STRENGTHEN_DARK: TYPE_DARK, HOLD_EFFECT_STRENGTHEN_FIGHT: TYPE_FIGHTING,
	HOLD_EFFECT_STRENGTHEN_ELECTRIC: TYPE_ELECTRIC, HOLD_EFFECT_STRENGTHEN_WATER: TYPE_WATER, HOLD_EFFECT_STRENGTHEN_FLYING: TYPE_FLYING,
	HOLD_EFFECT_STRENGTHEN_POISON: TYPE_POISON, HOLD_EFFECT_STRENGTHEN_ICE: TYPE_ICE, HOLD_EFFECT_STRENGTHEN_GHOST: TYPE_GHOST,
	HOLD_EFFECT_STRENGTHEN_PSYCHIC: TYPE_PSYCHIC, HOLD_EFFECT_STRENGTHEN_FIRE: TYPE_FIRE, HOLD_EFFECT_STRENGTHEN_DRAGON: TYPE_DRAGON,
	HOLD_EFFECT_STRENGTHEN_NORMAL: TYPE_NORMAL,
}
const SPECIES_ORBS: Dictionary = { ## A held item to the Pokémon it serves and the types it raises.
	HOLD_EFFECT_DIALGA_BOOST: [SPECIES_DIALGA, TYPE_DRAGON, TYPE_STEEL], HOLD_EFFECT_PALKIA_BOOST: [SPECIES_PALKIA, TYPE_DRAGON, TYPE_WATER],
	HOLD_EFFECT_GIRATINA_BOOST: [SPECIES_GIRATINA, TYPE_DRAGON, TYPE_GHOST],
}
const PINCH_ABILITIES: Dictionary = {ABILITY_OVERGROW: TYPE_GRASS, ABILITY_BLAZE: TYPE_FIRE, ABILITY_TORRENT: TYPE_WATER, ABILITY_SWARM: TYPE_BUG}
const PUNCHES: Array[int] = [MOVE_ICE_PUNCH, MOVE_FIRE_PUNCH, MOVE_THUNDER_PUNCH, MOVE_MACH_PUNCH, MOVE_FOCUS_PUNCH, MOVE_DIZZY_PUNCH, MOVE_DYNAMIC_PUNCH,
	MOVE_HAMMER_ARM, MOVE_MEGA_PUNCH, MOVE_COMET_PUNCH, MOVE_METEOR_MASH, MOVE_SHADOW_PUNCH, MOVE_DRAIN_PUNCH, MOVE_BULLET_PUNCH, MOVE_SKY_UPPERCUT]
const CRITICAL_RATES: Array[int] = [16, 8, 4, 3, 2]
const NO_MIMIC: Array[int] = [MOVE_METRONOME, MOVE_STRUGGLE, MOVE_SKETCH, MOVE_MIMIC, MOVE_CHATTER]
const NO_METRONOME: Array[int] = [MOVE_SLEEP_TALK, MOVE_ASSIST, MOVE_MIRROR_MOVE, MOVE_COUNTER, MOVE_MIRROR_COAT, MOVE_PROTECT, MOVE_DETECT, MOVE_ENDURE,
	MOVE_DESTINY_BOND, MOVE_THIEF, MOVE_FOLLOW_ME, MOVE_SNATCH, MOVE_HELPING_HAND, MOVE_COVET, MOVE_TRICK, MOVE_FOCUS_PUNCH, MOVE_FEINT, MOVE_COPYCAT,
	MOVE_ME_FIRST, MOVE_SWITCHEROO]
const NO_ENCORE: Array[int] = [MOVE_TRANSFORM, MOVE_MIMIC, MOVE_SKETCH, MOVE_MIRROR_MOVE, MOVE_ENCORE, MOVE_STRUGGLE]
const NO_ME_FIRST: Array[int] = [MOVE_COUNTER, MOVE_MIRROR_COAT, MOVE_THIEF, MOVE_COVET, MOVE_FOCUS_PUNCH, MOVE_CHATTER]


## `BattleSystem_CalcMoveDamage`. [param power] and [param type] override the move's own when they are not 0;
## the type chart and the random part come after.
func _calc_move_damage(move: int, side_mask: int, field: int, power: int, type: int, from: int, to: int, critical: int) -> int:
	var row: Gen4BattleMove = _move(move)
	var real: int = TYPE_NORMAL if _ability(from) == ABILITY_NORMALIZE else (row.type if type == TYPE_NORMAL else (type if type >= Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER else type & 0x3F))
	var clear: bool = _weather_counts()
	var weather: int = field if clear else 0
	var strength: int = _power_of(move, power if power != 0 else row.power, real, from, to)
	var amount: int = 0
	if row.kind != CLASS_STATUS:
		var physical: bool = row.kind == CLASS_PHYSICAL
		var strikes: int = _attack_of(from, physical, weather)
		var stands: int = _defense_of(from, to, physical, weather)
		if row.effect == BATTLE_EFFECT_FAINT_SELF_HALVE_TARGET_DEFENSE and physical:
			stands = maxi(1, stands / 2)
		var stages: Vector2i = _stages_of(from, to, physical)
		if critical > 1:
			stages = Vector2i(maxi(stages.x, NEUTRAL), mini(stages.y, NEUTRAL))
		amount = _staged(strikes, stages.x) * strength * (mons[from].level * 2 / 5 + 2)
		amount = amount / maxi(1, _staged(stands, stages.y)) / 50
		if physical and mons[from].status & MON_CONDITION_BURN != 0 and _ability(from) != ABILITY_GUTS:
			amount /= 2
		if side_mask & (SIDE_CONDITION_REFLECT if physical else SIDE_CONDITION_LIGHT_SCREEN) != 0 and critical == 1 and row.effect != SCREEN_BREAKER:
			amount = amount * 2 / 3 if battle_type & BATTLE_TYPE_DOUBLES != 0 and _count_alive(true, to) == 2 else amount / 2
	return _spread_and_weather(move, amount, real, weather, from, to) + 2


func _spread_and_weather(move: int, amount: int, type: int, weather: int, from: int, to: int) -> int:
	if battle_type & BATTLE_TYPE_DOUBLES != 0:
		var reach: int = _move(move).range
		if reach == RANGE_ADJACENT_OPPONENTS and _count_alive(true, to) == 2 or reach == RANGE_ALL_ADJACENT and _count_alive(false, to) >= 2:
			amount = amount * 3 / 4
	if weather & FIELD_CONDITION_RAINING != 0:
		amount = amount / 2 if type == TYPE_FIRE else (amount * 15 / 10 if type == TYPE_WATER else amount)
	if weather & FIELD_CONDITION_SOLAR_DOWN != 0 and move == MOVE_SOLAR_BEAM:
		amount /= 2
	if weather & FIELD_CONDITION_SUNNY != 0:
		amount = amount / 2 if type == TYPE_WATER else (amount * 15 / 10 if type == TYPE_FIRE else amount)
	if mons[from].fx.flash_fire and type == TYPE_FIRE:
		amount = amount * 15 / 10
	return amount


func _power_of(move: int, power: int, type: int, from: int, to: int) -> int:
	var who: Gen4Battler = mons[from]
	var ability: int = _ability(from)
	power = power * power_mul / 10
	if who.effects & MOVE_EFFECT_CHARGE != 0 and type == TYPE_ELECTRIC:
		power *= 2
	if who.turn.helping_hand:
		power = power * 15 / 10
	if ability == ABILITY_TECHNICIAN and move != MOVE_STRUGGLE and power <= 60:
		power = power * 15 / 10
	power = _power_by_type(_power_with_item(move, power, type, from), type, from, to)
	if ability == ABILITY_RIVALRY and who.gender != GENDER_NONE and mons[to].gender != GENDER_NONE:
		power = power * (125 if who.gender == mons[to].gender else 75) / 100
	if ability == ABILITY_IRON_FIST and move in PUNCHES:
		power = power * 12 / 10
	return power


func _power_by_type(power: int, type: int, from: int, to: int) -> int:
	var who: Gen4Battler = mons[from]
	if type in [TYPE_FIRE, TYPE_ICE] and _ignorable_ability(from, to, ABILITY_THICK_FAT):
		power /= 2
	if type == TYPE_ELECTRIC and _any_with_effect(MOVE_EFFECT_MUD_SPORT) or type == TYPE_FIRE and _any_with_effect(MOVE_EFFECT_WATER_SPORT):
		power /= 2
	if PINCH_ABILITIES.get(_ability(from), -1) == type and who.hp <= who.max_hp() / 3:
		power = power * 150 / 100
	if type == TYPE_FIRE and _ignorable_ability(from, to, ABILITY_HEATPROOF):
		power /= 2
	if type == TYPE_FIRE and _ignorable_ability(from, to, ABILITY_DRY_SKIN):
		power = power * 125 / 100
	return power


func _power_with_item(move: int, power: int, type: int, from: int) -> int:
	var who: Gen4Battler = mons[from]
	var held: int = _item_effect(from)
	var raised: int = power * (100 + _item_power(from)) / 100
	if TYPE_ITEMS.get(held, PLATES.get(held, -1)) == type:
		return raised
	if held == HOLD_EFFECT_PIKA_SPATK_UP and who.species == SPECIES_PIKACHU:
		return power * 2
	if SPECIES_ORBS.has(held):
		var orb: Array = SPECIES_ORBS[held]
		var fake: bool = held == HOLD_EFFECT_GIRATINA_BOOST and who.volatile & VOLATILE_CONDITION_TRANSFORM != 0
		return raised if who.species == int(orb[0]) and (type == int(orb[1]) or type == int(orb[2])) and not fake else power
	var kind: int = _move(move).kind
	if held == HOLD_EFFECT_POWER_UP_PHYS and kind == CLASS_PHYSICAL or held == HOLD_EFFECT_POWER_UP_SPEC and kind == CLASS_SPECIAL:
		return raised
	return power


func _latis_glow(battler: int) -> bool: ## Soul Dew, outside the Battle Frontier.
	return _item_effect(battler) == HOLD_EFFECT_LATI_SPECIAL and battle_type & BATTLE_TYPE_FRONTIER == 0 \
			and mons[battler].species in [SPECIES_LATIOS, SPECIES_LATIAS]


func _attack_of(from: int, physical: bool, weather: int) -> int:
	var who: Gen4Battler = mons[from]
	var ability: int = _ability(from)
	var held: int = _item_effect(from)
	if not physical:
		return _special_attack_of(from, ability, held, weather)
	var body: int = who.stats[1]
	if ability == ABILITY_HUGE_POWER or ability == ABILITY_PURE_POWER:
		body *= 2
	if ability == ABILITY_SLOW_START and total_turns - who.fx.slow_start_turn < 5:
		body /= 2
	if held == HOLD_EFFECT_CHOICE_ATK:
		body = body * 150 / 100
	if held == HOLD_EFFECT_CUBONE_ATK_UP and who.species in [SPECIES_CUBONE, SPECIES_MAROWAK]:
		body *= 2
	if ability == ABILITY_HUSTLE or ability == ABILITY_GUTS and who.status != 0:
		body = body * 150 / 100
	if weather & FIELD_CONDITION_SUNNY != 0 and _count_ability(COUNT_ALIVE_BATTLERS_OUR_SIDE, from, ABILITY_FLOWER_GIFT) != 0:
		body = body * 15 / 10
	return body


func _special_attack_of(from: int, ability: int, held: int, weather: int) -> int:
	var mind: int = mons[from].stats[4]
	if held == HOLD_EFFECT_CHOICE_SPATK or _latis_glow(from):
		mind = mind * 150 / 100
	if held == HOLD_EFFECT_CLAMPERL_SPATK and mons[from].species == SPECIES_CLAMPERL:
		mind *= 2
	if ability == ABILITY_PLUS and _count_ability(COUNT_ALIVE_BATTLERS_OUR_SIDE, from, ABILITY_MINUS) != 0 \
			or ability == ABILITY_MINUS and _count_ability(COUNT_ALIVE_BATTLERS_OUR_SIDE, from, ABILITY_PLUS) != 0:
		mind = mind * 150 / 100
	return mind * 15 / 10 if weather & FIELD_CONDITION_SUNNY != 0 and ability == ABILITY_SOLAR_POWER else mind


func _defense_of(from: int, to: int, physical: bool, weather: int) -> int:
	var who: Gen4Battler = mons[to]
	var held: int = _item_effect(to)
	if physical:
		var body: int = who.stats[2]
		if held == HOLD_EFFECT_DITTO_DEF_UP and who.species == SPECIES_DITTO:
			body *= 2
		return body * 150 / 100 if _ignorable_ability(from, to, ABILITY_MARVEL_SCALE) and who.status != 0 else body
	var mind: int = who.stats[5]
	if _latis_glow(to):
		mind = mind * 150 / 100
	if held == HOLD_EFFECT_CLAMPERL_SPDEF and who.species == SPECIES_CLAMPERL:
		mind *= 2
	if weather & FIELD_CONDITION_SANDSTORM != 0 and _has_type(to, TYPE_ROCK):
		mind = mind * 15 / 10
	if weather & FIELD_CONDITION_SUNNY != 0 and _ability(from) != ABILITY_MOLD_BREAKER \
			and _count_ability(COUNT_ALIVE_BATTLERS_OUR_SIDE, to, ABILITY_FLOWER_GIFT) != 0:
		mind = mind * 15 / 10
	return mind


func _stages_of(from: int, to: int, physical: bool) -> Vector2i:
	var strikes: int = mons[from].stages[BATTLE_STAT_ATTACK if physical else BATTLE_STAT_SP_ATTACK] - NEUTRAL
	var stands: int = mons[to].stages[BATTLE_STAT_DEFENSE if physical else BATTLE_STAT_SP_DEFENSE] - NEUTRAL
	if _ability(from) == ABILITY_SIMPLE:
		strikes = clampi(strikes * 2, -NEUTRAL, NEUTRAL)
	if _ignorable_ability(from, to, ABILITY_SIMPLE):
		stands = clampi(stands * 2, -NEUTRAL, NEUTRAL)
	if _ignorable_ability(from, to, ABILITY_UNAWARE):
		strikes = 0
	if _ability(from) == ABILITY_UNAWARE:
		stands = 0
	return Vector2i(strikes + NEUTRAL, stands + NEUTRAL)


func _damage_variance(amount: int) -> int: ## `BattleSystem_CalcDamageVariance`.
	return maxi(amount * (100 - _next() % 16) / 100, 1) if amount != 0 else 0


func _critical_multiplier(from: int, to: int, boosts: int, side_mask: int) -> int: ## `BattleSystem_CalcCriticalMulti`. A suppressed Super Luck still counts.
	var who: Gen4Battler = mons[from]
	var held: int = _item_effect(from)
	var stage: int = boosts + int(held == HOLD_EFFECT_CRITRATE_UP) + int(who.ability == ABILITY_SUPER_LUCK)
	if who.volatile & VOLATILE_CONDITION_FOCUS_ENERGY != 0:
		stage += 2
	if held == HOLD_EFFECT_CHANSEY_CRITRATE_UP and who.species == SPECIES_CHANSEY or held == HOLD_EFFECT_FARFETCHD_CRITRATE_UP and who.species == SPECIES_FARFETCHD:
		stage += 2
	if _next() % CRITICAL_RATES[mini(stage, 4)] != 0 or _ignorable_ability(from, to, ABILITY_BATTLE_ARMOR) or _ignorable_ability(from, to, ABILITY_SHELL_ARMOR) \
			or side_mask & SIDE_CONDITION_LUCKY_CHANT != 0 or mons[to].effects & MOVE_EFFECT_NO_CRITICAL != 0:
		return 1
	return 3 if _ability(from) == ABILITY_SNIPER else 2


static func _can_be_mimicked(move: int) -> bool:
	return move not in NO_MIMIC


func _can_be_metronomed(battler: int, move: int) -> bool:
	return move not in NO_MIMIC and move not in NO_METRONOME and not _fails_in_gravity(move) and not _move_heal_blocked(battler, move)


func _can_be_encored(move: int) -> bool:
	return not NO_ENCORE.any(func(barred: int) -> bool: return _effect_of(barred) == _effect_of(move))


func _me_first_can_copy(move: int) -> bool:
	return not NO_ME_FIRST.any(func(barred: int) -> bool: return _effect_of(barred) == _effect_of(move))
