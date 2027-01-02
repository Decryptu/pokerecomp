class_name Gen3BattleAbilities
extends Gen3BattleDamage # `AbilityBattleEffects` and `ItemBattleEffects`, one function a case; each returns whether it took the script over.

const WEATHER_ABILITIES: Dictionary = { # The weather already standing that stops it, what it sets, its script.
	ABILITY_DRIZZLE: [B_WEATHER_RAIN_PERMANENT, B_WEATHER_RAIN_PERMANENT | B_WEATHER_RAIN_TEMPORARY, "DrizzleActivates"],
	ABILITY_SAND_STREAM: [B_WEATHER_SANDSTORM_PERMANENT, B_WEATHER_SANDSTORM, "SandstreamActivates"],
	ABILITY_DROUGHT: [B_WEATHER_SUN_PERMANENT, B_WEATHER_SUN, "DroughtActivates"],
}
const FIELD_WEATHER: Dictionary = { # Overworld weather by its number, with the animation it starts with.
	WEATHER_RAIN: [B_WEATHER_RAIN, B_WEATHER_RAIN_PERMANENT | B_WEATHER_RAIN_TEMPORARY, B_ANIM_RAIN_CONTINUES],
	WEATHER_RAIN_THUNDERSTORM: [B_WEATHER_RAIN, B_WEATHER_RAIN_PERMANENT | B_WEATHER_RAIN_TEMPORARY, B_ANIM_RAIN_CONTINUES],
	WEATHER_DOWNPOUR: [B_WEATHER_RAIN, B_WEATHER_RAIN_PERMANENT | B_WEATHER_RAIN_TEMPORARY, B_ANIM_RAIN_CONTINUES],
	WEATHER_SANDSTORM: [B_WEATHER_SANDSTORM, B_WEATHER_SANDSTORM, B_ANIM_SANDSTORM_CONTINUES],
	WEATHER_DROUGHT: [B_WEATHER_SUN, B_WEATHER_SUN, B_ANIM_SUN_CONTINUES],
}
const CONTACT_STATUSES: Dictionary = {ABILITY_POISON_POINT: MOVE_EFFECT_POISON, ABILITY_STATIC: MOVE_EFFECT_PARALYSIS, ABILITY_FLAME_BODY: MOVE_EFFECT_BURN}
const IMMUNITIES: Dictionary = { # Which status an ability cures the moment it meets it: in status1 or status2, and its word.
	ABILITY_IMMUNITY: [1, STATUS1_POISON | STATUS1_TOXIC_POISON | STATUS1_TOXIC_COUNTER, "poison"],
	ABILITY_OWN_TEMPO: [2, STATUS2_CONFUSION, "confusion"],
	ABILITY_LIMBER: [1, STATUS1_PARALYSIS, "paralysis"],
	ABILITY_INSOMNIA: [1, STATUS1_SLEEP, "sleep"],
	ABILITY_VITAL_SPIRIT: [1, STATUS1_SLEEP, "sleep"],
	ABILITY_WATER_VEIL: [1, STATUS1_BURN, "burn"],
	ABILITY_MAGMA_ARMOR: [1, STATUS1_FREEZE, "ice"],
	ABILITY_OBLIVIOUS: [2, STATUS2_INFATUATION, "love"],
}
const FORECAST: Array = [[B_WEATHER_SUN, TYPE_FIRE, 1], [B_WEATHER_RAIN, TYPE_WATER, 2], [B_WEATHER_HAIL, TYPE_ICE, 3]]
const STATUS_WORDS: Array = [[STATUS1_PSN_ANY, "poison"], [STATUS1_SLEEP, "sleep"], [STATUS1_PARALYSIS, "paralysis"], [STATUS1_BURN, "burn"], [STATUS1_FREEZE, "ice"]]
const CURE_ITEMS: Dictionary = { # The status bits a berry clears and its two scripts, at the end of the turn and after a move.
	HOLD_EFFECT_CURE_PAR: [STATUS1_PARALYSIS, "BerryCurePrlzEnd2", "BerryCureParRet"],
	HOLD_EFFECT_CURE_PSN: [STATUS1_PSN_ANY, "BerryCurePsnEnd2", "BerryCurePsnRet"],
	HOLD_EFFECT_CURE_BRN: [STATUS1_BURN, "BerryCureBrnEnd2", "BerryCureBrnRet"],
	HOLD_EFFECT_CURE_FRZ: [STATUS1_FREEZE, "BerryCureFrzEnd2", "BerryCureFrzRet"],
	HOLD_EFFECT_CURE_SLP: [STATUS1_SLEEP, "BerryCureSlpEnd2", "BerryCureSlpRet"],
}
const FLAVOR_ITEMS: Dictionary = {HOLD_EFFECT_CONFUSE_SPICY: 0, HOLD_EFFECT_CONFUSE_DRY: 1, HOLD_EFFECT_CONFUSE_SWEET: 2, HOLD_EFFECT_CONFUSE_BITTER: 3, HOLD_EFFECT_CONFUSE_SOUR: 4}
const FLAVOR_STATS: Array[int] = [STAT_ATK, STAT_SPATK, STAT_SPEED, STAT_SPDEF, STAT_DEF] # The stat whose nature likes or dislikes each flavour.
const STAT_ITEMS: Dictionary = {HOLD_EFFECT_ATTACK_UP: STAT_ATK, HOLD_EFFECT_DEFENSE_UP: STAT_DEF, HOLD_EFFECT_SPEED_UP: STAT_SPEED, HOLD_EFFECT_SP_ATTACK_UP: STAT_SPATK, HOLD_EFFECT_SP_DEFENSE_UP: STAT_SPDEF}


