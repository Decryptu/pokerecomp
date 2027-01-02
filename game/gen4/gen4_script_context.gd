class_name Gen4ScriptContext
extends RefCounted
## One script being read (`field_script_context.c`): where it is, whom it returns to and what it waits for.

const DEPTH: int = 20
const TRUTH: Array[Array] = [[true, false, false], [false, true, false], [false, false, true], [true, true, false], [false, true, true], [true, false, true]] ## By condition, then by [member comparison].

var bytes: PackedByteArray
var at: int = 0
var opcode: int = 0 ## The command that runs.
var member: int = 0
var bank: int = 0 ## The texts its messages come from.
var comparison: int = 0 ## 0 less, 1 equal, 2 more; a flag that is set counts as equal.
var running: bool = true
var _calls := PackedInt32Array()
var _until := Callable()


func compare(one: int, other: int) -> void:
	comparison = 0 if one < other else (1 if one == other else 2)


func holds(condition: int) -> bool:
	return condition >= 0 and condition < TRUTH.size() and TRUTH[condition][comparison]


func call_to(to: int) -> void:
	if _calls.size() < DEPTH:
		_calls.append(at)
	at = to


func back() -> void:
	if _calls.is_empty():
		running = false
		return
	at = _calls[-1]
	_calls.remove_at(_calls.size() - 1)


func wait(until: Callable) -> bool: ## Asks [param until] once a frame. Commands return its true to end their frame.
	_until = until
	return true


func waiting() -> bool: ## The script goes on in the frame after the answer.
	if not _until.is_valid():
		return false
	if _until.call():
		_until = Callable()
	return true
