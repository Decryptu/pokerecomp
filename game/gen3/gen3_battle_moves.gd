class_name Gen3BattleMoves
extends Gen3BattleRewards # The script commands of moves that set something up: weather, screens, seeds, traps and the states they leave on a battler or a side.

const EFFECT_TURNS: int = 5
const MOST_SPIKES: int = 3
const MOST_STOCKPILE: int = 3
const SECRET_POWERS: Dictionary = {BATTLE_ENVIRONMENT_GRASS: MOVE_EFFECT_POISON, BATTLE_ENVIRONMENT_LONG_GRASS: MOVE_EFFECT_SLEEP, BATTLE_ENVIRONMENT_SAND: MOVE_EFFECT_ACC_MINUS_1,
	BATTLE_ENVIRONMENT_UNDERWATER: MOVE_EFFECT_DEF_MINUS_1, BATTLE_ENVIRONMENT_WATER: MOVE_EFFECT_ATK_MINUS_1, BATTLE_ENVIRONMENT_POND: MOVE_EFFECT_SPD_MINUS_1,
	BATTLE_ENVIRONMENT_MOUNTAIN: MOVE_EFFECT_CONFUSION, BATTLE_ENVIRONMENT_CAVE: MOVE_EFFECT_FLINCH}
const HIDING_PLACES: Dictionary = {MOVE_FLY: STATUS3_ON_AIR, MOVE_BOUNCE: STATUS3_ON_AIR, MOVE_DIG: STATUS3_UNDERGROUND, MOVE_DIVE: STATUS3_UNDERWATER}
const CURABLE: int = STATUS1_POISON | STATUS1_BURN | STATUS1_PARALYSIS | STATUS1_TOXIC_POISON


func _user() -> Gen3Battler:
	return mons[attacker]


func _foe() -> Gen3Battler:
	return mons[target]


func _fails(chooser: int, how: int = MOVE_RESULT_MISSED) -> bool:
	move_result |= how
	communication[CHOOSER] = chooser
	return true


func _start_weather(mask: int, temporary: int, message: int) -> bool:
	if weather & mask != 0:
		return _fails(B_MSG_WEATHER_FAILED)
	weather = temporary
	weather_duration = EFFECT_TURNS
	communication[CHOOSER] = message
	return true


func _c_setrain(_args: Array[int]) -> bool:
	return _start_weather(B_WEATHER_RAIN, B_WEATHER_RAIN_TEMPORARY, B_MSG_STARTED_RAIN)


func _c_setsunny(_args: Array[int]) -> bool:
	return _start_weather(B_WEATHER_SUN, B_WEATHER_SUN_TEMPORARY, B_MSG_STARTED_SUNLIGHT)


func _c_setsandstorm(_args: Array[int]) -> bool:
	return _start_weather(B_WEATHER_SANDSTORM, B_WEATHER_SANDSTORM_TEMPORARY, B_MSG_STARTED_SANDSTORM)


func _c_sethail(_args: Array[int]) -> bool:
	return _start_weather(B_WEATHER_HAIL, B_WEATHER_HAIL_TEMPORARY, B_MSG_STARTED_HAIL)


func _c_weatherdamage(_args: Array[int]) -> bool:
	var from: Gen3Battler = _user()
	var hurts: bool = false
	if engine == &"firered" and _is(Type.GHOST) and not _is(Type.GHOST_UNVEILED) and _side(attacker) == OPPONENT:
		move_damage = 0
		return true
	if not _weather_works() or _gone(attacker):
		move_damage = 0
		return true
	if weather & B_WEATHER_SANDSTORM != 0:
		hurts = not (from.has_type(TYPE_ROCK) or from.has_type(TYPE_STEEL) or from.has_type(TYPE_GROUND) or from.ability == ABILITY_SAND_VEIL)
	elif weather & B_WEATHER_HAIL != 0:
		hurts = not from.has_type(TYPE_ICE)
	else:
		return true
	move_damage = maxi(1, from.max_hp() / 16) if hurts and from.status3 & (STATUS3_UNDERGROUND | STATUS3_UNDERWATER) == 0 else 0
	return true


