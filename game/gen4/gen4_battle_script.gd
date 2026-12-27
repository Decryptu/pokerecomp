class_name Gen4BattleScript
extends Gen4BattleCatch

## Runs the battle scripts of the cartridge: the table of commands, and those that move data,
## branch, call other scripts or wait for an answer.

const COMMANDS: Array[StringName] = [ ## By opcode; each is a method `_cmd_<name>`. The families only differ from 218 on.
	&"play_encounter_animation", &"set_pokemon_encounter", &"pokemon_slide_in", &"pokemon_send_out", &"recall_pokemon", &"delete_pokemon", &"set_trainer_encounter",
	&"throw_pokeball", &"trainer_slide_out", &"trainer_slide_in", &"background_slide_in", &"health_box_slide_in", &"health_box_slide_in_delay",
	&"health_box_slide_out", &"wait", &"calc_damage", &"calc_max_damage", &"print_attack_message", &"print_message", &"print_global_message",
	&"print_buffered_message", &"buffer_message", &"buffer_local_message", &"play_move_animation", &"play_move_animation_on_mons", &"flicker_mon",
	&"update_health_bar_value", &"update_health_bar", &"try_faint_mon", &"play_faint_animation", &"wait_button_ab_time", &"play_sound", &"compare_var_to_value",
	&"compare_mon_data_to_value", &"fade_out_battle", &"go_to_subscript", &"go_to_effect_script", &"go_to_move_script", &"calc_crit", &"calc_exp_gain",
	&"start_get_exp_task", &"wait_get_exp_task", &"dummy2a", &"show_party", &"wait_mon_selection", &"switch_and_update_mon", &"go_to_if_any_switches",
	&"start_catch_mon_task", &"wait_catch_mon_task", &"set_multi_hit", &"update_var", &"change_stat_stage", &"update_mon_data", &"clear_volatile_status",
	&"toggle_vanish", &"check_ability", &"random", &"update_var_from_var", &"update_mon_data_from_var", &"go_to", &"call", &"call_from_var", &"set_mirror_move",
	&"reset_all_stat_changes", &"lock_move_choice", &"unlock_move_choice", &"set_health_box_status_icon", &"print_trainer_message", &"pay_prize_money",
	&"play_battle_animation", &"play_battle_animation_on_mons", &"play_battle_animation_from_var", &"print_recall_message", &"print_send_out_message",
	&"print_encounter_message", &"print_first_send_out_message", &"print_buffered_trainer_message", &"try_conversion", &"compare_var_to_var",
	&"compare_mon_data_to_var", &"add_pay_day_money", &"try_light_screen", &"try_reflect", &"try_mist", &"try_ohko_move", &"divide_var_by_value", &"divide_var_by_var",
	&"try_mimic", &"metronome", &"try_disable", &"counter", &"mirror_coat", &"try_encore", &"try_conversion2", &"try_sketch", &"try_sleep_talk", &"calc_flail_power",
	&"try_spite", &"try_party_status_refresh", &"try_steal_item", &"try_protection", &"try_substitute", &"try_whirlwind", &"transform", &"try_spikes", &"check_spikes",
	&"try_perish_song", &"get_mon_by_speed_order", &"go_to_if_valid_mon", &"end_of_turn_weather_effect", &"calc_rollout_power", &"calc_fury_cutter_power",
	&"try_attract", &"try_safeguard", &"present", &"calc_magnitude_power", &"try_replace_fainted_mon", &"rapid_spin", &"weather_hp_recovery",
	&"calc_hidden_power_params", &"copy_stat_stages", &"try_future_sight", &"check_move_hit", &"try_teleport", &"beat_up", &"follow_me", &"try_helping_hand",
	&"try_swap_items", &"try_wish", &"try_assist", &"try_set_magic_coat", &"magic_coat", &"calc_revenge_power_mul", &"try_break_screens", &"try_yawn",
	&"try_knock_off", &"calc_hp_falloff_power", &"try_imprison", &"try_grudge", &"try_snatch", &"calc_weight_based_power", &"calc_weather_ball_params", &"try_pursuit",
	&"apply_type_effectiveness", &"if_turn_flag", &"set_turn_flag", &"calc_gyro_ball_power", &"try_metal_burst", &"calc_payback_power", &"calc_trump_card_power",
	&"calc_wring_out_power", &"try_me_first", &"try_copycat", &"calc_punishment_power", &"try_sucker_punch", &"check_side_condition", &"try_feint",
	&"check_can_share_status", &"try_last_resort", &"try_toxic_spikes", &"check_toxic_spikes", &"check_ignorable_ability", &"if_same_side",
	&"generate_end_of_battle_item", &"trick_room", &"if_moved_this_turn", &"check_item_hold_effect", &"get_item_hold_effect", &"get_item_effect_param",
	&"try_camouflage", &"get_terrain_move", &"get_terrain_secondary_effect", &"calc_natural_gift_params", &"try_pluck", &"try_fling", &"yes_no_menu",
	&"wait_yes_no_result", &"choose_pokemon_menu", &"wait_pokemon_menu_result", &"set_link_battle_result", &"check_stealth_rock", &"check_effect_activation",
	&"check_chatter_activation", &"get_current_move_data", &"set_mosaic", &"change_form", &"set_battle_background", &"use_bag_item", &"try_escape",
	&"show_battle_start_party_gauge", &"hide_battle_start_party_gauge", &"show_party_gauge", &"hide_party_gauge", &"load_party_gauge_graphics",
	&"free_party_gauge_graphics", &"increment_game_record", &"restore_sprite", &"trigger_ability_on_hit", &"sprite_to_oam", &"oam_to_sprite", &"check_black_out",
	&"boost_random_stat_by2", &"remove_item", &"try_recycle", &"trigger_held_item_on_hit", &"print_battle_result_message", &"print_escape_message",
	&"print_forfeit_message", &"check_hold_on_with1_hp", &"try_restore_status_on_switch", &"check_substitute", &"check_ignore_weather", &"set_random_target",
	&"trigger_held_item_on_pivot_move", &"refresh_sprite", &"play_move_hit_sound", &"play_bgm", &"check_safari_game_done", &"wait_time", &"check_cur_move_is_type",
	&"load_archived_mon_data", &"refresh_mon_data",
]
const LINK_RESULTS: Dictionary[int, int] = {BATTLE_RESULT_WIN: 785, BATTLE_RESULT_LOSE: 787, BATTLE_RESULT_DRAW: 789}
const SHARED: int = 218 ## Opcodes Diamond and Pearl have, before the one that ends a script.
const JOHTO: Array[StringName] = [&"find_trainer_message", &"darken_blackout"]
const END: StringName = &"end"
const SPECIES_FIELDS: Dictionary[int, Array] = { ## `SPECIES_DATA_*` the scripts read: [list, place].
	SPECIES_DATA_TYPE_1: ["types", 0], SPECIES_DATA_TYPE_2: ["types", 1], SPECIES_DATA_ABILITY_1: ["abilities", 0], SPECIES_DATA_ABILITY_2: ["abilities", 1],
}

