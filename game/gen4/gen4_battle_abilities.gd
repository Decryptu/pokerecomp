class_name Gen4BattleAbilities
extends Gen4BattleItems

## Abilities: what they do when someone enters, is hit, ends its turn or takes a status.

const ENTRY_CHECKS: Array[StringName] = [
	&"_entry_field_weather", &"_entry_trace", &"_entry_weather_ability", &"_entry_intimidate", &"_entry_download", &"_entry_anticipation", &"_entry_forewarn",
	&"_entry_frisk", &"_entry_slow_start", &"_entry_mold_breaker", &"_entry_pressure", &"_form_change_script", &"_entry_amulet_coin", &"_entry_forbidden_status",
	&"_entry_held_item",
]
const FIELD_WEATHERS: Dictionary = { ## `OVERWORLD_WEATHER_*` to the script that brings it into the battle.
	OVERWORLD_WEATHER_RAINING: SUB_OVERWORLD_RAIN, OVERWORLD_WEATHER_HEAVY_RAIN: SUB_OVERWORLD_RAIN, OVERWORLD_WEATHER_THUNDERSTORM: SUB_OVERWORLD_RAIN,
	OVERWORLD_WEATHER_SNOWING: SUB_OVERWORLD_HAIL, OVERWORLD_WEATHER_HEAVY_SNOW: SUB_OVERWORLD_HAIL, OVERWORLD_WEATHER_BLIZZARD: SUB_OVERWORLD_HAIL,
	OVERWORLD_WEATHER_SANDSTORM: SUB_OVERWORLD_SAND, OVERWORLD_WEATHER_FOG: SUB_OVERWORLD_FOG, OVERWORLD_WEATHER_DEEP_FOG: SUB_OVERWORLD_FOG,
	OVERWORLD_WEATHER_HARSH_SUN: SUB_OVERWORLD_SUN, OVERWORLD_WEATHER_TRICK_ROOM: SUB_OVERWORLD_TRICK_ROOM,
}
const WEATHER_ABILITIES: Dictionary = {
	ABILITY_DRIZZLE: [FIELD_CONDITION_RAINING_PERM, SUB_DRIZZLE], ABILITY_SAND_STREAM: [FIELD_CONDITION_SANDSTORM_PERM, SUB_SAND_STREAM],
	ABILITY_DROUGHT: [FIELD_CONDITION_SUNNY_PERM, SUB_DROUGHT], ABILITY_SNOW_WARNING: [FIELD_CONDITION_HAILING_PERM, SUB_SNOW_WARNING],
}
const UNTRACEABLE: Array[int] = [ABILITY_FORECAST, ABILITY_TRACE, ABILITY_MULTITYPE]
const NOT_ANTICIPATED: Array[int] = [BATTLE_EFFECT_40_DAMAGE_FLAT, BATTLE_EFFECT_LEVEL_DAMAGE_FLAT, BATTLE_EFFECT_RANDOM_DAMAGE_1_TO_150_LEVEL, BATTLE_EFFECT_COUNTER,
	BATTLE_EFFECT_MIRROR_COAT, BATTLE_EFFECT_METAL_BURST]
const SOUND_MOVES: Array[int] = [MOVE_GROWL, MOVE_ROAR, MOVE_SING, MOVE_SUPERSONIC, MOVE_SCREECH, MOVE_SNORE, MOVE_UPROAR, MOVE_METAL_SOUND, MOVE_GRASS_WHISTLE,
	MOVE_HYPER_VOICE, MOVE_BUG_BUZZ, MOVE_CHATTER]
