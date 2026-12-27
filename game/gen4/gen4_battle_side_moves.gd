class_name Gen4BattleSideMoves
extends Gen4BattleCopyMoves

## Script commands about sides of the field, entry hazards, weather, items and abilities.

const SCREEN_TURNS: int = 5
const TERRAIN_TYPES: Array[int] = [ ## `sTerrainCamouflageType`, by `TERRAIN_*`.
	TYPE_GROUND, TYPE_GROUND, TYPE_GRASS, TYPE_GRASS, TYPE_ROCK, TYPE_ROCK, TYPE_ICE, TYPE_WATER, TYPE_ICE, TYPE_NORMAL, TYPE_GROUND, TYPE_FLYING, TYPE_NORMAL,
]
const TERRAIN_EFFECTS: Array[int] = [ ## `sTerrainSideEffect`: what Secret Power adds.
	MOVE_SUBSCRIPT_PTR_ACCURACY_DOWN_1_STAGE, MOVE_SUBSCRIPT_PTR_ACCURACY_DOWN_1_STAGE, MOVE_SUBSCRIPT_PTR_SLEEP, MOVE_SUBSCRIPT_PTR_SLEEP,
	MOVE_SUBSCRIPT_PTR_FLINCH, MOVE_SUBSCRIPT_PTR_FLINCH, MOVE_SUBSCRIPT_PTR_FREEZE, MOVE_SUBSCRIPT_PTR_ATTACK_DOWN_1_STAGE, MOVE_SUBSCRIPT_PTR_FREEZE,
	MOVE_SUBSCRIPT_PTR_PARALYZE, MOVE_SUBSCRIPT_PTR_SPEED_DOWN_1_STAGE, MOVE_SUBSCRIPT_PTR_EVASION_DOWN_1_STAGE, MOVE_SUBSCRIPT_PTR_PARALYZE,
]
const SANDPROOF: Array[int] = [TYPE_ROCK, TYPE_STEEL, TYPE_GROUND]
const ROCK_DIVISORS: Dictionary[int, int] = {160: 2, 80: 4, 40: 8, 20: 16, 10: 32} ## By the weakness to Rock, in fortieths.
const PICKUP_RATES: Array[int] = [30, 40, 50, 60, 70, 80, 90, 94, 98]
const CURED_TEXT: Array = [[MON_CONDITION_SLEEP, 0], [MON_CONDITION_ANY_POISON, 1], [MON_CONDITION_BURN, 2], [MON_CONDITION_PARALYSIS, 3], [MON_CONDITION_FREEZE, 4]]
const SIDE_CONDITIONS: Dictionary[int, Array] = { ## [field of Side, its bit].
	SIDE_COND_REFLECT_TURNS: [&"reflect_turns", SIDE_CONDITION_REFLECT],
	SIDE_COND_LIGHT_SCREEN_TURNS: [&"light_screen_turns", SIDE_CONDITION_LIGHT_SCREEN],
	SIDE_COND_MIST_TURNS: [&"mist_turns", SIDE_CONDITION_MIST],
	SIDE_COND_SAFEGUARD_TURNS: [&"safeguard_turns", SIDE_CONDITION_SAFEGUARD],
	SIDE_COND_SPIKES_LAYERS: [&"spikes", SIDE_CONDITION_SPIKES],
	SIDE_COND_TOXIC_SPIKES_LAYERS: [&"toxic_spikes", SIDE_CONDITION_TOXIC_SPIKES],
}


func _raise_screen(kind: int, text: int) -> void:
	var fail: int = _read()
	var side: Gen4Battler.Side = sides[_side(attacker)]
	var place: Array = SIDE_CONDITIONS[kind]
	if side.mask & int(place[1]) != 0:
		_jump(fail)
		move_status |= MOVE_STATUS_FAILED
		return
	side.mask |= place[1]
	side.set(place[0], SCREEN_TURNS)
	if text == 0:
		side.mist_user = attacker
		return
	side.set(place[0], SCREEN_TURNS + (_item_power(attacker) if _item_effect(attacker) == HOLD_EFFECT_EXTEND_SCREENS else 0))
	if kind == SIDE_COND_REFLECT_TURNS:
		side.reflect_user = attacker
	else:
		side.light_screen_user = attacker
	_buffer(text + (2 if _count_alive(true, attacker) == 2 else 0), TAG_MOVE_SIDE, [move_cur, attacker])