const WAITING: int = -1
const WAIT: int = 14 ## The opcode of `wait`.

var commands: Array[StringName] = []
var yes_no_type: int = 0


static func commands_of(of: StringName) -> Array[StringName]: ## A family's, by opcode.
	var out: Array[StringName] = COMMANDS.slice(0, SHARED if of == &"diamond" else COMMANDS.size())
	if of == &"heartgold":
		out.append_array(JOHTO)
	out.append(END)
	return out


func _setup_commands() -> void:
	commands = commands_of(family)
	for place: int in commands.size():
		commands[place] = StringName("_cmd_" + commands[place])


## Runs the current script until it needs an answer, or is over: then true. A step goes as far as
## the next wait or end of a script, but Diamond's a single command.
func _run_script() -> bool:
	while true:
		var at: int = script_at
		var opcode: int = script_words[at]
		var before: int = events.size()
		script_at += 1
		if opcode == commands.size() - 1:
			var over: bool = _pop_script()
			_pass(before)
			if over:
				return true
			continue
		if opcode < commands.size():
			call(commands[opcode])
		elif opcode < Gen4MoveScripts.OWN:
			Gen4MoveScripts.run(opcode - Gen4MoveScripts.STEPS, self)
		else:
			_load_script(OWN_EFFECTS, opcode - Gen4MoveScripts.OWN)
			continue
		if not request.is_empty():
			script_at = at
			return false
		if family == &"diamond" or opcode == WAIT:
			_pass(before)
	return true


func _cmd_wait() -> void:
	_sync()


func _cmd_load_party_gauge_graphics() -> void:
	pass


func _cmd_free_party_gauge_graphics() -> void:
	pass


func _cmd_dummy2a() -> void:
	_read()


func _cmd_go_to() -> void:
	_jump(_read())


func _cmd_go_to_subscript() -> void:
	_load_script(&"sub_seq", _read())