const FORBIDDEN: Dictionary = { ## An ability to the status it does not suffer, volatile or not, and the word for it.
	ABILITY_IMMUNITY: [MON_CONDITION_ANY_POISON, 0, MSGCOND_POISON], ABILITY_OWN_TEMPO: [0, VOLATILE_CONDITION_CONFUSION, MSGCOND_CONFUSION],
	ABILITY_LIMBER: [MON_CONDITION_PARALYSIS, 0, MSGCOND_PARALYSIS], ABILITY_INSOMNIA: [MON_CONDITION_SLEEP, 0, MSGCOND_SLEEP],
	ABILITY_VITAL_SPIRIT: [MON_CONDITION_SLEEP, 0, MSGCOND_SLEEP], ABILITY_WATER_VEIL: [MON_CONDITION_BURN, 0, MSGCOND_BURN],
	ABILITY_MAGMA_ARMOR: [MON_CONDITION_FREEZE, 0, MSGCOND_FREEZE], ABILITY_OBLIVIOUS: [0, VOLATILE_CONDITION_ATTRACT, MSGCOND_INFATUATION],
}
const JOHTO_WEATHERS: Dictionary = { ## The same for HeartGold and SoulSilver, which number the weathers of the field their own way.
	1: SUB_OVERWORLD_RAIN, 2: SUB_OVERWORLD_RAIN, 3: SUB_OVERWORLD_RAIN, 4: SUB_OVERWORLD_HAIL, 5: SUB_OVERWORLD_HAIL, 6: SUB_OVERWORLD_HAIL,
	7: SUB_OVERWORLD_SAND, 9: SUB_OVERWORLD_FOG, 10: SUB_OVERWORLD_FOG, 1001: SUB_OVERWORLD_SUN, 1002: SUB_OVERWORLD_TRICK_ROOM,
}
const CASTFORM_WEATHERS: Array = [[FIELD_CONDITION_SUNNY, TYPE_FIRE, 1], [FIELD_CONDITION_RAINING, TYPE_WATER, 2], [FIELD_CONDITION_HAILING, TYPE_ICE, 3]]
const CONTACT_STATUS: Dictionary = {ABILITY_STATIC: SUB_PARALYZE, ABILITY_POISON_POINT: SUB_POISON, ABILITY_FLAME_BODY: SUB_BURN}
const SPORES: Array[int] = [SUB_POISON, SUB_PARALYZE, SUB_FALL_ASLEEP]


func _immunity_ability_script(from: int, to: int) -> int: ## `BattleSystem_TriggerImmunityAbility`.
	var script: int = 0
	var type: int = _current_move_type()
	var struck: bool = status_mask & SYSCTL_FIRST_OF_MULTI_TURN == 0 and _move(move_cur).power != 0
	if _absorbs_to_heal(from, to, type, struck):
		hp_calc = _divide(mons[to].max_hp(), 4)
		script = SUB_ABILITY_RESTORES_HP
	if _ignorable_ability(from, to, ABILITY_FLASH_FIRE) and type == TYPE_FIRE and mons[to].status & MON_CONDITION_FREEZE == 0 \
			and status_mask & SYSCTL_FIRST_OF_MULTI_TURN == 0 and (_move(move_cur).power != 0 or move_cur == MOVE_WILL_O_WISP):
		script = SUB_ABSORB_AND_BOOST_FIRE_TYPE_MOVES
	if _ignorable_ability(from, to, ABILITY_SOUNDPROOF) and move_cur in SOUND_MOVES:
		script = SUB_BLOCKED_BY_SOUNDPROOF
	if _ignorable_ability(from, to, ABILITY_MOTOR_DRIVE) and type == TYPE_ELECTRIC and from != to:
		script = SUB_ABSORB_AND_SPEED_UP_1_STAGE
	return script


func _absorbs_to_heal(from: int, to: int, type: int, struck: bool) -> bool: ## Asks for the ability first, whatever the move: that is what shows a Mold Breaker.
	if _ignorable_ability(from, to, ABILITY_VOLT_ABSORB):
		return type == TYPE_ELECTRIC and from != to
	return (_ignorable_ability(from, to, ABILITY_WATER_ABSORB) or _ignorable_ability(from, to, ABILITY_DRY_SKIN)) and type == TYPE_WATER and struck


