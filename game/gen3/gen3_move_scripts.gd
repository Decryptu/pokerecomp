class_name Gen3MoveScripts
extends RefCounted # The move effects mods write: battle scripts whose steps are [Gen3BattleCommands]' or a mod's own, at addresses no cartridge has. The form of a step is in `docs/MODS.md`.

const BASE: int = 0x0F000000
const SPAN: int = 0x1000 # An address for each step of one effect.
const EFFECTS: int = 0x100
const OTHER_EFFECT: String = "effect:" # Before the number of the effect whose script an operand names.

static var _lists: Dictionary = {} # Effect to rows of [command, operands].
static var _commands: Array[StringName] = []
static var _handlers: Array[Callable] = []
static var _owners: Dictionary = {}


static func reset() -> void:
	_lists = {}
	_commands = []
	_handlers = []
	_owners = {}


static func register_command(id: StringName, command: StringName, handler: Callable) -> Dictionary:
	if String(command).is_empty():
		return {"ok": false, "reason": &"invalid_effect_command"}
	if not handler.is_valid():
		return {"ok": false, "reason": &"invalid_effect_handler", "detail": String(command)}
	if _opcode(command) >= 0:
		return {"ok": false, "reason": &"reserved_effect_command", "detail": String(command)}
	if _is_taken(command, id):
		return _taken(command, id)
	if not _commands.has(command):
		_commands.append(command)
		_handlers.append(Callable())
	_handlers[_commands.find(command)] = handler
	return {"ok": true, "command": command}


static func register_effect(id: StringName, effect: int, steps: Array, engine: StringName) -> Dictionary:
	if effect < 0 or effect >= EFFECTS:
		return {"ok": false, "reason": &"invalid_effect", "detail": str(effect)}
	if steps.is_empty() or steps.size() >= SPAN:
		return {"ok": false, "reason": &"empty_effect", "detail": str(effect)}
	var labels: Dictionary = {}
	var rows: Array = []
	for step: Variant in steps:
		if not step is Array and String(step).ends_with(":"):
			labels[String(step).trim_suffix(":")] = BASE + effect * SPAN + rows.size()
		else:
			rows.append(step if step is Array else [step])
	var list: Array = []
	var unknown: PackedStringArray = []
	for row: Array in rows:
		var operands: Array = row.slice(1).map(func(operand: Variant) -> Variant: return labels.get(operand, operand))
		list.append([StringName(row[0]), operands])
		if not _is_known(StringName(row[0]), operands, engine):
			unknown.append(" ".join(row.map(func(word: Variant) -> String: return str(word))))
	if not unknown.is_empty():
		return {"ok": false, "reason": &"unknown_effect_command", "detail": "%d: %s" % [effect, ", ".join(unknown)]}
	if _is_taken(effect, id):
		return _taken(effect, id)
	_lists[effect] = list
	return {"ok": true, "effect": effect}


static func address(effect: int) -> int: # Where a mod's script for [param effect] starts, 0 where the cartridge's own stands.
	return BASE + effect * SPAN if _lists.has(effect) else 0


static func has(at: int) -> bool:
	return at >= BASE and at < BASE + EFFECTS * SPAN


static func decode(at: int, battle: Gen3BattleScript, table: Array) -> Array: # [method Gen3BattleScript._decode]'s row. A list that runs out ends the move.
	var list: Array = _lists.get((at - BASE) / SPAN, [])
	var step: int = (at - BASE) % SPAN
	if step >= list.size():
		return [&"_c_goto", [battle.script_named("MoveEnd")] as Array[int], at + 1]
	var opcode: int = _opcode(list[step][0])
	if opcode < 0:
		return [&"_c_registered", [_commands.find(list[step][0])] as Array[int], at + 1]
	var args: Array[int] = []
	for operand: Variant in list[step][1]:
		args.append(operand if operand is int else battle.script_named(operand))
	return [table[opcode][0], args, at + 1]


static func run(command: int, battle: Gen3BattleScript) -> void:
	_handlers[command].call(battle)


static func _opcode(command: StringName) -> int:
	return Gen3BattleCommands.COMMANDS.find_custom(func(row: String) -> bool: return row.get_slice(":", 0) == command)


static func _is_known(command: StringName, operands: Array, engine: StringName) -> bool:
	var opcode: int = _opcode(command)
	if opcode < 0:
		return _commands.has(command) and operands.is_empty()
	return operands.size() == (Gen3BattleCommands.table(engine)[opcode][1] as PackedByteArray).size() \
		and operands.all(func(operand: Variant) -> bool: return operand is int or _names_a_script(String(operand), engine))


static func _names_a_script(name: String, engine: StringName) -> bool:
	if name.begins_with(OTHER_EFFECT):
		return name.trim_prefix(OTHER_EFFECT).is_valid_int()
	return Gen3BattleAssets.SCRIPTS.has(name) and int(Gen3BattleAssets.SCRIPTS[name][Gen3BattleAssets.ENGINES.find(engine)]) != 0


static func _is_taken(key: Variant, id: StringName) -> bool: # One effect or command, one mod, whatever order they load in.
	return _owners.get_or_add(key, id) != id


static func _taken(key: Variant, id: StringName) -> Dictionary:
	return {"ok": false, "reason": &"duplicate_move_effect", "detail": "%s: %s and %s" % [key, _owners[key], id]}