func _cmd_try_light_screen() -> void:
	_raise_screen(SIDE_COND_LIGHT_SCREEN_TURNS, 190)


func _cmd_try_reflect() -> void:
	_raise_screen(SIDE_COND_REFLECT_TURNS, 194)


func _cmd_try_mist() -> void:
	_raise_screen(SIDE_COND_MIST_TURNS, 0)


func _cmd_try_safeguard() -> void:
	var fail: int = _read()
	var side: Gen4Battler.Side = sides[_side(attacker)]
	if side.mask & SIDE_CONDITION_SAFEGUARD != 0:
		_jump(fail)
		move_status |= MOVE_STATUS_FAILED
		return
	side.mask |= SIDE_CONDITION_SAFEGUARD
	side.safeguard_turns = SCREEN_TURNS
	side.safeguard_user = attacker
	_buffer(198, TAG_NONE_SIDE_CONSCIOUS, [attacker])


func _cmd_try_break_screens() -> void:
	var fail: int = _read()
	var side: Gen4Battler.Side = sides[_side(defender)]
	if side.mask & (SIDE_CONDITION_REFLECT | SIDE_CONDITION_LIGHT_SCREEN) == 0:
		_jump(fail)
		return
	side.mask &= ~(SIDE_CONDITION_REFLECT | SIDE_CONDITION_LIGHT_SCREEN)
	side.reflect_turns = 0
	side.light_screen_turns = 0


func _cmd_check_side_condition() -> void:
	var side: Gen4Battler.Side = sides[_side(_read_who())]
	var op: int = _read()
	var place: Array = SIDE_CONDITIONS[_read()]
	var by: int = _read()
	if op == CHECK_SIDE_COND_CLEAR:
		side.set(place[0], 0)
		side.mask &= ~int(place[1])
	else:
		_jump_if((int(side.get(place[0])) == 0) == (op == CHECK_SIDE_COND_VAL_ZERO), by)


func _cmd_follow_me() -> void:
	sides[_side(attacker)].follow_me = true
	sides[_side(attacker)].follow_me_user = attacker


func _cmd_try_spikes() -> void:
	var fail: int = _read()
	var side: Gen4Battler.Side = sides[_side(attacker) ^ 1]
	if side.spikes == 3:
		_user().self_turn.skip_pressure = true
		_jump(fail)
		return
	side.mask |= SIDE_CONDITION_SPIKES
	side.spikes += 1


func _cmd_check_spikes() -> void:
	var battler: int = _read_who()
	var fail: int = _read()
	var layers: int = sides[_side(battler)].spikes
	if layers == 0 or mons[battler].hp == 0:
		_jump(fail)
	else:
		hp_calc = _divide(-mons[battler].max_hp(), (5 - layers) * 2)


func _cmd_try_toxic_spikes() -> void:
	var fail: int = _read()
	var side: Gen4Battler.Side = sides[_side(attacker) ^ 1]
	if side.toxic_spikes == 2:
		_user().self_turn.skip_pressure = true
		_jump(fail)
		return
	side.mask |= SIDE_CONDITION_TOXIC_SPIKES
	side.toxic_spikes += 1


func _cmd_check_toxic_spikes() -> void:
	var battler: int = _read_who()
	var fail: int = _read()
	var side: Gen4Battler.Side = sides[_side(battler)]
	if side.toxic_spikes == 0:
		_jump(fail)
		return
	calc_temp = side.toxic_spikes
	side_effect_type = SIDE_EFFECT_TYPE_TOXIC_SPIKES
	side_effect_mon = battler
	if _has_type(switched_mon, TYPE_POISON):
		side.mask &= ~SIDE_CONDITION_TOXIC_SPIKES
		side.toxic_spikes = 0
		calc_temp = 0


