class_name Gen3BattleTurnEffects
extends Gen3BattleRules # What happens once everyone has acted: sides and weather, each battler in turn, Future Sight and Perish Song, then the fainted.

const FIELD_STEPS: Array[StringName] = [&"_order_field", &"_reflect_fades", &"_light_screen_fades", &"_mist_fades", &"_safeguard_fades", &"_wishes_come", &"_rain_goes_on",
	&"_sandstorm_goes_on", &"_sun_goes_on", &"_hail_goes_on"]
const BATTLER_STEPS: Array[StringName] = [&"_ingrain", &"_end_abilities", &"_end_items", &"_leech_seed", &"_poison", &"_bad_poison", &"_burn", &"_nightmare", &"_curse", &"_wrap",
	&"_uproar_goes_on", &"_thrash", &"_disable_ends", &"_encore_ends", &"_timers", &"_yawn", &"_end_items_again"]
const FAINTED_DONE: int = 7


func _field_ends_turn() -> bool: # `DoFieldEndTurnEffects`: true when a script now runs; the tracker goes on after it.
	attacker = _first_present()
	target = attacker
	while turn_counters_state < FIELD_STEPS.size():
		if call(FIELD_STEPS[turn_counters_state]):
			return true
		turn_counters_state += 1
		turn_side = 0
	return false


func _first_present() -> int:
	for battler: int in battler_count:
		if not _gone(battler):
			return battler
	return battler_count


func _order_field() -> bool:
	_sort_by_speed(false)
	return false


func _sort_by_speed(ignore_moves: bool) -> void: # The pairwise swaps every turn order is made with.
	for battler: int in battler_count:
		turn_order[battler] = battler
	for first: int in battler_count - 1:
		for second: int in range(first + 1, battler_count):
			if _strikes_first(turn_order[first], turn_order[second], ignore_moves) != 0:
				_swap_order(first, second)


func _swap_order(first: int, second: int) -> void:
	var battler: int = turn_order[first]
	turn_order[first] = turn_order[second]
	turn_order[second] = battler
	var act: int = action_order[first]
	action_order[first] = action_order[second]
	action_order[second] = act


func _next_side(owner_id: int) -> void: # Ruby names a side's effect by the side; the others by who set it up.
	attacker = turn_side if engine == &"ruby" else owner_id
	active = attacker


func _side_fades(status: int, move: int, script: String) -> bool:
	side_statuses[turn_side] &= ~status
	_execute(_script(script))
	if move != 0:
		if move != MOVE_REFLECT:
			communication[CHOOSER] = turn_side
		_buff_move(text_buffer_1, move)
	turn_side += 1
	return true


func _reflect_fades() -> bool:
	while turn_side < 2:
		var side: SideTimers = sides[turn_side]
		_next_side(side.reflect_battler)
		if side_statuses[turn_side] & SIDE_STATUS_REFLECT != 0:
			side.reflect_timer -= 1
			if side.reflect_timer == 0:
				return _side_fades(SIDE_STATUS_REFLECT, MOVE_REFLECT, "SideStatusWoreOff")
		turn_side += 1
	return false


func _light_screen_fades() -> bool:
	while turn_side < 2:
		var side: SideTimers = sides[turn_side]
		_next_side(side.light_screen_battler)
		if side_statuses[turn_side] & SIDE_STATUS_LIGHTSCREEN != 0:
			side.light_screen_timer -= 1
			if side.light_screen_timer == 0:
				return _side_fades(SIDE_STATUS_LIGHTSCREEN, MOVE_LIGHT_SCREEN, "SideStatusWoreOff")
		turn_side += 1
	return false


func _mist_fades() -> bool:
	while turn_side < 2:
		var side: SideTimers = sides[turn_side]
		_next_side(side.mist_battler)
		if side.mist_timer != 0:
			side.mist_timer -= 1
			if side.mist_timer == 0:
				return _side_fades(SIDE_STATUS_MIST, MOVE_MIST, "SideStatusWoreOff")
		turn_side += 1
	return false


func _safeguard_fades() -> bool:
	while turn_side < 2:
		var side: SideTimers = sides[turn_side]
		_next_side(side.safeguard_battler)
		if side_statuses[turn_side] & SIDE_STATUS_SAFEGUARD != 0:
			side.safeguard_timer -= 1
			if side.safeguard_timer == 0:
				return _side_fades(SIDE_STATUS_SAFEGUARD, 0, "SafeguardEnds")
		turn_side += 1
	return false


