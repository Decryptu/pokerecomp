class_name Gen5MovePowers
extends Gen5BattleIds

## The moves whose power, type, damage or aim follows a rule of its own (`hand_waza.c`). What a move's record
## says is the engine's; nothing here speaks for another Pokémon than the one that uses it.

const NOT_THERE: int = -1 ## No Pokémon left for Beat Up.
const FLAIL: Array[Array] = [[1, 200], [4, 150], [9, 100], [16, 80], [32, 40], [48, 20]] ## In 48ths of its HP, and the power.
const MAGNITUDES: Array[Array] = [[5, 10], [15, 30], [35, 50], [65, 70], [85, 90], [95, 110], [100, 150]] ## Of a hundred, and the power.
const TRUMP: Array[int] = [200, 80, 60, 50, 40] ## By the PP left.
const LOW_KICK: Array[Array] = [[2000, 120], [1000, 100], [500, 80], [250, 60], [100, 40], [0, 20]] ## From how heavy.
const HEAVY_SLAM: Array[int] = [40, 40, 60, 80, 100, 120] ## By how many times heavier.
const ELECTRO_BALL: Array[int] = [40, 60, 80, 120, 150] ## By how many times faster.
const ECHOES: Array[int] = [40, 80, 120, 160, 200]
const PLATES: Dictionary = {
	Item.FLAME_PLATE: Type.FIRE, Item.SPLASH_PLATE: Type.WATER, Item.ZAP_PLATE: Type.ELECTRIC, Item.MEADOW_PLATE: Type.GRASS, Item.ICICLE_PLATE: Type.ICE,
	Item.FIST_PLATE: Type.FIGHTING, Item.TOXIC_PLATE: Type.POISON, Item.EARTH_PLATE: Type.GROUND, Item.SKY_PLATE: Type.FLYING, Item.MIND_PLATE: Type.PSYCHIC,
	Item.INSECT_PLATE: Type.BUG, Item.STONE_PLATE: Type.ROCK, Item.SPOOKY_PLATE: Type.GHOST, Item.DRACO_PLATE: Type.DRAGON, Item.DREAD_PLATE: Type.DARK,
	Item.IRON_PLATE: Type.STEEL,
}
const DRIVES: Dictionary = {
	Item.DOUSE_DRIVE: [Type.WATER, 1], Item.SHOCK_DRIVE: [Type.ELECTRIC, 2], Item.BURN_DRIVE: [Type.FIRE, 3], Item.CHILL_DRIVE: [Type.ICE, 4],
}
const WEATHER_BALLS: Dictionary = {SUN: [Type.FIRE, 1], RAIN: [Type.WATER, 4], SANDSTORM: [Type.ROCK, 3], HAIL: [Type.ICE, 2]}

static var rules: Dictionary = _made()


