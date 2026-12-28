class_name Gen5ScriptFlow
extends Gen5ScriptCommands
## The commands of the script machine itself: jumps, the stack, registers, variables, flags, and scripts that start others.

const GO_ON: Array[int] = [PokeButton.A, PokeButton.B, PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]

enum Compare { LESS, EQUAL, MORE, AT_MOST, AT_LEAST, DIFFERENT, EITHER, BOTH }


func do_nop(_values: PackedInt32Array) -> void:
	pass


func do_nop_again(_values: PackedInt32Array) -> void:
	pass


func do_debug_print(_values: PackedInt32Array) -> void:
	pass


func cmd_debug_stack(context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	context.pop()
	return false


func cmd_end(context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	context.running = false
	return true


func cmd_end_script(context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	context.running = false
	return true


func cmd_sleep(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	var left: Array[int] = [values[0]]
	return context.wait(func() -> bool:
		left[0] -= 1
		return left[0] <= 0)


func cmd_call(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	context.call_to(values[0])
	return false


func cmd_return(context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	context.back()
	return false


func cmd_jump(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	context.at = values[0]
	return false


func cmd_jump_if(context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## The stack's condition skips what follows when it does not hold.
	if context.pop() != 1 if values[0] == Gen5ScriptContext.LAST_CONDITION else context.holds(values[0]):
		context.at = values[1]
	return false


func cmd_call_if(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	if context.holds(values[0]):
		context.call_to(values[1])
	return false


func cmd_push(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	context.push(values[0])
	return false


func cmd_push_value(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	context.push(values[0])
	return false


func cmd_push_flag(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	context.push(int(host.flag(values[0])))
	return false


func cmd_pop(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	host.set_variable(values[0], context.pop())
	return false


func cmd_discard(context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	context.pop()
	return false


func cmd_stack_add(context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	var second: int = context.pop()
	context.push(context.pop() + second)
	return false


func cmd_stack_subtract(context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	var second: int = context.pop()
	context.push(context.pop() - second)
	return false


func cmd_stack_multiply(context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	var second: int = context.pop()
	context.push(context.pop() * second)
	return false


func cmd_stack_divide(context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	var second: int = context.pop()
	var first: int = context.pop()
	@warning_ignore("integer_division")
	context.push(first / second if second != 0 else 0)
	return false


func cmd_stack_compare(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	var second: int = context.pop()
	var first: int = context.pop()
	var holds: bool = false
	match values[0]:
		Compare.LESS:
			holds = first < second
		Compare.EQUAL:
			holds = first == second
		Compare.MORE:
			holds = first > second
		Compare.AT_MOST:
			holds = first <= second
		Compare.AT_LEAST:
			holds = first >= second
		Compare.DIFFERENT:
			holds = first != second
		Compare.EITHER:
			holds = first == 1 or second == 1
		Compare.BOTH:
			holds = first == 1 and second == 1
	context.push(int(holds))
	return false


func cmd_register_set(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	context.registers[values[0]] = values[1]
	return false


func cmd_register_set_word(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	context.registers[values[0]] = values[1]
	return false


func cmd_register_copy(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	context.registers[values[0]] = context.registers[values[1]]
	return false


func cmd_register_compare(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	context.compare(context.registers[values[0]] & 0xFF, context.registers[values[1]] & 0xFF)
	return false


func cmd_register_compare_value(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	context.compare(context.registers[values[0]] & 0xFF, values[1])
	return false


func cmd_var_compare_value(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	context.compare(host.variable(values[0]), values[1])
	return false


func cmd_var_compare(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	context.compare(host.variable(values[0]), host.variable(values[1]))
	return false


func do_var_set_value(values: PackedInt32Array) -> void:
	host.set_variable(values[0], values[1])


func do_var_set(values: PackedInt32Array) -> void:
	host.set_variable(values[0], values[1])


func do_var_copy(values: PackedInt32Array) -> void:
	host.set_variable(values[0], host.variable(values[1]))


func do_var_and(values: PackedInt32Array) -> void:
	host.set_variable(values[0], host.variable(values[0]) & values[1])


func do_var_or(values: PackedInt32Array) -> void:
	host.set_variable(values[0], host.variable(values[0]) | values[1])


func do_var_add(values: PackedInt32Array) -> void:
	host.set_variable(values[0], host.variable(values[0]) + values[1])


func do_var_subtract(values: PackedInt32Array) -> void:
	host.set_variable(values[0], host.variable(values[0]) - values[1])


func do_var_multiply(values: PackedInt32Array) -> void:
	host.set_variable(values[0], host.variable(values[0]) * values[1])


func do_var_divide(values: PackedInt32Array) -> void:
	@warning_ignore("integer_division")
	host.set_variable(values[0], host.variable(values[0]) / maxi(values[1], 1))


func do_var_modulo(values: PackedInt32Array) -> void:
	host.set_variable(values[0], host.variable(values[0]) % maxi(values[1], 1))


func do_flag_set(values: PackedInt32Array) -> void:
	host.set_flag(values[0], true)


func do_flag_clear(values: PackedInt32Array) -> void:
	host.set_flag(values[0], false)


func get_flag_get(values: PackedInt32Array) -> bool:
	return host.flag(values[0])


func cmd_start_script(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## Runs beside this one.
	host.add(values[0])
	return true


func cmd_call_script(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	if context.level > 0:
		host.run_whole(values[0], context.level)
		return false
	var called: Gen5ScriptContext = host.add(values[0])
	return context.wait(func() -> bool: return called == null or not called.running)


func do_reserve_script(values: PackedInt32Array) -> void: ## The zone that comes next starts with it.
	state.extra[Gen5ScriptHost.RESERVED] = values[0]


func get_get_continue_flag(_values: PackedInt32Array) -> bool:
	return field.continued


func cmd_wait_button(context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return context.wait(func() -> bool: return field.pad.hit(PokeButton.A) or field.pad.hit(PokeButton.B))


func cmd_wait_any_button(context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return context.wait(func() -> bool: return field.pad.pressed.any(func(button: int) -> bool: return button in GO_ON))


func cmd_finish_all_events(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	host.finish_all()
	return true
