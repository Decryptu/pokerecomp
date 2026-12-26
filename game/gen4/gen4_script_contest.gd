class_name Gen4ScriptContest
extends Gen4ScriptCommands
## The script commands of the Bug-Catching Contest, which [Gen4FieldBugContest] runs.

const BANK: int = 246
const FIRST_NAME: int = 78
const CLASS_BANK: int = 730 ## Without their articles.
const CLASSES: Array[int] = [6, 6, 25, 20, 6, 4, 5, 6, 2, 60] ## `sBugContestOpponentClasses`


func _contest() -> Gen4FieldBugContest:
	return field.contest


func _names() -> Gen4ScriptNames:
	return host.helper(Gen4ScriptNames)


func cmd_bug_contest_action(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if values[0] == 0:
		_contest().begin(values[1])
	else:
		_contest().end()
		field.follower.refresh()
	return false


func cmd_is_bug_contestant_registered(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], _contest().registered(values[0]))
	return false


func cmd_bug_contest_get_time_left(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _names().write(values[0], str(_contest().minutes_left()))


func cmd_judge_bug_contest(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var told: Dictionary = _contest().judge()
	set_result(values[0], told["place"])
	set_result(values[1], told["prize"])
	set_result(values[2], int(_contest().caught().get("species", 0)))
	return false


func cmd_buffer_bug_contest_winner(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var row: Dictionary = _contest().finisher(values[0])
	_names().write(0, state.player_name if row["own"] else field.line(BANK, FIRST_NAME + int(row["who"])))
	if not row["own"]:
		_names().write(2, field.line(CLASS_BANK, CLASSES[row["who"]]))
	_names().write(1, _names().species_name(row["species"]))
	return _names().write(3, str(row["score"]))


func cmd_buffer_bug_contest_mon_nick(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## And whether it has to go to a box.
	var mon: Dictionary = _contest().caught()
	set_result(values[1], not mon.is_empty() and _contest().party_was_full())
	return _names().write(values[0], String(mon["nickname"])) if not mon.is_empty() else false