static func _made() -> Dictionary:
	var out: Dictionary = {
		Move.SUPER_FANG: {ON_FIXED_DAMAGE: _super_fang}, Move.DRAGON_RAGE: {ON_FIXED_DAMAGE: _fixed.bind(40)}, Move.SONIC_BOOM: {ON_FIXED_DAMAGE: _fixed.bind(20)},
		Move.SEISMIC_TOSS: {ON_FIXED_DAMAGE: _by_level}, Move.NIGHT_SHADE: {ON_FIXED_DAMAGE: _by_level}, Move.PSYWAVE: {ON_FIXED_DAMAGE: _psywave},
		Move.ENDEAVOR: {ON_CHECK_NO_EFFECT_2: _endeavor_fails, ON_FIXED_DAMAGE: _endeavor},
		Move.TRIPLE_KICK: {ON_MOVE_BASE_POWER: _triple_kick, ON_CHECK_MULTIHIT_HITS: _each_hits},
		Move.GYRO_BALL: {ON_MOVE_BASE_POWER: _gyro_ball}, Move.REVENGE: {ON_MOVE_BASE_POWER: _revenge}, Move.AVALANCHE: {ON_MOVE_BASE_POWER: _revenge},
		Move.FLAIL: {ON_MOVE_BASE_POWER: _flail}, Move.REVERSAL: {ON_MOVE_BASE_POWER: _flail}, Move.FACADE: {ON_MOVE_POWER: _facade},
		Move.PAYBACK: {ON_MOVE_BASE_POWER: _against_flagged.bind(TURN_ACTED)}, Move.ASSURANCE: {ON_MOVE_BASE_POWER: _against_flagged.bind(TURN_HURT)},
		Move.ERUPTION: {ON_MOVE_BASE_POWER: _eruption}, Move.WATER_SPOUT: {ON_MOVE_BASE_POWER: _eruption}, Move.WRING_OUT: {ON_MOVE_BASE_POWER: _crush_grip},
		Move.CRUSH_GRIP: {ON_MOVE_BASE_POWER: _crush_grip}, Move.BRINE: {ON_MOVE_POWER: _brine}, Move.RETURN: {ON_MOVE_BASE_POWER: _return.bind(false)},
		Move.FRUSTRATION: {ON_MOVE_BASE_POWER: _return.bind(true)},
		Move.WAKE_UP_SLAP: {ON_MOVE_BASE_POWER: _against_ailing.bind(SLEEP), ON_DAMAGE_END_2: _heals.bind(SLEEP)},
		Move.SMELLING_SALT: {ON_MOVE_BASE_POWER: _against_ailing.bind(PARALYSIS), ON_DAMAGE_END_2: _heals.bind(PARALYSIS)},
		Move.PRESENT: {ON_CHECK_DAMAGE_TO_RECOVER: _present, ON_APPLY_DAMAGE_TO_RECOVER: _present_heals, ON_MOVE_BASE_POWER: _present_power},
		Move.TRUMP_CARD: {ON_MOVE_BASE_POWER: _trump_card}, Move.PUNISHMENT: {ON_MOVE_BASE_POWER: _punishment}, Move.FURY_CUTTER: {ON_MOVE_BASE_POWER: _fury_cutter},
		Move.LOW_KICK: {ON_MOVE_BASE_POWER: _low_kick}, Move.GRASS_KNOT: {ON_MOVE_BASE_POWER: _low_kick},
		Move.WEATHER_BALL: {ON_GET_MOVE_PARAM: _weather_ball, ON_MOVE_BASE_POWER: _weather_ball_power}, Move.TWISTER: finds(STAYS_FLYING, ON_MOVE_BASE_POWER),
		Move.GUST: finds(STAYS_FLYING, ON_MOVE_BASE_POWER), Move.SKY_UPPERCUT: finds(STAYS_FLYING), Move.EARTHQUAKE: finds(STAYS_DIGGING, ON_CALCULATION_DAMAGE),
		Move.SURF: finds(STAYS_DIVING, ON_CALCULATION_DAMAGE), Move.THUNDER: _storm(), Move.HURRICANE: _storm(),
		Move.BLIZZARD: {ON_CHECK_ALWAYS_HIT: _sure_in.bind(HAIL)},
		Move.MAGNITUDE: finds(STAYS_DIGGING, ON_CALCULATION_DAMAGE).merged({ON_MOVE_EXECUTE_START: _magnitude, ON_MOVE_BASE_POWER: _magnitude_power}),
		Move.STOMP: {ON_CALCULATION_DAMAGE: _double_against.bind(STAYS_MINIMIZED)}, Move.STEAMROLLER: {ON_CALCULATION_DAMAGE: _double_against.bind(STAYS_MINIMIZED)},
		Move.JUDGMENT: {ON_GET_MOVE_PARAM: _judgment}, Move.TECHNO_BLAST: {ON_GET_MOVE_PARAM: _techno_blast},
		Move.HIDDEN_POWER: {ON_GET_MOVE_PARAM: _hidden_power, ON_MOVE_BASE_POWER: _hidden_power_power},
		Move.BEAT_UP: {ON_CHECK_MULTIHIT_HITS: _beat_up, ON_MOVE_BASE_POWER: _beat_up_power},
		Move.VENOSHOCK: {ON_MOVE_POWER: _venoshock}, Move.HEX: {ON_MOVE_BASE_POWER: _hex}, Move.ACROBATICS: {ON_MOVE_BASE_POWER: _acrobatics},
		Move.STORED_POWER: {ON_MOVE_BASE_POWER: _stored_power}, Move.HEAVY_SLAM: {ON_MOVE_BASE_POWER: _heavy_slam},
		Move.HEAT_CRASH: {ON_MOVE_BASE_POWER: _heavy_slam},
		Move.ELECTRO_BALL: {ON_MOVE_BASE_POWER: _electro_ball}, Move.ECHOED_VOICE: {ON_MOVE_BASE_POWER: _echoed_voice}, Move.RETALIATE: {ON_MOVE_POWER: _retaliate},
		Move.FOUL_PLAY: {ON_DECIDE_ATTACK_STAT: _foul_play}, Move.PSYSHOCK: {ON_DECIDE_DEFENSE_STAT: _psyshock}, Move.PSYSTRIKE: {ON_DECIDE_DEFENSE_STAT: _psyshock},
		Move.SECRET_SWORD: {ON_DECIDE_DEFENSE_STAT: _psyshock}, Move.CHIP_AWAY: {ON_DECIDE_DEFENSE_STAT: _bare_defense, ON_CHECK_HIT: _bare_evasion},
		Move.SACRED_SWORD: {ON_DECIDE_DEFENSE_STAT: _bare_defense, ON_CHECK_HIT: _bare_evasion}, Move.FUSION_FLARE: {ON_MOVE_POWER: _fusion.bind(Move.FUSION_BOLT)},
		Move.FUSION_BOLT: {ON_MOVE_POWER: _fusion.bind(Move.FUSION_FLARE)}, Move.FINAL_GAMBIT: {ON_FIXED_DAMAGE: _final_gambit, ON_DAMAGE_DETERMINE: _falls},
		Move.EXPLOSION: _explosion(), Move.SELFDESTRUCT: _explosion(), Move.FALSE_SWIPE: {ON_CHECK_ENDURE: _false_swipe},
		Move.THUNDER_WAVE: {ON_CHECK_TYPE_IMMUNITY_ENABLED: _thunder_wave},
		Move.ROUND: {ON_MOVE_EXECUTE_START: _round, ON_MOVE_BASE_POWER: _round_power}, Move.GROWTH: {ON_MOVE_STAT_CHANGE_VALUE: _growth},
	}
	for move: int in [Move.COUNTER, Move.MIRROR_COAT, Move.METAL_BURST]:
		var category: int = [PHYSICAL, SPECIAL, STATUS][[Move.COUNTER, Move.MIRROR_COAT, Move.METAL_BURST].find(move)]
		out[move] = {
			ON_CHECK_MOVE_FAIL_LATE: _counter_fails.bind(category), ON_DECIDE_MOVE_TARGET: _counter_aims.bind(category),
			ON_FIXED_DAMAGE: _counter.bind(category, X2 if category != STATUS else X1_5),
		}
	return out