func _type_of(move: int) -> int: # `GET_MOVE_TYPE`.
	return dynamic_type & 0x3F if dynamic_type != 0 else int(_move(move)["type"])


func _forecast(battler: int) -> int: # `CastformDataTypeChange`: the form plus one, or 0.
	var castform: Gen3Battler = mons[battler]
	if castform.species != SPECIES_CASTFORM or castform.ability != ABILITY_FORECAST or castform.hp == 0:
		return 0
	var standing: int = weather if _weather_works() else 0
	if standing & (B_WEATHER_RAIN | B_WEATHER_SUN | B_WEATHER_HAIL) == 0:
		if castform.has_type(TYPE_NORMAL):
			return 0
		castform.set_type(TYPE_NORMAL)
		return 1
	var change: int = 0
	for row: Array in FORECAST:
		if standing & int(row[0]) != 0 and not castform.has_type(row[1]):
			castform.set_type(row[1])
			change = int(row[2]) + 1
	return change


func _forecast_changes(battler: int) -> bool:
	var change: int = _forecast(battler)
	if change == 0:
		return false
	_push_and_call("CastformChange")
	script_battler = battler
	form_change = change - 1
	return true


func _any_forecast() -> bool: # `ABILITYEFFECT_FORECAST`.
	for battler: int in battler_count:
		if mons[battler].ability == ABILITY_FORECAST and _forecast_changes(battler):
			return true
	return false


func _field_weather_starts(battler: int) -> bool: # `ABILITYEFFECT_SWITCH_IN_WEATHER`.
	var field: int = int(setup.get("weather", 0))
	if not FIELD_WEATHER.has(field) or _is(Type.SAFARI) or weather & int(FIELD_WEATHER[field][0]) != 0:
		return false
	weather = FIELD_WEATHER[field][1]
	anim_arg_1 = FIELD_WEATHER[field][2]
	script_battler = battler
	communication[CHOOSER] = field
	_push_and_call("OverworldWeatherStarts")
	return true


