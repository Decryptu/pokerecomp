class_name Gen4ScriptCastle
extends Gen4ScriptCommands
## The Battle Castle and the Battle Arcade as their lobbies ask for them (`scrcmd_battle_castle.c`,
## `scrcmd_battle_arcade.c`); [Gen4FrontierTrio] has what they share.

const Lobby = Gen4FrontierTrio.Lobby

var _entered: Array = []


func _ask(context: Gen4ScriptContext, values: PackedInt32Array, rules: Gen4FrontierTrio) -> bool:
	match values[0]:
		Lobby.ENOUGH:
			set_result(values[2], int(Gen4FrontierTrio.eligible(state, values[1])))
		Lobby.RUNNING:
			set_result(values[2], int(rules.active(values[1])))
		Lobby.FORGET:
			rules.forget(values[1])
		Lobby.SELECT:
			return _choose(context)
	return false


func _choose(context: Gen4ScriptContext) -> bool:
	field.put({"kind": "screen", "screen": "entry", "count": Gen4FrontierTrio.TEAM, "allowed": Gen4FrontierTrio.may_enter, "check": Gen4FrontierTrio.refusal})
	field.asking = true
	return context.wait(func() -> bool:
		if field.asking:
			return false
		_entered = field.answered if field.answered is Array else []
		return true)


func _slots(values: PackedInt32Array) -> bool:
	for index: int in Gen4FrontierTrio.TEAM:
		set_result(values[index], int(_entered[index]) if index < _entered.size() else Gen4ScriptAway.NOBODY if index == 0 else 0)
	return false


func cmd_call_battle_castle_lobby_function(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _ask(context, values, Gen4FrontierCastle.new(field.data, state))


func cmd_call_battle_arcade_lobby_function(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _ask(context, values, Gen4FrontierArcade.new(field.data, state))


func cmd_get_battle_castle_selected_slots(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _slots(values)


func cmd_get_battle_arcade_selected_slots(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _slots(values)


func cmd_delete_active_battle_castle_streak(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	Gen4FrontierCastle.new(field.data, state).forget(values[0])
	return false


func cmd_delete_active_battle_arcade_streak(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	Gen4FrontierArcade.new(field.data, state).forget(values[0])
	return false
