class_name Gen4MoveScripts
extends ModMoveScripts
## Scripts in the words [Gen4BattleScript] runs: an opcode, then its operands.

## How many operands each of [constant Gen4BattleScript.COMMANDS] takes, then of its `JOHTO`; `m` is a message, whose tag says.
const OPERANDS: String = "011111121201110000mm0mm131111012450101010010011102334224234111001122023211111145011102210100111101021110121121001110300001410012111001110111001043010001101411112430024221001211201021113101211110031111211110001221111121123121"
const LOCAL: StringName = &"buffer_local_message" ## The message that names whose it is first.
const EFFECTS: int = 0x400
const MOST: int = 0x1000 ## Steps of one effect.
const STEPS: int = 0x10000 ## Opcodes from here are steps of mods,
const OWN: int = 0x20000 ## and from here the cartridge's own script of an effect.
const PLAIN: int = 1 ## The cartridge's move whose script goes to its effect alone, as a mod's does.


static func register_command(id: StringName, command: StringName, handler: Callable) -> Dictionary:
	return _add_command(id, command, handler, command == Gen4BattleScript.END or Gen4BattleScript.COMMANDS.has(command) or Gen4BattleScript.JOHTO.has(command))


static func register_effect(id: StringName, effect: int, steps: Array, game: StringName) -> Dictionary:
	var refusal: Dictionary = _refusal(effect, steps, EFFECTS, MOST)
	if not refusal.is_empty():
		return refusal
	var told: Dictionary = _parsed(steps)
	var ends := PackedInt32Array([0]) ## Where each row's words end; the first is where they begin.
	for row: Array in told["rows"]:
		ends.append(ends[-1] + row.size())
	var commands: Array[StringName] = Gen4BattleScript.commands_of(Gen4Layout.family(game))
	var words := PackedInt32Array()
	var unknown: Array = []
	for index: int in told["rows"].size():
		var row: Array = told["rows"][index]
		var operands: Array = row.slice(1).map(func(operand: Variant) -> Variant: return ends[told["labels"][operand]] - ends[index + 1] if told["labels"].has(operand) else _value(operand))
		var opcode: int = _opcode(String(row[0]), commands)
		if opcode < 0 or operands.has(null) or operands.size() != _operands(opcode, operands, commands):
			unknown.append(row)
			continue
		words.append(opcode)
		words.append_array(PackedInt32Array(operands))
	words.append(commands.size() - 1)
	return _keep(id, effect, words, unknown)


## The script a move or an effect has instead of the cartridge's member [param file]; none for one of the cartridge's.
static func words(archive: StringName, file: int) -> PackedInt32Array:
	return _lists.get(file, PackedInt32Array()) if archive == &"be_seq" else PackedInt32Array()


static func _opcode(command: String, commands: Array[StringName]) -> int:
	if command.begins_with(OTHER_EFFECT):
		return OWN + int(command.trim_prefix(OTHER_EFFECT))
	return STEPS + _commands.find(StringName(command)) if _commands.has(StringName(command)) else commands.find(StringName(command))


static func _value(operand: Variant) -> Variant: ## Null for a name [Gen4BattleIds] lacks.
	return operand if operand is int else (Gen4BattleIds as Script).get_script_constant_map().get(String(operand))


static func _operands(opcode: int, given: Array, commands: Array[StringName]) -> int:
	if opcode >= STEPS or opcode == commands.size() - 1:
		return 0
	var place: int = opcode if opcode < Gen4BattleScript.COMMANDS.size() and commands[opcode] == Gen4BattleScript.COMMANDS[opcode] else Gen4BattleScript.COMMANDS.size() + Gen4BattleScript.JOHTO.find(commands[opcode])
	if OPERANDS[place] != "m":
		return int(OPERANDS[place])
	var tag: int = 2 if commands[opcode] == LOCAL else 1
	return tag + 1 + Gen4BattleVars.gaps_of(int(given[tag])) if given.size() > tag else -1
