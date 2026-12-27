class_name Gen5ScriptCommands
extends RefCounted
## What the script commands of one concern share. [NdsScriptHost] tells how they are named and called.

var host: Gen5ScriptHost
var field: Gen5Field:
	get:
		return host.field
var state: Gen5State:
	get:
		return host.field.state


func _init(on: Gen5ScriptHost) -> void:
	host = on


## Shows a page or lets the field do something: the scripts stand still until [param until] tells it is over.
func hold(until: Callable) -> bool:
	host.hold(until)
	return true


## Puts a row for the page that draws the field and waits for its answer, which goes to [param into] and, when it is an array, the variables after it.
func ask(row: Dictionary, into: Array[int] = []) -> bool:
	field.ask(row, func(answer: Variant) -> void:
		var answers: Array = answer if answer is Array else [answer]
		for index: int in mini(into.size(), answers.size()):
			host.set_variable(into[index], int(answers[index]) if answers[index] != null else 0))
	return hold(func() -> bool: return not field.asking)


func signed(value: int) -> int: ## An operand that may be below 0.
	return value - 0x10000 if value >= 0x8000 else value


func today() -> Dictionary: ## `{year, month, day, weekday, hour, minute, second}`
	return field.clock.now.call()


func more() -> Dictionary: ## Commands by name beside those that the functions name.
	return {}


func finish() -> void: ## The scripts are over: what they left open closes.
	pass
