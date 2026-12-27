class_name Gen5ScriptContext
extends Gen4ScriptContext
## Adds the stack of values and the registers of Generation 5's script machine. Addresses to return to share the stack in the games; here they do not.

const LAST_CONDITION: int = 0xFF ## `jump_if` then asks the stack.
const STACK: int = 256
const REGISTERS: int = 64

var level: int = 0 ## 0 beside the field, 1 while a zone loads, 2 before it does: those two run whole, without waiting.
var registers := PackedInt64Array()
var _stack := PackedInt64Array()


func _init() -> void:
	registers.resize(REGISTERS)


func push(value: int) -> void:
	if _stack.size() < STACK:
		_stack.append(value & 0xFFFFFFFF)


func pop() -> int:
	if _stack.is_empty():
		return 0
	var value: int = _stack[-1]
	_stack.resize(_stack.size() - 1)
	return value
