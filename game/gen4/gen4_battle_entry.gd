class_name Gen4BattleEntry
extends Gen4BattleDamage

## What `battle_lib.c` does when a Pokémon takes a place on the field, leaves it or faints, when a turn's
## context starts over, and the choice of the Pokémon an AI sends in after a knock-out.

const WEIGHTS: int = 1 ## The member of the Pokédex data that lists weights.
const GREEN_FROM: int = 24 ## Of 48 pixels of HP bar.
const HP_PIXELS: int = 48
const SHOWN_WHILE_HIDDEN: Array[int] = [BATTLE_ANIMATION_SUB_OUT, BATTLE_ANIMATION_SUB_IN, BATTLE_ANIMATION_ITEM_ESCAPE, BATTLE_ANIMATION_WEATHER_FOG,
	BATTLE_ANIMATION_WEATHER_RAIN, BATTLE_ANIMATION_WEATHER_HAIL, BATTLE_ANIMATION_WEATHER_SAND, BATTLE_ANIMATION_WEATHER_SUN, BATTLE_ANIMATION_SUBSTITUTE_OUT,
	BATTLE_ANIMATION_SUBSTITUTE_IN]
const PRESSED: int = VOLATILE_CONDITION_RECHARGING | VOLATILE_CONDITION_THRASH | VOLATILE_CONDITION_UPROAR | VOLATILE_CONDITION_MOVE_LOCKED


func _place(battler: int, slot: int) -> void: ## `BattleSystem_InitBattleMon`: copies a party Pokémon onto the field.
	var who: Gen4Battler = mons[battler]
	var mon: Dictionary = _party_mon(battler, slot)
	who.species = int(mon["species"])
	who.stats.assign(mon["stats"])
	for place: int in 4:
		_copy_move(who, mon, place)
	who.ivs.assign(mon["ivs"])
	who.egg = bool(mon["egg"])
	who.has_nickname = Gen4Mon.has_nickname(data, mon)
	if status_mask & SYSCTL_BATON_PASS == 0:
		who.stages.fill(NEUTRAL)
	for flag: StringName in [&"weather_announced", &"intimidate_announced", &"trace_announced", &"download_announced", &"anticipation_announced",
			&"forewarn_announced", &"slow_start_announced", &"slow_start_finished", &"frisk_announced", &"mold_breaker_announced", &"pressure_announced"]:
		who.set(flag, false)
	who.types.assign(Gen4Mon.types(data, mon))
	who.gender = Gen4Mon.gender(data, mon)
	who.shiny = Gen4Mon.is_shiny(mon)
	var bare: bool = battle_type & BATTLE_TYPE_NO_ABILITIES != 0
	who.ability = 0 if bare else Gen4Mon.ability(data, mon)
	who.status = 0 if bare else int(mon["status"])
	who.item = 0 if bare else int(mon["item"])
	who.form = 0 if bare and _side(battler) == 0 else int(mon.get("form", 0))
	who.level = int(mon["level"])
	who.friendship = int(mon["friendship"])
	who.hp = int(mon["hp"])
	who.exp = int(mon["exp"])
	who.personality = int(mon["personality"])
	who.ot_id = int(mon["ot_id"])
	who.ot_gender = int(mon["ot_gender"])
	who.ot_name = String(mon["ot_name"])
	who.ball = Gen4Mon.ball_of(data, mon)
	who.weight = _weight(who.species, who.form)
	who.nickname = String(mon["nickname"])
	who.times_damaged = 0
	who.message_flags = 0
	if sides[_side(battler)].knocked_off & 1 << who.party_slot != 0:
		who.item = 0
		who.fx.can_unburden = false
	elif who.item != 0:
		who.fx.can_unburden = true


func _copy_move(who: Gen4Battler, mon: Dictionary, place: int) -> void:
	var known: bool = place < (mon["moves"] as Array).size()
	who.moves[place] = int(mon["moves"][place]) if known else 0
	who.pp[place] = int(mon["pp"][place]) if known else 0
	who.pp_ups[place] = int(mon["pp_ups"][place]) if known else 0


