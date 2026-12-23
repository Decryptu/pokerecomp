class_name Gen3BattlePowers
extends Gen3BattleMoves # The script commands that work out a move's damage, power or type, and what it heals.

const HEALTH_SCALE: int = 48
const HEAVIEST_POWER: int = 120
const MAGNITUDES: Array = [[5, 10], [15, 30], [35, 50], [65, 70], [85, 90], [95, 110], [100, 150]] # Chance in a hundred, running; power. Magnitude 4 is the first.
const PRESENTS: Array = [[102, 40], [178, 80], [204, 120]]
const LONGEST_ROLL: int = 5
const TYPE_TRIES: int = 1000
const CHARGED_EFFECTS: Array[int] = [EFFECT_SKULL_BASH, EFFECT_RAZOR_WIND, EFFECT_SKY_ATTACK, EFFECT_SOLAR_BEAM, EFFECT_SEMI_INVULNERABLE, EFFECT_BIDE]


func _drop_all_hp() -> void: # The bar empties at once; `setatkhptozero` follows.
	active = attacker
	move_damage = _user().hp
	_emit("hp", {"battler": attacker, "from": _user().hp, "to": 0, "max": _user().max_hp()})


func _first_other(from: int) -> int: # The next battler standing that is not the attacker, or the battler count and beyond.
	while from < BATTLERS and (from == attacker or _gone(from)):
		from += 1
	return from


func _c_tryexplosion(_args: Array[int]) -> bool:
	target = 0
	while target < battler_count and mons[target].ability != ABILITY_DAMP:
		target += 1
	if target < battler_count:
		last_ability = ABILITY_DAMP
		_record_ability(target, ABILITY_DAMP)
		return _go("DampStopsExplosion")
	_drop_all_hp()
	target = _first_other(0)
	return true


func _c_setatkhptozero(_args: Array[int]) -> bool:
	active = attacker
	_set_hp(attacker, 0)
	return true


func _c_trymemento(args: Array[int]) -> bool:
	var low: bool = _foe().stages[STAT_ATK] == MIN_STAT_STAGE and _foe().stages[STAT_SPATK] == MIN_STAT_STAGE
	if low and communication[MISS] != B_MSG_PROTECTED:
		return _jump(args[0])
	_drop_all_hp()
	return true


func _c_jumpifnexttargetvalid(args: Array[int]) -> bool:
	if not _is_double():
		return true
	target = _first_other(target + 1)
	return _jump_if(target < battler_count, args[0])


func _c_selectfirstvalidtarget(_args: Array[int]) -> bool:
	target = _first_other(0)
	return true


func _c_tryhealhalfhealth(args: Array[int]) -> bool:
	target = attacker if args[1] == BS_ATTACKER else target
	move_damage = -maxi(1, _foe().max_hp() / 2)
	return _jump_if(_foe().hp == _foe().max_hp(), args[0])


func _c_recoverbasedonsunlight(args: Array[int]) -> bool:
	target = attacker
	var most: int = _user().max_hp()
	if _user().hp == most:
		return _jump(args[0])
	if weather == 0 or not _weather_works():
		move_damage = most / 2
	else:
		move_damage = 20 * most / 30 if weather & B_WEATHER_SUN != 0 else most / 4
	move_damage = -maxi(1, move_damage)
	return true


func _c_manipulatedamage(args: Array[int]) -> bool:
	match args[0]:
		DMG_CHANGE_SIGN:
			move_damage = -move_damage
		DMG_RECOIL_FROM_MISS:
			move_damage = mini(maxi(1, move_damage / 2), _foe().max_hp() / 2)
		DMG_DOUBLED:
			move_damage *= 2
	return true