func _ability_switches_in(battler: int) -> bool: # `ABILITYEFFECT_ON_SWITCHIN`.
	if _is(Type.SAFARI):
		return false
	if attacker >= battler_count:
		attacker = battler
	var ability: int = mons[battler].ability
	last_ability = ability
	if _ghost_hides(battler):
		return false
	var done: bool = false
	if WEATHER_ABILITIES.has(ability):
		var row: Array = WEATHER_ABILITIES[ability]
		if weather & int(row[0]) == 0:
			weather = row[1]
			_push_and_call(row[2])
			script_battler = battler
			done = true
	match ability:
		ABILITY_INTIMIDATE:
			if not mons[battler].special.intimidate:
				mons[battler].status3 |= STATUS3_INTIMIDATE_POKES
				mons[battler].special.intimidate = true
		ABILITY_FORECAST:
			done = _forecast_changes(battler)
		ABILITY_TRACE:
			if not mons[battler].special.trace:
				mons[battler].status3 |= STATUS3_TRACE
				mons[battler].special.trace = true
		ABILITY_CLOUD_NINE, ABILITY_AIR_LOCK:
			for other: int in battler_count:
				if _forecast_changes(other):
					done = true
					break
	return _recorded(done, battler)


func _recorded(done: bool, battler: int) -> bool:
	if done:
		_record_ability(battler, last_ability)
	return done


func _ghost_hides(battler: int) -> bool: # The Pokémon Tower's ghosts keep Intimidate and Trace to themselves until unveiled.
	return _is(Type.GHOST) and not _is(Type.GHOST_UNVEILED) and mons[battler].ability in [ABILITY_INTIMIDATE, ABILITY_TRACE]


func _ability_ends_turn(battler: int) -> bool: # `ABILITYEFFECT_ENDTURN`.
	var from: Gen3Battler = mons[battler]
	last_ability = from.ability
	if from.hp == 0 or _is(Type.SAFARI):
		return false
	attacker = battler
	match from.ability:
		ABILITY_RAIN_DISH:
			if _weather_is(B_WEATHER_RAIN) and from.max_hp() > from.hp:
				_push_and_call("RainDishActivates")
				move_damage = -maxi(1, from.max_hp() / 16)
				return _recorded(true, battler)
		ABILITY_SHED_SKIN:
			if from.status1 & STATUS1_ANY != 0 and _next() % 3 == 0:
				_name_statuses(from.status1)
				from.status1 = 0
				if engine != &"ruby":
					from.status2 &= ~STATUS2_NIGHTMARE
				script_battler = battler
				active = battler
				_push_and_call("ShedSkinActivates")
				_store_status(battler)
				return _recorded(true, battler)
		ABILITY_SPEED_BOOST:
			if from.stages[STAT_SPEED] < MAX_STAT_STAGE and from.disable.first_turn != 2:
				from.stages[STAT_SPEED] += 1
				anim_arg_1 = STAT_ANIM_PLUS1 + STAT_SPEED
				anim_arg_2 = 0
				_push_and_call("SpeedBoostActivates")
				script_battler = battler
				return _recorded(true, battler)
		ABILITY_TRUANT:
			from.disable.truant ^= 1
	return false


func _name_statuses(status: int, volatile: int = 0) -> int: # Copies the last word that fits, as the cartridge overwrites one buffer; returns how many did.
	var count: int = 0
	for row: Array in STATUS_WORDS:
		if status & int(row[0]) != 0:
			_buff_text(text_buffer_1, row[1])
			count += 1
	if volatile & STATUS2_CONFUSION != 0:
		_buff_text(text_buffer_1, "confusion")
		count += 1
	return count


func _soundproofed(battler: int, move: int) -> bool: # `ABILITYEFFECT_MOVES_BLOCK`.
	last_ability = mons[battler].ability
	if last_ability != ABILITY_SOUNDPROOF or _is(Type.SAFARI):
		return false
	var sounds: PackedByteArray = _assets.bytes("sound_moves")
	for at: int in range(0, sounds.size(), 2):
		if sounds.decode_u16(at) == move:
			if mons[attacker].status2 & STATUS2_MULTIPLETURNS != 0:
				hit_marker |= HITMARKER_NO_PPDEDUCT
			script_at = _script("SoundproofProtected")
			return _recorded(true, battler)
	return false