func _weight(species: int, form: int) -> int: ## In tenths of a kilogram; Giratina's Origin Forme has a table of its own.
	var origin: bool = form == 0 and files.has(&"zukan_data_gira")
	var table: PackedByteArray = files.member(&"zukan_data_gira" if origin else &"zukan_data", WEIGHTS)
	return table.decode_u32(species * 4) if species * 4 + 4 <= table.size() else 0


func _reload(battler: int, slot: int) -> void: ## `BattleSystem_ReloadPokemon`: after a level up.
	var who: Gen4Battler = mons[battler]
	var mon: Dictionary = _party_mon(battler, slot)
	who.stats.assign(mon["stats"])
	who.level = int(mon["level"])
	who.friendship = int(mon["friendship"])
	who.hp = int(mon["hp"])
	if who.volatile & VOLATILE_CONDITION_TRANSFORM != 0:
		return
	for place: int in 4:
		if who.fx.mimicked_slots & 1 << place == 0:
			_copy_move(who, mon, place)
	who.exp = int(mon["exp"])


func _init_party_order() -> void: ## `BattleSystem_InitPartyOrder`.
	for battler: int in battler_count:
		mons[battler].party_order.assign([0, 1, 2, 3, 4, 5])
		_switch_slots(battler, mons[battler].party_slot)


func _party_order(battler: int) -> Array[int]: ## Two battlers with one party share the list.
	return mons[_seat(battler)].party_order


func _switch_slots(battler: int, slot: int) -> void: ## `BattleSystem_SwitchSlots`: the order the party screen lists them in.
	var place: int = battler >> 1 if _seat(battler) != battler else 0
	var order: Array[int] = _party_order(battler)
	var at: int = maxi(order.find(slot), 0)
	var moved: int = order[place]
	order[place] = order[at]
	order[at] = moved


func _forget_known(who: Gen4Battler) -> void: ## `BattleAI_ClearKnownMoves`, `ClearKnownAbility` and `ClearKnownItem`.
	who.known_moves.fill(0)
	who.known_ability = 0
	who.known_item = 0


func _release_others(battler: int) -> void: ## Whoever loved [param battler] or was held by it no longer is.
	for other: int in battler_count:
		var them: Gen4Battler = mons[other]
		them.volatile &= ~(1 << battler << VOLATILE_CONDITION_ATTRACT_SHIFT)
		if them.volatile & VOLATILE_CONDITION_BIND != 0 and them.fx.bind_target == battler:
			them.volatile &= ~VOLATILE_CONDITION_BIND


func _clear_history(battler: int) -> void:
	var who: Gen4Battler = mons[battler]
	who.fx.fake_out_turn = total_turns + 1
	who.fx.slow_start_turn = total_turns + 1
	who.fx.truant = total_turns + 1 & 1
	who.move_protect = 0
	who.move_hit = 0
	who.move_hit_by = BATTLER_NONE
	who.move_hit_type = 0
	who.last_move = 0
	who.copied_move = 0
	who.copied_from.fill(0)
	who.sketched_move = 0
	who.conversion2_move = 0
	who.conversion2_battler = 0
	who.conversion2_type = 0
	who.metronome_move = 0
	field_mask &= ~(1 << battler << FIELD_CONDITION_UPROAR_SHIFT)
	for other: int in battler_count:
		if other != battler and _side(other) != _side(battler):
			mons[other].copied_move = 0
		mons[other].copied_from[battler] = 0
	_forget_known(who)