func _cmd_check_stealth_rock() -> void:
	var battler: int = _read_who()
	var fail: int = _read()
	var weakness: int = _matchup(TYPE_ROCK, _type_of(battler, 0), _type_of(battler, 1))
	if sides[_side(battler)].mask & SIDE_CONDITION_STEALTH_ROCK == 0 or mons[battler].hp == 0 or weakness == 0:
		_jump(fail)
	else:
		hp_calc = _divide(-mons[battler].max_hp(), ROCK_DIVISORS.get(weakness, hp_calc))


func _cmd_rapid_spin() -> void: ## Frees the user from one thing at a time, and runs again after each text.
	var who: Gen4Battler = _user()
	var side: Gen4Battler.Side = sides[_side(attacker)]
	var script: int = SUB_BLOW_AWAY_HAZARDS
	if who.volatile & VOLATILE_CONDITION_BIND != 0:
		who.volatile &= ~VOLATILE_CONDITION_BIND
		msg_battler = who.fx.bind_target
		msg_move = who.fx.binding_move
		script = SUB_BREAK_BIND_EFFECT
	elif who.effects & MOVE_EFFECT_LEECH_SEED != 0:
		who.effects &= ~(MOVE_EFFECT_LEECH_SEED | MOVE_EFFECT_LEECH_SEED_RECIPIENT)
		msg_move = MOVE_LEECH_SEED
	elif side.spikes != 0:
		side.mask &= ~SIDE_CONDITION_SPIKES
		side.spikes = 0
		msg_move = MOVE_SPIKES
	elif side.toxic_spikes != 0:
		side.mask &= ~SIDE_CONDITION_TOXIC_SPIKES
		side.toxic_spikes = 0
		msg_move = MOVE_TOXIC_SPIKES
	elif side.mask & SIDE_CONDITION_STEALTH_ROCK != 0:
		side.mask &= ~SIDE_CONDITION_STEALTH_ROCK
		msg_move = MOVE_STEALTH_ROCK
	else:
		return
	script_at -= 1
	_call_script(&"sub_seq", script)


func _cmd_try_perish_song() -> void:
	var fail: int = _read()
	var spared: int = 0
	calc_temp = battler_count
	for battler: int in battler_count:
		var who: Gen4Battler = mons[battler]
		if who.effects & MOVE_EFFECT_PERISH_SONG != 0 or who.hp == 0 or _ignorable_ability(attacker, battler, ABILITY_SOUNDPROOF):
			spared += 1
		else:
			who.effects |= MOVE_EFFECT_PERISH_SONG
			who.fx.perish_song_turns = 3
	_jump_if(spared == battler_count, fail)


func _cmd_get_mon_by_speed_order() -> void:
	_set_var(_read(), speed_order[speed_temp])


func _cmd_go_to_if_valid_mon() -> void:
	var value: int = _var(_read())
	_jump_if(value >= 0 and value < battler_count, _read())


func _cmd_end_of_turn_weather_effect() -> void:
	var battler: int = _read_who()
	script_temp = 0
	hp_calc = 0
	if not _weather_counts() or mons[battler].hp == 0:
		return
	var hidden: bool = mons[battler].effects & MOVE_EFFECT_NO_WEATHER_DAMAGE != 0
	if field_mask & FIELD_CONDITION_SANDSTORM != 0 and not hidden:
		_sand_hurts(battler)
	if field_mask & FIELD_CONDITION_SUNNY != 0 and not hidden:
		_sun_hurts(battler)
	if field_mask & FIELD_CONDITION_HAILING != 0 and not hidden:
		_hail_hurts(battler)
	if field_mask & FIELD_CONDITION_RAINING != 0:
		_rain_heals(battler)


func _sand_hurts(battler: int) -> void:
	if _type_of(battler, 0) not in SANDPROOF and _type_of(battler, 1) not in SANDPROOF and _ability(battler) != ABILITY_SAND_VEIL:
		msg_move = MOVE_SANDSTORM
		hp_calc = _divide(-mons[battler].max_hp(), 16)


func _sun_hurts(battler: int) -> void:
	if _ability(battler) in [ABILITY_DRY_SKIN, ABILITY_SOLAR_POWER]:
		hp_calc = _divide(-mons[battler].max_hp(), 8)
	if _ability(battler) == ABILITY_SOLAR_POWER:
		script_temp = WEATHER_EFFECT_SOLAR_POWER