func _absorbs(battler: int, move: int) -> bool: # `ABILITYEFFECT_ABSORBING`.
	var to: Gen3Battler = mons[battler]
	last_ability = to.ability
	if move == 0:
		move = current_move
	var type: int = _type_of(move)
	var loss: String = "" if mons[attacker].protect.not_first_strike else "_PPLoss"
	if to.ability == ABILITY_FLASH_FIRE and type == TYPE_FIRE and to.status1 & STATUS1_FREEZE == 0:
		communication[CHOOSER] = B_MSG_FLASH_FIRE_NO_BOOST if to.flash_fire else B_MSG_FLASH_FIRE_BOOST
		script_at = _script("FlashFireBoost" + loss)
		to.flash_fire = true
		return _recorded(true, battler)
	var absorbs: bool = to.ability == ABILITY_VOLT_ABSORB and type == TYPE_ELECTRIC or to.ability == ABILITY_WATER_ABSORB and type == TYPE_WATER
	if not absorbs or _power_of(move) == 0:
		return false
	if to.hp == to.max_hp():
		script_at = _script("MonMadeMoveUseless" + loss)
	else:
		script_at = _script("MoveHPDrain" + loss)
		move_damage = -maxi(1, to.max_hp() / 4)
	return _recorded(true, battler)


func _turn_damaged(battler: int) -> bool: # `TARGET_TURN_DAMAGED`.
	return mons[battler].special.physical_damage != 0 or mons[battler].special.special_damage != 0


func _ability_after_hit(battler: int) -> bool: # `ABILITYEFFECT_ON_DAMAGE`.
	last_ability = mons[battler].ability
	if move_result & MOVE_RESULT_NO_EFFECT != 0 or not _turn_damaged(target):
		return false
	if last_ability == ABILITY_COLOR_CHANGE:
		var type: int = _type_of(current_move)
		if current_move == MOVE_STRUGGLE or _power_of(current_move) == 0 or mons[battler].has_type(type) or mons[battler].hp == 0:
			return false
		mons[battler].set_type(type)
		_buff_type(text_buffer_1, type)
		_detour("ColorChangeActivates")
		return _recorded(true, battler)
	var from: Gen3Battler = mons[attacker]
	if from.hp == 0 or from.protect.confusion_damage or int(_move(current_move)["flags"]) & FLAG_MAKES_CONTACT == 0:
		return false
	return _recorded(_contact_ability(from), battler)


func _contact_ability(from: Gen3Battler) -> bool:
	var effect: int = int(CONTACT_STATUSES.get(last_ability, 0))
	match last_ability:
		ABILITY_ROUGH_SKIN:
			move_damage = maxi(1, from.max_hp() / 16)
			_detour("RoughSkinActivates")
			return true
		ABILITY_EFFECT_SPORE:
			if _next() % 10 != 0:
				return false
			while effect == 0:
				effect = _next() & 3
			effect = MOVE_EFFECT_PARALYSIS if effect == MOVE_EFFECT_BURN else effect
		ABILITY_CUTE_CHARM:
			return _charms(from)
		_:
			if effect == 0 or _next() % 3 != 0:
				return false
	communication[EFFECT_BYTE] = effect | MOVE_EFFECT_AFFECTS_USER
	_detour("ApplySecondaryEffect")
	hit_marker |= HITMARKER_STATUS_ABILITY_EFFECT
	return true


func _charms(from: Gen3Battler) -> bool:
	if mons[target].hp == 0 or _next() % 3 != 0 or from.ability == ABILITY_OBLIVIOUS or from.status2 & STATUS2_INFATUATION != 0:
		return false
	var genders: Array[int] = [_row_gender(attacker), _row_gender(target)]
	if genders[0] == genders[1] or Gen3Mon.GENDERLESS in genders:
		return false
	from.status2 |= STATUS2_INFATUATION_BASE << target
	_detour("CuteCharmActivates")
	return true


func _row_gender(battler: int) -> int: # By the party row, so a transformed Pokémon keeps its own.
	return Gen3Mon.gender_of(data, int(_row(battler)["species"]), int(_row(battler)["personality"]))