func _cmd_go_to_effect_script() -> void:
	_load_script(&"be_seq", _effect_of(move_cur))


func _cmd_call() -> void:
	_call_script(&"sub_seq", _read())


func _cmd_call_from_var() -> void:
	_call_script(&"sub_seq", _var(_read()))


func _cmd_compare_var_to_value() -> void:
	var op: int = _read()
	var value: int = _var(_read())
	var holds: bool = _holds(op, value, _read())
	_jump_if(holds, _read())


func _cmd_compare_mon_data_to_value() -> void:
	var op: int = _read()
	var battler: int = _read_who()
	var value: int = _mon_value(battler, _read())
	var holds: bool = _holds(op, value, _read())
	_jump_if(holds, _read())


func _cmd_compare_var_to_var() -> void:
	var op: int = _read()
	var value: int = _var(_read())
	var holds: bool = _holds(op, value, _var(_read()), true)
	_jump_if(holds, _read())


func _cmd_compare_mon_data_to_var() -> void:
	var op: int = _read()
	var battler: int = _read_who()
	var value: int = _mon_value(battler, _read())
	var holds: bool = _holds(op, value, _var(_read()))
	_jump_if(holds, _read())


func _cmd_update_var() -> void:
	var op: int = _read()
	var number: int = _read()
	_set_var(number, _operate(op, _var(number), _read()))


func _cmd_update_var_from_var() -> void:
	var op: int = _read()
	var number: int = _read()
	var other: int = _read()
	if op == OPCODE_GET:
		_set_var(other, _var(number))
	else:
		_set_var(number, _operate(op, _var(number), _var(other)))


func _cmd_update_mon_data() -> void:
	var op: int = _read()
	var battler: int = _read_who()
	var param: int = _read()
	_set_mon_value(battler, param, _operate(op, _mon_value(battler, param), _read()))


func _cmd_update_mon_data_from_var() -> void:
	var op: int = _read()
	var battler: int = _read_who()
	var param: int = _read()
	var number: int = _read()
	if op == OPCODE_GET:
		_set_var(number, _mon_value(battler, param))
	else:
		_set_mon_value(battler, param, _operate(op, _mon_value(battler, param), _var(number)))


func _cmd_divide_var_by_value() -> void:
	var number: int = _read()
	_set_var(number, _divide(_signed(_var(number)), _read()))


func _cmd_divide_var_by_var() -> void:
	var number: int = _read()
	_set_var(number, _divide(_signed(_var(number)), _signed(_var(_read()))))


func _cmd_random() -> void:
	var sides_of_die: int = _read() + 1
	calc_temp = _next() % sides_of_die + _read()


func _cmd_get_current_move_data() -> void:
	var move: Gen4BattleMove = _move(move_cur)
	calc_temp = [move.effect, move.kind, move.power, move.type, move.accuracy, move.pp, move.effect_chance, move.range, move.priority, move.flags][_read()]


func _cmd_check_cur_move_is_type() -> void:
	var type: int = _read()
	_jump_if(_move(move_cur).type == type, _read())


func _cmd_load_archived_mon_data() -> void:
	var species: int = _read()
	var form: int = _var(_read())
	var place: Array = SPECIES_FIELDS[_read()]
	calc_temp = int(Gen4Mon.record(data, species, form)[place[0]][place[1]])


func _cmd_refresh_mon_data() -> void:
	var battler: int = _read_who()
	_reload(battler, mons[battler].party_slot)


func _cmd_clear_volatile_status() -> void:
	var battler: int = _read_who()
	mons[battler].clear_volatile |= _read()


func _cmd_check_ability() -> void: ## Over every battler it can only find one that has it: asked for one without, it never jumps.
	var have: bool = _read() == CHECK_HAVE
	var selector: int = _read()
	var ability: int = _read()
	var by: int = _read()
	var found: int = BATTLER_NONE
	if selector != BTLSCR_ALL_BATTLERS:
		found = _who(selector) if (_ability(_who(selector)) == ability) == have else BATTLER_NONE
	elif have:
		for battler: int in battler_count:
			if found == BATTLER_NONE and _ability(battler) == ability:
				found = battler
	if found != BATTLER_NONE:
		ability_mon = found
		_jump(by)


func _cmd_check_ignorable_ability() -> void:
	var have: bool = _read() == CHECK_HAVE
	var selector: int = _read()
	var ability: int = _read()
	var by: int = _read()
	for battler: int in (speed_order.slice(0, battler_count) if selector == BTLSCR_ALL_BATTLERS else [_who(selector)]):
		if (_ignorable_ability(attacker, battler, ability) and mons[battler].hp != 0) == have:
			ability_mon = battler
			_jump(by)
			return