func _c_setreflect(_args: Array[int]) -> bool:
	var side: int = _side(attacker)
	if side_statuses[side] & SIDE_STATUS_REFLECT != 0:
		return _fails(B_MSG_SIDE_STATUS_FAILED)
	side_statuses[side] |= SIDE_STATUS_REFLECT
	sides[side].reflect_timer = EFFECT_TURNS
	sides[side].reflect_battler = attacker
	communication[CHOOSER] = B_MSG_SET_REFLECT_DOUBLE if _is_double() and _alive_on_side(attacker) == 2 else B_MSG_SET_REFLECT_SINGLE
	return true


func _c_setlightscreen(_args: Array[int]) -> bool:
	var side: int = _side(attacker)
	if side_statuses[side] & SIDE_STATUS_LIGHTSCREEN != 0:
		return _fails(B_MSG_SIDE_STATUS_FAILED)
	side_statuses[side] |= SIDE_STATUS_LIGHTSCREEN
	sides[side].light_screen_timer = EFFECT_TURNS
	sides[side].light_screen_battler = attacker
	communication[CHOOSER] = B_MSG_SET_LIGHTSCREEN_DOUBLE if _is_double() and _alive_on_side(attacker) == 2 else B_MSG_SET_LIGHTSCREEN_SINGLE
	return true


func _c_setsafeguard(_args: Array[int]) -> bool:
	var side: int = _side(attacker)
	if side_statuses[side] & SIDE_STATUS_SAFEGUARD != 0:
		return _fails(B_MSG_SIDE_STATUS_FAILED)
	side_statuses[side] |= SIDE_STATUS_SAFEGUARD
	sides[side].safeguard_timer = EFFECT_TURNS
	sides[side].safeguard_battler = attacker
	communication[CHOOSER] = B_MSG_SET_SAFEGUARD
	return true


func _c_setmist(_args: Array[int]) -> bool:
	var side: int = _side(attacker)
	if sides[side].mist_timer != 0:
		return _fails(B_MSG_MIST_FAILED, MOVE_RESULT_FAILED)
	sides[side].mist_timer = EFFECT_TURNS
	sides[side].mist_battler = attacker
	side_statuses[side] |= SIDE_STATUS_MIST
	communication[CHOOSER] = B_MSG_SET_MIST
	return true


func _c_removelightscreenreflect(_args: Array[int]) -> bool:
	var side: int = 1 - _side(attacker)
	var broken: int = 1 if sides[side].reflect_timer != 0 or sides[side].light_screen_timer != 0 else 0
	if broken != 0:
		side_statuses[side] &= ~(SIDE_STATUS_REFLECT | SIDE_STATUS_LIGHTSCREEN)
		sides[side].reflect_timer = 0
		sides[side].light_screen_timer = 0
	anim_turn = broken
	anim_targets_hit = broken
	return true


func _c_setfocusenergy(_args: Array[int]) -> bool:
	if _user().status2 & STATUS2_FOCUS_ENERGY != 0:
		return _fails(B_MSG_FOCUS_ENERGY_FAILED, MOVE_RESULT_FAILED)
	_user().status2 |= STATUS2_FOCUS_ENERGY
	communication[CHOOSER] = B_MSG_GETTING_PUMPED
	return true


func _c_setprotectlike(_args: Array[int]) -> bool:
	var from: Gen3Battler = _user()
	if not from.last_resulting_move in [MOVE_PROTECT, MOVE_DETECT, MOVE_ENDURE]:
		from.disable.protect_uses = 0
	var odds: int = _table_word("protect_rates", mini(from.disable.protect_uses, 3)) + (0 if engine == &"ruby" else 1)
	var roll: int = _next()
	if roll >= odds or turn_action == battler_count - 1:
		from.disable.protect_uses = 0
		return _fails(B_MSG_PROTECT_FAILED)
	if _effect_of(current_move) == EFFECT_PROTECT:
		from.protect.protected = true
		communication[CHOOSER] = B_MSG_PROTECTED_ITSELF
	if _effect_of(current_move) == EFFECT_ENDURE:
		from.protect.endured = true
		communication[CHOOSER] = B_MSG_BRACED_ITSELF
	from.disable.protect_uses += 1
	return true