func _immunity_cures() -> bool: # `ABILITYEFFECT_IMMUNITY`.
	for battler: int in battler_count:
		var row: Array = IMMUNITIES.get(mons[battler].ability, [])
		if row.is_empty() or (mons[battler].status1 if row[0] == 1 else mons[battler].status2) & int(row[1]) == 0:
			continue
		_buff_text(text_buffer_1, row[2])
		if row[0] == 1:
			mons[battler].status1 = 0
			if row[2] == "sleep":
				mons[battler].status2 &= ~STATUS2_NIGHTMARE
		else:
			mons[battler].status2 &= ~int(row[1])
		_detour("AbilityCuredStatus")
		script_battler = battler
		active = battler
		_store_status(battler)
		return true
	return false


func _synchronizes(battler: int, on_user: bool) -> bool: # `ABILITYEFFECT_SYNCHRONIZE`, and with false `ATK_SYNCHRONIZE`.
	last_ability = mons[battler].ability
	if last_ability != ABILITY_SYNCHRONIZE or hit_marker & HITMARKER_SYNCHRONIZE_EFFECT == 0:
		return false
	hit_marker &= ~HITMARKER_SYNCHRONIZE_EFFECT
	synchronize_effect &= ~(MOVE_EFFECT_AFFECTS_USER | MOVE_EFFECT_CERTAIN)
	if synchronize_effect == MOVE_EFFECT_TOXIC:
		synchronize_effect = MOVE_EFFECT_POISON
	communication[EFFECT_BYTE] = synchronize_effect | (MOVE_EFFECT_AFFECTS_USER if on_user else 0)
	script_battler = target if on_user else attacker
	_detour("SynchronizeActivates")
	hit_marker |= HITMARKER_STATUS_ABILITY_EFFECT
	return _recorded(true, battler)


func _intimidates(returning: bool) -> bool: # `ABILITYEFFECT_INTIMIDATE1`, and from inside a script `INTIMIDATE2`.
	if _is(Type.SAFARI):
		return false
	for battler: int in battler_count:
		if _ghost_hides(battler):
			continue
		if mons[battler].ability == ABILITY_INTIMIDATE and mons[battler].status3 & STATUS3_INTIMIDATE_POKES != 0:
			last_ability = ABILITY_INTIMIDATE
			mons[battler].status3 &= ~STATUS3_INTIMIDATE_POKES
			if returning:
				_detour("IntimidateActivates")
			else:
				_push_and_call("IntimidateActivatesEnd3")
			intimidate_battler = battler
			return _recorded(true, battler)
	return false


func _traces() -> bool: # `ABILITYEFFECT_TRACE`.
	if _is(Type.SAFARI):
		return false
	for battler: int in battler_count:
		if _ghost_hides(battler):
			continue
		if mons[battler].ability != ABILITY_TRACE or mons[battler].status3 & STATUS3_TRACE == 0:
			continue
		var side: int = _side(battler) ^ 1
		var choices: Array[int] = []
		for other: int in ([side, side + 2] if _is_double() else [side]):
			if mons[other].ability != ABILITY_NONE and mons[other].hp != 0:
				choices.append(other)
		if choices.is_empty():
			continue
		active = (_next() & 1) * 2 | side if choices.size() == 2 else choices[0]
		mons[battler].ability = mons[active].ability
		last_ability = mons[active].ability
		_push_and_call("TraceActivates")
		mons[battler].status3 &= ~STATUS3_TRACE
		script_battler = battler
		_buff_nick(text_buffer_1, active, mons[active].party_index, true)
		_buff_ability(text_buffer_2, last_ability)
		return _recorded(true, battler)
	return false


func _restores_stats(battler: int) -> bool: # The White Herb.
	var restored: bool = false
	for stat: int in mons[battler].stages.size():
		if mons[battler].stages[stat] < DEFAULT_STAT_STAGE:
			mons[battler].stages[stat] = DEFAULT_STAT_STAGE
			restored = true
	return restored


func _herb_executes(battler: int) -> bool:
	if not _restores_stats(battler):
		return false
	script_battler = battler
	potential_item_battler = battler
	active = battler
	attacker = battler
	_execute(_script("WhiteHerbEnd2"))
	return true