func _cmd_if_same_side() -> void:
	var one: int = _read_who()
	var two: int = _read_who()
	_jump_if(_side(one) == _side(two), _read())


func _cmd_if_moved_this_turn() -> void:
	var battler: int = _read_who()
	_jump_if(_has_moved(battler), _read())


func _cmd_check_substitute() -> void:
	var battler: int = _read_who()
	_jump_if(mons[battler].volatile & VOLATILE_CONDITION_SUBSTITUTE != 0 or mons[battler].self_turn.flags & SELF_TURN_FLAG_SUBSTITUTE_HIT != 0, _read())


func _cmd_check_move_hit() -> void:
	var from: int = _read_who()
	var to: int = _read_who()
	var move: int = move_cur if _read() == BTLSCR_ATTACKER else msg_move
	var miss: int = _read()
	check_move_hit(from, to, move)
	_jump_if(move_status & MOVE_STATUS_DID_NOT_HIT != 0, miss)


func _cmd_trigger_ability_on_hit() -> void:
	var fail: int = _read()
	var script: int = _ability_on_hit_script()
	if script != 0:
		script_temp = script
	else:
		_jump(fail)


func _cmd_trigger_held_item_on_hit() -> void:
	var fail: int = _read()
	var script: int = _held_item_on_hit_script()
	if script != 0:
		script_temp = script
	else:
		_jump(fail)


func _cmd_trigger_held_item_on_pivot_move() -> void:
	var fail: int = _read()
	var script: int = _pivot_item_script()
	if script != 0:
		script_temp = script
	else:
		_jump(fail)


func _cmd_try_restore_status_on_switch() -> void: ## Natural Cure, and the abilities a status cannot stay with.
	var battler: int = _read_who()
	var fail: int = _read()
	var who: Gen4Battler = mons[battler]
	if who.hp == 0 or who.party_slot == NO_SLOT:
		_jump(fail)
		return
	var mon: Dictionary = _party_mon(battler, who.party_slot)
	_jump_if(who.ability != ABILITY_NATURAL_CURE and not _ability_forbids(int(mon["ability"]), int(mon["status"])), fail)


func _cmd_use_bag_item() -> void:
	var battler: int = _read_who()
	_use_bag_item(battler, mons[battler].party_slot, 0, msg_item)


func _cmd_try_escape() -> void:
	var battler: int = _read_who()
	_jump_if(_can_escape(battler), _read())


func _cmd_set_link_battle_result() -> void: ## Facilities keep their own count of [member results].
	pass


func _cmd_print_battle_result_message() -> void: ## Said to linked players only.
	if battle_type & BATTLE_TYPE_LINK == 0 or not LINK_RESULTS.has(result_mask):
		return
	var two: bool = battle_type & BATTLE_TYPE_2VS2 != 0
	_message(LINK_RESULTS[result_mask] + int(two), TAG_TRNAME_TRNAME if two else TAG_TRNAME, [1, 3])


func _cmd_print_escape_message() -> void: ## `LoadEscapeMessage`.
	_message(781, TAG_NONE)
	result_mask = BATTLE_RESULT_LOSE | BATTLE_RESULT_TRY_FLEE | BATTLE_RESULT_TRY_FLEE_WAIT


func _cmd_print_forfeit_message() -> void:
	_message(956, TAG_TRNAME, [0])
	result_mask = BATTLE_RESULT_LOSE | BATTLE_RESULT_TRY_FLEE | BATTLE_RESULT_TRY_FLEE_WAIT


func _cmd_check_black_out() -> void:
	var battler: int = _read_who()
	var left: int = _team_hp(battler)
	var alone: bool = _side(battler) == 0 and battler & 2 != 0 and (battle_type == BATTLE_TYPE_TRAINER_WITH_AI_PARTNER or battle_type == BATTLE_TYPE_AI_PARTNER)
	if _has_own_party(battler) and not alone:
		left += _team_hp(_partner(battler))
	_jump_if(left == 0, _read())


func _team_hp(battler: int, without: int = -1) -> int: ## The HP left in its whole party.
	var sum: int = 0
	var party: Array = _party(battler)
	for slot: int in party.size():
		if slot != without and _is_mon(party[slot]):
			sum += int(party[slot]["hp"])
	return sum


func _cmd_yes_no_menu() -> void:
	yes_no_type = _read()


