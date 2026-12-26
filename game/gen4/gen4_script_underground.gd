class_name Gen4ScriptUnderground
extends Gen4ScriptCommands
## The script commands about Sinnoh's Underground: what its own script says down there, and what the people of Eterna
## City ask of the one who has been.

func _own() -> Gen4Underground:
	return Gen4Underground.new(field.state)


func cmd_underground_npc_message(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return ask(context, {"kind": "say", "text": Gen4Underground.text(field.data, Gen4Underground.Text.PEOPLE, values[0], {0: field.state.player_name})})


func cmd_close_underground_npc_message(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.put({"kind": "close_box"})
	return false


func cmd_set_comm_player_dir(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.player.body.order(Gen4ObjectAction.FACE + values[0])
	return false


func cmd_get_captured_flag_count(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _own().counted("flags_captured"))
	return false


func cmd_get_underground_items_given_away(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.state.variable(Gen4Underground.VAR_GIVEN[field.family]))
	return false


func cmd_get_underground_fossils_unearthed(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.state.variable(Gen4Underground.VAR_FOSSILS))
	return false


func cmd_get_underground_traps_set(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.state.variable(Gen4Underground.VAR_TRAPS_SET))
	return false


func cmd_get_underground_talk_counter(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.state.variable(Gen4Underground.VAR_TALKS))
	return false