func _hail_hurts(battler: int) -> void:
	var who: Gen4Battler = mons[battler]
	if _ability(battler) == ABILITY_ICE_BODY:
		if who.hp < who.max_hp():
			hp_calc = _divide(who.max_hp(), 16)
	elif not _has_type(battler, TYPE_ICE) and _ability(battler) != ABILITY_SNOW_CLOAK:
		msg_move = MOVE_HAIL
		hp_calc = _divide(-who.max_hp(), 16)


func _rain_heals(battler: int) -> void:
	var who: Gen4Battler = mons[battler]
	if who.hp < who.max_hp() and _ability(battler) in [ABILITY_RAIN_DISH, ABILITY_DRY_SKIN]:
		hp_calc = _divide(who.max_hp(), 16 if _ability(battler) == ABILITY_RAIN_DISH else 8)
	if who.status & MON_CONDITION_ANY != 0 and _ability(battler) == ABILITY_HYDRATION:
		for row: Array in CURED_TEXT:
			if who.status & int(row[0]) != 0:
				msg_temp = row[1]
				break
		script_temp = WEATHER_EFFECT_HYDRATION


func _cmd_check_ignore_weather() -> void:
	_jump_if(not _weather_counts(), _read())


func _cmd_weather_hp_recovery() -> void:
	var most: int = _user().max_hp()
	if field_mask & FIELD_CONDITION_WEATHER == 0 or not _weather_counts():
		hp_calc = most / 2
	elif field_mask & FIELD_CONDITION_SUNNY != 0:
		hp_calc = _divide(most * 20, 30)
	else:
		hp_calc = _divide(most, 4)


func _cmd_try_future_sight() -> void:
	var fail: int = _read()
	var who: Gen4Battler = _target()
	if who.future_turns != 0:
		_jump(fail)
		return
	var side: Gen4Battler.Side = sides[_side(defender)]
	side.mask |= SIDE_CONDITION_FUTURE_SIGHT
	who.future_turns = 3
	who.future_move = move_cur
	who.future_attacker = attacker
	who.future_damage = -_damage_variance(_calc_move_damage(move_cur, side.mask, field_mask, 0, 0, attacker, defender, 1))
	if _user().turn.helping_hand:
		who.future_damage = who.future_damage * 15 / 10


func _cmd_try_wish() -> void:
	var fail: int = _read()
	if _user().wish_turns != 0:
		_jump(fail)
		return
	_user().wish_turns = 2
	_user().wish_target = _user().party_slot


func _cmd_trick_room() -> void:
	_user().self_turn.trick_room = true


func _cmd_try_camouflage() -> void:
	var fail: int = _read()
	var type: int = TERRAIN_TYPES[mini(terrain, TERRAIN_SPECIAL)]
	if _ability(attacker) == ABILITY_MULTITYPE or _has_type(attacker, type):
		_jump(fail)
	else:
		_become_type(type)


func _cmd_get_terrain_secondary_effect() -> void:
	indirect_flags = MOVE_SIDE_EFFECT_TO_DEFENDER | TERRAIN_EFFECTS[mini(terrain, TERRAIN_SPECIAL)]


func _cmd_try_steal_item() -> void:
	var fail: int = _read()
	var sticky: int = _read()
	var who: Gen4Battler = _target()
	if _side(attacker) != 0 and battle_type & BATTLE_TYPE_FRONTIER_LINK == 0 or sides[_side(attacker)].knocked_off & 1 << _user().party_slot != 0 \
			or _ability(attacker) == ABILITY_MULTITYPE or _ability(defender) == ABILITY_MULTITYPE or who.item == ITEM_GRISEOUS_ORB \
			or who.fx.custap_berry or who.fx.quick_claw:
		_jump(fail)
	elif who.item != 0 and _ignorable_ability(attacker, defender, ABILITY_STICKY_HOLD):
		_jump(sticky)
	elif _user().item != 0 or not _can_lose_item(defender):
		_jump(fail)


