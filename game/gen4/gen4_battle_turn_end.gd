class_name Gen4BattleTurnEnd
extends Gen4BattleMoveEnd

## What `battle_controller_player.c` does once everyone has acted: sides and weather, then each
## battler in speed order, then Future Sight, Perish Song and Trick Room. A check that starts a
## script returns true, and the same walk goes on from where it stood when the script is over.

const FIELD_CHECKS: Array[StringName] = [
	&"_field_reflect", &"_field_light_screen", &"_field_mist", &"_field_safeguard", &"_field_tailwind", &"_field_lucky_chant", &"_field_wish",
	&"_field_rain", &"_field_sandstorm", &"_field_sun", &"_field_hail", &"_field_fog", &"_field_gravity",
]
const FIELD_LOOPS: int = 7 ## The first ones walk sides or battlers and are left only when the walk is over.
const MON_CHECKS: Array[StringName] = [
	&"_mon_ingrain", &"_mon_aqua_ring", &"_trigger_turn_end_ability", &"_trigger_held_item", &"_trigger_leftovers", &"_mon_leech_seed", &"_mon_poison",
	&"_mon_toxic", &"_mon_burn", &"_mon_nightmare", &"_mon_curse", &"_mon_bind", &"_mon_bad_dreams", &"_mon_uproar", &"_mon_thrash", &"_mon_disable",
	&"_mon_encore", &"_mon_lock_on", &"_mon_charge", &"_mon_taunt", &"_mon_magnet_rise", &"_mon_heal_block", &"_mon_embargo", &"_mon_yawn",
	&"_mon_item_condition", &"_trigger_detrimental_item",
]
const MON_UPROAR: int = 13


func _control_check_field_conditions() -> void:
	while true:
		if _any_fainted(command, command, true) or _any_exp_payout(command, command) or _check_battle_over():
			return
		if field_check_state >= FIELD_CHECKS.size():
			field_check_state = 0
			command = CONTROL_CHECK_MON_CONDITIONS
			return
		var looped: bool = field_check_state < FIELD_LOOPS
		var broke: bool = call(FIELD_CHECKS[field_check_state])
		if not (broke and looped):
			field_check_state += 1
			field_check_temp = 0
		if broke:
			_clear_message_box()
			return


func _each_side(check: Callable) -> bool: ## Runs [param check] on the sides left to see; true as soon as one starts a script.
	while field_check_temp < 2:
		var side: int = field_check_temp
		field_check_temp += 1
		if check.call(side):
			return true
	return false


func _side_counter_ends(side: int, mask: int, counter: StringName, move: int) -> bool:
	if sides[side].mask & mask == 0:
		return false
	var conditions: Gen4Battler.Side = sides[side]
	conditions.set(counter, int(conditions.get(counter)) - 1)
	if int(conditions.get(counter)) != 0:
		return false
	sides[side].mask &= ~mask
	msg_move = move
	_interject(SUB_MOVE_EFFECT_END)
	msg_battler = _side_to_battler(side)
	return true


func _field_reflect() -> bool:
	return _each_side(_side_counter_ends.bind(SIDE_CONDITION_REFLECT, &"reflect_turns", MOVE_REFLECT))


func _field_light_screen() -> bool:
	return _each_side(_side_counter_ends.bind(SIDE_CONDITION_LIGHT_SCREEN, &"light_screen_turns", MOVE_LIGHT_SCREEN))


func _field_mist() -> bool:
	return _each_side(_side_counter_ends.bind(SIDE_CONDITION_MIST, &"mist_turns", MOVE_MIST))


func _field_safeguard() -> bool:
	return _each_side(func(side: int) -> bool:
		if sides[side].mask & SIDE_CONDITION_SAFEGUARD == 0:
			return false
		sides[side].safeguard_turns -= 1
		if sides[side].safeguard_turns != 0:
			return false
		sides[side].mask &= ~SIDE_CONDITION_SAFEGUARD
		_interject(SUB_SAFEGUARD_END)
		msg_battler = _side_to_battler(side)
		return true)