func _after_switch(battler: int) -> void: ## `BattleSystem_UpdateAfterSwitch`: for the Pokémon that has just come in.
	var who: Gen4Battler = mons[battler]
	who.actions[ACTION_PICK_COMMAND] = CONTROL_MOVE_END
	var passed: bool = status_mask & SYSCTL_BATON_PASS != 0
	for other: int in battler_count:
		var them: Gen4Battler = mons[other]
		var aims: bool = them.effects & MOVE_EFFECT_LOCK_ON != 0 and them.fx.lock_on_target == battler
		if passed:
			if aims:
				them.effects = them.effects & ~MOVE_EFFECT_LOCK_ON | MOVE_EFFECT_LOCK_ON_INITIAL_DURATION
			continue
		if them.volatile & VOLATILE_CONDITION_MEAN_LOOK != 0 and them.fx.mean_look_target == battler:
			them.volatile &= ~VOLATILE_CONDITION_MEAN_LOOK
		if aims:
			them.effects &= ~MOVE_EFFECT_LOCK_ON
			them.fx.lock_on_target = 0
	who.volatile = who.volatile & VOLATILE_CONDITION_BATON_PASSED if passed else 0
	who.effects = who.effects & MOVE_EFFECT_BATON_PASSED if passed else 0
	_release_others(battler)
	var before: Gen4Battler.Effects = who.fx
	who.fx = Gen4Battler.Effects.new()
	if passed:
		for kept: StringName in [&"substitute_hp", &"lock_on_target", &"perish_song_turns", &"mean_look_target", &"magnet_rise_turns", &"embargo_turns", &"heal_block_turns"]:
			who.fx.set(kept, before.get(kept))
	_clear_history(battler)
	if who.effects & MOVE_EFFECT_POWER_TRICK != 0:
		var attack: int = who.stats[1]
		who.stats[1] = who.stats[2]
		who.stats[2] = attack


func _clean_up_fainted(battler: int) -> void: ## `BattleSystem_CleanupFaintedMon`.
	var who: Gen4Battler = mons[battler]
	who.stages.fill(NEUTRAL)
	who.volatile = 0
	who.effects = 0
	for other: int in battler_count:
		if mons[other].volatile & VOLATILE_CONDITION_MEAN_LOOK != 0 and mons[other].fx.mean_look_target == battler:
			mons[other].volatile &= ~VOLATILE_CONDITION_MEAN_LOOK
	_release_others(battler)
	who.fx = Gen4Battler.Effects.new()
	who.turn = Gen4Battler.Turn.new()
	who.switching = false
	_clear_history(battler)


func _context_init() -> void: ## `BattleContext_Init`: before every action.
	damage = 0
	critical_mul = 1
	critical_boosts = 0
	move_power = 0
	power_mul = 10
	move_type = 0
	move_effect_chance = 0
	move_status = 0
	fainted_mon = BATTLER_NONE
	direct_flags = 0
	indirect_flags = 0
	ability_flags = 0
	side_effect_type = SIDE_EFFECT_TYPE_NONE
	side_effect_param = 0
	side_effect_mon = BATTLER_NONE
	multi_hit_counter = 0
	multi_hit_hits = 0
	multi_hit_loop = false
	multi_hit_checks = 0
	multi_hit_accuracy = 0
	battler_counter = 0
	after_message_type = 0
	_reset_states()
	status_mask &= SYSCTL_INIT
	status_mask_2 &= SYSCTL_INIT2
	magnitude = 0
	for who: Gen4Battler in mons:
		who.self_turn = Gen4Battler.SelfTurn.new()
		who.ai_slot = NO_SLOT


func _reset_states() -> void:
	turn_start_state = 0
	field_check_state = 0
	mon_check_state = 0
	side_check_state = 0
	before_move_state = 0
	try_move_state = 0
	status_check_state = 0
	ability_check_state = 0
	after_hit_state = 0
	after_message_state = 0
	after_effect_state = 0
	after_effect_temp = 0


func _init_counters() -> void: ## `BattleContext_InitCounters`.
	for who: Gen4Battler in mons:
		who.move_hit_by = BATTLER_NONE
		who.switched_slot = NO_SLOT
		who.speed_rand = _next()
	prize_mul = 1
	me_first_turn_order = 1
	if battle_type & BATTLE_TYPE_DOUBLES == 0:
		switching_mask |= 1 << 2 | 1 << 3
	safari_catch_stage = NEUTRAL
	safari_escape_count = NEUTRAL


func _is_own(battler: int) -> bool: ## `BattleSystem_TrainerIsOT`.
	var who: Gen4Battler = mons[battler]
	return _is_from(who.ot_id, who.ot_gender, who.ot_name)


func _is_own_mon(mon: Dictionary) -> bool: ## `BattleSystem_PokemonIsOT`.
	return _is_from(int(mon["ot_id"]), int(mon["ot_gender"]), String(mon["ot_name"]))