func _c_stockpiletobasedamage(args: Array[int]) -> bool:
	var kept: Gen3Battler.Disable = _user().disable
	if kept.stockpile == 0:
		return _jump(args[0])
	if communication[MISS] != B_MSG_PROTECTED:
		move_damage = _base_damage(attacker, target, current_move, side_statuses[_side(target)]) * kept.stockpile
		anim_turn = kept.stockpile
		move_damage = move_damage * 15 / 10 if _user().protect.helping_hand else move_damage
	kept.stockpile = 0
	return true


func _c_stockpiletohpheal(args: Array[int]) -> bool:
	var kept: Gen3Battler.Disable = _user().disable
	if kept.stockpile == 0:
		communication[CHOOSER] = B_MSG_SWALLOW_FAILED
		return _jump(args[0])
	target = attacker
	if _user().hp == _user().max_hp():
		kept.stockpile = 0
		communication[CHOOSER] = B_MSG_SWALLOW_FULL_HP
		return _jump(args[0])
	move_damage = -maxi(1, _user().max_hp() / (1 << 3 - kept.stockpile))
	anim_turn = kept.stockpile
	kept.stockpile = 0
	return true


func _c_negativedamage(_args: Array[int]) -> bool:
	move_damage = -maxi(1, hp_dealt / 2)
	return true


func _c_subattackerhpbydmg(_args: Array[int]) -> bool:
	_user().hp -= move_damage
	return true


func _c_setmultihitcounter(args: Array[int]) -> bool:
	multihit_counter = args[0]
	if multihit_counter == 0:
		multihit_counter = _next() & 3
		multihit_counter = (_next() & 3) + 2 if multihit_counter > 1 else multihit_counter + 2
	return true


func _c_initmultihitstring(_args: Array[int]) -> bool:
	_buff_number(multihit_text, 1, 0, 1)
	return true


func _c_tryKO(args: Array[int]) -> bool:
	var from: Gen3Battler = _user()
	var to: Gen3Battler = _foe()
	potential_item_battler = target
	if _hold(target) == HOLD_EFFECT_FOCUS_BAND and _next() % 100 < _hold_parameter(target):
		_record_item(target)
		to.special.focus_banded = true
	if to.ability == ABILITY_STURDY:
		move_result |= MOVE_RESULT_MISSED
		last_ability = ABILITY_STURDY
		_record_ability(target, ABILITY_STURDY)
		return _go("SturdyPreventsOHKO")
	var hits: bool = to.status3 & STATUS3_ALWAYS_HITS != 0 and to.disable.sure_hit == attacker and from.level >= to.level
	if not hits:
		hits = _next() % 100 + 1 < int(_move(current_move)["accuracy"]) + from.level - to.level and from.level >= to.level
	if not hits:
		_fails(B_MSG_KO_MISS if from.level >= to.level else B_MSG_KO_UNAFFECTED)
		return _jump(args[0])
	move_damage = to.hp
	if to.protect.endured or to.special.focus_banded:
		move_damage -= 1
		move_result |= MOVE_RESULT_FOE_ENDURED if to.protect.endured else MOVE_RESULT_FOE_HUNG_ON
		last_item = last_item if to.protect.endured else to.item
	else:
		move_result |= MOVE_RESULT_ONE_HIT_KO
	return true


func _c_damagetohalftargethp(_args: Array[int]) -> bool:
	move_damage = maxi(1, _foe().hp / 2)
	return true


func _c_dmgtolevel(_args: Array[int]) -> bool:
	move_damage = _user().level
	return true


func _c_psywavedamageeffect(_args: Array[int]) -> bool:
	var roll: int = _next() % 16
	while roll > 10:
		roll = _next() % 16
	move_damage = _user().level * (roll * 10 + 50) / 100
	return true


func _c_counterdamagecalculator(args: Array[int]) -> bool:
	return _pays_back(_user().protect.physical_damage, _user().protect.physical_battler, args[0])


func _c_mirrorcoatdamagecalculator(args: Array[int]) -> bool:
	return _pays_back(_user().protect.special_damage, _user().protect.special_battler, args[0])


