class_name Gen4ScriptCastle
extends Gen4ScriptCommands
## The Battle Castle as its lobby asks for it (`scrcmd_battle_castle.c`); [Gen4FrontierCastle] has the rules.

const Lobby = Gen4FrontierCastle.Lobby

var _entered: Array = []


func _rules() -> Gen4FrontierCastle:
	return Gen4FrontierCastle.new(field.data, state)


func cmd_call_battle_castle_lobby_function(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	match values[0]:
		Lobby.ENOUGH:
			set_result(values[2], int(Gen4FrontierCastle.eligible(state, values[1])))
		Lobby.RUNNING:
			set_result(values[2], int(_rules().active(values[1])))
		Lobby.FORGET:
			_rules().forget(values[1])
		Lobby.SELECT:
			return _choose(context)
	return false


func _choose(context: Gen4ScriptContext) -> bool:
	field.put({"kind": "screen", "screen": "entry", "count": Gen4FrontierCastle.TEAM, "allowed": Gen4FrontierCastle.may_enter, "check": Gen4FrontierCastle.refusal})
	field.asking = true
	return context.wait(func() -> bool:
		if field.asking:
			return false
		_entered = field.answered if field.answered is Array else []
		return true)


func cmd_get_battle_castle_selected_slots(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	for index: int in Gen4FrontierCastle.TEAM:
		set_result(values[index], int(_entered[index]) if index < _entered.size() else Gen4ScriptAway.NOBODY if index == 0 else 0)
	return false


func cmd_delete_active_battle_castle_streak(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	_rules().forget(values[0])
	return false