func _is_from(ot_id: int, ot_gender: int, ot_name: String) -> bool:
	return ot_id == int(setup.get("ot_id", 0)) and ot_gender == int(setup.get("player_gender", 0)) and ot_name == String(setup.get("player_name", ""))


func _can_pick_command(battler: int) -> bool: ## `Battler_CanPickCommand`.
	return mons[battler].volatile & PRESSED == 0


func _is_uproaring(battler: int) -> bool:
	return mons[battler].volatile & VOLATILE_CONDITION_UPROAR != 0


func _has_moved(battler: int) -> bool: ## `Battler_MovedThisTurn`.
	return mons[battler].actions[ACTION_PICK_COMMAND] == CONTROL_MOVE_END


func _is_locked_onto(from: int, to: int) -> bool:
	return mons[from].effects & MOVE_EFFECT_LOCK_ON != 0 and mons[from].fx.lock_on_target == to


func _is_identified(battler: int) -> bool:
	return mons[battler].volatile & VOLATILE_CONDITION_FORESIGHT != 0


func _dec_pp_for_pressure(from: int, to: int) -> void: ## `BattleSystem_DecPPForPressure`.
	var who: Gen4Battler = mons[from]
	if to != BATTLER_NONE and _ability(to) == ABILITY_PRESSURE and who.pp[who.move_slot] != 0:
		who.pp[who.move_slot] -= 1


func _sort_action_order() -> void: ## `BattleSystem_SortMonActionOrder`.
	for place: int in battler_count - 1:
		for other: int in range(place + 1, battler_count):
			var one: int = action_order[place]
			var two: int = action_order[other]
			var chosen: int = mons[one].actions[ACTION_SELECTED_COMMAND]
			if chosen == mons[two].actions[ACTION_SELECTED_COMMAND] and _compare_speed(one, two, chosen != PLAYER_INPUT_FIGHT) != FASTER:
				action_order[place] = two
				action_order[other] = one


func _condition_animation(battler: int) -> int: ## `Battler_StatusCondition`: the animation of its ailment, 0 for none.
	var status: int = mons[battler].status
	if status & MON_CONDITION_SLEEP != 0:
		return BATTLE_ANIMATION_ASLEEP
	if status & (MON_CONDITION_POISON | MON_CONDITION_TOXIC) != 0:
		return BATTLE_ANIMATION_POISONED
	if status & MON_CONDITION_BURN != 0:
		return BATTLE_ANIMATION_BURNED
	if status & MON_CONDITION_FREEZE != 0:
		return BATTLE_ANIMATION_FROZEN
	return BATTLE_ANIMATION_PARALYZED if status & MON_CONDITION_PARALYSIS != 0 else 0


func _shows_effect(battler: int, animation: int) -> bool: ## `BattleSystem_ShouldShowStatusEffect`: a substitute or a Pokémon out of sight hides most of them.
	var who: Gen4Battler = mons[battler]
	return who.volatile & VOLATILE_CONDITION_SUBSTITUTE == 0 and who.effects & MOVE_EFFECT_SEMI_INVULNERABLE == 0 or animation in SHOWN_WHILE_HIDDEN


func _is_weak(battler: int) -> bool: ## `Battler_CryModulation`: it cries out lower when ailing or below half its HP bar.
	var who: Gen4Battler = mons[battler]
	return who.status & MON_CONDITION_ANY != 0 or who.hp * HP_PIXELS / maxi(who.max_hp(), 1) <= GREEN_FROM


func _pinned(battler: int) -> bool: ## `Battler_IsTrapped`: for switching.
	var who: Gen4Battler = mons[battler]
	var held: int = _item_effect(battler)
	if held == HOLD_EFFECT_SWITCH:
		return false
	if who.volatile & VOLATILE_CONDITION_TRAPPED != 0 or who.effects & MOVE_EFFECT_INGRAIN != 0:
		return true
	if _ability(battler) != ABILITY_SHADOW_TAG and _count_ability(COUNT_ALIVE_BATTLERS_THEIR_SIDE, battler, ABILITY_SHADOW_TAG) != 0:
		return true
	if _has_type(battler, TYPE_STEEL) and _count_ability(COUNT_ALIVE_BATTLERS_THEIR_SIDE, battler, ABILITY_MAGNET_PULL) != 0:
		return true
	var grounded: bool = field_mask & FIELD_CONDITION_GRAVITY != 0 or held == HOLD_EFFECT_SPEED_DOWN_GROUNDED \
			or _ability(battler) != ABILITY_LEVITATE and who.fx.magnet_rise_turns == 0 and not _has_type(battler, TYPE_FLYING)
	return grounded and _count_ability(COUNT_ALIVE_BATTLERS_THEIR_SIDE, battler, ABILITY_ARENA_TRAP) != 0


