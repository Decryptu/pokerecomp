class_name Gen5ScriptHost
extends Gen5FieldHost
## Runs a zone's scripts (`field/script`): three at a time in slots, the ones that go through whole while a zone loads, and what a zone's `init_scripts`
## member starts by itself.

const RESERVED: String = "reserved_script" ## In `state.extra`: what starts in the zone that comes next.
const LOCALS: int = 95 ## Up to 0x805E.
const RESULT: int = 0x8010
const TALKED: int = 0x8011 ## The number of whom the script was started for.
const SLOTS: int = 3
const NEW_GAME: int = 9600
const AFTER_HALL_OF_FAME: int = 9601
const ZONE_FLAGS: int = 0x64 ## Those below it, and as many variables as [constant ZONE_VARS], start anew in every zone.
const ZONE_VARS: int = 0x1F

var field: Gen5Field
var id: int = 0 ## The script that was started.
var target: Gen5Actor = null ## Who it was started for.
var current: Gen5ScriptContext = null ## The one that runs a command.
var after := Callable() ## Runs once everything has ended.
var _slots: Array[Gen5ScriptContext] = []
var _until := Callable()
var _started: bool = false
var _inside: bool = false
var _kinds: Array[GDScript] = [
	Gen5ScriptFlow, Gen5ScriptTalk, Gen5ScriptWords, Gen5ScriptPeople, Gen5ScriptMaps, Gen5ScriptView, Gen5ScriptSounds,
	Gen5ScriptGoods, Gen5ScriptParty, Gen5ScriptProgress, Gen5ScriptServices, Gen5ScriptScreens, Gen5ScriptTrainers,
	Gen5ScriptPastimes, Gen5ScriptSurvey, Gen5ScriptScenes, Gen5ScriptGrottoes, Gen5ScriptSubway, Gen5ScriptTrialHouse, Gen5ScriptTournament, Gen5ScriptTower,
	Gen5ScriptCity, Gen5ScriptUnity, Gen5ScriptMusical, Gen5ScriptStudio, Gen5ScriptAvenue,
	Gen5ScriptFunfest, Gen5ScriptRally, Gen5ScriptAlone,
]
var _words: Dictionary = {}
var _helpers: Array[Gen5ScriptCommands] = []


func _init(on: Gen5Field) -> void:
	field = on
	_locals.resize(LOCALS)
	_slots.resize(SLOTS)
	for kind: GDScript in _kinds:
		var commands: Gen5ScriptCommands = kind.new(self)
		_helpers.append(commands)
		learn(commands)
		_known.merge(commands.more())
	enter(on.zone)


func enter(zone: int) -> void: ## A zone may know commands of its own.
	var language: Gen5Script = Gen5Script.of(field.family, zone)
	if language != decoder:
		speak(language)


func close() -> void:
	_known.clear()
	_commands.clear()
	_helpers.clear()
	_slots.fill(null)
	_until = Callable()
	after = Callable()
	field = null


func kept() -> Gen4State:
	return field.state


func now() -> int:
	return field.frame


func helper(kind: GDScript) -> Gen5ScriptCommands:
	return _helpers[_kinds.find(kind)]


func unknown(opcode: int) -> Callable: ## The zone's machinery may know it; if not, it answers nothing, so that what was asked before does not pass for an answer.
	return _ask_puzzle.bind(StringName(decoder.names[opcode]), decoder.layouts[opcode].contains("d"))


func _ask_puzzle(context: Gen4ScriptContext, values: PackedInt32Array, name: StringName, answers: bool) -> bool:
	if field.puzzle != null and field.puzzle.has_method(name):
		var busy: Array[bool] = [true]
		_work(name, values, busy, context.opcode if answers else -1)
		if busy[0]:
			hold(func() -> bool: return not busy[0])
		return busy[0]
	unanswered[name] = int(unanswered.get(name, 0)) + 1
	return answering([0, 0, 0, 0, 0, 0, 0, 0]).call(context, values) if answers else false