func _side_mask_runs_out(side: int, mask: int, one: int, script: int) -> bool:
	if sides[side].mask & mask == 0:
		return false
	sides[side].mask -= one
	if sides[side].mask & mask != 0:
		return false
	_interject(script)
	msg_battler = _side_to_battler(side)
	return true


func _field_tailwind() -> bool:
	return _each_side(_side_mask_runs_out.bind(SIDE_CONDITION_TAILWIND, SIDE_CONDITION_TAILWIND_SHIFT, SUB_TAILWIND_END))


func _field_lucky_chant() -> bool:
	return _each_side(_side_mask_runs_out.bind(SIDE_CONDITION_LUCKY_CHANT, SIDE_CONDITION_LUCKY_CHANT_SHIFT, SUB_LUCKY_CHANT_END))


func _field_wish() -> bool:
	while field_check_temp < battler_count:
		var battler: int = speed_order[field_check_temp]
		field_check_temp += 1
		var who: Gen4Battler = mons[battler]
		if who.wish_turns == 0:
			continue
		who.wish_turns -= 1
		if who.wish_turns != 0 or who.hp == 0:
			continue
		msg_battler = battler
		_buffer(533, TAG_NICKNAME, [battler | who.wish_target << 8])
		hp_calc = _divide(who.max_hp(), 2)
		_interject(SUB_WISH_HEAL)
		return true
	return false


func _weather_goes_on(mask: int, permanent: int, text: int, over: int, animation: int) -> bool:
	if field_mask & mask == 0:
		return false
	var ends: bool = false
	if field_mask & permanent == 0:
		weather_turns -= 1
		ends = weather_turns == 0
	if ends:
		_interject(over)
	else:
		_buffer(text, TAG_NONE)
		_interject(SUB_WEATHER_CONTINUES)
	script_temp = animation
	return true


func _field_rain() -> bool:
	return _weather_goes_on(FIELD_CONDITION_RAINING, FIELD_CONDITION_RAINING_PERM, 801, SUB_RAINING_END, BATTLE_ANIMATION_WEATHER_RAIN)


func _field_sandstorm() -> bool:
	return _weather_goes_on(FIELD_CONDITION_SANDSTORM, FIELD_CONDITION_SANDSTORM_PERM, 805, SUB_SANDSTORM_END, BATTLE_ANIMATION_WEATHER_SAND)


func _field_sun() -> bool:
	return _weather_goes_on(FIELD_CONDITION_SUNNY, FIELD_CONDITION_SUNNY_PERM, 808, SUB_SUNNY_END, BATTLE_ANIMATION_WEATHER_SUN)


func _field_hail() -> bool:
	return _weather_goes_on(FIELD_CONDITION_HAILING, FIELD_CONDITION_HAILING_PERM, 811, SUB_HAILING_END, BATTLE_ANIMATION_WEATHER_HAIL)


func _field_fog() -> bool:
	return _weather_goes_on(FIELD_CONDITION_DEEP_FOG, FIELD_CONDITION_DEEP_FOG, 813, SUB_WEATHER_CONTINUES, BATTLE_ANIMATION_WEATHER_FOG)


func _field_gravity() -> bool:
	if field_mask & FIELD_CONDITION_GRAVITY == 0:
		return false
	field_mask -= 1 << FIELD_CONDITION_GRAVITY_SHIFT
	if field_mask & FIELD_CONDITION_GRAVITY != 0:
		return false
	_interject(SUB_GRAVITY_END)
	return true


func _control_check_mon_conditions() -> void:
	if _any_fainted(command, command, true) or _any_exp_payout(command, command) or _check_battle_over():
		return
	while mon_check_temp < battler_count:
		var battler: int = speed_order[mon_check_temp]
		if switching_mask & 1 << battler != 0:
			mon_check_temp += 1
			continue
		while mon_check_state < MON_CHECKS.size():
			var check: int = mon_check_state
			if check == MON_UPROAR and _uproar_wakes(battler):
				_clear_message_box()
				return
			mon_check_state += 1
			if call(MON_CHECKS[check], battler):
				_clear_message_box()
				return
		mon_check_state = 0
		mon_check_temp += 1
	mon_check_state = 0
	mon_check_temp = 0
	command = CONTROL_CHECK_SIDE_CONDITIONS