func _trigger_turn_end_ability(battler: int) -> bool:
	var who: Gen4Battler = mons[battler]
	match _ability(battler):
		ABILITY_SPEED_BOOST:
			if who.hp == 0 or who.stages[BATTLE_STAT_SPEED] >= 12 or who.fx.fake_out_turn == total_turns + 1:
				return false
			side_effect_param = MOVE_SUBSCRIPT_PTR_SPEED_UP_1_STAGE
			side_effect_type = SIDE_EFFECT_TYPE_ABILITY
			side_effect_mon = battler
			_interject(SUB_UPDATE_STAT_STAGE)
			return true
		ABILITY_SHED_SKIN:
			if who.status & MON_CONDITION_ANY == 0 or who.hp == 0 or _next() % 10 >= 3:
				return false
			msg_temp = _condition_word(who.status)
			msg_battler = battler
			_interject(SUB_ABILITY_RESTORE_STATUS)
			return true
	return false


static func _condition_word(status: int) -> int:
	for row: Array in [[MON_CONDITION_SLEEP, MSGCOND_SLEEP], [MON_CONDITION_ANY_POISON, MSGCOND_POISON], [MON_CONDITION_BURN, MSGCOND_BURN], [MON_CONDITION_PARALYSIS, MSGCOND_PARALYSIS]]:
		if status & int(row[0]) != 0:
			return row[1]
	return MSGCOND_FREEZE


func _effect_on_switch_script() -> int: ## `BattleSystem_TriggerEffectOnSwitch`: called again after each script until it answers 0.
	while switch_in_state < ENTRY_CHECKS.size():
		var script: int = call(ENTRY_CHECKS[switch_in_state])
		if script != 0:
			return script
		switch_in_state += 1
	switch_in_state = 0
	return 0


func _in_speed_order() -> Array[int]:
	return speed_order.slice(0, battler_count)


func _entry_field_weather() -> int:
	var script: int = (JOHTO_WEATHERS if family == &"heartgold" else FIELD_WEATHERS).get(int(setup.get("weather", 0)), 0)
	if weather_checked or script == 0 or script >= files.count(&"sub_seq"): # Diamond and Pearl have none for harsh sun or Trick Room.
		return 0
	weather_checked = true
	switch_in_state += 1
	return script


func _trace_target(battler: int) -> int: ## `ChooseTraceTarget`: draws a number whoever asks.
	var foes: Array[int] = [_foe_in_slot(battler, 0), _foe_in_slot(battler, 2)]
	var can: Array[int] = foes.filter(func(foe: int) -> bool: return mons[foe].ability not in UNTRACEABLE and mons[foe].hp != 0)
	if can.size() == 2:
		return foes[_next() & 1]
	return can[0] if can.size() == 1 else BATTLER_NONE


func _entry_trace() -> int:
	for battler: int in _in_speed_order():
		var who: Gen4Battler = mons[battler]
		msg_defender = _trace_target(battler)
		if not who.trace_announced and msg_defender != BATTLER_NONE and who.hp != 0 and who.item != ITEM_GRISEOUS_ORB and _ability(battler) == ABILITY_TRACE:
			who.trace_announced = true
			msg_battler = battler
			return SUB_TRACE
	return 0


func _entry_weather_ability() -> int:
	for battler: int in _in_speed_order():
		var who: Gen4Battler = mons[battler]
		if who.weather_announced or who.hp == 0 or not WEATHER_ABILITIES.has(_ability(battler)):
			continue
		who.weather_announced = true
		var brings: Array = WEATHER_ABILITIES[_ability(battler)]
		if field_mask & int(brings[0]) == 0:
			msg_battler = battler
			return brings[1]
	return 0