func _c_setseeded(_args: Array[int]) -> bool:
	if move_result & MOVE_RESULT_NO_EFFECT != 0 or _foe().status3 & STATUS3_LEECHSEED != 0:
		return _fails(B_MSG_LEECH_SEED_MISS)
	if _foe().has_type(TYPE_GRASS):
		return _fails(B_MSG_LEECH_SEED_FAIL)
	_foe().status3 |= STATUS3_LEECHSEED | attacker
	communication[CHOOSER] = B_MSG_LEECH_SEED_SET
	return true


func _c_trysetrest(args: Array[int]) -> bool:
	target = attacker
	active = attacker
	var from: Gen3Battler = _user()
	move_damage = -from.max_hp()
	if from.hp == from.max_hp():
		return _jump(args[0])
	communication[CHOOSER] = B_MSG_REST_STATUSED if from.status1 & 0xFF & ~STATUS1_SLEEP != 0 else B_MSG_REST
	_set_status(attacker, 3)
	return true


func _c_jumpifcantmakeasleep(args: Array[int]) -> bool:
	if _uproar_wakes(target):
		return _jump(args[0])
	if _foe().ability != ABILITY_INSOMNIA and _foe().ability != ABILITY_VITAL_SPIRIT:
		return true
	last_ability = _foe().ability
	communication[CHOOSER] = B_MSG_STAYED_AWAKE_USING
	_record_ability(target, last_ability)
	return _jump(args[0])


func _c_jumpifnotfirstturn(args: Array[int]) -> bool:
	return _jump_if(_user().disable.first_turn == 0, args[0])


func _c_stockpile(_args: Array[int]) -> bool:
	var kept: Gen3Battler.Disable = _user().disable
	if kept.stockpile == MOST_STOCKPILE:
		return _fails(B_MSG_CANT_STOCKPILE)
	kept.stockpile += 1
	_buff_number(text_buffer_1, 1, kept.stockpile, 1)
	communication[CHOOSER] = B_MSG_STOCKPILED
	return true


func _c_setbide(_args: Array[int]) -> bool:
	var from: Gen3Battler = _user()
	from.status2 |= STATUS2_MULTIPLETURNS | BIDE_TURN * 2
	from.locked_move = current_move
	from.bide_damage = 0
	return true


func _c_confuseifrepeatingattackends(_args: Array[int]) -> bool:
	if _user().status2 & STATUS2_LOCK_CONFUSE == 0:
		communication[EFFECT_BYTE] = MOVE_EFFECT_THRASH | MOVE_EFFECT_AFFECTS_USER
	return true


func _c_tryinfatuating(args: Array[int]) -> bool:
	if _foe().ability == ABILITY_OBLIVIOUS:
		last_ability = ABILITY_OBLIVIOUS
		_record_ability(target, ABILITY_OBLIVIOUS)
		return _go("ObliviousPreventsAttraction")
	var own: int = _row_gender(attacker)
	var other: int = _row_gender(target)
	var hides: bool = engine == &"ruby" and _foe().status3 & STATUS3_SEMI_INVULNERABLE != 0
	if own == other or own == Gen3Mon.GENDERLESS or other == Gen3Mon.GENDERLESS or hides or _foe().status2 & STATUS2_INFATUATION != 0:
		return _jump(args[0])
	_foe().status2 |= STATUS2_INFATUATION_BASE << attacker
	return true