func _wishes_come() -> bool:
	while turn_side < battler_count:
		active = turn_order[turn_side]
		turn_side += 1
		var wisher: Gen3Battler = mons[active]
		if wisher.wish_counter != 0:
			wisher.wish_counter -= 1
			if wisher.wish_counter == 0 and wisher.hp != 0:
				target = active
				_execute(_script("WishComesTrue"))
				return true
	return false


func _weather_ends(permanent: int) -> bool: # Counts a weather's turns, unless it stays.
	if weather & permanent != 0:
		return false
	weather_duration -= 1
	return weather_duration == 0


func _weather_step(script: String) -> bool:
	_execute(_script(script))
	turn_counters_state += 1
	return true


func _rain_goes_on() -> bool:
	if weather & B_WEATHER_RAIN == 0:
		return false
	if _weather_ends(B_WEATHER_RAIN_PERMANENT):
		weather &= ~(B_WEATHER_RAIN_TEMPORARY | B_WEATHER_RAIN_DOWNPOUR)
		communication[CHOOSER] = B_MSG_RAIN_STOPPED
	else:
		communication[CHOOSER] = B_MSG_DOWNPOUR_CONTINUES if weather & B_WEATHER_RAIN_DOWNPOUR != 0 else B_MSG_RAIN_CONTINUES
	return _weather_step("RainContinuesOrEnds")


func _damaging_weather(kind: int, permanent: int, animation: int, message: int) -> bool:
	if weather & kind == 0:
		return false
	var ends: bool = _weather_ends(permanent)
	if ends:
		weather &= ~kind | permanent
	anim_arg_1 = animation
	communication[CHOOSER] = message
	return _weather_step("SandStormHailEnds" if ends else "DamagingWeatherContinues")


func _sandstorm_goes_on() -> bool:
	return _damaging_weather(B_WEATHER_SANDSTORM, B_WEATHER_SANDSTORM_PERMANENT, B_ANIM_SANDSTORM_CONTINUES, B_MSG_SANDSTORM)


func _hail_goes_on() -> bool:
	return _damaging_weather(B_WEATHER_HAIL, 0, B_ANIM_HAIL_CONTINUES, B_MSG_HAIL)


func _sun_goes_on() -> bool:
	if weather & B_WEATHER_SUN == 0:
		return false
	var ends: bool = _weather_ends(B_WEATHER_SUN_PERMANENT)
	if ends:
		weather &= ~B_WEATHER_SUN_TEMPORARY
	return _weather_step("SunlightFaded" if ends else "SunlightContinues")


func _battlers_end_turn() -> bool: # `DoBattlerEndTurnEffects`.
	hit_marker |= HITMARKER_GRUDGE | HITMARKER_IGNORE_BIDE
	while turn_effects_battler < battler_count:
		active = turn_order[turn_effects_battler]
		attacker = active
		if _gone(active) or turn_effects_state >= BATTLER_STEPS.size():
			turn_effects_battler += 1
			turn_effects_state = 0 if not _gone(active) else turn_effects_state
			continue
		turn_effects_state += 1
		if call(BATTLER_STEPS[turn_effects_state - 1], mons[active]):
			return true
	hit_marker &= ~(HITMARKER_GRUDGE | HITMARKER_IGNORE_BIDE)
	return false


func _drain(from: Gen3Battler, fraction: int, script: String) -> bool:
	move_damage = maxi(1, from.max_hp() / fraction)
	_execute(_script(script))
	return true


func _ingrain(from: Gen3Battler) -> bool:
	if from.status3 & STATUS3_ROOTED == 0 or from.hp == from.max_hp() or from.hp == 0:
		return false
	_drain(from, 16, "IngrainTurnHeal")
	move_damage = -move_damage
	return true


func _end_abilities(from: Gen3Battler) -> bool:
	return _ability_ends_turn(from.index)


func _end_items(from: Gen3Battler) -> bool:
	return _item_ends_turn(from.index, false)


func _end_items_again(from: Gen3Battler) -> bool:
	return _item_ends_turn(from.index, true)