func _announce(ability: int, said: StringName, script: int) -> int: ## The first battler with [param ability] that has not said so.
	for battler: int in _in_speed_order():
		if not bool(mons[battler].get(said)) and mons[battler].hp != 0 and _ability(battler) == ability:
			mons[battler].set(said, true)
			msg_battler = battler
			return script
	return 0


func _entry_intimidate() -> int:
	return _announce(ABILITY_INTIMIDATE, &"intimidate_announced", SUB_INTIMIDATE)


func _entry_mold_breaker() -> int:
	return _announce(ABILITY_MOLD_BREAKER, &"mold_breaker_announced", SUB_MOLD_BREAKER)


func _entry_pressure() -> int:
	return _announce(ABILITY_PRESSURE, &"pressure_announced", SUB_PRESSURE)


func _entry_download() -> int:
	for battler: int in _in_speed_order():
		var who: Gen4Battler = mons[battler]
		if who.download_announced or who.hp == 0 or _ability(battler) != ABILITY_DOWNLOAD:
			continue
		who.download_announced = true
		var sums := Vector2i.ZERO
		for foe: Gen4Battler in mons.slice(0, battler_count):
			if _side(foe.index) != _side(battler) and foe.volatile & VOLATILE_CONDITION_SUBSTITUTE == 0 and foe.hp != 0:
				sums += Vector2i(_staged(foe.stats[2], foe.stages[BATTLE_STAT_DEFENSE]), _staged(foe.stats[5], foe.stages[BATTLE_STAT_SP_DEFENSE]))
		if sums != Vector2i.ZERO:
			side_effect_param = MOVE_SUBSCRIPT_PTR_SP_ATTACK_UP_1_STAGE if sums.x >= sums.y else MOVE_SUBSCRIPT_PTR_ATTACK_UP_1_STAGE
			side_effect_type = SIDE_EFFECT_TYPE_ABILITY
			side_effect_mon = battler
			return SUB_UPDATE_STAT_STAGE
	return 0


func _entry_anticipation() -> int:
	for battler: int in _in_speed_order():
		var who: Gen4Battler = mons[battler]
		if who.anticipation_announced or who.hp == 0 or _ability(battler) != ABILITY_ANTICIPATION:
			continue
		who.anticipation_announced = true
		for foe: Gen4Battler in mons.slice(0, battler_count):
			if _side(foe.index) != _side(battler) and foe.hp != 0 and foe.moves.any(_is_dreaded.bind(foe, who)):
				msg_battler = battler
				return SUB_ANTICIPATION
	return 0


func _is_dreaded(move: int, foe: Gen4Battler, who: Gen4Battler) -> bool:
	if move == 0:
		return false
	var out: Vector2i = _type_chart(move, 0, foe.index, who.index, damage, 0)
	damage = out.x
	return out.y & MOVE_STATUS_INEFFECTIVE == 0 and _effect_of(move) not in NOT_ANTICIPATED \
			and (out.y & MOVE_STATUS_SUPER_EFFECTIVE != 0 or _effect_of(move) == BATTLE_EFFECT_ONE_HIT_KO and who.level <= foe.level)


func _forewarn_power(move: int) -> int:
	var power: int = _move(move).power
	if power != 1:
		return power
	match _effect_of(move):
		BATTLE_EFFECT_ONE_HIT_KO: return 150
		BATTLE_EFFECT_COUNTER, BATTLE_EFFECT_MIRROR_COAT, BATTLE_EFFECT_METAL_BURST: return 120
	return 80


func _entry_forewarn() -> int:
	for battler: int in _in_speed_order():
		var who: Gen4Battler = mons[battler]
		if who.forewarn_announced or who.hp == 0 or _ability(battler) != ABILITY_FOREWARN:
			continue
		who.forewarn_announced = true
		var most: int = 0
		var foes_hp: int = 0
		for foe: Gen4Battler in mons.slice(0, battler_count):
			if _side(foe.index) == _side(battler) or foe.hp == 0:
				continue
			foes_hp += foe.hp
			for move: int in foe.moves:
				var power: int = _forewarn_power(move)
				if most < power or most == power and _next() & 1 != 0:
					most = power
					msg_move = move
		if most == 0 and foes_hp != 0:
			var foe: int = _random_opponent(battler)
			msg_move = mons[foe].moves[_next() % _count_moves(foe)]
		if most != 0 or foes_hp != 0:
			msg_battler = battler
			return SUB_FOREWARN
	return 0