func _item_switches_in(battler: int) -> bool: # `ITEMEFFECT_ON_SWITCH_IN`.
	last_item = mons[battler].item
	match _hold(battler):
		HOLD_EFFECT_DOUBLE_PRIZE:
			if _side(battler) == PLAYER or engine != &"emerald":
				money_multiplier = 2
		HOLD_EFFECT_RESTORE_STATS:
			return _herb_executes(battler)
	return false


func _item_ends_turn(battler: int, move_turn: bool) -> bool: # `ITEMEFFECT_NORMAL`.
	last_item = mons[battler].item
	if mons[battler].hp == 0:
		return false
	var held: int = _hold(battler)
	var used: bool = false
	if CURE_ITEMS.has(held):
		used = _berry_cures(battler, held)
		if used:
			_execute(_script(CURE_ITEMS[held][1]))
	elif held in [HOLD_EFFECT_CURE_CONFUSION, HOLD_EFFECT_CURE_STATUS, HOLD_EFFECT_CURE_ATTRACT]:
		used = _berry_clears(battler, held, true)
	elif held == HOLD_EFFECT_RESTORE_STATS:
		used = _herb_executes(battler)
	elif not move_turn:
		used = _item_heals(battler, held) or _item_raises(battler, held)
	if used:
		script_battler = battler
		potential_item_battler = battler
		active = battler
		attacker = battler
	return used


func _berry_cures(battler: int, held: int) -> bool:
	var from: Gen3Battler = mons[battler]
	if from.status1 & int(CURE_ITEMS[held][0]) == 0:
		return false
	from.status1 &= ~int(CURE_ITEMS[held][0])
	if held == HOLD_EFFECT_CURE_PSN:
		from.status1 &= ~STATUS1_TOXIC_COUNTER
	if held == HOLD_EFFECT_CURE_SLP:
		from.status2 &= ~STATUS2_NIGHTMARE
	_store_status(battler)
	return true


func _berry_clears(battler: int, held: int, ends_turn: bool) -> bool: # The berries that word what they cured.
	var from: Gen3Battler = mons[battler]
	var bits: int = STATUS2_INFATUATION if held == HOLD_EFFECT_CURE_ATTRACT else STATUS2_CONFUSION
	var statused: bool = held == HOLD_EFFECT_CURE_STATUS and from.status1 & STATUS1_ANY != 0
	if from.status2 & bits == 0 and not statused:
		return false
	var script: String = "BerryCureConfusion" if held == HOLD_EFFECT_CURE_CONFUSION else "BerryCureChosenStatus"
	communication[CHOOSER] = B_MSG_CURED_PROBLEM
	if held == HOLD_EFFECT_CURE_ATTRACT:
		_buff_text(text_buffer_1, "love")
	elif held == HOLD_EFFECT_CURE_STATUS:
		if _name_statuses(from.status1, from.status2) > 1 and ends_turn:
			communication[CHOOSER] = B_MSG_NORMALIZED_STATUS
		if from.status1 & STATUS1_SLEEP != 0:
			from.status2 &= ~STATUS2_NIGHTMARE
		from.status1 = 0
	from.status2 &= ~bits
	if statused:
		_store_status(battler)
	if ends_turn:
		_execute(_script(script + "End2"))
	else:
		_detour(script + "Ret")
	return true


func _item_heals(battler: int, held: int) -> bool:
	var from: Gen3Battler = mons[battler]
	var parameter: int = _hold_parameter(battler)
	if held == HOLD_EFFECT_RESTORE_PP:
		return _berry_restores_pp(battler, parameter)
	if held == HOLD_EFFECT_LEFTOVERS:
		if from.hp >= from.max_hp():
			return false
		move_damage = -mini(maxi(1, from.max_hp() / 16), from.max_hp() - from.hp)
		_execute(_script("ItemHealHP_End2"))
		_record_item(battler)
		return true
	if from.hp > from.max_hp() / 2 or held != HOLD_EFFECT_RESTORE_HP and not FLAVOR_ITEMS.has(held):
		return false
	var script: String = "ItemHealHP_RemoveItem"
	var amount: int = parameter
	if FLAVOR_ITEMS.has(held):
		_buff_flavor(text_buffer_1, FLAVOR_ITEMS[held])
		amount = maxi(1, from.max_hp() / parameter)
		if Gen3Mon.nature_effect(from.personality % 25, FLAVOR_STATS[FLAVOR_ITEMS[held]]) < 0:
			script = "BerryConfuseHealEnd2"
	move_damage = -mini(amount, from.max_hp() - from.hp)
	_execute(_script(script))
	return true


