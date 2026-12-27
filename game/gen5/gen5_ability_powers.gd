class_name Gen5AbilityPowers
extends Gen5BattleIds

## The abilities that weigh on a number: a blow's strength, accuracy, critical hits, speed, weight, priority
## (`hand_tokusei.c`). Each rule gets the battle, the event, whose ability it is and its hook.

const PINCH: int = 3 ## Of its HP, one part.
const JUMP_KICKS: Array[int] = [Move.JUMP_KICK, Move.HI_JUMP_KICK]
const SLOW_TURNS: int = 5
const SAND_TYPES: Array[int] = [Type.GROUND, Type.ROCK, Type.STEEL]

static var rules: Dictionary = {
	Ability.THICK_FAT: {ON_ATTACK_POWER: _thick_fat}, Ability.HUGE_POWER: {ON_ATTACK_POWER: _huge_power}, Ability.PURE_POWER: {ON_ATTACK_POWER: _huge_power},
	Ability.TINTED_LENS: {ON_CALCULATION_DAMAGE: _tinted_lens}, Ability.SOLID_ROCK: {ON_CALCULATION_DAMAGE: _solid_rock},
	Ability.FILTER: {ON_CALCULATION_DAMAGE: _solid_rock}, Ability.SNIPER: {ON_CALCULATION_DAMAGE: _sniper},
	Ability.MULTISCALE: {ON_CALCULATION_DAMAGE: _multiscale}, Ability.FRIEND_GUARD: {ON_CALCULATION_DAMAGE: _friend_guard},
	Ability.BLAZE: {ON_ATTACK_POWER: _pinch.bind(Type.FIRE)}, Ability.TORRENT: {ON_ATTACK_POWER: _pinch.bind(Type.WATER)},
	Ability.OVERGROW: {ON_ATTACK_POWER: _pinch.bind(Type.GRASS)}, Ability.SWARM: {ON_ATTACK_POWER: _pinch.bind(Type.BUG)},
	Ability.GUTS: {ON_ATTACK_POWER: _guts}, Ability.PLUS: {ON_ATTACK_POWER: _plus_minus}, Ability.MINUS: {ON_ATTACK_POWER: _plus_minus},
	Ability.DEFEATIST: {ON_ATTACK_POWER: _defeatist}, Ability.RIVALRY: {ON_MOVE_POWER: _rivalry}, Ability.TECHNICIAN: {ON_MOVE_POWER: _technician},
	Ability.IRON_FIST: {ON_MOVE_POWER: _iron_fist}, Ability.RECKLESS: {ON_MOVE_POWER: _reckless}, Ability.TOXIC_BOOST: {ON_MOVE_POWER: _toxic_boost},
	Ability.FLARE_BOOST: {ON_MOVE_POWER: _flare_boost}, Ability.ANALYTIC: {ON_MOVE_POWER: _analytic}, Ability.MARVEL_SCALE: {ON_TARGET_DEFENSE: _marvel_scale},
	Ability.SAND_FORCE: {ON_MOVE_POWER: _sand_force, ON_CHECK_WEATHER_DAMAGE: _spared_by.bind(SANDSTORM)},
	Ability.HUSTLE: {ON_GET_MOVE_ACCURACY: _hustle_accuracy, ON_ATTACK_POWER: _hustle}, Ability.ADAPTABILITY: {ON_SAME_TYPE_BONUS: _adaptability},
	Ability.SOLAR_POWER: {ON_CHECK_WEATHER_DAMAGE: _solar_burn, ON_ATTACK_POWER: _solar_power},
	Ability.UNAWARE: {ON_CHECK_HIT: _unaware, ON_DECIDE_ATTACK_STAT: _unaware_of_attack, ON_DECIDE_DEFENSE_STAT: _unaware_of_defense},
	Ability.HEATPROOF: {ON_MOVE_POWER: _heatproof, ON_CONDITION_DAMAGE: _heatproof_burn}, Ability.SCRAPPY: {ON_CHECK_TYPE_EFFECTIVENESS: _scrappy},
	Ability.NORMALIZE: {ON_GET_MOVE_PARAM: _normalize}, Ability.TANGLED_FEET: {ON_GET_MOVE_ACCURACY: _tangled_feet},
	Ability.COMPOUNDEYES: {ON_GET_MOVE_ACCURACY: _compound_eyes}, Ability.VICTORY_STAR: {ON_GET_MOVE_ACCURACY: _victory_star},
	Ability.WONDER_SKIN: {ON_GET_MOVE_ACCURACY: _wonder_skin},
	Ability.SAND_VEIL: {ON_GET_MOVE_ACCURACY: _veil.bind(SANDSTORM), ON_CHECK_WEATHER_DAMAGE: _spared_by.bind(SANDSTORM)},
	Ability.SNOW_CLOAK: {ON_GET_MOVE_ACCURACY: _veil.bind(HAIL), ON_CHECK_WEATHER_DAMAGE: _spared_by.bind(HAIL)},
	Ability.OVERCOAT: {ON_CHECK_WEATHER_DAMAGE: _overcoat}, Ability.SWIFT_SWIM: {ON_CALCULATION_SPEED: _fast_in.bind(RAIN)},
	Ability.CHLOROPHYLL: {ON_CALCULATION_SPEED: _fast_in.bind(SUN)},
	Ability.SAND_RUSH: {ON_CALCULATION_SPEED: _fast_in.bind(SANDSTORM), ON_CHECK_WEATHER_DAMAGE: _spared_by.bind(SANDSTORM)},
	Ability.QUICK_FEET: {ON_CALCULATION_SPEED: _quick_feet}, Ability.UNBURDEN: {ON_ITEM_SET_DECIDE: _unburden, ON_CALCULATION_SPEED: _unburdened},
	Ability.SLOW_START: {
		ON_MEMBER_IN: _slow_start, ON_ROTATION_IN: _slow_start_turned, ON_CHANGE_ABILITY_AFTER: _slow_start, ON_CALCULATION_SPEED: _slow_speed,
		ON_ATTACK_POWER: _slow_attack, ON_TURN_CHECK_END: _slow_start_ends,
	},
	Ability.HEAVY_METAL: {ON_GET_WEIGHT_RATIO: _weighs.bind(X2)}, Ability.LIGHT_METAL: {ON_GET_WEIGHT_RATIO: _weighs.bind(X0_5)},
	Ability.STALL: {ON_CHECK_SPECIAL_PRIORITY: _stall}, Ability.PRANKSTER: {ON_GET_MOVE_PRIORITY: _prankster},
	Ability.SUPER_LUCK: {ON_CHECK_CRITICAL: _super_luck}, Ability.SKILL_LINK: {ON_CHECK_MULTIHIT_HITS: _skill_link},
	Ability.STENCH: {ON_GET_FLINCH_CHANCE: _stench},
	Ability.SERENE_GRACE: {ON_CHECK_MOVE_ADD_CONDITION: _serene_grace, ON_STAT_CHANGE_CHANCE: _serene_grace, ON_GET_FLINCH_CHANCE: _serene_flinch},
	Ability.SHEER_FORCE: {
		ON_MOVE_POWER: _sheer_force, ON_CHECK_MOVE_ADD_CONDITION: _sheer_no_effect, ON_STAT_CHANGE_CHANCE: _sheer_no_effect, ON_GET_FLINCH_CHANCE: _sheer_flinch,
		ON_DAMAGE_END_1: _sheer_quiet,
	},
	Ability.ROCK_HEAD: {ON_CALCULATION_RECOIL: _rock_head},
}


