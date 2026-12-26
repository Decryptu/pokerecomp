class_name Gen4ScriptCommands
extends RefCounted
## What the script commands of one concern share. A command returns true to end the script's frame.

var host: Gen4ScriptHost
var field: Gen4Field:
	get:
		return host.field
var state: Gen4State:
	get:
		return host.field.state


func _init(on: Gen4ScriptHost) -> void:
	host = on


func set_result(variable: int, value: Variant) -> void:
	host.set_variable(variable, int(value))


func ask(context: Gen4ScriptContext, row: Dictionary, into: int = 0) -> bool: ## Waits for the page's answer, kept in the variable [param into].
	field.put(row)
	field.asking = true
	return context.wait(func() -> bool:
		if field.asking:
			return false
		if into != 0:
			set_result(into, field.answered if field.answered is int or field.answered is bool or field.answered is float else 0)
		return true)


func put(row: Dictionary) -> void:
	field.put(row)