func _berry_restores_pp(battler: int, amount: int) -> bool: # The first empty move of the party row, then of the battler if that is the same move.
	var row: Dictionary = _row(battler)
	for slot: int in (row["moves"] as Array).size():
		if int(row["moves"][slot]) == 0 or int(row["pp"][slot]) != 0:
			continue
		row["pp"][slot] = mini(amount, Gen3Mon.slot_max_pp(data, row, slot))
		_buff_move(text_buffer_1, int(row["moves"][slot]))
		_execute(_script("BerryPPHealEnd2"))
		if _is_permanent(battler, slot):
			mons[battler].pp[slot] = int(row["pp"][slot])
		return true
	return false


func _is_permanent(battler: int, slot: int) -> bool: # `MOVE_IS_PERMANENT`: neither Transform's nor Mimic's.
	return mons[battler].status2 & STATUS2_TRANSFORMED == 0 and mons[battler].disable.mimicked & 1 << slot == 0


func _item_raises(battler: int, held: int) -> bool:
	var from: Gen3Battler = mons[battler]
	if not STAT_ITEMS.has(held) and held != HOLD_EFFECT_CRITICAL_UP and held != HOLD_EFFECT_RANDOM_STAT_UP or from.hp > from.max_hp() / maxi(1, _hold_parameter(battler)):
		return false
	if held == HOLD_EFFECT_CRITICAL_UP:
		if from.status2 & STATUS2_FOCUS_ENERGY != 0:
			return false
		from.status2 |= STATUS2_FOCUS_ENERGY
		_execute(_script("BerryFocusEnergyEnd2"))
		return true
	var stat: int = int(STAT_ITEMS.get(held, 0))
	var steps: int = 1
	if held == HOLD_EFFECT_RANDOM_STAT_UP:
		if from.stages.slice(STAT_ATK, STAT_SPDEF + 1).min() == MAX_STAT_STAGE:
			return false
		stat = STAT_ATK + _next() % 5
		while from.stages[stat] == MAX_STAT_STAGE:
			stat = STAT_ATK + _next() % 5
		steps = 2
		_buff_string(text_buffer_2, STRINGID_STATSHARPLY, STRINGID_STATROSE)
	elif from.stages[stat] >= MAX_STAT_STAGE:
		return false
	elif stat == STAT_ATK:
		_buff_string(text_buffer_2, STRINGID_STATROSE)
	_buff_stat(text_buffer_1, stat)
	effect_battler = battler
	stat_changer = stat | steps << 4
	anim_arg_1 = stat + (STAT_ANIM_PLUS1 if steps == 1 else STAT_ANIM_PLUS2)
	anim_arg_2 = 0
	_execute(_script("BerryStatRaiseEnd2"))
	return true


func _items_after_move() -> bool: # `ITEMEFFECT_MOVE_END`.
	for battler: int in battler_count:
		last_item = mons[battler].item
		var held: int = _hold(battler)
		var used: bool = false
		if CURE_ITEMS.has(held):
			used = _berry_cures(battler, held)
			if used:
				_detour(CURE_ITEMS[held][2])
		elif held in [HOLD_EFFECT_CURE_CONFUSION, HOLD_EFFECT_CURE_STATUS, HOLD_EFFECT_CURE_ATTRACT]:
			used = _berry_clears(battler, held, false)
		elif held == HOLD_EFFECT_RESTORE_STATS:
			used = _restores_stats(battler)
			if used:
				_detour("WhiteHerbRet")
		if used:
			script_battler = battler
			potential_item_battler = battler
			return true
	return false