func _cmd_wait_yes_no_result() -> void: ## The question is the message just shown.
	var given: Dictionary = _ask({"kind": "yes_no", "battler": 0, "type": yes_no_type, "text": ""})
	if given.is_empty():
		return
	var yes: int = _read()
	var no: int = _read()
	_jump(yes if bool(given.get("yes", false)) else no)


func _cmd_choose_pokemon_menu() -> void:
	switched_mon = 0


func _cmd_wait_pokemon_menu_result() -> void:
	var slot: int = _ask_switch(0, "shift", true)
	if slot == WAITING:
		return
	var cancel: int = _read()
	if slot == NO_SLOT:
		_jump(cancel)
	else:
		mons[0].switched_slot = slot


func _cmd_try_replace_fainted_mon() -> void:
	var battler: int = _read_who()
	var opens: bool = _read() != 0
	var fail: int = _read()
	if not _any_replacement(battler):
		_jump(fail)
	elif opens:
		mons[battler].switching = true


func _cmd_show_party() -> void:
	for battler: int in battler_count:
		if mons[battler].switching:
			mons[battler].switched_slot = NO_SLOT
			_first_switching(battler)


func _first_switching(battler: int) -> void:
	for before: int in battler:
		if mons[before].switching:
			return
	switched_mon = battler


func _cmd_wait_mon_selection() -> void: ## Everybody who has to choose, one after the other.
	for battler: int in battler_count:
		var who: Gen4Battler = mons[battler]
		if not who.switching or who.switched_slot != NO_SLOT:
			continue
		var slot: int = _ask_switch(battler, "next", false) if _is_player(battler) else _ai_next_slot(battler)
		if slot == WAITING:
			return
		who.switched_slot = slot


func _ai_next_slot(battler: int) -> int: ## `Task_TrainerShowPartyMenu`.
	var slot: int = mons[battler].ai_slot
	if slot != NO_SLOT and _can_come_in(battler, slot):
		return slot
	slot = _replacement_after_ko(battler)
	if slot != NO_SLOT:
		return slot
	for place: int in _party(battler).size():
		if _can_come_in(battler, place):
			return place
	return NO_SLOT


func _can_come_in(battler: int, slot: int) -> bool:
	var party: Array = _party(battler)
	if slot < 0 or slot >= party.size() or not _is_mon(party[slot]) or int(party[slot]["hp"]) == 0:
		return false
	return slot not in _taken_slots(battler)


func _taken_slots(battler: int) -> Array[int]: ## Slots of its party that already stand on the field, or are about to.
	var out: Array[int] = []
	for other: int in battler_count:
		if other == battler or not _has_own_party(battler) and _side(other) == _side(battler):
			out.append(mons[other].party_slot)
			if other != battler and mons[other].switched_slot != NO_SLOT:
				out.append(mons[other].switched_slot)
	return out


## The slot the player sends in: [constant WAITING] until answered, 6 for nobody.
func _ask_switch(battler: int, reason: String, can_cancel: bool) -> int:
	var given: Dictionary = _ask({"kind": "switch", "battler": battler, "reason": reason, "can_cancel": can_cancel, "blocked": _taken_slots(battler), "order": _party_order(battler)})
	if given.is_empty():
		return WAITING
	var slot: int = int(given.get("party", NO_SLOT))
	if _can_come_in(battler, slot):
		return slot
	return NO_SLOT if can_cancel else _ask_switch(battler, reason, can_cancel)


func _cmd_switch_and_update_mon() -> void:
	var battler: int = {BTLSCR_ATTACKER: attacker, BTLSCR_SWITCHED_MON: switched_mon, BTLSCR_FORCED_OUT: defender}[_read()]
	var who: Gen4Battler = mons[battler]
	who.switching = false
	switching_mask &= ~(1 << battler)
	who.party_slot = who.switched_slot
	who.switched_slot = NO_SLOT
	_place(battler, who.party_slot)
	_switch_slots(battler, who.party_slot)
	hp_temp = mons[1].hp
	_after_switch(battler)


func _cmd_go_to_if_any_switches() -> void:
	var by: int = _read()
	for battler: int in battler_count:
		if mons[battler].switching:
			switched_mon = battler
			_jump(by)
			return


func _cmd_find_trainer_message() -> void: ## HeartGold and SoulSilver: whether the trainer has a line of that kind.
	var battler: int = _read_who()
	var kind: int = _read()
	msg_temp = kind if _trainer_line(battler, kind) >= 0 else 0


func _cmd_darken_blackout() -> void:
	_emit("blackout", {"clear": _read() & 1 != 0})