func _leech_seed(from: Gen3Battler) -> bool:
	var seeder: int = from.status3 & STATUS3_LEECHSEED_BATTLER
	if from.status3 & STATUS3_LEECHSEED == 0 or mons[seeder].hp == 0 or from.hp == 0:
		return false
	target = seeder
	anim_arg_1 = target
	anim_arg_2 = attacker
	return _drain(from, 8, "LeechSeedTurnDrain")


func _poison(from: Gen3Battler) -> bool:
	return from.status1 & STATUS1_POISON != 0 and from.hp != 0 and _drain(from, 8, "PoisonTurnDmg")


func _bad_poison(from: Gen3Battler) -> bool: # The party never hears of the counter, which starts again after a switch.
	if from.status1 & STATUS1_TOXIC_POISON == 0 or from.hp == 0:
		return false
	if from.status1 & STATUS1_TOXIC_COUNTER != STATUS1_TOXIC_COUNTER:
		from.status1 += TOXIC_TURN
	_drain(from, 16, "PoisonTurnDmg")
	move_damage *= (from.status1 & STATUS1_TOXIC_COUNTER) >> 8
	return true


func _burn(from: Gen3Battler) -> bool:
	return from.status1 & STATUS1_BURN != 0 and from.hp != 0 and _drain(from, 8, "BurnTurnDmg")


func _nightmare(from: Gen3Battler) -> bool: # Ruby hurts the woken too: only a cure ends it there.
	if from.status2 & STATUS2_NIGHTMARE == 0 or from.hp == 0:
		return false
	if from.status1 & STATUS1_SLEEP == 0 and engine != &"ruby":
		from.status2 &= ~STATUS2_NIGHTMARE
		return false
	return _drain(from, 4, "NightmareTurnDmg")


func _curse(from: Gen3Battler) -> bool:
	return from.status2 & STATUS2_CURSED != 0 and from.hp != 0 and _drain(from, 4, "CurseTurnDmg")


func _wrap(from: Gen3Battler) -> bool:
	if from.status2 & STATUS2_WRAPPED == 0 or from.hp == 0:
		return false
	from.status2 -= WRAPPED_TURN
	_buff_move(text_buffer_1, from.wrapped_move)
	if from.status2 & STATUS2_WRAPPED == 0:
		_execute(_script("WrapEnds"))
		return true
	anim_arg_1 = from.wrapped_move & 0xFF
	anim_arg_2 = from.wrapped_move >> 8
	return _drain(from, 16, "WrapTurnDmg")


func _uproar_goes_on(from: Gen3Battler) -> bool:
	if from.status2 & STATUS2_UPROAR == 0:
		return false
	for sleeper: int in battler_count:
		if mons[sleeper].status1 & STATUS1_SLEEP != 0 and mons[sleeper].ability != ABILITY_SOUNDPROOF:
			mons[sleeper].status1 &= ~STATUS1_SLEEP
			mons[sleeper].status2 &= ~STATUS2_NIGHTMARE
			communication[CHOOSER] = 1
			attacker = sleeper
			active = sleeper
			_execute(_script("MonWokeUpInUproar"))
			_store_status(sleeper)
			turn_effects_state -= 1
			return true
	from.status2 -= UPROAR_TURN
	var ends: bool = _was_unable(from.index) or from.status2 & STATUS2_UPROAR == 0
	communication[CHOOSER] = B_MSG_UPROAR_ENDS if ends else B_MSG_UPROAR_CONTINUES
	if ends:
		_cancel_multi_turn(from.index)
	else:
		from.status2 |= STATUS2_MULTIPLETURNS
	_execute(_script("PrintUproarOverTurns"))
	return true


func _thrash(from: Gen3Battler) -> bool:
	if from.status2 & STATUS2_LOCK_CONFUSE == 0:
		return false
	from.status2 -= LOCK_CONFUSE_TURN
	if _was_unable(from.index):
		_cancel_multi_turn(from.index)
		return false
	if from.status2 & STATUS2_LOCK_CONFUSE != 0 or from.status2 & STATUS2_MULTIPLETURNS == 0:
		return false
	from.status2 &= ~STATUS2_MULTIPLETURNS
	if from.status2 & STATUS2_CONFUSION != 0:
		return false
	communication[EFFECT_BYTE] = MOVE_EFFECT_CONFUSION | MOVE_EFFECT_AFFECTS_USER
	_set_move_effect(true, 0)
	if from.status2 & STATUS2_CONFUSION != 0:
		_execute(_script("ThrashConfuses"))
	return true


