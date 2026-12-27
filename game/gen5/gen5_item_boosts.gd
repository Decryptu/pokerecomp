class_name Gen5ItemBoosts
extends Gen5BattleIds

## The held items that weigh on a number for as long as they are held (`hand_item.c`). What each is worth is
## in its record.

const LONG_BIND: int = 8

static var rules: Dictionary = _made()


static func _made() -> Dictionary:
	var out: Dictionary = {
		Item.BRIGHT_POWDER: {ON_GET_MOVE_ACCURACY: _harder_to_hit}, Item.LAX_INCENSE: {ON_GET_MOVE_ACCURACY: _harder_to_hit},
		Item.WIDE_LENS: {ON_GET_MOVE_ACCURACY: _more}, Item.ZOOM_LENS: {ON_GET_MOVE_ACCURACY: _zoom_lens}, Item.LAGGING_TAIL: {ON_CHECK_SPECIAL_PRIORITY: _last},
		Item.FULL_INCENSE: {ON_CHECK_SPECIAL_PRIORITY: _last}, Item.SCOPE_LENS: {ON_CHECK_CRITICAL: _sharper.bind(1, [])},
		Item.RAZOR_CLAW: {ON_CHECK_CRITICAL: _sharper.bind(1, [])}, Item.LUCKY_PUNCH: {ON_CHECK_CRITICAL: _sharper.bind(2, [Species.CHANSEY])},
		Item.STICK: {ON_CHECK_CRITICAL: _sharper.bind(2, [Species.FARFETCHD])}, Item.MUSCLE_BAND: {ON_MOVE_POWER: _more_of.bind(PHYSICAL)},
		Item.WISE_GLASSES: {ON_MOVE_POWER: _more_of.bind(SPECIAL)}, Item.DEEP_SEA_TOOTH: {ON_ATTACK_POWER: _own_attack.bind([Species.CLAMPERL], SPECIAL, X2)},
		Item.LIGHT_BALL: {ON_ATTACK_POWER: _own_attack.bind([Species.PIKACHU], STATUS, X2), ON_USE_TEMP_ITEM: _thrown_ailment.bind(PARALYSIS)},
		Item.THICK_CLUB: {ON_ATTACK_POWER: _own_attack.bind([Species.CUBONE, Species.MAROWAK], PHYSICAL, X2)},
		Item.DEEP_SEA_SCALE: {ON_TARGET_DEFENSE: _own_defense.bind([Species.CLAMPERL], SPECIAL, X2)}, Item.METAL_POWDER: {ON_TARGET_DEFENSE: _metal_powder},
		Item.SOUL_DEW: {
			ON_ATTACK_POWER: _own_attack.bind([Species.LATIAS, Species.LATIOS], SPECIAL, X1_5),
			ON_TARGET_DEFENSE: _own_defense.bind([Species.LATIAS, Species.LATIOS], SPECIAL, X1_5),
		},
		Item.EVIOLITE: {ON_TARGET_DEFENSE: _eviolite}, Item.QUICK_POWDER: {ON_CALCULATION_SPEED: _quick_powder},
		Item.CHOICE_BAND: _choice(ON_ATTACK_POWER, _chosen_attack.bind(PHYSICAL)), Item.CHOICE_SPECS: _choice(ON_ATTACK_POWER, _chosen_attack.bind(SPECIAL)),
		Item.CHOICE_SCARF: _choice(ON_CALCULATION_SPEED, _speed.bind(X1_5)), Item.EXPERT_BELT: {ON_CALCULATION_DAMAGE: _expert_belt},
		Item.LIFE_ORB: {ON_CALCULATION_DAMAGE: _more, ON_DAMAGE_END_4: _life_orb}, Item.METRONOME: {ON_CALCULATION_DAMAGE: _metronome},
		Item.IRON_BALL: {ON_CALCULATION_SPEED: _speed.bind(X0_5), ON_CHECK_FLOATING: _iron_ball}, Item.FLOAT_STONE: {ON_GET_WEIGHT_RATIO: _speed.bind(X0_5)},
		Item.GRIP_CLAW: {ON_MOVE_CONDITION_CONTINUE: _grip_claw}, Item.BINDING_BAND: {ON_MOVE_CONDITION_CONTINUE: _binding_band},
		Item.LIGHT_CLAY: {ON_CHECK_SIDE_EFFECT_PARAM: _light_clay}, Item.BIG_ROOT: {ON_CALCULATION_DRAIN: _more},
		Item.ICY_ROCK: {ON_MOVE_WEATHER_TURNS: _longer.bind(HAIL)}, Item.SMOOTH_ROCK: {ON_MOVE_WEATHER_TURNS: _longer.bind(SANDSTORM)},
		Item.HEAT_ROCK: {ON_MOVE_WEATHER_TURNS: _longer.bind(SUN)}, Item.DAMP_ROCK: {ON_MOVE_WEATHER_TURNS: _longer.bind(RAIN)},
		Item.GRISEOUS_ORB: {ON_MOVE_POWER: _orb.bind(Species.GIRATINA, Type.GHOST)}, Item.LUSTROUS_ORB: {ON_MOVE_POWER: _orb.bind(Species.PALKIA, Type.WATER)},
		Item.ADAMANT_ORB: {ON_MOVE_POWER: _orb.bind(Species.DIALGA, Type.STEEL)}, Item.RING_TARGET: {ON_CHECK_TYPE_EFFECTIVENESS: _ring_target},
		Item.KINGS_ROCK: {ON_GET_FLINCH_CHANCE: _flinches, ON_USE_TEMP_ITEM: _thrown_flinch},
		Item.RAZOR_FANG: {ON_GET_FLINCH_CHANCE: _flinches, ON_USE_TEMP_ITEM: _thrown_flinch},
	}
	for number: int in [Item.MACHO_BRACE, Item.POWER_BRACER, Item.POWER_BELT, Item.POWER_LENS, Item.POWER_BAND, Item.POWER_ANKLET, Item.POWER_WEIGHT]:
		out[number] = {ON_CALCULATION_SPEED: _speed.bind(X0_5)}
	for pair: Array in _by_type():
		out[pair[0]] = {ON_MOVE_POWER: _more_by_type.bind(pair[1])}
	out[Item.POISON_BARB][ON_USE_TEMP_ITEM] = _thrown_ailment.bind(POISON)
	return out