func _pays_back(damage: int, battler: int, failure: int) -> bool:
	if damage == 0 or _side(battler) == _side(attacker) or mons[battler].hp == 0:
		_user().special.no_pressure = true
		return _jump(failure)
	var guard: SideTimers = sides[_side(battler)]
	move_damage = damage * 2
	target = guard.follow_me_target if guard.follow_me_timer != 0 and mons[guard.follow_me_target].hp != 0 else battler
	return true


func _c_painsplitdmgcalc(args: Array[int]) -> bool:
	if _foe().status2 & STATUS2_SUBSTITUTE != 0:
		return _jump(args[0])
	var half: int = (_user().hp + _foe().hp) / 2
	pain_split_hp = _foe().hp - half
	move_damage = _user().hp - half
	_foe().special.shell_bell_damage = NO_SHELL_BELL
	return true


func _c_remaininghptopower(_args: Array[int]) -> bool:
	var table: PackedByteArray = _assets.bytes("flail_powers")
	var left: int = _scaled_hp(_user().hp, _user().max_hp(), HEALTH_SCALE)
	var at: int = 0
	while at + 2 < table.size() and left > table[at]:
		at += 2
	dynamic_power = table[at + 1]
	return true


func _scaled_hp(hp: int, most: int, scale: int) -> int: # `GetScaledHPFraction`.
	var scaled: int = hp * scale / most
	return 1 if scaled == 0 and hp > 0 else scaled


func _missed_pause() -> bool:
	return _go("MoveMissedPause")


func _c_rolloutdamagecalculation(_args: Array[int]) -> bool:
	var from: Gen3Battler = _user()
	if move_result & MOVE_RESULT_NO_EFFECT != 0:
		_cancel_multi_turn(attacker)
		return _missed_pause()
	if from.status2 & STATUS2_MULTIPLETURNS == 0:
		from.disable.rollout_timer = LONGEST_ROLL
		from.disable.rollout_start = LONGEST_ROLL
		from.status2 |= STATUS2_MULTIPLETURNS
		from.locked_move = current_move
	from.disable.rollout_timer = from.disable.rollout_timer - 1 & 0xF
	if from.disable.rollout_timer == 0:
		from.status2 &= ~STATUS2_MULTIPLETURNS
	dynamic_power = _power_of(current_move) << maxi(0, LONGEST_ROLL - from.disable.rollout_timer - 1)
	dynamic_power *= 2 if from.status2 & STATUS2_DEFENSE_CURL != 0 else 1
	return true


func _c_furycuttercalc(_args: Array[int]) -> bool:
	var kept: Gen3Battler.Disable = _user().disable
	if move_result & MOVE_RESULT_NO_EFFECT != 0:
		kept.fury_cutter = 0
		return _missed_pause()
	kept.fury_cutter = mini(5, kept.fury_cutter + 1)
	dynamic_power = _power_of(current_move) << kept.fury_cutter - 1
	return true


func _c_friendshiptodamagecalculation(_args: Array[int]) -> bool:
	var friendship: int = _user().friendship
	dynamic_power = 10 * (friendship if _effect_of(current_move) == EFFECT_RETURN else MAX_FRIENDSHIP - friendship) / 25
	return true


func _c_presentdamagecalculation(_args: Array[int]) -> bool:
	var roll: int = _next() & 0xFF
	for row: Array in PRESENTS:
		if roll < int(row[0]):
			dynamic_power = int(row[1])
			return _go("HitFromCritCalc")
	move_damage = -maxi(1, _foe().max_hp() / 4)
	if _foe().hp == _foe().max_hp():
		return _go("AlreadyAtFullHp")
	move_result &= ~MOVE_RESULT_DOESNT_AFFECT_FOE if engine != &"ruby" else -1
	return _go("PresentHealTarget")


func _c_magnitudedamagecalculation(_args: Array[int]) -> bool:
	var roll: int = _next() % 100
	var step: int = 0
	while roll >= int(MAGNITUDES[step][0]):
		step += 1
	dynamic_power = int(MAGNITUDES[step][1])
	_buff_number(text_buffer_1, 2, step + 4, 1)
	target = _first_other(0)
	return true