func _replacement_after_ko(battler: int) -> int: ## `BattleAI_PostKOSwitchIn`: the slot an AI trainer sends in, or 6.
	var shared: bool = not _has_own_party(battler) and battle_type & BATTLE_TYPE_DOUBLES != 0
	var partner: int = _partner(battler) if shared else battler
	var foe: int = _random_opponent(battler)
	var party: Array = _party(battler)
	var left: Array[int] = []
	for slot: int in party.size():
		if _is_mon(party[slot]) and int(party[slot]["hp"]) != 0 and slot not in [mons[battler].party_slot, mons[partner].party_slot, mons[battler].ai_slot, mons[partner].ai_slot]:
			left.append(slot)
	var tried: Array[int] = left.duplicate()
	var found := Vector2i.ZERO
	while not tried.is_empty():
		found = _best_matchup(party, tried, foe)
		if found.x == NO_SLOT:
			break
		if _hits_hard(party[found.x], foe):
			return found.x
		tried.erase(found.x)
	return _hardest_hitter(party, left, battler, foe, found.y)


func _best_matchup(party: Array, slots: Array[int], foe: int) -> Vector2i: ## The slot, and the score that was worked out last.
	var best: int = NO_SLOT
	var most: int = 0
	var score: int = 0
	for slot: int in slots:
		var types: Array = Gen4Mon.types(data, party[slot])
		score = 0
		for type: Variant in types:
			score += _matchup(int(type), _type_of(foe, 0), _type_of(foe, 1)) # The sum lives in a byte and may wrap around.
		if most < score & 0xFF:
			most = score & 0xFF
			best = slot
	return Vector2i(best, score & 0xFF)


func _hits_hard(mon: Dictionary, foe: int) -> bool: ## Whether it knows a move the foe is weak to.
	for move: Variant in mon["moves"]:
		if int(move) == 0:
			continue
		var status: int = _effectiveness(int(move), _party_move_type(mon, int(move)), Gen4Mon.ability(data, mon), _ability(foe), _item_effect(foe), _type_of(foe, 0), _type_of(foe, 1))
		if status & MOVE_STATUS_SUPER_EFFECTIVE != 0:
			return true
	return false


func _party_move_type(mon: Dictionary, move: int) -> int: ## `Move_CalcVariableType` over a party record; 0 where the move's own type counts.
	var held: Vector2i = _hold_effect_of(int(mon["item"]))
	match move:
		MOVE_NATURAL_GIFT: return int(data.item(int(mon["item"])).get("natural_gift_type", 0))
		MOVE_JUDGMENT: return PLATES.get(held.x, TYPE_NORMAL)
		MOVE_HIDDEN_POWER: return _hidden_power_type(mon["ivs"])
		MOVE_WEATHER_BALL: return _weather_ball_type()
	return 0


func _hardest_hitter(party: Array, slots: Array[int], battler: int, foe: int, score: int) -> int: ## A move of no fixed power is given [param score], the one worked out before it.
	var best: int = NO_SLOT
	var most: int = 0
	for slot: int in slots:
		for move: Variant in party[slot]["moves"]:
			if int(move) != 0 and _move(int(move)).power != 1:
				var hurt: int = _calc_move_damage(int(move), sides[_side(foe)].mask, field_mask, 0, 0, battler, foe, 1) & 0xFF # Damage lives in a byte too.
				var found: Vector2i = _type_chart(int(move), _party_move_type(party[slot], int(move)), battler, foe, hurt, 0)
				score = 0 if found.y & MOVE_STATUS_IMMUNE != 0 else found.x & 0xFF
			if most < score:
				most = score
				best = slot
	return best