func _mon_script(battler: int, script: int) -> bool:
	msg_battler = battler
	_interject(script)
	return true


func _mon_heals(battler: int, mask: int) -> bool:
	return mons[battler].effects & mask != 0 and mons[battler].hp != mons[battler].max_hp() and mons[battler].hp != 0


func _mon_ingrain(battler: int) -> bool:
	return _mon_heals(battler, MOVE_EFFECT_INGRAIN) and _mon_script(battler, SUB_CANNOT_HEAL if mons[battler].fx.heal_block_turns != 0 else SUB_INGRAIN_HEAL)


func _mon_aqua_ring(battler: int) -> bool:
	if not _mon_heals(battler, MOVE_EFFECT_AQUA_RING):
		return false
	if mons[battler].fx.heal_block_turns != 0:
		return _mon_script(battler, SUB_CANNOT_HEAL)
	msg_move = MOVE_AQUA_RING
	hp_calc = _divide(mons[battler].max_hp(), 16)
	return _mon_script(battler, SUB_AQUA_RING_HEAL)


func _mon_leech_seed(battler: int) -> bool:
	var who: Gen4Battler = mons[battler]
	var receiver: int = who.effects & MOVE_EFFECT_LEECH_SEED_RECIPIENT
	if who.effects & MOVE_EFFECT_LEECH_SEED == 0 or mons[receiver].hp == 0 or _ability(battler) == ABILITY_MAGIC_GUARD or who.hp == 0:
		return false
	msg_attacker = receiver
	msg_defender = battler
	_interject(SUB_LEECH_SEED_EFFECT)
	return true


func _mon_poison(battler: int) -> bool:
	if mons[battler].status & MON_CONDITION_POISON == 0 or mons[battler].hp == 0:
		return false
	hp_calc = _divide(-mons[battler].max_hp(), 8)
	return _mon_script(battler, SUB_POISON_DAMAGE)


func _mon_toxic(battler: int) -> bool:
	var who: Gen4Battler = mons[battler]
	if who.status & MON_CONDITION_TOXIC == 0 or who.hp == 0:
		return false
	if who.status & MON_CONDITION_TOXIC_COUNTER != MON_CONDITION_TOXIC_COUNTER:
		who.status += MON_CONDITION_TOXIC_COUNT_INC
	hp_calc = -_divide(who.max_hp(), 16) * ((who.status & MON_CONDITION_TOXIC_COUNTER) >> 8)
	return _mon_script(battler, SUB_POISON_DAMAGE)


func _mon_burn(battler: int) -> bool:
	return mons[battler].status & MON_CONDITION_BURN != 0 and mons[battler].hp != 0 and _mon_script(battler, SUB_BURN_DAMAGE)


func _mon_nightmare(battler: int) -> bool:
	var who: Gen4Battler = mons[battler]
	if who.volatile & VOLATILE_CONDITION_NIGHTMARE == 0 or who.hp == 0:
		return false
	if who.status & MON_CONDITION_SLEEP != 0:
		return _mon_script(battler, SUB_NIGHTMARE_EFFECT)
	who.volatile &= ~VOLATILE_CONDITION_NIGHTMARE
	return false


func _mon_curse(battler: int) -> bool:
	return mons[battler].volatile & VOLATILE_CONDITION_CURSE != 0 and mons[battler].hp != 0 and _mon_script(battler, SUB_CURSE_DAMAGE)


func _mon_bind(battler: int) -> bool:
	var who: Gen4Battler = mons[battler]
	if who.volatile & VOLATILE_CONDITION_BIND == 0 or who.hp == 0:
		return false
	who.volatile -= 1 << VOLATILE_CONDITION_BIND_SHIFT
	msg_move = who.fx.binding_move
	if who.volatile & VOLATILE_CONDITION_BIND == 0:
		return _mon_script(battler, SUB_BIND_END)
	hp_calc = _divide(-who.max_hp(), 16)
	return _mon_script(battler, SUB_BIND_EFFECT)


