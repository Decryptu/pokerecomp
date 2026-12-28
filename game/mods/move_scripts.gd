class_name ModMoveScripts
extends RefCounted # What [Gen3MoveScripts], [Gen4MoveScripts] and [Gen5MoveScripts] share: the move effects mods write as lists of battle script steps, in the form of `docs/MODS.md`, and the steps only a mod has.

const OTHER_EFFECT: String = "effect:" # Before the number of the effect whose own script a list names.

static var _lists: Dictionary = {} # By effect, as the generation reads them.
static var _commands: Array[StringName] = []
static var _handlers: Array[Callable] = []
static var _owners: Dictionary = {}


static func reset() -> void:
	_lists = {}
	_commands = []
	_handlers = []
	_owners = {}


static func run(command: int, battle: RefCounted) -> void:
	_handlers[command].call(battle)


static func _add_command(id: StringName, command: StringName, handler: Callable, reserved: bool) -> Dictionary:
	if String(command).is_empty():
		return {"ok": false, "reason": &"invalid_effect_command"}
	if not handler.is_valid():
		return {"ok": false, "reason": &"invalid_effect_handler", "detail": String(command)}
	if reserved:
		return {"ok": false, "reason": &"reserved_effect_command", "detail": String(command)}
	if _is_taken(command, id):
		return _taken(command, id)
	if not _commands.has(command):
		_commands.append(command)
		_handlers.append(Callable())
	_handlers[_commands.find(command)] = handler
	return {"ok": true, "command": command}


static func _refusal(effect: int, steps: Array, effects: int, most: int) -> Dictionary: # Of what no generation takes; empty if there is nothing.
	if effect < 0 or effect >= effects:
		return {"ok": false, "reason": &"invalid_effect", "detail": str(effect)}
	return {"ok": false, "reason": &"empty_effect", "detail": str(effect)} if steps.is_empty() or steps.size() >= most else {}


static func _parsed(steps: Array) -> Dictionary: # `{rows: [[command, operands...]], labels: {name: row}}`
	var labels: Dictionary = {}
	var rows: Array = []
	for step: Variant in steps:
		if not step is Array and String(step).ends_with(":"):
			labels[String(step).trim_suffix(":")] = rows.size()
		else:
			rows.append(step if step is Array else [step])
	return {"rows": rows, "labels": labels}


static func _keep(id: StringName, effect: int, list: Variant, unknown: Array) -> Dictionary: # [param unknown] is the rows that say nothing.
	if not unknown.is_empty():
		return {"ok": false, "reason": &"unknown_effect_command", "detail": "%d: %s" % [effect, ", ".join(unknown.map(func(row: Array) -> String: return " ".join(row.map(str))))]}
	if _is_taken(effect, id):
		return _taken(effect, id)
	_lists[effect] = list
	return {"ok": true, "effect": effect}


static func _is_taken(key: Variant, id: StringName) -> bool: # One effect or command, one mod, whatever order they load in.
	return _owners.get_or_add(key, id) != id


static func _taken(key: Variant, id: StringName) -> Dictionary:
	return {"ok": false, "reason": &"duplicate_move_effect", "detail": "%s: %s and %s" % [key, _owners[key], id]}