func _entry_frisk() -> int:
	for battler: int in _in_speed_order():
		var who: Gen4Battler = mons[battler]
		if who.frisk_announced or who.hp == 0 or _ability(battler) != ABILITY_FRISK:
			continue
		who.frisk_announced = true
		var foes: Array[int] = [battler ^ 1]
		if battle_type & BATTLE_TYPE_DOUBLES != 0:
			foes = [_foe_in_slot(battler, 0), _foe_in_slot(battler, 2)]
		var holding: Array[int] = foes.filter(func(foe: int) -> bool: return mons[foe].hp != 0 and mons[foe].item != 0)
		if not holding.is_empty():
			msg_item = mons[holding[_next() & 1] if holding.size() == 2 else holding[0]].item
			msg_battler = battler
			return SUB_FRISK
	return 0


func _entry_slow_start() -> int:
	for battler: int in _in_speed_order():
		var who: Gen4Battler = mons[battler]
		if who.hp == 0 or _ability(battler) != ABILITY_SLOW_START:
			continue
		msg_battler = battler
		if not who.slow_start_announced and total_turns <= who.fx.slow_start_turn:
			who.slow_start_announced = true
			return SUB_SLOW_START
		if not who.slow_start_finished and total_turns - who.fx.slow_start_turn == 5:
			who.slow_start_finished = true
			return SUB_SLOW_START_END
	return 0


func _entry_amulet_coin() -> int:
	if mons.slice(0, battler_count).any(func(who: Gen4Battler) -> bool: return _hold_effect_of(who.item).x == HOLD_EFFECT_MONEY_UP):
		prize_mul = 2
	return 0


func _entry_forbidden_status() -> int:
	for battler: int in _in_speed_order():
		if _recover_status_by_ability(battler, true):
			return SUB_ABILITY_FORBIDS_STATUS
	return 0


func _entry_held_item() -> int:
	for battler: int in _in_speed_order():
		var script: int = _held_item_on_status(battler)
		if script != 0:
			msg_battler = battler
			return script
	return 0


func _was_touched(battler: int) -> bool: ## Whether the current move hurt the target and leaves its user standing in front of it.
	var hurt: Gen4Battler.SelfTurn = mons[battler].self_turn
	return move_status & MOVE_STATUS_NO_EFFECTS == 0 and status_mask & SYSCTL_FIRST_OF_MULTI_TURN == 0 and status_mask_2 & SYSCTL_UTURN_ACTIVE == 0 \
			and (hurt.physical_taken != 0 or hurt.special_taken != 0) and _move(move_cur).flags & MOVE_FLAG_MAKES_CONTACT != 0


func _ability_on_hit_script() -> int: ## `BattleSystem_TriggerAbilityOnHit`.
	if defender == BATTLER_NONE or _substitute_hit(defender):
		return 0
	var ability: int = _ability(defender)
	match ability:
		ABILITY_STATIC, ABILITY_POISON_POINT, ABILITY_FLAME_BODY, ABILITY_EFFECT_SPORE:
			return _touch_status_script(ability)
		ABILITY_CUTE_CHARM:
			var charmed: bool = _user().volatile & VOLATILE_CONDITION_ATTRACT != 0 or _target().hp == 0
			return 0 if _user().hp == 0 or charmed or not _was_touched(defender) or _next() % 10 >= 3 else _ability_strikes_back(SUB_INFATUATE)
		ABILITY_COLOR_CHANGE:
			return _color_change_script()
		ABILITY_ROUGH_SKIN:
			return _hurt_by_touching(SUB_ROUGH_SKIN, 8) if _user().hp != 0 and _ability(attacker) != ABILITY_MAGIC_GUARD and _was_touched(defender) else 0
		ABILITY_AFTERMATH:
			return _hurt_by_touching(SUB_AFTERMATH, 4) if _leaves_aftermath() else 0
	return 0