func _mon_bad_dreams(battler: int) -> bool:
	var who: Gen4Battler = mons[battler]
	script_temp = _count_ability(COUNT_ALIVE_BATTLERS_THEIR_SIDE_FLAG, battler, ABILITY_BAD_DREAMS)
	if who.status & MON_CONDITION_SLEEP == 0 or _ability(battler) == ABILITY_MAGIC_GUARD or who.hp == 0 or script_temp == 0:
		return false
	hp_calc = _divide(-who.max_hp(), 8)
	status_mask |= SYSCTL_SKIP_SPRITE_BLINK
	return _mon_script(battler, SUB_BAD_DREAMS)


func _uproar_wakes(battler: int) -> bool: ## Everyone asleep is woken, one script at a time, before the uproar itself goes on.
	if mons[battler].volatile & VOLATILE_CONDITION_UPROAR == 0:
		return false
	for other: int in battler_count:
		if mons[other].status & MON_CONDITION_SLEEP != 0 and mons[other].hp != 0 and _ability(other) != ABILITY_SOUNDPROOF:
			return _mon_script(other, SUB_WAKE_UP)
	return false


func _mon_uproar(battler: int) -> bool:
	var who: Gen4Battler = mons[battler]
	if who.volatile & VOLATILE_CONDITION_UPROAR == 0:
		return false
	who.volatile -= 1 << VOLATILE_CONDITION_UPROAR_SHIFT
	if not mons[battler].failed and who.volatile & VOLATILE_CONDITION_UPROAR != 0:
		return _mon_script(battler, SUB_UPROAR_CONTINUES)
	who.volatile &= ~VOLATILE_CONDITION_UPROAR
	field_mask &= ~(1 << battler << FIELD_CONDITION_UPROAR_SHIFT)
	return _mon_script(battler, SUB_UPROAR_END)


func _mon_thrash(battler: int) -> bool:
	var who: Gen4Battler = mons[battler]
	if who.volatile & VOLATILE_CONDITION_THRASH == 0:
		return false
	who.volatile -= 1 << VOLATILE_CONDITION_THRASH_SHIFT
	if mons[battler].failed:
		who.volatile &= ~VOLATILE_CONDITION_THRASH
	elif who.volatile & (VOLATILE_CONDITION_THRASH | VOLATILE_CONDITION_CONFUSION) == 0:
		side_effect_mon = battler
		_interject(SUB_THRASH_END)
		return true
	return false


func _mon_disable(battler: int) -> bool:
	var who: Gen4Battler = mons[battler]
	if who.fx.disabled_move == 0:
		return false
	if who.fx.disabled_move not in who.moves:
		who.fx.disabled_turns = 0
	if who.fx.disabled_turns != 0:
		who.fx.disabled_turns -= 1
		return false
	who.fx.disabled_move = 0
	return _mon_script(battler, SUB_DISABLE_END)


func _mon_encore(battler: int) -> bool:
	var who: Gen4Battler = mons[battler]
	if who.fx.encored_move == 0:
		return false
	var slot: int = who.moves.find(who.fx.encored_move)
	if slot < 0 or who.pp[slot] == 0:
		who.fx.encored_turns = 0
	if who.fx.encored_turns != 0:
		who.fx.encored_turns -= 1
		return false
	who.fx.encored_move = 0
	return _mon_script(battler, SUB_ENCORE_END)


func _mon_lock_on(battler: int) -> bool:
	if mons[battler].effects & MOVE_EFFECT_LOCK_ON != 0:
		mons[battler].effects -= 1 << MOVE_EFFECT_LOCK_ON_SHIFT
	return false


func _mon_charge(battler: int) -> bool:
	if mons[battler].fx.charged_turns != 0:
		mons[battler].fx.charged_turns -= 1
		if mons[battler].fx.charged_turns == 0:
			mons[battler].effects &= ~MOVE_EFFECT_CHARGE
	return false


