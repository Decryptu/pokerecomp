class_name Gen4FrontierPage
extends Gen4Page
## The Battle Frontier's rooms (`battle_frontier.c`, `overlay104`), which are no maps: a [Gen4FrontierRoom] a script
## of its own runs, from the lobby's door until it lets the challenger out.

const MENU_BANK: Dictionary[StringName, int] = {&"platinum": 361, &"heartgold": 191}
const LOOKS: Array[int] = [0, 97] ## By the player's gender.

var state: Gen4State
var room: Gen4FrontierRoom
var effects := Gen4FrontierEffects.new(self)
var program: Gen4FrontierScript
var facility: Gen4FrontierHallRooms ## Whose `_do_*` methods answer the commands of one of the five halls.
var talk: Gen4Talk
var pad := Gen4Pad.new() ## This step's.
var words: Dictionary = {} ## What the texts' placeholders stand for.
var recording: Gen4BattleRecording ## Of the last battle, for the Vs. Recorder.
var _hooks: Dictionary
var _lines: PackedStringArray
var _next := Vector2i(-1, 0)


func _init(game_data: GameData, game_state: Gen4State, number: int, hooks: Dictionary = {}) -> void: ## [param hooks]: `mods`, a [Gen4Mods] to tell of battles, and `store`, which saves the game.
	super(game_data)
	state = game_state
	_hooks = hooks
	program = Gen4FrontierScript.new(self)
	facility = Gen4FrontierTowerRooms.new(self)
	top.brightness = DARK
	bottom.brightness = DARK
	_open(number, 0)


func enter_hall(command: String) -> void: ## The command that opens a hall says whose rooms these are.
	match command:
		"init_battle_tower":
			facility = Gen4FrontierTowerRooms.new(self)
		"init_battle_factory":
			facility = Gen4FrontierFactoryRooms.new(self)
		"init_battle_castle":
			facility = Gen4FrontierCastleRooms.new(self)
		"init_battle_arcade":
			facility = Gen4FrontierArcadeRooms.new(self)
		"init_battle_hall":
			facility = Gen4FrontierBattleHallRooms.new(self)


func _open(number: int, entry: int) -> void:
	redraw(number)
	program.start(room.value(Gen4FrontierRoom.Row.SCRIPT), entry)


func redraw(number: int) -> void: ## `BattleFrontier_ChangeScene` without an entry point: another room under the script that goes on.
	if room != null:
		room.close()
	effects.clear()
	if talk != null:
		talk.close()
	room = Gen4FrontierRoom.new(self, number, clampi(state.gender, 0, 1))
	talk = Gen4Talk.new(self, state.options)
	talk.layer = Gen4FrontierRoom.TEXT_LAYER
	_lines = data.gen4_text(room.value(Gen4FrontierRoom.Row.TEXTS))
	play_song()


func play_song() -> void:
	sounds.append({"kind": "scene", "scene": Gen4AudioEngine.Scene.FIELD, "id": room.value(Gen4FrontierRoom.Row.MUSIC)})


func enter(number: int, entry: int) -> void: ## Another room, from the next step on.
	_next = Vector2i(number, entry)
	program.running = false


func leave_rooms() -> void:
	finish()


func own_looks() -> int:
	return LOOKS[clampi(state.gender, 0, 1)]


func text(entry: int) -> String:
	return Gen4Text.filled(_lines[entry], words)


func menu_text(entry: int) -> String:
	return Gen4Text.filled(data.gen4_text(MENU_BANK[Gen4Layout.family(data.id)])[entry], words)


func say(line: String, how: Dictionary = {}) -> void:
	talk.say(line, how)


func step(buttons: Gen4Pad) -> void:
	pad = buttons
	if _next.x >= 0:
		var to: Vector2i = _next
		_next.x = -1
		_open(to.x, to.y)
	talk.step(pad)
	program.step()
	effects.step()
	room.shake = effects.shake
	room.step()


func advance(buttons: Gen4Pad) -> void: ## A room lives on under a fade, which its script waits for by itself.
	if fading():
		_step_fade()
	step(buttons)


func fight(setup: Dictionary, then: Callable) -> void:
	var mods: Gen4Mods = _hooks.get("mods")
	if mods != null:
		mods.battle_begins()
	recording = Gen4BattleRecording.begin(setup)
	var fought := Gen4BattlePage.new(data, state, setup)
	open(fought, func(result: Dictionary) -> void:
		recording.answers = fought.battle.answers
		if mods != null:
			mods.battle_ended(setup, result)
		Gen4FieldDeeds.battled(state, result)
		top.brightness = DARK
		bottom.brightness = DARK
		play_song()
		then.call(result))


func store() -> bool:
	return bool((_hooks["store"] as Callable).call()) if _hooks.has("store") else false


func close() -> void:
	effects.clear()
	room.close()
	super()