func answering(fixed: Array) -> Callable: ## A command that always answers the same, or that only passes.
	if fixed.is_empty():
		return func(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool: return false
	return _get_into.bind(func(_given: PackedInt32Array) -> Array: return fixed)


func _work(name: StringName, values: PackedInt32Array, busy: Array[bool], opcode: int) -> void: ## [param opcode]: of a command that wants an answer, or -1.
	var puzzle: Gen5FieldPuzzle = field.puzzle
	var found: Variant = await puzzle.call(name, values)
	if opcode >= 0:
		_answer(opcode, values, found)
	busy[0] = false


func running() -> bool:
	return _started or _inside


func start(script: int, who: Gen5Actor = null) -> void:
	id = script
	target = who
	names.clear()
	_locals.fill(0)
	_slots.fill(null)
	_until = Callable()
	after = Callable()
	_started = true
	if who != null:
		_locals[TALKED - LOCAL] = who.id
	add(script)


func give(values: Array[int]) -> void: ## What the script finds in its first variables.
	for index: int in values.size():
		_locals[index] = values[index]


func add(script: int) -> Gen5ScriptContext:
	var free: int = _slots.find(null)
	if free < 0:
		return null
	_slots[free] = open(script)
	return _slots[free]


func hold(until: Callable) -> void: ## Every script stands still meanwhile.
	_until = until


func step() -> void:
	_do_later()
	if _started and not _inside:
		_go_on()


## Runs a script to its end for a task, or for a command of another script, that awaits it: neither goes on meanwhile.
func within(script: int, who: Gen5Actor = null, given: Array[int] = []) -> void:
	await field.passed
	var outer: Array = [_slots, _until, _locals, names, _started, _inside, id, target, after]
	_slots = _slots.duplicate()
	_locals = _locals.duplicate()
	names = {}
	var busy: int = field.tasks()
	start(script, who)
	give(given)
	_inside = true
	while _started:
		if field.tasks() <= busy:
			_go_on()
		if _started:
			await field.passed
	_slots = outer[0]
	_until = outer[1]
	_locals = outer[2]
	names = outer[3]
	_started = outer[4]
	_inside = outer[5]
	id = outer[6]
	target = outer[7]
	after = outer[8]


func _go_on() -> void:
	if _until.is_valid():
		if not _until.call():
			return
		_until = Callable()
	for index: int in SLOTS:
		if _slots[index] != null and not _run(_slots[index]):
			_slots[index] = null
		if _until.is_valid():
			return
	if _slots.all(func(context: Gen5ScriptContext) -> bool: return context == null):
		_end()


func run_at_once(script: int) -> void:
	_run_apart(script, 0)


func leave() -> void: ## Nothing of the script is left to do, but for what the field does by itself.
	_slots.fill(null)


func _run(context: Gen4ScriptContext) -> bool:
	current = context
	return super(context)


func _end() -> void:
	finish_all()
	_started = false
	target = null
	if after.is_valid():
		var then: Callable = after
		after = Callable()
		then.call()


func finish_all() -> void: ## Closes the windows and gives back the camera and the music a script forgot.
	for commands: Gen5ScriptCommands in _helpers:
		commands.finish()


func run_whole(script: int, level: int) -> void: ## Within the frame.
	var context: Gen5ScriptContext = open(script)
	context.level = level
	while _run(context):
		pass


func _run_apart(script: int, level: int) -> void: ## A zone's own scripts neither see nor change the variables and words of one that goes on.
	var held: PackedInt32Array = _locals.duplicate()
	var words: Dictionary = names
	_locals.fill(0)
	names = {}
	run_whole(script, level)
	_locals = held
	names = words


func zone_init() -> void: ## Before the people of a zone are made.
	enter(field.zone)
	for number: int in range(1, ZONE_FLAGS):
		kept().set_flag(number, false)
	for number: int in ZONE_VARS:
		kept().set_variable(Gen4State.FIRST_VAR + number, 0)
	_zone_run(Gen5Script.When.ZONE_INIT, 2)


func zone_loaded(again: bool) -> void: ## With the map there, [param again] when the field only comes back.
	_zone_run(Gen5Script.When.COME_BACK if again else Gen5Script.When.ZONE_LOAD, 1)


func scene_script() -> int: ## The one that a script asked for beforehand or that the state of the story starts by itself, or -1.
	var reserved: int = int(field.state.extra.get(RESERVED, 0))
	if reserved != 0:
		field.state.extra.erase(RESERVED)
		return reserved
	var script: int = Gen5Script.scene_script(_zone_scripts(), variable)
	return script if script != Gen5Script.NONE else -1


func _zone_run(when: Gen5Script.When, level: int) -> void:
	for script: int in Gen5Script.zone_scripts(_zone_scripts(), when):
		_run_apart(script, level)


func _zone_scripts() -> PackedByteArray:
	return field.files.member(&"scr_seq", field.header.init_scripts)


func open(script: int) -> Gen5ScriptContext:
	var place: PackedInt32Array = Gen5Script.located(field.files, script, field.header)
	var context := Gen5ScriptContext.new()
	context.member = place[0]
	context.bank = place[1]
	context.bytes = field.files.member(&"scr_seq", place[0])
	var entries: PackedInt32Array = NdsScript.entries(context.bytes)
	context.running = place[2] >= 0 and place[2] < entries.size()
	context.at = entries[place[2]] if context.running else 0
	return context


func text(bank: int, index: int) -> String: ## With the names in place.
	return fill(field.line(bank, index))


func word(bank: StringName, index: int) -> String: ## From one of [constant Gen5Records.BANKS].
	if not _words.has(bank):
		_words[bank] = Gen5Records.texts(field.data.id, field.files, bank)
	return _words[bank][index] if index >= 0 and index < _words[bank].size() else ""
