class_name Gen3MoveScripts
extends ModMoveScripts # Scripts whose steps are [Gen3BattleCommands]' or a mod's own, at addresses no cartridge has.

const BASE: int = 0x0F000000
const SPAN: int = 0x1000 # An address for each step of one effect.
const EFFECTS: int = 0x100


static func register_command(id: StringName, command: StringName, handler: Callable) -> Dictionary:
	return _add_command(id, command, handler, _opcode(command) >= 0)


static func register_effect(id: StringName, effect: int, steps: Array, engine: StringName) -> Dictionary:
	var refusal: Dictionary = _refusal(effect, steps, EFFECTS, SPAN)
	if not refusal.is_empty():
		return refusal
	var told: Dictionary = _parsed(steps)
	var list: Array = [] # Rows of [command, operands].
	var unknown: Array = []
	for row: Array in told["rows"]:
		var operands: Array = row.slice(1).map(func(operand: Variant) -> Variant: return BASE + effect * SPAN + int(told["labels"][operand]) if told["labels"].has(operand) else operand)
		list.append([StringName(row[0]), operands])
		if not _is_known(StringName(row[0]), operands, engine):
			unknown.append(row)
	return _keep(id, effect, list, unknown)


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