static func _thick_fat(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.type in [Type.ICE, Type.FIRE]:
		e.scale(X0_5)


static func _huge_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.move(e.move).category == PHYSICAL:
		e.scale(X2)


static func _tinted_lens(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.effectiveness in [QUARTER, HALF]:
		e.scale(X2)


static func _solid_rock(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.effectiveness > NORMAL_DAMAGE:
		e.scale(0xC00)


static func _sniper(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.critical != 0:
		e.scale(X1_5)


static func _multiscale(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and b.mons[mon].is_full():
		e.scale(X0_5)


static func _friend_guard(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender != mon and b.are_allies(mon, e.defender):
		e.scale(0xC00)


static func _pinch(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, type: int) -> void:
	if e.attacker == mon and b.mons[mon].hp <= b.mons[mon].max_hp / PINCH and e.type == type:
		e.scale(X1_5)


static func _guts(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[mon].status() != 0 and b.move(e.move).category == PHYSICAL:
		e.scale(X1_5)


static func _plus_minus(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon or b.move(e.move).category != SPECIAL:
		return
	for ally: int in b.standing(b.ALL_SIDE, b.place_held(mon)):
		if ally != mon and b.mons[ally].active_ability() in [Ability.PLUS, Ability.MINUS]:
			e.scale(X1_5)
			return


static func _defeatist(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[mon].hp <= b.mons[mon].max_hp / 2:
		e.scale(X0_5)


static func _rivalry(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var own: int = b.mons[mon].gender
	var its: int = b.mons[e.defender].gender
	if own != Gen5Battler.GENDERLESS and its != Gen5Battler.GENDERLESS:
		e.scale(0x1400 if own == its else 0xC00)


static func _technician(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.power <= 60:
		e.scale(X1_5)


static func _iron_fist(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.has_move_flag(e.move, PUNCH):
		e.scale(X1_2)


static func _reckless(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and (b.move(e.move).recoil != 0 or e.move in JUMP_KICKS):
		e.scale(X1_2)


static func _toxic_boost(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[mon].has(POISON) and e.category == PHYSICAL:
		e.scale(X1_5)


static func _flare_boost(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[mon].has(BURN) and e.category == SPECIAL:
		e.scale(X1_5)


static func _analytic(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and not b.lists.has(&"delayed", e.move) and b.is_last(mon):
		e.scale(X1_3)


static func _marvel_scale(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and b.mons[mon].status() != 0 and e.category == PHYSICAL:
		e.scale(X1_5)


static func _sand_force(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.weather_now() == SANDSTORM and e.type in SAND_TYPES:
		e.scale(X1_3)


static func _spared_by(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, weather: int) -> void:
	if e.mon == mon and e.damage > 0 and e.weather == weather:
		e.claim(&"fail")


static func _overcoat(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.damage > 0:
		e.claim(&"fail")


static func _hustle(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.move(e.move).category == PHYSICAL:
		e.attack = b.fixed_round(e.attack, X1_5)


static func _hustle_accuracy(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.move(e.move).category == PHYSICAL:
		e.scale(0xCCD)


static func _adaptability(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.same_type != 0:
		e.ratio = X2


static func _solar_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.weather_now() == SUN and b.move(e.move).category == SPECIAL:
		e.scale(X1_5)


static func _solar_burn(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.weather == SUN:
		b.pop(mon, true)
		b.hurt(mon, b.mons[mon].part_of_hp(8))
		b.pop(mon, false)


static func _unaware(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.evasion_stage = NEUTRAL
	elif e.defender == mon:
		e.accuracy_stage = NEUTRAL


static func _unaware_of_attack(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon:
		e.flag = 1


static func _unaware_of_defense(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.flag = 1


static func _heatproof(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.type == Type.FIRE:
		e.scale(X0_5)


static func _heatproof_burn(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.condition == BURN:
		e.damage = maxi(1, e.damage / 2)


static func _scrappy(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.defender_type == Type.GHOST:
		e.claim(&"ignored")


static func _normalize(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		e.type = Type.NORMAL


static func _tangled_feet(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and b.mons[mon].has(CONFUSION):
		e.scale(X0_5)


static func _compound_eyes(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.scale(X1_3)


static func _victory_star(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if b.are_allies(mon, e.attacker):
		e.scale(0x119A)


static func _wonder_skin(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.category == STATUS and e.accuracy > 50:
		e.accuracy = 50


static func _veil(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, weather: int) -> void:
	if e.defender == mon and b.weather_now() == weather:
		e.scale(0xCCD)


static func _fast_in(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, weather: int) -> void:
	if e.mon == mon and b.weather_now() == weather:
		e.scale(X2)


static func _quick_feet(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.mons[mon].status() != 0:
		e.scale(X1_5)
		e.flag = 0


static func _unburden(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.item == 0 and b.mons[mon].item != 0:
		hook.work[0] = 1


static func _unburdened(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and hook.work[0] == 1 and b.mons[mon].item == 0:
		e.scale(X2)


static func _slow_start(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void: ## [member Gen5BattleHook.work]: begun, turns, whether it is over.
	if e.mon == mon:
		_begin_slowly(b, mon, hook)


static func _slow_start_turned(b: Gen5Battle, _e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if hook.work[0] == 0:
		_begin_slowly(b, mon, hook)


static func _begin_slowly(b: Gen5Battle, mon: int, hook: Gen5BattleHook) -> void:
	hook.work[0] = 1
	hook.work[1] = 0
	hook.work[2] = 0
	b.announce([b.SET, 0x1F0, mon], mon)


static func _is_slow(hook: Gen5BattleHook) -> bool:
	return hook.work[0] != 0 and hook.work[2] == 0


static func _slow_speed(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and _is_slow(hook):
		e.scale(X0_5)


static func _slow_attack(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and _is_slow(hook) and b.move(e.move).category == PHYSICAL:
		e.scale(X0_5)


static func _slow_start_ends(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon != mon or hook.work[2] != 0:
		return
	if hook.work[1] < SLOW_TURNS:
		var act: Gen5BattleOrder.Action = b.pending(mon)
		if act == null or act.kind == Gen5BattleOrder.ACT_CHANGE:
			return
		hook.work[1] += 1
	if hook.work[1] >= SLOW_TURNS:
		b.announce([b.SET, 0x1F3, mon])
		hook.work[2] = 1


static func _weighs(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, ratio: int) -> void:
	if e.mon == mon:
		e.scale(ratio)


static func _stall(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		e.special_priority = 0


static func _prankster(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.move(e.move).category == STATUS:
		e.priority += 1


static func _super_luck(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.crit_stage += 1


static func _skill_link(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.flag = 1


static func _stench(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.flinch == 0:
		e.chance = 10


static func _serene_grace(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.chance *= 2


static func _serene_flinch(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"critical")


static func _gives_up_effect(b: Gen5Battle, number: int) -> bool: ## Whether Sheer Force trades the move's side effect for power.
	var spec: Gen5MoveSpec = b.move(number)
	if spec.flinch != 0 or number == Move.SECRET_POWER:
		return true
	match spec.quality:
		DAMAGE_INFLICT:
			return spec.condition != BIND
		DAMAGE_LOWER_STATS:
			return true
		DAMAGE_USER_STATS:
			return spec.changes.all(func(change: Array) -> bool: return change[1] >= 0)
	return false


static func _sheer_force(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and _gives_up_effect(b, e.move):
		e.scale(X1_3)


static func _sheer_no_effect(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and _gives_up_effect(b, e.move):
		e.claim(&"fail")


static func _sheer_flinch(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"fail")


static func _sheer_quiet(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and _gives_up_effect(b, e.move):
		e.skip = 1


static func _rock_head(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"fail")