func _c_setsubstitute(_args: Array[int]) -> bool:
	var from: Gen3Battler = _user()
	var cost: int = maxi(1, from.max_hp() / 4)
	if from.hp <= cost:
		move_damage = 0
		communication[CHOOSER] = B_MSG_SUBSTITUTE_FAILED
		return true
	move_damage = cost
	from.status2 = (from.status2 | STATUS2_SUBSTITUTE) & ~STATUS2_WRAPPED
	from.disable.substitute_hp = cost
	communication[CHOOSER] = B_MSG_SET_SUBSTITUTE
	hit_marker |= HITMARKER_IGNORE_SUBSTITUTE
	return true


func _c_setalwayshitflag(_args: Array[int]) -> bool:
	_foe().status3 = _foe().status3 & ~STATUS3_ALWAYS_HITS | ALWAYS_HITS_TURN * 2
	_foe().disable.sure_hit = attacker
	return true


func _c_setdestinybond(_args: Array[int]) -> bool:
	_user().status2 |= STATUS2_DESTINY_BOND
	return true


func _c_trysetdestinybondtohappen(_args: Array[int]) -> bool:
	_try_destiny_bond()
	return true


func _c_cursetarget(args: Array[int]) -> bool:
	var hides: bool = engine == &"ruby" and _foe().status3 & STATUS3_SEMI_INVULNERABLE != 0
	if _foe().status2 & STATUS2_CURSED != 0 or hides:
		return _jump(args[0])
	_foe().status2 |= STATUS2_CURSED
	move_damage = maxi(1, _user().max_hp() / 2)
	return true


func _c_trysetspikes(args: Array[int]) -> bool:
	var side: int = 1 - _side(attacker)
	if sides[side].spikes == MOST_SPIKES:
		_user().special.no_pressure = true
		return _jump(args[0])
	side_statuses[side] |= SIDE_STATUS_SPIKES
	sides[side].spikes += 1
	return true


func _c_setforesight(_args: Array[int]) -> bool:
	_foe().status2 |= STATUS2_FORESIGHT
	return true


func _c_trysetperishsong(args: Array[int]) -> bool:
	var spared: int = 0
	for battler: int in battler_count:
		var who: Gen3Battler = mons[battler]
		if who.status3 & STATUS3_PERISH_SONG != 0 or who.ability == ABILITY_SOUNDPROOF:
			spared += 1
			continue
		who.status3 |= STATUS3_PERISH_SONG
		who.disable.perish_timer = 3
	_press(attacker, MOVE_PERISH_SONG, _pressures(attacker, false))
	return _jump_if(spared == battler_count, args[0])


func _c_jumpifconfusedandstatmaxed(args: Array[int]) -> bool:
	return _jump_if(_foe().status2 & STATUS2_CONFUSION != 0 and _foe().stages[args[0]] == MAX_STAT_STAGE, args[1])


func _c_healpartystatus(_args: Array[int]) -> bool:
	var bell: bool = current_move == MOVE_HEAL_BELL
	var partner: int = attacker ^ 2
	var paired: bool = _is_double() and not _gone(partner)
	communication[CHOOSER] = B_MSG_BELL if bell else B_MSG_SOOTHING_AROMA
	communication[CHOOSER] |= _soothe(attacker, bell, B_MSG_BELL_SOUNDPROOF_ATTACKER)
	script_battler = partner if bell else script_battler
	communication[CHOOSER] |= _soothe(partner, bell, B_MSG_BELL_SOUNDPROOF_PARTNER) if paired else 0
	var party: Array = _party(attacker)
	for slot: int in PARTY_SIZE:
		var row: Dictionary = party[slot]
		if row.is_empty() or bool(row["egg"]):
			continue
		var ability: int = _ability_of(int(row["species"]), int(row["ability_num"]))
		if _user().party_index == slot:
			ability = _user().ability
		elif paired and mons[partner].party_index == slot:
			ability = mons[partner].ability
		if not bell or ability != ABILITY_SOUNDPROOF:
			row["status"] = 0
	active = attacker
	return true


