class_name Gen5ScriptGrottoes
extends Gen5ScriptCommands
## The commands of the sequels' Hidden Grottoes, which [Gen5Grottoes] keeps.

enum Period { DAY, EVENING, NIGHT }

const EVENING_MEDAL: int = 97


func cmd_hidden_hollow_call_warp_in(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(field.grottoes.enter.bind(values[0]))
	return true


func cmd_hidden_hollow_call_warp_out(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(field.grottoes.leave)
	return true


func get_hidden_hollow_get_param(values: PackedInt32Array) -> int:
	return field.grottoes.value(values[0] as Gen5Grottoes.Value)


func do_hidden_hollow_reset(_values: PackedInt32Array) -> void:
	field.grottoes.empty()


func do_hidden_hollow_set(values: PackedInt32Array) -> void:
	field.grottoes.put(values[0], values[1], values[2], 0 if values[3] == 1 else 100)


func do_hidden_hollow_create_events(_values: PackedInt32Array) -> void:
	field.grottoes.lay_out()


func do_hidden_hollow_set_period(_values: PackedInt32Array) -> void: ## How the light falls there.
	var hour: int = int(today().hour)
	field.memory["grotto_period"] = Period.EVENING if hour in [15, 16] else Period.DAY if hour >= 6 and hour <= 14 else Period.NIGHT
	if field.memory["grotto_period"] == Period.EVENING:
		Gen5Medals.give(state, EVENING_MEDAL)