func _touch_status_script(ability: int) -> int:
	if _user().hp == 0 or _user().status != 0 or not _was_touched(defender) or _next() % 10 >= 3:
		return 0
	return _ability_strikes_back(SPORES[_next() % 3] if ability == ABILITY_EFFECT_SPORE else CONTACT_STATUS[ability])


func _hurt_by_touching(script: int, share: int) -> int:
	hp_calc = _divide(-_user().max_hp(), share)
	msg_battler = attacker
	return script


func _leaves_aftermath() -> bool:
	return defender == fainted_mon and _ability(attacker) != ABILITY_MAGIC_GUARD and _count_ability(COUNT_ALIVE_BATTLERS, 0, ABILITY_DAMP) == 0 \
			and status_mask_2 & SYSCTL_UTURN_ACTIVE == 0 and _user().hp != 0 and move_status & MOVE_STATUS_NO_EFFECTS == 0 \
			and _move(move_cur).flags & MOVE_FLAG_MAKES_CONTACT != 0


func _ability_strikes_back(script: int) -> int:
	side_effect_type = SIDE_EFFECT_TYPE_ABILITY
	side_effect_mon = attacker
	msg_battler = defender
	return script


func _color_change_script() -> int:
	var type: int = _current_move_type()
	var hurt: Gen4Battler.SelfTurn = _target().self_turn
	if _target().hp == 0 or move_status & MOVE_STATUS_NO_EFFECTS != 0 or move_cur == MOVE_STRUGGLE or hurt.physical_taken == 0 and hurt.special_taken == 0 \
			or status_mask_2 & SYSCTL_UTURN_ACTIVE != 0 or _move(move_cur).power == 0 or _has_type(defender, type):
		return 0
	msg_temp = type
	return SUB_COLOR_CHANGE


func _recover_status_by_ability(battler: int, only_checks: bool) -> bool: ## `BattleSystem_RecoverStatusByAbility`.
	var who: Gen4Battler = mons[battler]
	var ability: int = _ability(battler)
	if ability == ABILITY_UNBURDEN and who.item != 0:
		who.fx.can_unburden = true
	if not FORBIDDEN.has(ability):
		return false
	var row: Array = FORBIDDEN[ability]
	if who.status & int(row[0]) == 0 and who.volatile & int(row[1]) == 0:
		return false
	msg_temp = row[2]
	msg_battler = battler
	msg_ability = ability
	if not only_checks:
		_interject(SUB_ABILITY_FORBIDS_STATUS)
	return true


func _ability_forbids(ability: int, status: int) -> bool: ## `Ability_ForbidsStatus`.
	return FORBIDDEN.has(ability) and status & int(FORBIDDEN[ability][0]) != 0


func _passed_back(holds: Callable) -> bool: ## Who has just taken a status and passes it back to the other: [param holds] says whether a battler would.
	if defender != BATTLER_NONE and holds.call(defender) and defender == side_effect_mon:
		msg_battler = defender
		side_effect_mon = attacker
		return true
	if holds.call(attacker) and attacker == side_effect_mon:
		msg_battler = attacker
		side_effect_mon = defender
		return true
	return false