func _c_maxattackhalvehp(args: Array[int]) -> bool:
	var half: int = maxi(1, _user().max_hp() / 2)
	if _user().stages[STAT_ATK] >= MAX_STAT_STAGE or _user().hp <= half:
		return _jump(args[0])
	_user().stages[STAT_ATK] = MAX_STAT_STAGE
	move_damage = half
	return true


func _c_copyfoestats(_args: Array[int]) -> bool:
	_user().stages = _foe().stages.duplicate()
	return true


func _c_hiddenpowercalc(_args: Array[int]) -> bool:
	var powers: int = 0
	var types: int = 0
	for stat: int in 6:
		powers |= (_user().ivs[stat] >> 1 & 1) << stat
		types |= (_user().ivs[stat] & 1) << stat
	dynamic_power = 40 * powers / 63 + 30
	dynamic_type = (NUMBER_OF_MON_TYPES - 3) * types / 63 + 1
	dynamic_type += 1 if dynamic_type >= TYPE_MYSTERY else 0
	dynamic_type |= F_DYNAMIC_TYPE_IGNORE_PHYSICALITY | F_DYNAMIC_TYPE_SET
	return true


func _c_setweatherballtype(_args: Array[int]) -> bool:
	if not _weather_works():
		return true
	damage_multiplier = 2 if weather & 0xFF != 0 else damage_multiplier
	var type: int = TYPE_NORMAL
	if weather & B_WEATHER_RAIN != 0:
		type = TYPE_WATER
	elif weather & B_WEATHER_SANDSTORM != 0:
		type = TYPE_ROCK
	elif weather & B_WEATHER_SUN != 0:
		type = TYPE_FIRE
	elif weather & B_WEATHER_HAIL != 0:
		type = TYPE_ICE
	dynamic_type = type | F_DYNAMIC_TYPE_SET
	return true


func _c_trysetfutureattack(args: Array[int]) -> bool:
	var to: Gen3Battler = _foe()
	if to.future_counter != 0:
		return _jump(args[0])
	side_statuses[_side(target)] |= SIDE_STATUS_FUTUREATTACK if engine == &"emerald" else 0
	to.future_move = current_move
	to.future_attacker = attacker
	to.future_counter = 3
	to.future_damage = _base_damage(attacker, target, current_move, side_statuses[_side(target)])
	to.future_damage = to.future_damage * 15 / 10 if _user().protect.helping_hand else to.future_damage
	communication[CHOOSER] = B_MSG_DOOM_DESIRE if current_move == MOVE_DOOM_DESIRE else B_MSG_FUTURE_SIGHT
	return true


func _c_trydobeatup(args: Array[int]) -> bool: # A strike for each healthy member of the party, in order.
	var party: Array = _party(attacker)
	if _foe().hp == 0:
		return _jump(args[0])
	var first: int = communication[0]
	while communication[0] < PARTY_SIZE and not (_row_alive(party[communication[0]]) and int(party[communication[0]]["status"]) == 0):
		communication[0] += 1
	if communication[0] >= PARTY_SIZE:
		return _jump(args[0] if first != 0 else args[1])
	var row: Dictionary = party[communication[0]]
	_buff_nick(text_buffer_1, attacker, communication[0], true)
	move_damage = int((_species_info(int(row["species"]))["stats"] as Array)[STAT_ATK]) * _power_of(current_move) * (int(row["level"]) * 2 / 5 + 2)
	move_damage = move_damage / int((_species_info(_foe().species)["stats"] as Array)[STAT_DEF]) / 50 + 2
	move_damage = move_damage * 15 / 10 if _user().protect.helping_hand else move_damage
	communication[0] += 1
	return true