func _soothe(battler: int, bell: bool, deaf: int) -> int: # Ruby leaves the nightmares.
	var who: Gen3Battler = mons[battler]
	if bell and who.ability == ABILITY_SOUNDPROOF:
		_record_ability(battler, who.ability)
		return deaf
	who.status1 = 0
	who.status2 &= ~STATUS2_NIGHTMARE if engine != &"ruby" else -1
	return 0


func _c_rapidspinfree(_args: Array[int]) -> bool: # Comes back to itself until nothing is left to shake off.
	var from: Gen3Battler = _user()
	var side: int = _side(attacker)
	if from.status2 & STATUS2_WRAPPED != 0:
		script_battler = target if engine != &"ruby" else script_battler
		from.status2 &= ~STATUS2_WRAPPED
		target = from.wrapped_by
		_buff_move(text_buffer_1, from.wrapped_move)
		return _interrupt("WrapFree")
	if from.status3 & STATUS3_LEECHSEED != 0:
		from.status3 &= ~(STATUS3_LEECHSEED | STATUS3_LEECHSEED_BATTLER)
		return _interrupt("LeechSeedFree")
	if side_statuses[side] & SIDE_STATUS_SPIKES != 0:
		side_statuses[side] &= ~SIDE_STATUS_SPIKES
		sides[side].spikes = 0
		return _interrupt("SpikesFree")
	return true


func _c_setdefensecurlbit(_args: Array[int]) -> bool:
	_user().status2 |= STATUS2_DEFENSE_CURL
	return true


func _c_setsemiinvulnerablebit(_args: Array[int]) -> bool:
	_user().status3 |= int(HIDING_PLACES.get(current_move, 0))
	return true


func _c_clearsemiinvulnerablebit(_args: Array[int]) -> bool:
	_user().status3 &= ~int(HIDING_PLACES.get(current_move, 0))
	return true


func _c_setminimize(_args: Array[int]) -> bool:
	_user().status3 |= STATUS3_MINIMIZED if hit_marker & HITMARKER_OBEYS != 0 else 0
	return true


func _c_setforcedtarget(_args: Array[int]) -> bool:
	sides[_side(attacker)].follow_me_timer = 1
	sides[_side(attacker)].follow_me_target = attacker
	return true


func _c_setcharge(_args: Array[int]) -> bool:
	_user().status3 |= STATUS3_CHARGED_UP
	_user().disable.charge_timer = 2
	return true


func _c_cureifburnedparalyzedorpoisoned(args: Array[int]) -> bool:
	if _user().status1 & CURABLE == 0:
		return _jump(args[0])
	active = attacker
	_set_status(attacker, 0)
	return true


func _c_removeattackerstatus1(_args: Array[int]) -> bool:
	_user().status1 = 0
	return true


func _c_settorment(args: Array[int]) -> bool:
	if _foe().status2 & STATUS2_TORMENT != 0:
		return _jump(args[0])
	_foe().status2 |= STATUS2_TORMENT
	return true


func _c_settaunt(args: Array[int]) -> bool:
	if _foe().disable.taunt_timer != 0:
		return _jump(args[0])
	_foe().disable.taunt_timer = 2
	return true


func _c_trysethelpinghand(args: Array[int]) -> bool:
	target = attacker ^ 2
	if not _is_double() or _gone(target) or _user().protect.helping_hand or _foe().protect.helping_hand:
		return _jump(args[0])
	_foe().protect.helping_hand = true
	return true


func _c_trywish(args: Array[int]) -> bool:
	if args[0] == 0:
		if _user().wish_counter != 0:
			return _jump(args[1])
		_user().wish_counter = 2
		_user().wish_party_index = _user().party_index
		return true
	_buff_nick(text_buffer_1, target, _foe().wish_party_index, true)
	move_damage = -maxi(1, _foe().max_hp() / 2)
	return _jump_if(_foe().hp == _foe().max_hp(), args[1])