func _synchronize_status(next: int) -> bool: ## `BattleSystem_SynchronizeStatus`: Synchronize, a form change, then the Destiny Knot.
	if status_mask & SYSCTL_TRY_SYNCHRONIZE_STATUS != 0 and _passed_back(func(battler: int) -> bool: return _ability(battler) == ABILITY_SYNCHRONIZE):
		var status: int = mons[msg_battler].status
		var script: int = SUB_POISON if status & MON_CONDITION_ANY_POISON != 0 else (SUB_BURN if status & MON_CONDITION_BURN != 0 \
				else (SUB_PARALYZE if status & MON_CONDITION_PARALYSIS != 0 else 0))
		if script != 0:
			side_effect_type = SIDE_EFFECT_TYPE_ABILITY
			_start_sub(script, next)
			return true
	var changed: int = _form_change_script()
	if changed != 0:
		_start_sub(changed, next)
		return true
	if _passed_back(func(battler: int) -> bool:
			return _item_effect(battler) == HOLD_EFFECT_RECIPROCATE_INFAT and mons[battler].self_turn.flags & SELF_TURN_FLAG_INFATUATED != 0):
		side_effect_type = SIDE_EFFECT_TYPE_HELD_ITEM
		_start_sub(SUB_INFATUATE, next)
		return true
	return false


func _form_change_script() -> int: ## `BattleSystem_TriggerFormChange`; leaves who it was in [member msg_battler].
	for battler: int in _in_speed_order():
		msg_battler = battler
		var who: Gen4Battler = mons[battler]
		if who.hp == 0:
			continue
		match who.species:
			SPECIES_CASTFORM:
				if _ability(battler) == ABILITY_FORECAST and _castform_changes(who):
					return SUB_FORM_CHANGE
			SPECIES_CHERRIM:
				var form: int = int(_weather_counts() and field_mask & FIELD_CONDITION_SUNNY != 0)
				if who.form != form and (form == 1 or not _weather_counts() or field_mask & FIELD_CONDITION_SANDSTORM == 0):
					who.form = form
					return SUB_FORM_CHANGE
			SPECIES_ARCEUS:
				var plate: int = PLATES.get(_hold_effect_of(who.item).x, TYPE_NORMAL)
				if _ability(battler) == ABILITY_MULTITYPE and who.form != plate:
					who.form = plate
					return SUB_FORM_CHANGE
			SPECIES_GIRATINA:
				var script: int = _giratina_script(who)
				if script != 0:
					return script
	return 0


func _castform_changes(who: Gen4Battler) -> bool: ## A sandstorm leaves the form as it is.
	var want: Array = [0, TYPE_NORMAL, 0]
	if _weather_counts():
		if field_mask & FIELD_CONDITION_CASTFORM != 0:
			want = []
			for row: Array in CASTFORM_WEATHERS:
				if want.is_empty() and field_mask & int(row[0]) != 0:
					want = row
	if want.is_empty() or who.types[0] == int(want[1]) or who.types[1] == int(want[1]):
		return false
	who.types = [want[1], want[1]]
	who.form = want[2]
	return true


func _giratina_script(who: Gen4Battler) -> int: ## The Origin form does not outlast its orb, nor can Transform take it.
	if who.form != 1 or family == &"diamond": # It has no Origin form there.
		return 0
	if who.volatile & VOLATILE_CONDITION_TRANSFORM == 0:
		return SUB_GIRATINA_FORM_CHANGE if battle_status & BATTLE_STATUS_DISTORTION == 0 and who.item != ITEM_GRISEOUS_ORB else 0
	var copied: int = who.actions[ACTION_CHOOSE_TARGET] if battle_type & BATTLE_TYPE_DOUBLES != 0 else who.index ^ 1
	var mon: Dictionary = _party_mon(copied, mons[copied & 3].party_slot).duplicate(true)
	mon["item"] = 0
	mon["form"] = 0
	Gen4Mon.calculate_stats(data, mon)
	for stat: int in range(1, 6):
		who.stats[stat] = int(mon["stats"][stat])
	who.ability = Gen4Mon.ability(data, mon)
	who.form = 0
	status_mask_2 |= SYSCTL_FORM_CHANGE
	_copy_to_party(who.index)
	return SUB_FORM_CHANGE