func _disable_ends(from: Gen3Battler) -> bool:
	if from.disable.disable_timer == 0:
		return false
	if from.slot_of(from.disable.disabled_move) == 4:
		from.disable.disabled_move = 0
		from.disable.disable_timer = 0
		return false
	from.disable.disable_timer -= 1
	if from.disable.disable_timer != 0:
		return false
	from.disable.disabled_move = 0
	_execute(_script("DisabledNoMore"))
	return true


func _encore_ends(from: Gen3Battler) -> bool:
	if from.disable.encore_timer == 0:
		return false
	from.disable.encore_timer -= 1
	var same: bool = from.moves[from.disable.encored_slot] == from.disable.encored_move
	if same and from.disable.encore_timer != 0 and from.pp[from.disable.encored_slot] != 0:
		return false
	from.disable.encored_move = 0
	from.disable.encore_timer = 0
	if same:
		_execute(_script("EncoredNoMore"))
	return same


func _timers(from: Gen3Battler) -> bool: # Lock-On, Charge and Taunt, none of which says anything.
	if from.status3 & STATUS3_ALWAYS_HITS != 0:
		from.status3 -= ALWAYS_HITS_TURN
	if from.disable.charge_timer != 0:
		from.disable.charge_timer -= 1
		if from.disable.charge_timer == 0:
			from.status3 &= ~STATUS3_CHARGED_UP
	from.disable.taunt_timer = maxi(0, from.disable.taunt_timer - 1)
	return false


func _yawn(from: Gen3Battler) -> bool:
	if from.status3 & STATUS3_YAWN == 0:
		return false
	from.status3 -= YAWN_TURN
	if from.status3 & STATUS3_YAWN != 0 or from.status1 & STATUS1_ANY != 0 or from.ability in [ABILITY_VITAL_SPIRIT, ABILITY_INSOMNIA] or _uproar_wakes(from.index):
		return false
	_cancel_multi_turn(from.index)
	from.status1 |= (_next() & 3) + 2
	_store_status(from.index)
	effect_battler = from.index
	_execute(_script("YawnMakesAsleep"))
	return true


func _delayed_effects() -> bool: # `HandleWishPerishSongOnTurnEnd`.
	hit_marker |= HITMARKER_GRUDGE | HITMARKER_IGNORE_BIDE
	while wish_perish_state == 0 and wish_perish_battler < battler_count:
		active = wish_perish_battler
		wish_perish_battler += 1
		if not _gone(active) and _foresight_strikes(mons[active]):
			return true
	if wish_perish_state == 0:
		wish_perish_state = 1
		wish_perish_battler = 0
	while wish_perish_state == 1 and wish_perish_battler < battler_count:
		active = turn_order[wish_perish_battler]
		attacker = active
		wish_perish_battler += 1
		if not _gone(active) and _perish_counts(mons[active]):
			return true
	if wish_perish_state < 3 and arena != null and arena.turn == Gen3ArenaJudge.LAST_TURN and mons[PLAYER].hp != 0 and mons[OPPONENT].hp != 0:
		for battler: int in 2:
			_cancel_multi_turn(battler)
		wish_perish_state = 3
		_execute(_script("ArenaDoJudgment"))
		return true
	wish_perish_state = maxi(wish_perish_state, 2)
	hit_marker &= ~(HITMARKER_GRUDGE | HITMARKER_IGNORE_BIDE)
	return false


func _foresight_strikes(to: Gen3Battler) -> bool:
	if to.future_counter == 0:
		return false
	to.future_counter -= 1
	if to.future_counter != 0 or to.hp == 0:
		return false
	communication[CHOOSER] = B_MSG_FUTURE_SIGHT if to.future_move == MOVE_FUTURE_SIGHT else B_MSG_DOOM_DESIRE
	_buff_move(text_buffer_1, to.future_move)
	target = to.index
	attacker = to.future_attacker
	move_damage = to.future_damage
	to.special.shell_bell_damage = 0xFFFF
	_execute(_script("MonTookFutureAttack"))
	if engine == &"emerald" and mons[to.partner()].future_counter == 0:
		side_statuses[to.side()] &= ~SIDE_STATUS_FUTUREATTACK
	return true