func _c_jumpifnodamage(args: Array[int]) -> bool:
	return _jump_if(_user().protect.physical_damage == 0 and _user().protect.special_damage == 0, args[0])


func _c_doubledamagedealtifdamaged(_args: Array[int]) -> bool:
	var turn: Gen3Battler.Protect = _user().protect
	if turn.physical_damage != 0 and turn.physical_battler == target or turn.special_damage != 0 and turn.special_battler == target:
		damage_multiplier = 2
	return true


func _c_setdamagetohealthdifference(args: Array[int]) -> bool:
	move_damage = _foe().hp - _user().hp if _foe().hp > _user().hp else move_damage
	return _jump_if(_foe().hp <= _user().hp, args[0])


func _c_scaledamagebyhealthratio(_args: Array[int]) -> bool:
	if dynamic_power == 0:
		dynamic_power = maxi(1, _user().hp * _power_of(current_move) / _user().max_hp())
	return true


func _c_weightdamagecalculation(_args: Array[int]) -> bool:
	var weight: int = int((_species_info(_foe().species)["dex"] as Dictionary)["weight"])
	var at: int = 0
	dynamic_power = HEAVIEST_POWER
	while (at + 1) * 4 <= _assets.bytes("weight_powers").size() and _table_word("weight_powers", at * 2) != 0xFFFF:
		if _table_word("weight_powers", at * 2) > weight:
			dynamic_power = _table_word("weight_powers", at * 2 + 1)
			break
		at += 1
	return true


func _change_type(type: int) -> bool:
	_user().set_type(type)
	_buff_type(text_buffer_1, type)
	return true


func _mystery_type(type: int) -> int: # Curse's own type is Ghost to a Ghost and Normal to the rest.
	return type if type != TYPE_MYSTERY else (TYPE_GHOST if _user().has_type(TYPE_GHOST) else TYPE_NORMAL)


func _c_tryconversiontypechange(args: Array[int]) -> bool:
	var known: int = _user().slot_of(0)
	var types: Array[int] = []
	for slot: int in known:
		types.append(_mystery_type(int(_move(_user().moves[slot])["type"])))
	if types.all(func(type: int) -> bool: return _user().has_type(type)):
		return _jump(args[0])
	var chosen: int = _next() % 4
	while chosen >= known or _user().has_type(types[chosen]):
		chosen = _next() % 4
	return _change_type(types[chosen])


func _c_settypetoenvironment(args: Array[int]) -> bool:
	var type: int = _table("environment_types", environment)
	return _jump(args[0]) if _user().has_type(type) else _change_type(type)


func _c_settypetorandomresistance(args: Array[int]) -> bool: # `Conversion2`: a type that resists the last move to land.
	var from: Gen3Battler = _user()
	if from.last_landed_move == 0 or from.last_landed_move == MOVE_UNAVAILABLE or _still_charging(from):
		return _jump(args[0])
	var chart: PackedByteArray = _assets.bytes("type_chart")
	var rows: int = chart.size() / 3
	for _try: int in TYPE_TRIES:
		var row: int = _next() % 128
		while row > rows:
			row = _next() % 128
		if row < rows and _resists(chart, row, from):
			return _change_type(chart[row * 3 + 1])
	for row: int in rows:
		if _resists(chart, row, from):
			return _change_type(chart[row * 3 + 1])
	return _jump(args[0])


func _resists(chart: PackedByteArray, row: int, from: Gen3Battler) -> bool:
	return chart[row * 3] == from.last_hit_type and chart[row * 3 + 2] <= 5 and not from.has_type(chart[row * 3 + 1])


func _still_charging(from: Gen3Battler) -> bool:
	if not _effect_of(from.last_landed_move) in CHARGED_EFFECTS:
		return false
	if engine == &"ruby":
		return from.protect.physical_damage == 0 and from.protect.special_damage == 0
	return from.last_hit_by < BATTLERS and mons[from.last_hit_by].status2 & STATUS2_MULTIPLETURNS != 0
