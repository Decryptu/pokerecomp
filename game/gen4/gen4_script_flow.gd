class_name Gen4ScriptFlow
extends Gen4ScriptCommands
## The script commands that count, compare and jump (`scrcmd.c`), and what they ask the clock and chance.

const VERSIONS: Dictionary[StringName, int] = {&"sapphire": 1, &"ruby": 2, &"emerald": 3, &"firered": 4, &"leafgreen": 5, &"heartgold": 7, &"soulsilver": 8, &"diamond": 10, &"pearl": 11, &"platinum": 12}


func cmd_noop(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return false


func cmd_end(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	context.running = false
	return false


func cmd_wait_time(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	host.set_variable(values[1], values[0])
	return context.wait(func() -> bool:
		host.set_variable(values[1], host.variable(values[1]) - 1)
		return host.variable(values[1]) == 0)


func cmd_compare_var_to_value(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	context.compare(host.value_of(values[0]), values[1])
	return false


func cmd_compare_var_to_var(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	context.compare(host.value_of(values[0]), host.value_of(values[1]))
	return false


func cmd_call_common_script(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	host.sub = host.open(values[0])
	host.sub_holds = true
	return context.wait(func() -> bool: return not host.sub_holds or not host.sub.running)


func cmd_return_common_script(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	host.sub_holds = false
	return false


func cmd_go_to(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	context.at = values[0]
	return false


func cmd_call(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	context.call_to(values[0])
	return false


func cmd_return(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	context.back()
	return false


func cmd_go_to_if(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if context.holds(values[0]):
		context.at = values[1]
	return false


func cmd_call_if(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if context.holds(values[0]):
		context.call_to(values[1])
	return false


func cmd_set_flag(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	host.set_flag(values[0], true)
	return false


func cmd_clear_flag(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	host.set_flag(values[0], false)
	return false


func cmd_check_flag(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	context.comparison = int(host.flag(values[0]))
	return false


func cmd_set_flag_from_var(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	host.set_flag(host.variable(values[0]), true)
	return false


func cmd_clear_flag_var(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	host.set_flag(host.variable(values[0]), false)
	return false


func cmd_check_flag_var(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], host.flag(host.variable(values[0])))
	return false


func cmd_set_trainer_flag(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	host.set_flag(Gen4FieldSight.DEFEATED + values[0], true)
	return false


func cmd_clear_trainer_flag(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	host.set_flag(Gen4FieldSight.DEFEATED + values[0], false)
	return false


func cmd_check_trainer_flag(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	context.comparison = int(host.flag(Gen4FieldSight.DEFEATED + values[0]))
	return false


func cmd_add_var(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	host.set_variable(values[0], host.variable(values[0]) + values[1])
	return false


func cmd_sub_var(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	host.set_variable(values[0], host.variable(values[0]) - values[1])
	return false


func cmd_set_var_from_value(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	host.set_variable(values[0], values[1])
	return false


func cmd_set_var_from_var(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	host.set_variable(values[0], host.value_of(values[1]))
	return false


func cmd_get_random(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	host.set_variable(values[0], state.random.next() % maxi(values[1], 1))
	return true


func cmd_get_random2(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_get_random(context, values)


func cmd_get_time_of_day(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.clock.part())
	return false


func cmd_get_day_of_week(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.clock.weekday())
	return false


func cmd_get_hour(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.clock.hour())
	return false


func cmd_check_should_show_ghost(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Never quite nothing at 0 percent.
	set_result(values[1], state.random.next() % 101 <= mini(values[0], 100))
	return false


func cmd_check_ab_press(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], PokeButton.A in field.pad.held or PokeButton.B in field.pad.held)
	return false


func cmd_check_is_today_player_birthday(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var today: Array = field.clock.date()
	var born: Array = state.extra.get("birthday", [])
	set_result(values[0], born.size() == 2 and int(born[0]) == int(today[1]) and int(born[1]) == int(today[2]))
	return false


func cmd_get_game_version(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], VERSIONS.get(StringName(field.data.id), 12))
	return false


func cmd_get_gba_cartridge_version(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## 0 for nothing in the lower slot.
	set_result(values[0], VERSIONS.get(StringName(str(field.state.extra.get("gba", ""))), 0))
	return true
