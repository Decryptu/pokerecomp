class_name NdsScriptHost
extends RefCounted
## Runs a map's scripts, whichever the generation: the variables that live as long as they do, the names put in their texts and the commands. Those are
## methods of helpers: `cmd_` ones get the context and the operands and return true to end their frame, `do_` ones only the operands, and what `get_`
## ones return goes to the `d` operands in turn. `v` operands come already read, `d` ones as variable numbers.

const LOCAL: int = 0x8000
const BRIEF_FLAGS: int = 0x4000 ## 64 flags that are not saved.

var decoder: NdsScript
var names: Dictionary = {} ## What each slot of a text holds.
var unanswered: Dictionary = {} ## Commands met that do nothing here, and how often.
var _known: Dictionary = {}
var _commands: Array[Callable] = []
var _later: Array[Array] = [] ## `[frame, what to do]`.
var _locals := PackedInt32Array()
var _brief: int = 0


func kept() -> Gen4State: ## The variables and flags that are saved.
	return null


func now() -> int: ## The field's frame.
	return 0


func learn(helper: RefCounted) -> void:
	for method: Dictionary in (helper.get_script() as GDScript).get_script_method_list():
		var word: String = method.name
		if word.begins_with("cmd_"):
			_known[word.trim_prefix("cmd_")] = Callable(helper, word)
		elif word.begins_with("do_"):
			_known[word.trim_prefix("do_")] = _do.bind(Callable(helper, word))
		elif word.begins_with("get_"):
			_known[word.trim_prefix("get_")] = _get_into.bind(Callable(helper, word))


func speak(language: NdsScript) -> void: ## The commands that scripts are read with from now on.
	decoder = language
	_commands.clear()
	for opcode: int in decoder.names.size():
		_commands.append(_known.get(decoder.names[opcode], unknown(opcode)))


func unknown(_opcode: int) -> Callable: ## What stands for a command that no helper has.
	return Callable()


func later(frames: int, what: Callable) -> void: ## Goes on beside the script.
	_later.append([now() + frames, what])


func value_of(number: int) -> int: ## Numbers below the variables stand for themselves, and those above.
	return number if number < Gen4State.FIRST_VAR or number >= LOCAL + _locals.size() else variable(number)


func variable(number: int) -> int:
	if number >= LOCAL:
		return _locals[number - LOCAL] if number - LOCAL < _locals.size() else 0
	return kept().variable(number)


func set_variable(number: int, value: int) -> void:
	if number < LOCAL:
		kept().set_variable(number, value)
	elif number - LOCAL < _locals.size():
		_locals[number - LOCAL] = value & 0xFFFF


func flag(number: int) -> bool:
	return _brief >> (number - BRIEF_FLAGS) & 1 != 0 if number >= BRIEF_FLAGS else kept().flag(number)


func set_flag(number: int, on: bool) -> void:
	if number < BRIEF_FLAGS:
		kept().set_flag(number, on)
	else:
		_brief = _brief | 1 << (number - BRIEF_FLAGS) if on else _brief & ~(1 << (number - BRIEF_FLAGS))


func fill(raw: String) -> String:
	return Gen4Text.filled(raw, names)


func _do_later() -> void:
	for index: int in range(_later.size() - 1, -1, -1):
		if now() >= _later[index][0]:
			_later[index][1].call()
			_later.remove_at(index)


func _run(context: Gen4ScriptContext) -> bool: ## False once the script is over.
	if context.waiting():
		return true
	while context.running:
		if context.at < 0 or context.at + 2 > context.bytes.size():
			break
		var opcode: int = context.bytes.decode_u16(context.at)
		if opcode >= _commands.size():
			break
		var values := PackedInt32Array()
		context.at = decoder.operands(context.bytes, context.at + 2, opcode, values)
		if context.at < 0:
			break
		context.opcode = opcode
		if _obey(context, opcode, values):
			return true
	context.running = false
	return false


func _obey(context: Gen4ScriptContext, opcode: int, values: PackedInt32Array) -> bool:
	var command: Callable = _commands[opcode]
	if not command.is_valid():
		unanswered[decoder.names[opcode]] = int(unanswered.get(decoder.names[opcode], 0)) + 1
		return false
	if not values.is_empty():
		var kinds: String = decoder.kinds(opcode, values[0])
		for index: int in values.size():
			if kinds[index] == "v":
				values[index] = value_of(values[index])
	return command.call(context, values)


func _do(_context: Gen4ScriptContext, values: PackedInt32Array, what: Callable) -> bool:
	what.call(values)
	return false


func _get_into(context: Gen4ScriptContext, values: PackedInt32Array, what: Callable) -> bool:
	_answer(context.opcode, values, what.call(values))
	return false


func _answer(opcode: int, values: PackedInt32Array, found: Variant) -> void: ## Into the command's variables, in their order.
	var answers: Array = found if found is Array else [found]
	var kinds: String = decoder.kinds(opcode, values[0])
	var next: int = 0
	for index: int in values.size():
		if kinds[index] == "d" and next < answers.size():
			if answers[next] != null: # Left as it is.
				set_variable(values[index], int(answers[next]))
			next += 1