static func _by_type() -> Array[Array]:
	return [
		[Item.SILVER_POWDER, Type.BUG], [Item.INSECT_PLATE, Type.BUG], [Item.SOFT_SAND, Type.GROUND], [Item.EARTH_PLATE, Type.GROUND],
		[Item.HARD_STONE, Type.ROCK], [Item.STONE_PLATE, Type.ROCK], [Item.ROCK_INCENSE, Type.ROCK], [Item.MIRACLE_SEED, Type.GRASS],
		[Item.MEADOW_PLATE, Type.GRASS], [Item.ROSE_INCENSE, Type.GRASS], [Item.BLACK_GLASSES, Type.DARK], [Item.DREAD_PLATE, Type.DARK],
		[Item.BLACK_BELT, Type.FIGHTING], [Item.FIST_PLATE, Type.FIGHTING], [Item.MAGNET, Type.ELECTRIC], [Item.ZAP_PLATE, Type.ELECTRIC],
		[Item.METAL_COAT, Type.STEEL], [Item.IRON_PLATE, Type.STEEL], [Item.MYSTIC_WATER, Type.WATER], [Item.SPLASH_PLATE, Type.WATER],
		[Item.WAVE_INCENSE, Type.WATER], [Item.SEA_INCENSE, Type.WATER], [Item.SHARP_BEAK, Type.FLYING], [Item.SKY_PLATE, Type.FLYING],
		[Item.POISON_BARB, Type.POISON], [Item.TOXIC_PLATE, Type.POISON], [Item.NEVER_MELT_ICE, Type.ICE], [Item.ICICLE_PLATE, Type.ICE],
		[Item.SPELL_TAG, Type.GHOST], [Item.SPOOKY_PLATE, Type.GHOST], [Item.TWISTED_SPOON, Type.PSYCHIC], [Item.MIND_PLATE, Type.PSYCHIC],
		[Item.ODD_INCENSE, Type.PSYCHIC], [Item.CHARCOAL, Type.FIRE], [Item.FLAME_PLATE, Type.FIRE], [Item.DRAGON_FANG, Type.DRAGON],
		[Item.DRACO_PLATE, Type.DRAGON], [Item.SILK_SCARF, Type.NORMAL],
	]


static func worth(b: Gen5Battle, hook: Gen5BattleHook) -> int:
	return b.item(hook.id)["hold_effect_parameter"]