func _cmd_try_swap_items() -> void:
	var fail: int = _read()
	var sticky: int = _read()
	var own: Gen4Battler = _user()
	var foe: Gen4Battler = _target()
	if _side(attacker) != 0 and battle_type & BATTLE_TYPE_FRONTIER_LINK == 0 or sides[_side(attacker)].knocked_off & 1 << own.party_slot != 0 \
			or sides[_side(defender)].knocked_off & 1 << foe.party_slot != 0 or own.item == 0 and foe.item == 0 or _is_mail(own.item) or _is_mail(foe.item):
		_jump(fail)
	elif _ignorable_ability(attacker, defender, ABILITY_STICKY_HOLD):
		_jump(sticky)


func _cmd_try_knock_off() -> void:
	var fail: int = _read()
	var who: Gen4Battler = _target()
	if who.item == 0:
		_jump(fail)
	elif _ignorable_ability(attacker, defender, ABILITY_STICKY_HOLD):
		_buffer(714, TAG_NICKNAME_ABILITY_MOVE, [_nickname_tag(defender), who.ability, move_cur])
	else:
		_buffer(552, TAG_NICKNAME_NICKNAME_ITEM, [_nickname_tag(attacker), _nickname_tag(defender), who.item])
		who.item = 0
		sides[_side(defender)].knocked_off |= 1 << who.party_slot


func _cmd_check_item_hold_effect() -> void:
	var have: bool = _read() == CHECK_HAVE
	var battler: int = _read_who()
	var effect: int = _read()
	_jump_if((_own_number(_item_effect(battler)) == effect) == have, _read())


func _cmd_get_item_hold_effect() -> void:
	var item: int = _usable_item(_read_who())
	_set_var(_read(), _own_number(_hold_effect_of(item).x))


func _cmd_get_item_effect_param() -> void:
	var item: int = _usable_item(_read_who())
	_set_var(_read(), _hold_effect_of(item).y)


func _cmd_calc_natural_gift_params() -> void:
	var fail: int = _read()
	var power: int = int(data.item(_usable_item(attacker)).get("natural_gift_power", 0)) if _usable_item(attacker) != 0 else 0
	if power == 0:
		_jump(fail)
		return
	move_power = power
	move_type = int(data.item(_usable_item(attacker))["natural_gift_type"])


func _cmd_try_pluck() -> void:
	var sticky: int = _read()
	var fail: int = _read()
	if _target().item != 0 and _ignorable_ability(attacker, defender, ABILITY_STICKY_HOLD):
		_jump(sticky)
	elif _target().item != 0 and _target().fx.custap_berry or not _pluck(defender):
		_jump(fail)


func _cmd_try_fling() -> void:
	_jump_if(not _fling(attacker), _read())


func _cmd_remove_item() -> void:
	var battler: int = _read_who()
	mons[battler].recycle_item = mons[battler].item
	mons[battler].item = 0
	_copy_to_party(battler)


func _cmd_try_recycle() -> void:
	var fail: int = _read()
	if _user().recycle_item == 0:
		_jump(fail)
		return
	msg_item = _user().recycle_item
	_user().recycle_item = 0


func _cmd_generate_end_of_battle_item() -> void: ## Pickup and Honey Gather.
	for mon: Dictionary in _party(0):
		if not _is_mon(mon) or int(mon["item"]) != 0:
			continue
		var level: int = int(mon["level"])
		if int(mon["ability"]) == ABILITY_PICKUP and _next() % 10 == 0:
			mon["item"] = _picked_up(_next() % 100, mini((level - 1) / 10, PICKUP_RATES.size()))
		if int(mon["ability"]) == ABILITY_HONEY_GATHER and _next() % 100 < ((level - 1) / 10 + 1) * 5:
			mon["item"] = ITEM_HONEY


func _picked_up(roll: int, tier: int) -> int:
	if roll >= PICKUP_RATES.back():
		return files.member(&"table/pickup_rare_items").decode_u16((tier + 99 - roll) * 2)
	return files.member(&"table/pickup_items").decode_u16((tier + PICKUP_RATES.find_custom(func(rate: int) -> bool: return rate > roll)) * 2)
