class_name Gen4ScriptHost
extends NdsScriptHost
## Runs the scripts of a map (`script_manager.c`): two contexts at most, the variables that live as long as they
## do, the names put in their texts, and the commands. Those are the `cmd_` methods of the helpers in
## [member _kinds], given the context and the operands: `v` operands already read, `d` ones as variable numbers.

const LOCALS: int = 14
const RESULT: int = 0x800C
const TALKED: int = 0x800D ## `VAR_LAST_TALKED`
const HIDDEN_ITEMS: int = 8000
const HIDDEN_ITEMS_END: int = 8800

var field: Gen4Field
var id: int = 0 ## The script that was started.
var target: Gen4Object = null ## Who it was started for.
var facing: int = 0 ## The way the player looked.
var stored: int = 0 ## What `StoreSaveResult` told last: whether the game was saved.
var box_open: bool = false
var after := Callable() ## Runs once everything has ended.
var sub: Gen4ScriptContext = null ## A shared script called from the main one.
var sub_holds: bool = false ## The main one waits for it.
var movements: Array[Gen4ScriptMovement] = []
var _main: Gen4ScriptContext = null
var _started: bool = false
var _kinds: Array[GDScript] = [
	Gen4ScriptFlow, Gen4ScriptTalk, Gen4ScriptNames, Gen4ScriptPeople, Gen4ScriptWorld, Gen4ScriptSounds, Gen4ScriptParty, Gen4ScriptMoves, Gen4ScriptGoods,
	Gen4ScriptAwards, Gen4ScriptBattles, Gen4ScriptPlaces, Gen4ScriptScreens, Gen4ScriptProgress, Gen4ScriptGold, Gen4ScriptJohto, Gen4ScriptSafari, Gen4ScriptGyms, Gen4ScriptRocket, Gen4ScriptContest, Gen4ScriptVoyages, Gen4ScriptUnion, Gen4ScriptClub, Gen4ScriptEvents, Gen4ScriptLegends, Gen4ScriptSideGames, Gen4ScriptFrontier, Gen4ScriptBattleHall, Gen4ScriptCastle, Gen4ScriptSuperContest, Gen4ScriptUnderground, Gen4ScriptTelevision, Gen4ScriptGifts, Gen4ScriptAway,
]
var _helpers: Array[Gen4ScriptCommands] = []


func _init(on: Gen4Field) -> void:
	field = on
	_locals.resize(LOCALS)
	for helper: GDScript in _kinds:
		var commands: Gen4ScriptCommands = helper.new(self)
		_helpers.append(commands)
		learn(commands)
	for alias: String in Gen4ScriptGold.SAME:
		_known[alias] = _known[Gen4ScriptGold.SAME[alias]]
	speak(Gen4Script.of(on.family))


func kept() -> Gen4State:
	return field.state


func now() -> int:
	return field.frame


func unknown(opcode: int) -> Callable: ## For what only answers.
	var command: String = decoder.names[opcode]
	var away: Gen4ScriptAway = helper(Gen4ScriptAway) as Gen4ScriptAway
	if not Gen4ScriptAway.ANSWERS.has(command):
		return Callable()
	var results := PackedInt32Array()
	var kinds: String = decoder.kinds(opcode, 0)
	for index: int in kinds.length():
		if kinds[index] == "d":
			results.append(index)
	return away.answer.bind(results, Gen4ScriptAway.ANSWERS[command])


func close() -> void:
	_known.clear()
	_commands.clear()
	_helpers.clear()
	after = Callable()
	_main = null
	sub = null
	field = null


func helper(kind: GDScript) -> Gen4ScriptCommands:
	return _helpers[_kinds.find(kind)]


func running() -> bool:
	return _started


func start(script: int, who: Gen4Object = null) -> void: ## `ScriptManager_Set`
	id = script
	target = who
	facing = field.player.body.facing
	names.clear()
	_locals.fill(0)
	after = Callable()
	_started = true
	_main = null
	if script >= HIDDEN_ITEMS and script < HIDDEN_ITEMS_END:
		_set_hidden_item(script)
	if who != null:
		_locals[TALKED - LOCAL] = who.id


func give(values: Array[int]) -> void: ## `FieldSystem_SetScriptParameters`
	for index: int in values.size():
		_locals[index] = values[index]


func change(script: int, who: Gen4Object = null) -> void: ## `ScriptManager_Change`: another in its place.
	start(script, who)


func step() -> void: ## `FieldTask_RunScript`
	_do_later()
	if not _started:
		return
	if _main == null:
		_main = open(id)
	if _main.running:
		_run(_main)
	if sub != null and sub.running:
		_run(sub)
	if not _main.running and (sub == null or not sub.running):
		_started = false
		_main = null
		sub = null
		box_open = false
		if after.is_valid():
			var then: Callable = after
			after = Callable()
			then.call()


func run_at_once(script: int) -> void: ## `FieldSystem_RunScript`: whole, within the frame.
	var held: PackedInt32Array = _locals.duplicate()
	var context: Gen4ScriptContext = open(script)
	while _run(context):
		if context.waiting():
			break
	_locals = held


func open(script: int) -> Gen4ScriptContext:
	var place: PackedInt32Array = (decoder as Gen4Script).located(script, field.header)
	var context := Gen4ScriptContext.new()
	context.member = place[0]
	context.bank = place[1]
	context.bytes = field.files.member(&"scr_seq", place[0])
	if field.data.gen4_sites() != null:
		context.bytes = field.data.gen4_sites().patched(place[0], context.bytes)
	var entries: PackedInt32Array = Gen4Script.entries(context.bytes)
	context.running = place[2] < entries.size()
	context.at = entries[place[2]] if context.running else 0
	return context


func text(bank: int, index: int) -> String: ## With the names in place.
	return fill(field.line(bank, index))


func hidden_item_flag(script: int) -> int: ## `Script_GetHiddenItemFlag`
	return Gen4FieldFlags.HIDDEN_ITEMS[field.family] + script - HIDDEN_ITEMS


func hidden_item(script: int) -> Vector3i: ## The item, how many, and how near the finder hears it.
	var rows: PackedByteArray = field.files.member(&"table/hidden_items")
	for at: int in range(0, rows.size() - 7, 8):
		if rows.decode_u16(at + 6) == script - HIDDEN_ITEMS:
			var site: Dictionary = field.data.gen4_sites().check(Gen4WorldCatalog.hidden_id(script - HIDDEN_ITEMS)) if field.data.gen4_sites() != null else {}
			return Vector3i(site.get("item", rows.decode_u16(at)), site.get("quantity", rows[at + 2]), rows[at + 3])
	return Vector3i.ZERO


func _set_hidden_item(script: int) -> void: ## `ScriptManager_SetHiddenItem`
	var found: Vector3i = hidden_item(script)
	if found.x > 0:
		give([found.x, found.y, hidden_item_flag(script)])


func move_people() -> void: ## The lists of actions, a frame before their people.
	for index: int in range(movements.size() - 1, -1, -1):
		if movements[index].ended:
			movements[index].who.release()
			movements.remove_at(index)
	for movement: Gen4ScriptMovement in movements:
		movement.step()