static func _raised(b: Gen5Battle, hook: Gen5BattleHook) -> int: ## Its percentage more, as a ratio.
	return (100 + worth(b, hook)) * X1 / 100


static func _more(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.scale(_raised(b, hook))


static func _more_of(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, category: int) -> void:
	if e.attacker == mon and b.move(e.move).category == category:
		e.scale(_raised(b, hook))


static func _more_by_type(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, type: int) -> void:
	if e.attacker == mon and e.type == type:
		e.scale(_raised(b, hook))


static func _orb(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, species: int, type: int) -> void:
	if e.attacker == mon and b.mons[mon].species == species and e.type in [Type.DRAGON, type]:
		e.scale(X1_2 if species == Species.GIRATINA else _raised(b, hook))


static func _harder_to_hit(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.defender == mon:
		e.scale((100 - worth(b, hook)) * X1 / 100)


static func _zoom_lens(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[e.defender].has_turn_flag(TURN_ACTED):
		e.scale(_raised(b, hook))


static func _last(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		e.special_priority = 0


static func _sharper(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, stages: int, whose: Array) -> void:
	if e.attacker == mon and (whose.is_empty() or b.mons[mon].species in whose):
		e.crit_stage += stages


static func _own_attack(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, whose: Array, category: int, ratio: int) -> void:
	if e.attacker == mon and b.mons[mon].species in whose and category in [STATUS, b.move(e.move).category]:
		e.scale(ratio)


static func _own_defense(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, whose: Array, category: int, ratio: int) -> void:
	if e.defender == mon and b.mons[mon].species in whose and e.category == category:
		e.scale(ratio)


static func _is_plain_ditto(b: Gen5Battle, mon: int) -> bool:
	return b.mons[mon].species == Species.DITTO and not b.mons[mon].transformed


static func _metal_powder(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.category == PHYSICAL and _is_plain_ditto(b, mon):
		e.scale(X2)


static func _quick_powder(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and _is_plain_ditto(b, mon):
		e.scale(X2)


static func _eviolite(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and not b.data.evolutions(b.mons[mon].species).is_empty():
		e.scale(X1_5)


static func _choice(moment: int, answer: Callable) -> Dictionary:
	return {ON_CALL_MOVE: _choice_locks, ON_ITEM_SET_DECIDE: _choice_frees, moment: answer}


static func _choice_locks(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.move != Move.STRUGGLE:
		b.afflict(mon, mon, CHOICE_LOCK, Gen5Condition.permanent(0, e.move), {"over": b.OVER})


static func _choice_frees(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.end_condition(b.mons[mon], CHOICE_LOCK)


static func _chosen_attack(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, category: int) -> void:
	if e.attacker == mon and b.move(e.move).category == category:
		e.scale(X1_5)


static func _speed(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, ratio: int) -> void:
	if e.mon == mon:
		e.scale(ratio)


static func _iron_ball(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		e.claim(&"fail")


static func _expert_belt(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.effectiveness > NORMAL_DAMAGE:
		e.scale(_raised(b, hook))


static func _life_orb(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.hurt(mon, b.mons[mon].part_of_hp(10), [b.SET, 0x3F5, mon])


static func _metronome(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	var own: Gen5Battler = b.mons[mon]
	if e.attacker == mon and not b.lists.has(&"delayed", e.move) and own.in_a_row >= 1 and own.last_move == e.move:
		e.scale(mini(200, 100 + worth(b, hook) * own.in_a_row) * X1 / 100)


static func _grip_claw(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.condition == BIND:
		e.param = Gen5Condition.with_turns(e.param, LONG_BIND)


static func _binding_band(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.param = Gen5Condition.with_flag(e.param, true)


static func _light_clay(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.effect in [REFLECT, LIGHT_SCREEN]:
		e.param = Gen5Condition.lengthened(e.param, worth(b, hook))


static func _longer(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, weather: int) -> void:
	if e.attacker == mon and e.weather == weather:
		e.turns = worth(b, hook)


static func _ring_target(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if b.simulating == 0 and e.defender == mon:
		e.claim(&"ignored")


static func _flinches(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.flinch == 0:
		e.chance = worth(b, hook)


static func _thrown_flinch(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.flinch(mon, b.AT_ONCE)


static func _thrown_ailment(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, condition: int) -> void:
	if e.mon == mon:
		b.afflict(e.attacker, mon, condition, b.usual_condition(condition, mon))