static func _fixed(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, damage: int) -> void:
	if e.attacker == mon:
		e.fixed = damage


static func _super_fang(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.fixed = maxi(1, b.mons[e.defender].hp / 2)


static func _by_level(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.fixed = b.mons[mon].level


static func _psywave(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.fixed = maxi(1, b.mons[mon].level * (b.roll(101) + 50) / 100)


static func _endeavor_fails(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[e.defender].hp <= b.mons[mon].hp:
		e.claim(&"no_effect")


static func _endeavor(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		var gap: int = b.mons[e.defender].hp - b.mons[mon].hp
		e.fixed = gap if gap >= 0 else 1


static func _final_gambit(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.fixed = b.mons[mon].hp


static func _hit_back(b: Gen5Battle, mon: int, category: int) -> Dictionary: ## The latest hit of this turn, by a foe with such a move.
	for hit: Dictionary in b.mons[mon].hits[0]:
		if not b.are_allies(mon, hit["attacker"]) and category in [STATUS, b.move(hit["move"]).category]:
			return hit
	return {}


static func _counter_fails(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, category: int) -> void:
	if e.mon == mon and _hit_back(b, mon, category).is_empty():
		e.claim(&"cause", b.NO_REASON)


static func _counter_aims(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, category: int) -> void:
	var hit: Dictionary = _hit_back(b, mon, category) if e.attacker == mon else {}
	if hit.is_empty():
		return
	var target: int = hit["attacker"]
	if b.place_of(target) == NOWHERE:
		target = b.holder_id(hit["position"]) if hit["position"] != NOWHERE else NOBODY
		if target == NOBODY:
			var place: int = b.usual_place(b.mons[mon], Move.POUND)
			target = b.holder_id(place) if place != NOWHERE else NOBODY
		if target == NOBODY:
			target = hit["attacker"]
	e.claim(&"defender", target)


static func _counter(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, category: int, ratio: int) -> void:
	var hit: Dictionary = _hit_back(b, mon, category) if e.attacker == mon else {}
	if not hit.is_empty():
		e.fixed = b.fixed_round(hit["damage"], ratio)


static func _times(e: Gen5BattleEvent, by: int) -> void: ## `MultiplyBasePower`.
	e.claim(&"power", e.power * by)


static func _triple_kick(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		hook.work[0] += 1
		e.claim(&"power", hook.work[0] * 10)


static func _each_hits(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"each_hit")


static func _gyro_ball(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		var own: int = maxi(1, b.speed_of(b.mons[mon], false))
		e.claim(&"power", mini(150, 25 * b.speed_of(b.mons[e.defender], false) / own + 1))


static func _revenge(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[mon].hits[0].any(func(hit: Dictionary) -> bool: return hit["attacker"] == e.defender and hit["damage"] != 0):
		_times(e, 2)


static func _flail(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var share: int = maxi(1, b.mons[mon].hp * 48 / b.mons[mon].max_hp)
	for row: Array in FLAIL:
		if share <= row[0]:
			e.claim(&"power", row[1])
			return


static func _facade(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[mon].status() in [POISON, PARALYSIS, BURN]:
		e.scale(X2)


static func _against_flagged(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, flag: int) -> void:
	if e.attacker == mon and b.mons[e.defender].has_turn_flag(flag):
		_times(e, 2)


static func _eruption(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"power", maxi(1, b.move(hook.id).power * b.mons[mon].hp / b.mons[mon].max_hp))


static func _crush_grip(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"power", maxi(1, maxi(1, b.fixed_round(120, b.mons[e.defender].hp_ratio())) / 100))


static func _brine(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[e.defender].hp_ratio() <= 50 * X1:
		e.scale(X2)


static func _return(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, missing: bool) -> void:
	if e.attacker == mon:
		var friendship: int = int(b.mons[mon].record["friendship"])
		e.claim(&"power", maxi(1, (255 - friendship if missing else friendship) * 10 / 25))


static func _against_ailing(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, condition: int) -> void:
	if e.attacker == mon and b.mons[e.defender].substitute == 0 and b.mons[e.defender].has(condition):
		_times(e, 2)


static func _heals(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, condition: int) -> void:
	if e.attacker == mon and e.targets[0] != NOBODY and b.mons[e.targets[0]].has(condition):
		b.cure([e.targets[0]], condition)


static func _present(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		if b.roll_percent(20):
			hook.work[0] = int(e.claim(&"flag"))
		b.frame.anim_index = int(hook.work[0] != 0)


static func _present_heals(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker != mon or hook.work[0] == 0:
		return
	var target: Gen5Battler = b.mons[e.defender]
	if target.is_full():
		b.announce([b.SET, 0xD2, target.id])
	else:
		b.heal(target.id, target.part_of_hp(4), [b.SET, 0x183, target.id])


static func _present_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		var rolled: int = b.roll(80)
		e.claim(&"power", 40 if rolled < 40 else 120 if rolled >= 70 else 80)


static func _trump_card(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		var slot: int = b.mons[mon].slot_of(hook.id)
		e.claim(&"power", 40 if slot == NO_SLOT else TRUMP[mini(TRUMP.size() - 1, b.mons[mon].pp_of(slot))])


static func _raised(mon: Gen5Battler) -> int: ## How many stages up in all.
	var out: int = 0
	for stat: int in range(ATTACK_STAGE, EVASION_STAGE + 1):
		out += maxi(0, mon.stages[stat] - NEUTRAL)
	return out


static func _punishment(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"power", mini(200, 60 + _raised(b.mons[e.defender]) * 20))


static func _stored_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and _raised(b.mons[mon]) != 0:
		e.claim(&"power", e.power + _raised(b.mons[mon]) * 20)


static func _fury_cutter(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[mon].last_move == hook.id:
		e.claim(&"power", mini(160, e.power << mini(8, b.mons[mon].in_a_row)))


static func _low_kick(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var weight: int = b.weight_of(b.mons[e.defender])
	for row: Array in LOW_KICK:
		if weight >= row[0]:
			e.claim(&"power", row[1])
			return


static func _heavy_slam(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		var times: int = b.weight_of(b.mons[mon]) / maxi(1, b.weight_of(b.mons[e.defender]))
		e.claim(&"power", HEAVY_SLAM[mini(times, HEAVY_SLAM.size() - 1)])


static func _electro_ball(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		var times: int = b.speed_of(b.mons[mon], false) / maxi(1, b.speed_of(b.mons[e.defender], false))
		e.claim(&"power", ELECTRO_BALL[mini(times, ELECTRO_BALL.size() - 1)])


static func _weather_ball(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		var made: Array = WEATHER_BALLS.get(b.weather_now(), [e.type, 0])
		e.claim(&"type", made[0])
		b.frame.anim_index = made[1]


static func _weather_ball_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.weather_now() != NO_WEATHER:
		_times(e, 2)


static func finds(flag: int, stronger: int = 0) -> Dictionary: ## It reaches whoever is up there or down there, at some moment twice as hard.
	var out: Dictionary = {ON_CHECK_SEMI_INVULN_AVOID: _reaches.bind(flag)}
	if stronger == ON_MOVE_BASE_POWER:
		out[stronger] = _powerful_against.bind(flag)
	elif stronger != 0:
		out[stronger] = _double_against.bind(flag)
	return out


static func _reaches(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, flag: int) -> void:
	if e.attacker == mon and e.hidden == flag:
		e.claim(&"avoided", 0)


static func _powerful_against(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, flag: int) -> void:
	if e.attacker == mon and b.mons[e.defender].has_flag(flag):
		_times(e, 2)


static func _double_against(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, flag: int) -> void:
	if e.attacker == mon and b.mons[e.defender].has_flag(flag):
		e.scale(X2)


static func _storm() -> Dictionary:
	return finds(STAYS_FLYING).merged({ON_CHECK_ALWAYS_HIT: _sure_in.bind(RAIN), ON_GET_MOVE_ACCURACY: _lost_in_sun})


static func _sure_in(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, weather: int) -> void:
	if e.attacker == mon and b.weather_now() == weather:
		e.claim(&"flag")


static func _lost_in_sun(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.weather_now() == SUN:
		e.claim(&"accuracy", 50)


static func _magnitude(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		return
	var rolled: int = b.roll(100)
	for index: int in MAGNITUDES.size():
		if rolled < MAGNITUDES[index][0]:
			hook.work[0] = MAGNITUDES[index][1]
			b.announce([b.STD, 0x68 + index])
			return


static func _magnitude_power(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"power", maxi(10, hook.work[0]))


static func _judgment(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.can_use_item(b.mons[mon]):
		e.claim(&"type", PLATES.get(b.mons[mon].item, Type.NORMAL))


static func _techno_blast(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.can_use_item(b.mons[mon]):
		var made: Array = DRIVES.get(b.mons[mon].item, [Type.NORMAL, 0])
		e.claim(&"type", made[0])
		b.frame.anim_index = made[1]


static func _hidden_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		e.claim(&"type", Gen5Mon.hidden_power_type(b.mons[mon].record))


static func _hidden_power_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"power", Gen5Mon.hidden_power(b.mons[mon].record))


static func _joins(b: Gen5Battle, mon: int) -> Array[Gen5Battler]: ## Who beats up with it.
	var out: Array[Gen5Battler] = []
	for other: Gen5Battler in b.client_of(mon).party:
		if other.id == mon or other.can_battle() and other.status() == HEALTHY:
			out.append(other)
	return out


static func _beat_up(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.hits = maxi(1, _joins(b, mon).size())
		hook.work[0] = 0


static func _beat_up_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var others: Array[Gen5Battler] = _joins(b, mon)
	var striker: Gen5Battler = others[hook.work[0]] if hook.work[0] < others.size() else b.mons[mon]
	hook.work[0] = (hook.work[0] + 1) % PARTY_SIZE
	e.claim(&"power", int(Gen5Mon.record(b.data, striker.species, striker.form)["stats"]["attack"]) / 10 + 5)


static func _venoshock(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[e.defender].has(POISON):
		e.scale(X2)


static func _hex(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[e.defender].status() != HEALTHY:
		_times(e, 2)


static func _acrobatics(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[mon].item == 0:
		_times(e, 2)


static func _echoed_voice(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var turns: int = 0
	while turns < ECHOES.size() - 1 and turns < b.turn and b.uses_of(hook.id, b.turn - 1 - turns) != 0:
		turns += 1
	e.claim(&"power", ECHOES[turns])


static func _retaliate(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and (b.fainted[1] as Array).any(func(other: int) -> bool: return b.are_allies(mon, other)):
		e.scale(X2)


static func _foul_play(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.stat_mon = e.defender


static func _psyshock(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.defense_stat == SP_DEFENSE:
		e.swaps += 1


static func _bare_defense(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"flag")


static func _bare_evasion(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"ignores_evasion")


static func _fusion(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, partner: int) -> void:
	if e.attacker == mon and b.last_that_worked() == partner:
		e.scale(X2)
		b.frame.anim_index = 1


static func _explosion() -> Dictionary:
	return {ON_DAMAGE_DETERMINE: _falls, ON_MOVE_EXECUTE_START: _explosion_shows, ON_MOVE_EXECUTE_END: _explosion_ends}


static func _falls(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.faint_now(mon)


static func _explosion_shows(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.show_move_anyway()


static func _explosion_ends(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.faint_now(mon)


static func _false_swipe(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.flag != 0:
		e.claim(&"endure", 2)


static func _thunder_wave(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"flag")


static func _round(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.uses_of(hook.id, b.turn) == 1:
		b.act_next_with(hook.id)


static func _round_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.uses_of(hook.id, b.turn) > 1:
		_times(e, 2)


static func _growth(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.weather_now() == SUN and e.amount == 1:
		e.amount = 2