func _c_trysetroots(args: Array[int]) -> bool:
	if _user().status3 & STATUS3_ROOTED != 0:
		return _jump(args[0])
	_user().status3 |= STATUS3_ROOTED
	return true


func _c_setyawn(args: Array[int]) -> bool:
	if _foe().status3 & STATUS3_YAWN != 0 or _foe().status1 & 0xFF != 0:
		return _jump(args[0])
	_foe().status3 |= YAWN_TURN * 2
	return true


func _c_tryimprison(args: Array[int]) -> bool: # Ruby measures every side against the player's.
	var from: Gen3Battler = _user()
	if from.status3 & STATUS3_IMPRISONED_OTHERS != 0:
		return _jump(args[0])
	_press(attacker, MOVE_IMPRISON, _pressures(attacker, true))
	for battler: int in battler_count:
		if _side(battler) == (_side(attacker) if engine != &"ruby" else PLAYER):
			continue
		if from.moves.any(func(move: int) -> bool: return move != 0 and move in mons[battler].moves):
			from.status3 |= STATUS3_IMPRISONED_OTHERS
			return true
	return _jump(args[0])


func _c_trysetgrudge(args: Array[int]) -> bool:
	if _user().status3 & STATUS3_GRUDGE != 0:
		return _jump(args[0])
	_user().status3 |= STATUS3_GRUDGE
	return true


func _c_trysetmagiccoat(args: Array[int]) -> bool:
	target = attacker
	_user().special.no_pressure = true
	if turn_action == battler_count - 1:
		return _jump(args[0])
	_user().protect.bounce_move = true
	return true


func _c_trysetsnatch(args: Array[int]) -> bool:
	_user().special.no_pressure = true
	if turn_action == battler_count - 1:
		return _jump(args[0])
	_user().protect.steal_move = true
	return true


func _c_snatchsetbattlers(_args: Array[int]) -> bool:
	effect_battler = attacker
	attacker = script_battler if attacker == target else attacker
	target = script_battler
	script_battler = effect_battler
	return true


func _c_trygetintimidatetarget(args: Array[int]) -> bool:
	script_battler = intimidate_battler
	_buff_ability(text_buffer_1, mons[script_battler].ability)
	while target < battler_count and (_side(target) == _side(script_battler) or _gone(target)):
		target += 1
	return _jump_if(target >= battler_count, args[0])


func _c_switchoutabilities(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	if mons[active].ability == ABILITY_NATURAL_CURE:
		_set_status(active, 0)
	return true


func _c_jumpifhasnohp(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	return _jump_if(mons[active].hp == 0, args[1])


func _c_getsecretpowereffect(_args: Array[int]) -> bool:
	communication[EFFECT_BYTE] = int(SECRET_POWERS.get(environment, MOVE_EFFECT_PARALYSIS))
	return true


func _c_docastformchangeanimation(_args: Array[int]) -> bool:
	active = script_battler
	_emit("form", {"battler": active, "form": form_change})
	return true


func _c_trycastformdatachange(_args: Array[int]) -> bool:
	var form: int = _forecast(script_battler)
	if form == 0:
		return true
	script_at = after
	form_change = form - 1
	_push_and_call("CastformChange")
	return false


func _c_settypebasedhalvers(args: Array[int]) -> bool:
	var mud: bool = _effect_of(current_move) == EFFECT_MUD_SPORT
	var sport: int = STATUS3_MUDSPORT if mud else STATUS3_WATERSPORT
	if _user().status3 & sport != 0:
		return _jump(args[0])
	_user().status3 |= sport
	communication[CHOOSER] = B_MSG_WEAKEN_ELECTRIC if mud else B_MSG_WEAKEN_FIRE
	return true


func _c_endlinkbattle(_args: Array[int]) -> bool:
	return true


func _c_recordlastability(args: Array[int]) -> bool: # The cartridge steps one byte short of its operand; no script of the three uses it.
	active = _battler_for(args[0])
	_record_ability(active, last_ability)
	return true