func _mon_counter_ends(battler: int, counter: StringName, script: int) -> bool:
	var fx: Gen4Battler.Effects = mons[battler].fx
	var turns: int = fx.get(counter)
	if turns == 0:
		return false
	fx.set(counter, turns - 1)
	return turns == 1 and _mon_script(battler, script)


func _mon_taunt(battler: int) -> bool:
	return _mon_counter_ends(battler, &"taunted_turns", SUB_TAUNT_END)


func _mon_magnet_rise(battler: int) -> bool:
	return _mon_counter_ends(battler, &"magnet_rise_turns", SUB_MAGNET_RISE_END)


func _mon_heal_block(battler: int) -> bool:
	return _mon_counter_ends(battler, &"heal_block_turns", SUB_HEAL_BLOCK_END)


func _mon_embargo(battler: int) -> bool:
	return _mon_counter_ends(battler, &"embargo_turns", SUB_EMBARGO_END)


func _mon_yawn(battler: int) -> bool:
	var who: Gen4Battler = mons[battler]
	if who.effects & MOVE_EFFECT_YAWN == 0:
		return false
	who.effects -= 1 << MOVE_EFFECT_YAWN_SHIFT
	if who.effects & MOVE_EFFECT_YAWN != 0:
		return false
	side_effect_mon = battler
	side_effect_type = SIDE_EFFECT_TYPE_MOVE_EFFECT
	_interject(SUB_FALL_ASLEEP)
	return true


func _mon_item_condition(battler: int) -> bool:
	var script: int = _held_item_on_status(battler)
	return script != 0 and _mon_script(battler, script)


func _control_check_side_conditions() -> void:
	if _any_fainted(command, command, true):
		return
	_clear_message_box()
	if side_check_state == 0 and _walk_battlers(_future_sight_lands):
		return
	if side_check_state == 1 and _walk_battlers(_perish_song_counts):
		return
	if field_mask & FIELD_CONDITION_TRICK_ROOM != 0:
		field_mask -= 1 << FIELD_CONDITION_TRICK_ROOM_SHIFT
		if field_mask & FIELD_CONDITION_TRICK_ROOM == 0:
			_interject(SUB_TRICK_ROOM_END) # Comes back here, and finds the room gone.
			return
	side_check_state = 0
	side_check_temp = 0
	command = CONTROL_TURN_END


func _walk_battlers(check: Callable) -> bool:
	while side_check_temp < battler_count:
		var battler: int = speed_order[side_check_temp]
		side_check_temp += 1
		if switching_mask & 1 << battler == 0 and check.call(battler):
			return true
	side_check_state += 1
	side_check_temp = 0
	return false


func _future_sight_lands(battler: int) -> bool:
	var who: Gen4Battler = mons[battler]
	if who.future_turns == 0:
		return false
	who.future_turns -= 1
	if who.future_turns != 0 or who.hp == 0:
		return false
	sides[_side(battler)].mask &= ~SIDE_CONDITION_FUTURE_SIGHT
	_buffer(475, TAG_NICKNAME_MOVE, [_nickname_tag(battler), who.future_move])
	msg_attacker = who.future_attacker
	msg_move = who.future_move
	hp_calc = who.future_damage
	return _mon_script(battler, SUB_FUTURE_SIGHT_DAMAGE)


func _perish_song_counts(battler: int) -> bool:
	var who: Gen4Battler = mons[battler]
	if who.effects & MOVE_EFFECT_PERISH_SONG == 0:
		return false
	msg_temp = who.fx.perish_song_turns
	if who.fx.perish_song_turns == 0:
		who.effects &= ~MOVE_EFFECT_PERISH_SONG
		hp_calc = -who.hp
		status_mask |= SYSCTL_SKIP_SPRITE_BLINK
	else:
		who.fx.perish_song_turns -= 1
	return _mon_script(battler, SUB_CONTINUE_PERISH_SONG)


func _control_turn_end() -> void:
	if _any_exp_payout(command, command) or _check_battle_over() or _replace_fainted():
		return
	total_turns += 1
	me_first_turn_order += 1
	_context_init()
	_setup_next_turn()
	command = CONTROL_TRAINER_MESSAGE