func _perish_counts(from: Gen3Battler) -> bool:
	if from.status3 & STATUS3_PERISH_SONG == 0:
		return false
	_buff_number(text_buffer_1, 1, from.disable.perish_timer, 1)
	if from.disable.perish_timer == 0:
		from.status3 &= ~STATUS3_PERISH_SONG
		move_damage = from.hp
		_execute(_script("PerishSongTakesLife"))
	else:
		from.disable.perish_timer -= 1
		_execute(_script("PerishSongCountGoesDown"))
	return true


func _slots(battler: int) -> Array: # The party slots a battler may be sent from; two trainers on one side have three each.
	var split: bool = _is(Type.INGAME_PARTNER) or _is(Type.TWO_OPPONENTS) and _side(battler) == OPPONENT
	if not split:
		return range(PARTY_SIZE)
	return range(PARTNER_START, PARTY_SIZE) if battler >= 2 else range(PARTNER_START)


func _none_to_switch(battler: int, first: int = PARTY_SIZE, second: int = PARTY_SIZE) -> bool: # `HasNoMonsToSwitch`: always false in a single battle.
	if not _is_double():
		return false
	var slots: Array = _slots(battler)
	var side: int = _side(battler)
	var taken: Array[int] = []
	if slots.size() == PARTY_SIZE:
		taken = [mons[side].party_index if first == PARTY_SIZE else first, mons[side + 2].party_index if second == PARTY_SIZE else second, mons[side].switch_into, mons[side + 2].switch_into]
	for slot: int in slots:
		if _row_alive(parties[side][slot]) and not slot in taken:
			return false
	return true


func _forget_sent(battler: int) -> void: # `OpponentSwitchInResetSentPokesToOpponentValue`: who has faced an opponent starts again from who stands there.
	if _side(battler) != OPPONENT:
		return
	var bits: int = 0
	for other: int in range(0, battler_count, 2):
		bits |= 0 if _gone(other) else 1 << mons[other].party_index
	sent_in[battler >> 1] = bits


func _count_sent(battler: int) -> void: # `UpdateSentPokesToOpponentValue`.
	if _side(battler) == OPPONENT:
		_forget_sent(battler)
		return
	for other: int in range(1, battler_count):
		sent_in[other >> 1] |= 1 << mons[battler].party_index


func _fainted_actions() -> bool: # `HandleFaintedMonActions`: experience for every fallen foe, then their replacements.
	while faint_state != FAINTED_DONE and not _is(Type.SAFARI):
		match faint_state:
			0:
				faint_battler = 0
				faint_state = 1
				for battler: int in battler_count:
					if _gone(battler) and not _none_to_switch(battler):
						absent &= ~_bit(battler)
			2, 5:
				if faint_state == 2:
					_forget_sent(fainted_battler)
				faint_battler += 1
				faint_state += 1 if faint_battler == battler_count else -1
			3:
				faint_battler = 0
				faint_state = 4
			6:
				if _intimidates(false) or _traces() or _item_ends_turn(0, true) or _any_forecast():
					return true
				faint_state = FAINTED_DONE
			_:
				if _next_fainted():
					return true
				faint_state += 2
	return false


func _next_fainted() -> bool: # States 1 and 4: runs the script for the next battler down.
	while faint_battler < battler_count:
		fainted_battler = faint_battler
		target = faint_battler
		var paid: bool = faint_state == 1 and given_exp & 1 << mons[faint_battler].party_index != 0
		if mons[faint_battler].hp == 0 and not paid and not _gone(faint_battler):
			_execute(_script("GiveExp" if faint_state == 1 else "HandleFaintedMon"))
			faint_state += 1
			return true
		faint_battler += 1
	return false


func _clear_rage() -> void: # `TryClearRageStatuses`.
	for battler: int in battler_count:
		if mons[battler].status2 & STATUS2_RAGE != 0 and mons[battler].chosen_move != MOVE_RAGE:
			mons[battler].status2 &= ~STATUS2_RAGE
