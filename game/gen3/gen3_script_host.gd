class_name Gen3ScriptHost
extends RefCounted

enum Scent { NONE, READY, HOLD, RESTORE, BATTLE }

const FRAME_TABLE: int = 2
const KEY_BITS: Array[int] = [0, 64, 128, 32, 16, 1, 2, 8, 4] # PokeButton id to GBA joypad bit.
const KEY_A: int = 1
const KEY_B: int = 2
const KEY_SELECT: int = 4
const KEY_START: int = 8
const KEY_RIGHT: int = 16
const KEY_LEFT: int = 32
const MOVEMENT_STEP_END: int = 0xFE
const MAP_SCRIPT_ON_DIVE_WARP: int = 6
const VAR_0X8000: int = 0x8000
const VAR_0X8001: int = 0x8001
const VAR_0X8004: int = 0x8004
const VAR_0X8005: int = 0x8005
const VAR_0X8006: int = 0x8006
const VAR_FACING: int = 0x800C
const VAR_LAST_TALKED: int = 0x800F
const VAR_TEXT_COLOR: int = 0x8012
const TEXT_COLOR_DEFAULT: int = 0xFF
const TRAINER_TOWER_LOBBY := Vector2i(2, 10)
const TRAINER_HILL_ENTRANCE := Vector2i(26, 60)
const TEXT_COLOR_NEUTRAL: int = 3
const FLDEFF_SMILEY_FACE_ICON: int = 64
const FLDEFF_PHOTO_FLASH: int = 69
const COLOR_WHITE: int = 0x7FFF
const ITEM_ESCAPE_ROPE: int = 85
const MOVEMENT_TYPE_BERRY_TREE: int = 12
const GAME_STAT_TOTAL_BATTLES: int = 7
const GAME_STAT_WILD_BATTLES: int = 8
const GAME_STAT_FISHING_ENCOUNTERS: int = 12
const RUSTURF_TUNNEL := Vector2i(24, 4)
const VAR_RUSTURF_TUNNEL_STATE: int = 0x409A
const FLAG_RUSTURF_TUNNEL_OPENED: int = 0xC7
const RUSTURF_ROCK_FLAGS: Array[int] = [0x3A3, 0x3A4]
const SEALED_CHAMBER_OUTER_ROOM := Vector2i(24, 71)
const BRAILLE_DIG_FLAGS: Dictionary = {&"ruby": 0x84F, &"emerald": 0x8AF}
const DIG_PASSAGE: Array[int] = [0x22A, 0x22B, 0x22C, 0xE32, 0x233, 0xE34]
const VAR_WEATHER_LOCATION: int = 0x4037 # `VAR_ABNORMAL_WEATHER_LOCATION`, and whether losing ends it.
const VAR_END_WEATHER: int = 0x4039
const WARP_RESET_FLAGS: Dictionary = { # Overworld_ResetStateAfterDigEscRope and Overworld_ResetStateAfterTeleport.
	&"ruby": [0x828, 0x829, 0x82B, 0x82C, 0x82D],
	&"emerald": [0x888, 0x889, 0x88B, 0x88C, 0x88D],
	&"firered": [0x800, 0x802, 0x805, 0x806, 0x808, 0x830],
}
const VAR_BRINEY_LOCATION: int = 0x4096
const BRINEY_VISIBLE_FLAGS: Array = [[], [0x2E3, 0x2E6, 0x371], [0x2E4, 0x2E7], [0x2E5, 0x2E8]]
const HEAL_PETALBURG: int = 3
const SPECIAL_WARPS: Dictionary = {"DoFallWarp": "fall", "DoContestHallWarp": "warp"}
const HEAL_DEWFORD: int = 15
const SILENT_SPECIALS: Array[String] = ["NoOp", "-", "CloseLink", "InitUnionRoom", "QuestLog_StartRecordingInputsAfterDeferredEvent", # Quest log and link upkeep, none of which is kept here.
	"QuestLog_CutRecording", "SetUsedPkmnCenterQuestLogEvent", "BufferUnionRoomPlayerName",
	"HelpSystem_Disable", "HelpSystem_Enable", "TryPutTreasureInvestigatorsOnAir"]
const SPECIES_COMMANDS: Array[String] = ["playmoncry", "showmonpic"] # Their first operand is the cartridge's internal species.
const OUTDOOR_MAP_TYPES: Array[int] = [1, 2, 3, 5, 6]
const HANDLERS: Dictionary = {
	"special": &"_special_command", "specialvar": &"_special_command",
	"yesnobox": &"_menu_command", "multichoice": &"_menu_command", "multichoicedefault": &"_menu_command",
	"multichoicegrid": &"_menu_command", "pokemart": &"_mart_command", "pokemartdecoration": &"_mart_command",
	"pokemartdecoration2": &"_mart_command", "braillemessage": &"_braille_command",
	"setfieldeffectargument": &"_field_effect_command", "dofieldeffect": &"_field_effect_command",
	"trainerbattle": &"_trainer_command", "dotrainerbattle": &"_trainer_command",
	"trainerbattlebegin": &"_trainer_command", "gotopostbattlescript": &"_trainer_command",
	"gotobeatenscript": &"_trainer_command", "selectapproachingtrainer": &"_trainer_command",
	"setwildbattle": &"_scripted_battle_command", "dowildbattle": &"_scripted_battle_command",
	"setstepcallback": &"_step_command", "dotimebasedevents": &"_step_command",
	"initrotatingtilepuzzle": &"_tile_puzzle_command", "moverotatingtileobjects": &"_tile_puzzle_command",
	"turnrotatingtileobjects": &"_tile_puzzle_command", "freerotatingtilepuzzle": &"_tile_puzzle_command",
}

var input: Gen3FieldInput
var warps := Gen3Warp.new()
var warp_pending: bool = false
var suspended: bool = false # While the screen is still fading back in, neither the script nor the buttons go on.
var field_tasks := Callable() # The screen's half of `RunTasks`: given the script's requests, it returns those it left.
var _warp_reset_avatar: bool = false
var _warp_keeps_people: bool = false # SKIP_OBJECT_EVENT_LOAD
var _warp_shows_pc: bool = false # Into a secret base just made.
var context: Gen3ScriptContext
var avatar: Gen3PlayerAvatar
var objects: Gen3ObjectEvents
var services: Gen3ScriptServices
var wild: Gen3WildEncounter
var wilds_in_sight := Callable() # Where a mod shows the wild Pokémon: given a backup cell, whoever is met there as [method Gen3WildEncounter.check] tells it.
var bystanders := Callable() # Given the cell ahead and the player's direction, whether a mod's own sprite took the A button.
var battle: Gen3TrainerBattle
var trainers: Gen3TrainerSee
var specials: Array = []
var party_specials: Gen3PartySpecials
var lilycove_lady: Gen3LilycoveLady
var apprentice: Gen3Apprentice
var map_specials: Gen3MapSpecials
var battle_specials: Gen3BattleSpecials
var trainer_tower: Gen3TrainerTower
var rematches: Gen3Rematches
var ringer: Gen3Ringer
var scene_specials: Gen3SceneSpecials
var secret_base: Gen3SecretBase
var step_callback: Gen3StepCallback
var _tiles: Gen3RotatingTiles
var selected_slot: int = -1:
	set(value):
		selected_slot = value
		if map_specials != null:
			map_specials.selected_slot = value
var message_visible: bool = false
var signpost: bool = false # script.c's `sMsgIsSignpost`, which picks FRLG's frame.
var message_running: bool = false
var _wait: String = ""
var _lock_task: bool = false
var _player_frozen: bool = false
var _selected_frozen: bool = false
var _moving_id: int = 0
var _wait_map := Vector2i.ZERO
var _movements: Dictionary = {}
var _output: Array[Dictionary] = []
var _foreground_active: bool = false
var _releases: bool = false # The script running was called by a mod, so nothing of the cartridge's gives the field back after it.
var _wild_battle_pending: bool = false
var _fishing: Gen3Fishing
var _scent: Scent = Scent.NONE
var _scent_frames: int = 0
var _scent_unfaded := PackedByteArray()
var _scent_faded := PackedByteArray()
var _executing: Gen3ScriptContext
var _field_arguments: Dictionary = {}
var _approached_slots: Array[int] = []
var _crossing: Array[Dictionary] = []
var _layout_id: int = 0 # `setmaplayoutindex`'s `gSaveBlock1Ptr->mapLayoutId`; zero keeps the header's.
var _sign_cancelable: bool = false # script.c's `sMsgBoxIsCancelable`.
var _sign_inhibit: int = 0 # `gWalkAwayFromSignInhibitTimer`.
var _walkaway_disabled: bool = false # script.c's `sMsgBoxWalkawayDisabled`.


func _init(player: Gen3PlayerAvatar) -> void:
	avatar = player
	objects = player.objects
	context = Gen3ScriptContext.new(objects.camera.data, objects.events)
	input = Gen3FieldInput.new(objects.events)
	services = Gen3ScriptServices.new(objects.camera.data, objects.events)
	services.gender = avatar.gender
	battle = Gen3TrainerBattle.new(objects.events.game)
	rematches = (Gen3VsSeeker if avatar.frlg else Gen3Rematches).new(objects.camera.data, objects.events)
	ringer = Gen3Ringer.new(objects.camera.data, objects.events, rematches)
	wild = Gen3WildEncounter.new(objects.camera.data, objects.events, input.engine)
	_bind_specials()
	trainers = Gen3TrainerSee.new(objects, avatar)
	warps.location = Gen3Warp.record(objects.camera.group, objects.camera.number, -1,
		avatar.object().current.x - Gen3MapGrid.MAP_OFFSET, avatar.object().current.y - Gen3MapGrid.MAP_OFFSET)


func start(at: int, selected: int = -1) -> void:
	selected_slot = selected
	_wait = ""
	_sign_cancelable = false # ScriptContext_SetupScript.
	_walkaway_disabled = false
	context.start(at)
	_foreground_active = true
	objects.events.controls_locked = true


func resume() -> void:
	context.resume()
	if context.state == Gen3ScriptContext.State.RUNNING:
		objects.events.controls_locked = true


func finish_message() -> void:
	message_running = false


func finish_wait() -> void: # Ends a `Gen3ScriptContext.HOST_WAITS` command once the screen's sound, fade, door or effect is over.
	if _wait == "host":
		_wait = "done"


func choose(value: int) -> void: # The player's answer to a `yesnobox` or `multichoice`: `VAR_RESULT`, 127 for B in a multichoice.
	objects.events.var_set(Gen3ScriptServices.VAR_RESULT, value)
	resume()


func finish_battle(outcome: int) -> Array[Dictionary]: # `CB2_EndTrainerBattle`, with a [enum Gen3TrainerBattle.Outcome]: a loss emits `white_out` and leaves the script stopped.
	_take_outcome(outcome)
	if battle_specials.style.is_empty() and battle_specials.tower.keeps_trainers(): # Whose scripts take a loss too.
		resume()
		return []
	if battle_specials.style.is_empty():
		rematches.fought(battle.opponent_a, selected_slot)
	if not (battle.finish(outcome, objects.events) if battle_specials.style.is_empty() else battle_specials.finish(outcome)):
		return [{"kind": "white_out"}]
	if battle_specials.style.is_empty() and battle.opponent_a != Gen3TrainerBattle.TRAINER_SECRET_BASE:
		rematches.register(battle.opponent_a)
		if battle.rematch():
			rematches.finished(battle.opponent_a)
	resume()
	return []


func _abandon() -> void: # The foreground script, where it stands.
	context.state = Gen3ScriptContext.State.STOPPED
	_foreground_active = false
	_movements.clear()


func finish_wild_battle(outcome: int) -> Array[Dictionary]: # CB2_EndWildBattle, or CB2_EndScriptedWildBattle for one a script goes on from; a lost or drawn battle emits `white_out`.
	_take_outcome(outcome)
	if not battle_specials.style.is_empty():
		if not battle_specials.finish(outcome):
			return [{"kind": "white_out"}]
		resume()
		return []
	wild.restart_immunity()
	_wild_battle_pending = false
	if _scent == Scent.BATTLE:
		_restore_scent_palettes()
	_abandon()
	if outcome in [Gen3TrainerBattle.Outcome.LOST, Gen3TrainerBattle.Outcome.DREW] and not objects.events.in_challenge():
		return [{"kind": "white_out"}]
	unfreeze_field()
	return []


func _take_outcome(outcome: int) -> void: # `ReturnFromBattleToOverworld`.
	objects.events.battle_outcome = outcome
	objects.events.var_set(Gen3ScriptServices.VAR_RESULT, outcome)


func try_frame_script() -> bool:
	if objects.events.controls_locked or context.state != Gen3ScriptContext.State.STOPPED:
		return false
	if not context.start_map_script(objects.camera.group, objects.camera.number, FRAME_TABLE):
		return false
	selected_slot = -1
	_wait = ""
	_foreground_active = true
	objects.events.controls_locked = true
	return true


func run_map_script(type: int) -> Array[Dictionary]: # script.c::RunScriptImmediately has a separate context and no frame tasks.
	if type == FRAME_TABLE:
		return []
	if type == Gen3FieldScreen.MAP_SCRIPT_ON_RESUME:
		objects.events.tower_clock = false
	_output = []
	var immediate := Gen3ScriptContext.new(objects.camera.data, objects.events)
	if not immediate.start_map_script(objects.camera.group, objects.camera.number, type):
		return []
	return _run_immediate(immediate)


func run_native(key: String) -> Array[Dictionary]: # RunScriptImmediately on one of the cartridge's own scripts.
	_output = []
	var immediate := Gen3ScriptContext.new(objects.camera.data, objects.events)
	immediate.start(objects.camera.data.world_native_script_offset(key))
	return _run_immediate(immediate)


func set_destination(target: Dictionary) -> void: # The next [method complete_warp] goes to [param target] on foot, as after a loss or a flight.
	warps.destination = target.duplicate()
	warp_pending = true
	_warp_reset_avatar = true
	_warp_keeps_people = false
	_warp_shows_pc = false


func _run_immediate(immediate: Gen3ScriptContext) -> Array[Dictionary]:
	_executing = immediate
	for iteration: int in 10000:
		_collect(immediate.tick(10000, false, _command))
		if immediate.state in [Gen3ScriptContext.State.STOPPED, Gen3ScriptContext.State.FAULT]:
			return _output
		if immediate.state == Gen3ScriptContext.State.WAITING: # ScriptContext_Stop only stops the global context.
			immediate.resume()
		elif immediate.state == Gen3ScriptContext.State.NATIVE_WAIT: # Nothing would ever finish it inside pret's loop.
			immediate.fail(immediate.offset, "immediate_script_wait")
			_collect([immediate.error])
			return _output
	immediate.fail(immediate.offset, "instruction_budget")
	_collect([immediate.error])
	return _output


func tick(pressed: int = PokeButton.NONE) -> Array[Dictionary]:
	_output = []
	_executing = context
	var native_complete: bool = _native_complete(pressed)
	if not warp_pending and not suspended: # Gen3Script.WARPS ends the cached graph; map loading replaces this context.
		_collect(context.tick(10000, native_complete, _command))
	if _foreground_active and context.state in [Gen3ScriptContext.State.STOPPED, Gen3ScriptContext.State.FAULT]:
		objects.events.controls_locked = warp_pending or _wild_battle_pending
		_foreground_active = false
		if _releases:
			_releases = false
			_release(false)
	_step_movements()
	_step_lock_task()
	return _output


func step(held: Array[int] = [], pressed: Array[int] = []) -> Array: # overworld.c::DoCB1_Overworld then OverworldBasic.
	if _wild_battle_pending:
		return []
	var requests: Array = []
	avatar.update_tile_state()
	requests.append_array(trainers.run_tasks())
	var held_keys: int = _keys(held)
	var new_keys: int = _keys(pressed)
	_cancel_signpost(held_keys, new_keys, requests)
	if not objects.events.controls_locked and not suspended:
		if _process_input(held_keys, new_keys, requests):
			requests.append({"kind": "input_taken"})
		else:
			requests.append_array(avatar.step(Gen3Bike.dpad_direction(held_keys), new_keys, held_keys))
	var button: int = PokeButton.A if PokeButton.A in pressed else (PokeButton.B if PokeButton.B in pressed else PokeButton.NONE)
	requests.append_array(tick(button))
	map_specials.pressed = new_keys
	requests.append_array(map_specials.step())
	requests.append_array(scene_specials.step())
	requests.append_array(secret_base.step())
	requests.append_array(battle_specials.tower.step())
	apprentice.speaking = message_running
	apprentice.pressed = button != PokeButton.NONE
	requests.append_array(apprentice.step())
	step_callback.step(requests)
	_step_fishing(new_keys, requests)
	if field_tasks.is_valid():
		requests = field_tasks.call(requests)
	_step_sweet_scent(requests)
	requests.append_array(avatar.step_movement_tasks())
	requests.append_array(objects.step_movements(avatar.flags & Gen3PlayerAvatar.Flag.DASH != 0,
		avatar.tile_state == Gen3PlayerAvatar.Tile.CENTER))
	var output: Array = []
	for request: Dictionary in requests:
		match String(request["kind"]):
			"script_enable": resume()
			"script": start(int(request["offset"]), selected_slot)
			"script_stop":
				context.state = Gen3ScriptContext.State.STOPPED
				_foreground_active = false
				unfreeze_field()
			"scene_warp": output.append_array(_warp_after_scene(request.get("mode", "warp")))
			"dive_warp": output.append_array(finish_dive())
			"dig_finished": output.append_array(_finish_dig())
			"teleport_finished": output.append_array(_finish_teleport())
			"sweet_scent_ready": _scent = Scent.READY
			"flash_ready": output.append_array(_finish_flash())
			_: output.append(request)
	return output


func _process_input(held: int, pressed: int, requests: Array) -> bool: # field_control_avatar.c::ProcessPlayerFieldInput.
	objects.events.var_set(VAR_LAST_TALKED, 0)
	selected_slot = -1
	objects.events.var_set(VAR_TEXT_COLOR, TEXT_COLOR_DEFAULT) # ResetFacingNpcOrSignpostVars.
	signpost = false
	if _try_trainers() or try_frame_script():
		return true
	var buttons: bool = avatar.accepts_field_buttons()
	if buttons and pressed & KEY_B and not avatar.frlg and _try_dive(true):
		return true
	var settled: bool = avatar.tile_state == Gen3PlayerAvatar.Tile.CENTER and not avatar.on_forced_tile()
	if settled and _process_settled(held, requests):
		return true
	var direction: int = Gen3Bike.dpad_direction(held)
	if direction != avatar.object().facing or not settled and avatar.tile_state != Gen3PlayerAvatar.Tile.NOT_MOVING:
		direction = 0
	if direction != 0 and (_try_arrow_warp(direction, requests) or _try_walk_into_sign(held, requests)):
		return true
	return _process_front_input(direction, pressed if buttons else 0, requests)


func _process_settled(held: int, requests: Array) -> bool: # The tookStep block and FireRed's first sign test.
	if avatar.running_state == Gen3PlayerAvatar.Running.MOVING and _on_step(requests):
		return true
	if _check_wild(requests):
		return true
	return Gen3Bike.dpad_direction(held) in [0, avatar.object().facing] and _try_walk_into_sign(held, requests)


func _process_front_input(direction: int, pressed: int, requests: Array) -> bool: # The cell ahead, then the menus.
	if pressed & KEY_A and interact(requests):
		return true
	if direction != 0 and _try_door_warp(direction, requests):
		return true
	if pressed & KEY_A and not avatar.frlg and _try_dive(false):
		return true
	return _try_menu_buttons(pressed, requests)


func _try_menu_buttons(pressed: int, requests: Array) -> bool:
	if pressed & KEY_START:
		requests.append({"kind": "start_menu"})
		objects.events.controls_locked = true
		return true
	return pressed & KEY_SELECT != 0 and _use_registered_item(requests)


func _use_registered_item(requests: Array) -> bool: # UseRegisteredKeyItemOnField; [method end_field_menu] returns the controls.
	var events: Gen3EventData = objects.events
	if events.hall != &"":
		return false
	if events.registered_item != 0:
		if events.bag.has(events.registered_item, 1):
			if use_fishing_rod(events.registered_item):
				return true
			events.controls_locked = true
			requests.append({"kind": "use_registered_item", "item": events.registered_item})
			return true
		events.registered_item = 0
	return _start_native("select_without_item")


func end_field_menu() -> void: # The START menu or a registered item has given the field back.
	objects.events.controls_locked = false


func freeze_for_menu() -> void: # ShowStartMenu's FreezeObjectEvents, PlayerFreeze and StopPlayerAvatar.
	objects.freeze_except_player()
	avatar.freeze_for_script()
	avatar.stop_for_script()


func unfreeze_field() -> void: # HideStartMenu's ScriptUnfreezeObjectEvents and UnlockPlayerFieldControls.
	_unfreeze_objects()
	end_field_menu()


func use_script(key: String, slot: int = 0) -> bool: # A field move's or key item's own script, for the Pokémon in party place [param slot].
	_field_arguments[0] = slot
	objects.events.var_set(Gen3ScriptServices.VAR_RESULT, slot)
	return _start_native(key)


func give_item(item: int, quantity: int) -> void: # `giveitem` with nobody speaking: the cartridge's own `Std_ObtainItem`.
	freeze_for_menu()
	objects.events.var_set(VAR_0X8000, item)
	objects.events.var_set(VAR_0X8001, quantity)
	start(objects.camera.data.world_standard_script_offset(0))
	_releases = true


func hidden_items() -> Array: # This map's, by their cells, and whether each is `taken`.
	return _hidden_rows().map(func(row: Dictionary) -> Dictionary:
		var flag: int = input.hidden_item_flag(row)
		return {"cell": Vector2i(int(row["x"]), int(row["y"])), "item": int(row["item"]), "quantity": maxi(int(row.get("quantity", 1)), 1), "flag": flag, "taken": objects.events.flag_get(flag)})


func _hidden_rows() -> Array:
	return objects.camera.data.world_map_events(objects.camera.group, objects.camera.number).get("backgrounds", []).filter(func(row: Dictionary) -> bool: return int(row["kind"]) in Gen3FieldInput.HIDDEN_ITEM_KINDS)


func take_hidden_item(cell: Vector2i) -> bool: # The item under [param cell], as if the player had pressed A before it.
	for row: Dictionary in _hidden_rows():
		if Vector2i(int(row["x"]), int(row["y"])) == cell:
			var script: int = _hidden_item_script(row.merged({"underfoot": false}, true), avatar.object().facing)
			if script >= 0:
				start(script)
			return script >= 0
	return false


func use_field_effect(effect: int, slot: int) -> Array[Dictionary]: # A field move the party menu starts without a script.
	_output = []
	_field_arguments[0] = slot
	objects.events.controls_locked = true
	_start_field_effect(effect)
	return _output


func use_flash(slot: int) -> bool:
	var mon: Array = _mon_at(slot)
	objects.events.controls_locked = true
	return avatar.use_field_move(Gen3PlayerAvatar.FIELD_MOVE_FLASH, mon[0], mon[1], mon[2])


func use_braille_puzzle(move: int, slot: int) -> bool:
	var mon: Array = _mon_at(slot)
	if not avatar.use_braille_puzzle(move, mon[0], mon[1], mon[2]):
		return false
	objects.events.controls_locked = true
	return true


func _finish_flash() -> Array[Dictionary]: # FldEff_UseFlash.
	objects.events.flag_set(Gen3FieldWindows.FLAG_FLASH[input.engine])
	_start_native("use_flash")
	return [{"kind": "sound", "name": "m_reflect"}]


func _berry_tree_ahead() -> int: # The faced tree's object slot, or -1.
	var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
	var slot: int = objects.at_position(player.current + Gen3FieldCamera.DIRECTIONS[player.facing], player.previous_elevation)
	return slot if slot >= 0 and objects.objects[slot].movement_type == MOVEMENT_TYPE_BERRY_TREE else -1


func water_tree() -> bool: # `TryToWaterBerryTree`.
	var slot: int = _berry_tree_ahead()
	return slot >= 0 and objects.events.berries.water(objects.objects[slot].trainer_range)


func show_watering() -> void:
	_start_native("water_berry_tree", _berry_tree_ahead())


func set_dive_warp() -> bool: # `TrySetDiveWarp`.
	var kind: int = _dive_kind()
	return kind != 0 and _set_dive_warp(kind)


func can_dig() -> bool:
	return _can_escape() and (_braille_dig_flag() != 0 or warps.has_escape_destination(objects.camera.data))


func _start_native(key: String, selected: int = -1) -> bool:
	var at: int = objects.camera.data.world_native_script_offset(key)
	if at < 0:
		return false
	start(at, selected)
	return true


func _on_step(requests: Array) -> bool: # The tookStep block and TryStartStepBasedScript.
	var events: Gen3EventData = objects.events
	events.increment_stat(Gen3FieldInput.GAME_STAT_STEPS)
	map_specials.count_step()
	if _try_coord_event(requests):
		return true
	var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
	var behavior: int = objects.camera.grid.behavior_at(player.current.x, player.current.y) & 0xFF
	if _try_warp(player.current, player.previous_elevation, input.warp_mode(behavior), behavior, requests):
		return true
	if not avatar.frlg and behavior == Gen3FieldInput.CRACKED_FLOOR_HOLE:
		return _start_native("fall_down_hole")
	if input.engine == &"emerald" and behavior == Gen3FieldInput.PYRAMID_WARP and battle_specials.tower.way_up() != "":
		return _start_native(battle_specials.tower.way_up())
	secret_base.walk(behavior, player.current)
	var forced: bool = avatar.flags & Gen3PlayerAvatar.Flag.FORCED_MOVE != 0
	input.walk_friendship(requests)
	if rematches.step(forced):
		return _start_native("vs_seeker_charged")
	var key: String = input.step_script(int(objects.camera.header.get("map_type", 0)), forced, requests)
	if key.is_empty() and (not forced or input.engine == &"ruby"):
		key = _brooding_script()
	if key.is_empty() and _is_rung(requests):
		return true
	if key.is_empty():
		key = input.repel_script(forced)
		if key != "" and _asks_for_repel(requests):
			return true
	return not key.is_empty() and _start_native(key)


func _asks_for_repel(requests: Array) -> bool: # [method Gen2ModHost.register_repel_renewal]'s offer, in place of the cartridge's line.
	var data: GameData = objects.camera.data
	var held: Dictionary = objects.events.bag.counts() if objects.events.bag != null else {}
	var repels: Dictionary = {}
	for item: int in held:
		if Gen3ItemUse.kind(data, item) == &"repel":
			repels[item] = int(data.item(item).get("hold_effect_parameter", 0))
	var offered: int = Gen2ModHost.instance().repel_renewal_item(held, repels)
	if offered == 0:
		return false
	freeze_for_menu()
	objects.events.controls_locked = true
	requests.append({"kind": "repel_renewal", "item": offered, "steps": repels[offered]})
	return true


func _is_rung(requests: Array) -> bool: # `StartMatchCall`; [method unfreeze_field] is its end.
	var caller: int = ringer.step(objects.camera.header)
	if caller == Gen3Rematches.NOBODY:
		return false
	freeze_for_menu()
	objects.events.controls_locked = true
	requests.append({"kind": "phone_call", "caller": caller})
	return true


func _brooding_script() -> String: # `ShouldEggHatch`, then the map's own step rules.
	var hatching: int = party_specials.daycare.step()
	if hatching < 0:
		return map_specials.walk()
	objects.events.var_set(VAR_0X8004, hatching)
	return "egg_hatch"


func _check_wild(requests: Array, sweet_scent: bool = false) -> bool:
	var at: Vector2i = avatar.object().current
	var camera: Gen3FieldCamera = objects.camera
	var map := Vector2i(camera.group, camera.number)
	var behavior: int = camera.grid.behavior_at(at.x, at.y) & 0xFF
	var attributes: int = camera.grid.attributes_at(at.x, at.y)
	var mon: Dictionary = wild.sweet_scent(map, behavior, attributes) if sweet_scent \
		else wild.check(map, behavior, attributes, avatar.flags)
	if wilds_in_sight.is_valid() and not sweet_scent and wild.hall.is_empty():
		var met: Dictionary = {} if wild.disabled else wilds_in_sight.call(at)
		if not met.is_empty() or not mon.has("roamer"): # Who still comes unseen.
			mon = met
	return _begin_wild_battle(mon, requests)


func meet(mon: Dictionary) -> Array: # A wild battle that no step brought on.
	var out: Array = []
	_begin_wild_battle(mon, out)
	return out


func _begin_wild_battle(mon: Dictionary, requests: Array) -> bool: # BattleSetup_StartWildBattle.
	if mon.is_empty():
		return false
	_wild_battle_pending = true
	freeze_for_menu()
	var events: Gen3EventData = objects.events
	events.controls_locked = true
	if not events.flag_get(input.flags["safari"]) and not mon.has("style"):
		events.increment_stat(GAME_STAT_TOTAL_BATTLES)
		events.increment_stat(GAME_STAT_WILD_BATTLES)
	mon["kind"] = "wild_battle"
	requests.append(mon)
	return true


func _try_dive(emerge: bool) -> bool: # TrySetupDiveEmergeScript and TrySetupDiveDownScript.
	if not objects.events.flag_get(input.flags["dive"]):
		return false
	var kind: int = _dive_kind()
	if kind != (Gen3FieldInput.CONNECTION_EMERGE if emerge else Gen3FieldInput.CONNECTION_DIVE) or not _set_dive_warp(kind):
		return false
	return _start_native("use_dive_underwater" if emerge else "use_dive")


func _dive_kind() -> int:
	var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
	return input.dive_kind(objects.camera.grid.behavior_at(player.current.x, player.current.y) & 0xFF,
		int(objects.camera.header.get("map_type", 0)))


func _set_dive_warp(kind: int) -> bool: # overworld.c::SetDiveWarp: a dive connection, else what ON_DIVE_WARP left.
	var at: Vector2i = avatar.object().current - Vector2i.ONE * Gen3MapGrid.MAP_OFFSET
	for row: Dictionary in objects.camera.header.get("connections", []):
		if int(row["direction"]) == kind:
			warps.destination = Gen3Warp.record(int(row["group"]), int(row["number"]), -1, at.x, at.y)
			return true
	run_map_script(MAP_SCRIPT_ON_DIVE_WARP)
	if warps.dive.is_empty():
		return false
	warps.destination = warps.dive.duplicate()
	return true


func finish_dive() -> Array[Dictionary]: # FLDEFF_USE_DIVE's end: dive_warp, then the fade the `warp` request names.
	_output = []
	var kind: int = _dive_kind()
	if kind != 0 and _set_dive_warp(kind):
		_begin_warp("dive", false)
	return _output


func use_dig(slot: int) -> bool:
	if not _can_use_menu_effect() or slot < 0 or slot >= objects.events.party.size():
		return false
	return _start_dig(_mon_at(slot))


func use_teleport(slot: int) -> bool:
	if not _can_use_menu_effect() or slot < 0 or slot >= objects.events.party.size():
		return false
	if int(objects.camera.header.get("map_type", 0)) not in Gen3FieldInput.OUTDOOR_SURFACE_MAP_TYPES:
		return false
	return _start_teleport(_mon_at(slot))


func use_escape_rope() -> Array[Dictionary]:
	if not _can_use_menu_effect() or not _can_escape() or not warps.has_escape_destination(objects.camera.data):
		return []
	if not objects.events.bag.remove(ITEM_ESCAPE_ROPE, 1):
		return []
	reset_travel()
	return _escape_warp()


func use_sweet_scent(slot: int) -> bool:
	if not _can_use_menu_effect() or slot < 0 or slot >= objects.events.party.size():
		return false
	freeze_for_menu()
	objects.events.controls_locked = true
	return avatar.callv("use_field_move", [Gen3PlayerAvatar.FLDEFF_SWEET_SCENT] + _mon_at(slot))


func use_fishing_rod(item: int) -> bool:
	if item < Gen3Fishing.ITEM_OLD_ROD or item >= Gen3Fishing.ITEM_OLD_ROD + Gen3Fishing.RODS.size():
		return false
	if not _can_use_menu_effect() or not objects.events.bag.has(item, 1):
		return false
	_fishing = Gen3Fishing.new(avatar, wild, item, services.placeholders())
	freeze_for_menu()
	objects.events.controls_locked = true
	return true


func _step_fishing(pressed: int, requests: Array) -> void:
	if _fishing == null:
		return
	var request: Dictionary = _fishing.step(pressed & KEY_A != 0, message_running)
	match request.get("kind", ""):
		"message":
			message_visible = true
			message_running = request["mode"] != "messageinstant"
		"close_message":
			message_visible = false
	if not request.is_empty():
		requests.append(request)
	if _fishing.phase != Gen3Fishing.Phase.DONE:
		return
	var camera: Gen3FieldCamera = objects.camera
	var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
	var water: Vector2i = player.current + Gen3FieldCamera.DIRECTIONS[player.facing]
	var mon: Dictionary = wild.fishing(Vector2i(camera.group, camera.number), _fishing.rod, camera.grid, water) if _fishing.landed else {}
	_fishing = null
	if _begin_wild_battle(mon, requests):
		objects.events.increment_stat(GAME_STAT_FISHING_ENCOUNTERS)
	else:
		unfreeze_field()


func _can_use_menu_effect() -> bool:
	return context.state in [Gen3ScriptContext.State.STOPPED, Gen3ScriptContext.State.FAULT] \
		and not warp_pending and not _wild_battle_pending and avatar.task == Gen3PlayerAvatar.Task.NONE \
		and _scent == Scent.NONE and _fishing == null


func _step_sweet_scent(requests: Array) -> void: # fldeff_sweetscent.c::TrySweetScentEncounter waits 65 task calls after the red fade.
	if _scent == Scent.NONE:
		return
	var palette: Gen3Palette = objects.sprites.palette
	var weather: Gen3FieldWeather = objects.sprites.weather
	if palette.fade_active or (weather != null and not weather.is_not_fading_in()):
		return
	var mask: int = Gen3Palette.ALL ^ (1 << (avatar.object().palette_num + 16))
	match _scent:
		Scent.READY:
			_scent_faded = palette.faded.duplicate()
			if input.engine != &"ruby":
				_scent_unfaded = palette.unfaded
				palette.unfaded = palette.faded.duplicate()
				if weather != null:
					weather.set_screen_fade_out()
			palette.begin_fade(mask, 4, 0, 8, 31)
			requests.append({"kind": "sound", "name": "m_sweet_scent"})
			_scent_frames = 65
			_scent = Scent.HOLD
		Scent.HOLD:
			_scent_frames -= 1
			if _scent_frames == 0:
				if _check_wild(requests, true):
					_scent = Scent.BATTLE
				else:
					palette.begin_fade(mask, 4, 8, 0, 31)
					_scent = Scent.RESTORE
		Scent.RESTORE:
			_restore_scent_palettes()
			if not _start_native("sweet_scent_failed"):
				unfreeze_field()


func _restore_scent_palettes() -> void:
	var palette: Gen3Palette = objects.sprites.palette
	palette.faded = _scent_faded
	if not _scent_unfaded.is_empty():
		palette.unfaded = _scent_unfaded
		if objects.sprites.weather != null:
			objects.sprites.weather.set_pal_state_idle()
	_scent_faded = PackedByteArray()
	_scent_unfaded = PackedByteArray()
	_scent = Scent.NONE


func _can_escape() -> bool:
	return not warp_pending and avatar.task == Gen3PlayerAvatar.Task.NONE \
		and Gen3Warp.allows_escape(objects.events.game, objects.camera.header)


func _braille_dig_flag() -> int: # ShouldDoBrailleDigEffect uses layout cells.
	if not BRAILLE_DIG_FLAGS.has(input.engine):
		return 0
	var camera: Gen3FieldCamera = objects.camera
	var cell: Vector2i = avatar.object().current - Vector2i.ONE * Gen3MapGrid.MAP_OFFSET
	var flag: int = BRAILLE_DIG_FLAGS[input.engine]
	if Vector2i(camera.group, camera.number) == SEALED_CHAMBER_OUTER_ROOM \
			and cell.y == 3 and cell.x >= 9 and cell.x <= 11 and not objects.events.flag_get(flag):
		return flag
	return 0


func _start_dig(mon: Array) -> bool:
	if not _can_escape() or (_braille_dig_flag() == 0 and not warps.has_escape_destination(objects.camera.data)):
		return false
	reset_travel()
	objects.events.controls_locked = true
	return avatar.use_field_move(Gen3PlayerAvatar.FLDEFF_USE_DIG, mon[0], mon[1], mon[2])


func _finish_dig() -> Array[Dictionary]:
	var flag: int = _braille_dig_flag()
	if flag == 0:
		return _escape_warp()
	for index: int in DIG_PASSAGE.size():
		objects.camera.grid.set_metatile_id(9 + Gen3MapGrid.MAP_OFFSET + index % 3,
			1 + Gen3MapGrid.MAP_OFFSET + index / 3, DIG_PASSAGE[index])
	objects.events.flag_set(flag)
	unfreeze_field()
	return [{"kind": "sound", "name": "bang"}]


func _start_teleport(mon: Array) -> bool:
	var destination: Dictionary = objects.events.last_heal_location
	if warp_pending or avatar.task != Gen3PlayerAvatar.Task.NONE or destination.is_empty() \
			or objects.camera.data.world_map_header(destination["group"], destination["number"]).is_empty():
		return false
	reset_travel()
	_reset_briney()
	freeze_for_menu()
	objects.events.controls_locked = true
	return avatar.use_field_move(Gen3PlayerAvatar.FLDEFF_USE_TELEPORT, mon[0], mon[1], mon[2])


func _finish_teleport() -> Array[Dictionary]:
	_output = []
	warps.destination = objects.events.last_heal_location.duplicate()
	_begin_warp(Gen3Warp.TELEPORT_MOVE, true)
	return _output


func _reset_briney() -> void: # EventScript_ResetMrBriney shares the same flags in Ruby and Emerald.
	var events: Gen3EventData = objects.events
	var berth: int = events.var_get(VAR_BRINEY_LOCATION)
	if avatar.frlg or berth < 1 or berth >= BRINEY_VISIBLE_FLAGS.size():
		return
	if berth != 1:
		events.flag_set(0x2E2)
	for location: int in range(1, BRINEY_VISIBLE_FLAGS.size()):
		for flag: int in BRINEY_VISIBLE_FLAGS[location]:
			if location == berth:
				events.flag_clear(flag)
			else:
				events.flag_set(flag)


func reset_travel(lost: bool = false) -> void: # `Overworld_ResetStateAfterFly` and its kin; [param lost] is `Overworld_ResetStateAfterWhiteOut`.
	for flag: int in WARP_RESET_FLAGS[input.engine]:
		objects.events.flag_clear(flag)
	if avatar.frlg:
		for variable: int in [0x405E, 0x406E] if lost else [0x404D, 0x405E, 0x406E]:
			objects.events.var_set(variable, 0)
	elif lost and input.engine == &"emerald" and objects.events.var_get(VAR_END_WEATHER) == 1:
		objects.events.var_set(VAR_END_WEATHER, 0)
		objects.events.var_set(VAR_WEATHER_LOCATION, 0)


func _warp_after_scene(mode: String) -> Array[Dictionary]:
	_output = []
	_begin_warp(mode, true)
	return _output


func _escape_warp() -> Array[Dictionary]:
	_output = []
	warps.destination = warps.escape.duplicate()
	_begin_warp(Gen3Warp.ESCAPE, true)
	return _output


func _try_trainers() -> bool: # trainer_see.c::CheckForTrainersWantingBattle and its ConfigureAndSetUp callers.
	if not trainers.check_trainers(services.usable_mons() >= 2, func(slot: int) -> bool: return battle_specials.tower.has_fought(objects.objects[slot].local_id)):
		return false
	var data: GameData = objects.camera.data
	battle.reset_opponents()
	for index: int in trainers.approaching.size():
		trainers.approaching_id = index
		var row: Dictionary = data.world_script_instruction(int(trainers.approaching[index]["script_offset"]))
		if row.is_empty() or row["command"] != "trainerbattle":
			continue
		_select_trainer(int(trainers.approaching[index]["slot"]))
		battle.configure(row["operands"], int(row["next_offset"]), index)
	trainers.approaching_id = 0
	start(data.world_native_script_offset("trainer_approach"), selected_slot)
	return true


func _select_trainer(slot: int) -> void:
	selected_slot = slot
	objects.events.var_set(VAR_LAST_TALKED, objects.objects[slot].local_id)


func _front_elevation() -> int:
	var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
	return player.previous_elevation if objects.camera.grid.elevation_at(player.current.x, player.current.y) != 0 else 0


func _try_arrow_warp(direction: int, requests: Array) -> bool: # TryArrowWarp and FireRed's directional stairs.
	var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
	var behavior: int = objects.camera.grid.behavior_at(player.current.x, player.current.y) & 0xFF
	if behavior in input.arrow_warps(direction):
		return _try_warp(player.current, player.previous_elevation, "warp", behavior, requests)
	if not avatar.frlg or behavior not in Gen3PlayerAvatar.FRLG_STAIR_WARPS.get(direction, []):
		return false
	var biking: bool = avatar.flags & (Gen3PlayerAvatar.Flag.MACH_BIKE | Gen3PlayerAvatar.Flag.ACRO_BIKE) != 0
	if not _try_warp(player.current, player.previous_elevation, "stairs", behavior, requests):
		return false
	if biking:
		avatar.transition(Gen3PlayerAvatar.Flag.ON_FOOT)
	requests.back()["delay"] = 12 if biking else 0
	return true


func _try_door_warp(direction: int, requests: Array) -> bool: # TryDoorWarp.
	if direction != Gen3ObjectEvents.Direction.NORTH:
		return false
	var at: Vector2i = avatar.object().current + Gen3FieldCamera.DIRECTIONS[direction]
	var behavior: int = objects.camera.grid.behavior_at(at.x, at.y) & 0xFF
	if not avatar.frlg and behavior in Gen3SecretBase.OPEN_SPOTS:
		Gen3SecretPower.set_current_base(objects.camera, objects.events, at)
		return _start_native("secret_base_enter")
	return behavior == Gen3PlayerAvatar.MB_WARP_DOOR and _try_warp(at, _front_elevation(), "door", behavior, requests)


func _try_warp(at: Vector2i, elevation: int, mode: String, behavior: int, requests: Array) -> bool: # SetupWarp, then the `Do*Warp` that [param mode] names or a `script:`.
	if mode.is_empty():
		return false
	var id: int = _warp_event_at(at, elevation)
	if id < 0 or not warps.from_event(objects.camera.data, objects.camera.group, objects.camera.number, id,
			at - Vector2i.ONE * Gen3MapGrid.MAP_OFFSET, avatar.object().facing):
		return false
	if mode.begins_with("script:"):
		return _start_native(mode.trim_prefix("script:"))
	_output = []
	_begin_warp(mode, false, behavior)
	requests.append_array(_output)
	return true


func _warp_event_at(at: Vector2i, elevation: int) -> int: # GetWarpEventAtPosition.
	var rows: Array = objects.camera.data.world_map_events(objects.camera.group, objects.camera.number).get("warps", [])
	for index: int in rows.size():
		var row: Dictionary = rows[index]
		if Vector2i(int(row["x"]), int(row["y"])) + Vector2i.ONE * Gen3MapGrid.MAP_OFFSET == at and int(row["elevation"]) in [0, elevation]:
			return index
	return -1


func _events_at(kind: String, at: Vector2i, elevation: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for row: Dictionary in objects.camera.data.world_map_events(objects.camera.group, objects.camera.number).get(kind, []):
		if Vector2i(int(row["x"]), int(row["y"])) + Vector2i.ONE * Gen3MapGrid.MAP_OFFSET == at and int(row["elevation"]) in [0, elevation]:
			found.append(row)
	return found


func _try_coord_event(requests: Array) -> bool: # field_control_avatar.c::TryRunCoordEventScript; immediate rows continue the search.
	var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
	for row: Dictionary in _events_at("coords", player.current, player.previous_elevation):
		var at: int = int(row["script_offset"])
		var trigger: int = int(row["variable"])
		if at == 0:
			var weather: Dictionary = {1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 6, 7: 9, 8: 7, 9: 8, 10: 11, 11: 12, 20: 20, 21: 21}
			if weather.has(trigger) and objects.sprites.weather != null:
				objects.sprites.weather.set_weather(weather[trigger])
			elif weather.has(trigger):
				requests.append({"kind": "weather", "weather": weather[trigger]})
		elif trigger == 0:
			_output = []
			var immediate := Gen3ScriptContext.new(objects.camera.data, objects.events)
			immediate.start(at)
			requests.append_array(_run_immediate(immediate))
		elif objects.events.var_get(trigger) == (int(row["value"]) & 0xFF):
			start(at)
			return true
	return false


func interact(requests: Array = []) -> bool: # TryStartInteractionScript, each source tried in GetInteractionScript's order.
	var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
	var direction: int = player.facing
	if objects.events.controls_locked or direction < 1 or direction > 4:
		return false
	var front: Vector2i = player.current + Gen3FieldCamera.DIRECTIONS[direction]
	var elevation: int = _front_elevation()
	var behavior: int = objects.camera.grid.behavior_at(front.x, front.y) & 0xFF
	var slot: int = _interacted_slot(front, direction, elevation, behavior)
	var at: int = _object_script(slot, direction) if slot >= 0 else -1
	if at < 0:
		slot = -1
		at = _background_script(front, direction, elevation)
	var key: String = ""
	if at < 0:
		key = input.metatile_script(behavior, direction, objects.camera.grid.elevation_at(front.x, front.y) == elevation)
		key = _water_script(behavior) if key.is_empty() else key
		at = objects.camera.data.world_native_script_offset(key) if not key.is_empty() else -1
	if at < 0:
		return bystanders.is_valid() and bystanders.call(front, direction)
	if not _interaction_is_silent(at, key):
		requests.append({"kind": "sound", "name": "select"})
	if avatar.frlg and slot < 0 and (behavior == Gen3FieldInput.FRLG_SIGNPOST or not input.sign_script(behavior, direction).is_empty()):
		signpost = true
	start(at, slot)
	return true


func _interaction_is_silent(at: int, key: String) -> bool:
	if input.silent_script(key):
		return true
	var data: GameData = objects.camera.data
	return at in [data.world_native_script_offset("brendan_pc"), data.world_native_script_offset("may_pc")]


func _background_script(at: Vector2i, direction: int, elevation: int) -> int: # GetInteractedBackgroundEventScript; negative finds nothing.
	var rows: Array[Dictionary] = _events_at("backgrounds", at, elevation)
	if rows.is_empty():
		return -1
	var row: Dictionary = rows[0] # GetBackgroundEventAtPosition selects the first row, even when its facing check fails.
	var kind: int = int(row["kind"])
	if kind in Gen3FieldInput.HIDDEN_ITEM_KINDS:
		return _hidden_item_script(row, direction)
	if kind == Gen3SecretPower.BG_EVENT_SECRET_BASE and not avatar.frlg:
		return Gen3SecretBase.spot_script(objects.camera, objects.events, int(row["secret_base_id"])) if direction == Gen3ObjectEvents.Direction.NORTH else -1
	if kind >= 1 and kind <= 4 and direction != [0, 2, 1, 4, 3][kind]:
		return -1
	var script: int = int(row.get("script_offset", 0))
	if avatar.frlg:
		objects.events.var_set(VAR_FACING, direction)
	return script if script > 0 else objects.camera.data.world_native_script_offset("test_signpost")


func _hidden_item_script(row: Dictionary, direction: int) -> int:
	var events: Gen3EventData = objects.events
	if bool(row.get("underfoot", false)):
		return -1
	var flag: int = input.hidden_item_flag(row)
	events.var_set(VAR_0X8004, flag)
	events.var_set(VAR_0X8005, int(row["item"]))
	if avatar.frlg:
		events.var_set(VAR_0X8006, int(row["quantity"]))
		events.var_set(VAR_FACING, direction)
	return -1 if events.flag_get(flag) else objects.camera.data.world_native_script_offset("hidden_item")


func _water_script(behavior: int) -> String: # GetInteractedWaterScript.
	var surfing: bool = avatar.flags & Gen3PlayerAvatar.Flag.SURFING != 0
	var has_surf: bool = not surfing and Gen3FieldMoves.doer(objects.camera.data, objects.events, Gen3FieldInput.MOVE_SURF) >= 0
	var events: Gen3EventData = objects.events
	if avatar.frlg and behavior == Gen3FieldInput.FAST_WATER_BEHAVIOR and has_surf:
		return "current_too_fast"
	if has_surf and events.flag_get(input.flags["surf"]) and avatar.facing_fishable_water():
		return "use_surf"
	if behavior != Gen3FieldInput.WATERFALL_BEHAVIOR:
		return ""
	var north: bool = avatar.object().movement_direction == Gen3ObjectEvents.Direction.NORTH
	return "use_waterfall" if surfing and north and events.flag_get(input.flags["waterfall"]) else "cannot_use_waterfall"


func _try_walk_into_sign(held: int, requests: Array) -> bool: # TrySetUpWalkIntoSignpostScript, FireRed's; left and right never read a sign.
	var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
	var direction: int = player.facing
	if not avatar.frlg or held & (KEY_LEFT | KEY_RIGHT) or direction not in [Gen3ObjectEvents.Direction.NORTH, Gen3ObjectEvents.Direction.SOUTH]:
		return false
	var front: Vector2i = player.current + Gen3FieldCamera.DIRECTIONS[direction]
	var behavior: int = objects.camera.grid.behavior_at(front.x, front.y) & 0xFF
	var data: GameData = objects.camera.data
	var key: String = input.sign_script(behavior, direction)
	var at: int = data.world_native_script_offset(key) if not key.is_empty() else -1
	if at < 0 and behavior == Gen3FieldInput.FRLG_SIGNPOST:
		var rows: Array[Dictionary] = _events_at("backgrounds", front, _front_elevation())
		if not rows.is_empty():
			var script: int = int(rows[0].get("script_offset", 0))
			at = script if script > 0 else data.world_native_script_offset("test_signpost")
	if at < 0:
		return false
	objects.events.var_set(VAR_FACING, direction)
	start(at)
	_sign_inhibit = Gen3FieldInput.SIGN_INHIBIT_FRAMES
	_sign_cancelable = true
	signpost = true
	return true


func _cancel_signpost(held: int, pressed: int, requests: Array) -> void: # FieldInput_HandleCancelSignpost.
	if context.state == Gen3ScriptContext.State.STOPPED:
		return
	if _sign_inhibit > 0:
		_sign_inhibit -= 1
		return
	if not _sign_cancelable:
		return
	var direction: int = Gen3Bike.dpad_direction(held)
	var turned: bool = direction != 0 and direction != avatar.object().facing
	if turned and _walkaway_disabled or not turned and pressed & KEY_START == 0:
		return
	_start_native("cancel_message_box")
	if not turned:
		requests.append({"kind": "start_menu"})


func _interacted_slot(at: Vector2i, direction: int, elevation: int, behavior: int) -> int: # GetInteractedObjectEventScript, including a counter's second cell.
	var slot: int = objects.at_position(at, elevation)
	if slot >= 0 and not objects.objects[slot].is_player:
		return slot
	if behavior != Gen3FieldInput.COUNTER_BEHAVIOR:
		return -1
	at += Gen3FieldCamera.DIRECTIONS[direction]
	slot = objects.at_position(at, elevation)
	return -1 if slot < 0 or objects.objects[slot].is_player else slot


func _object_script(slot: int, direction: int) -> int:
	var object: Gen3ObjectEvents.ObjectEvent = objects.objects[slot]
	objects.events.var_set(VAR_LAST_TALKED, object.local_id)
	objects.events.var_set(VAR_FACING, direction)
	var at: int = int(objects.template_by_id(object.local_id, object.map_number, object.map_group).get("script_offset", 0))
	return at if at > 0 else -1


static func _keys(buttons: Array[int]) -> int:
	var keys: int = 0
	for button: int in buttons:
		if button >= 0 and button < KEY_BITS.size():
			keys |= KEY_BITS[button]
	return keys


func _collect(events: Array[Dictionary]) -> void:
	for event: Dictionary in events:
		if event["type"] != "script_command":
			var request: Dictionary = event.duplicate(true)
			request["kind"] = request["type"]
			request.erase("type")
			_output.append(request)


func _command(event: Dictionary) -> void:
	var command: String = event["command"]
	if _executing != context and command in Gen3ScriptContext.WARP_COMMANDS: # Its field callback stands in for the one that would go on with a script a battle or a page held. Only `waitstate` and `end` follow it, and no row holds them.
		_abandon()
		_executing.state = Gen3ScriptContext.State.STOPPED
	elif _executing != context and (command in Gen3ScriptContext.NATIVE_COMMANDS or command in Gen3ScriptContext.HOST_WAITS or command in Gen3ScriptContext.STOPPING_COMMANDS):
		_executing.fail(int(event["offset"]), "immediate_script_wait", event)
		return
	if _route(command, event):
		return
	var operands: Array = event["operands"]
	match command:
		"message", "messageautoscroll", "messageinstant", "pokenavcall":
			_show_message(event)
		"closemessage": _close_message()
		"waitmessage", "waitbuttonpress": _wait = command
		"lock", "lockall", "lockfortrainer": _lock(command != "lockall")
		"release", "releaseall": _release(command == "release")
		"faceplayer": _face_player()
		"turnobject":
			var target: Gen3ObjectEvents.ObjectEvent = _movement_object(objects.events.var_get(int(operands[0])) & 0xFF, Vector2i(objects.camera.group, objects.camera.number))
			if target != null:
				Gen3ObjectEvents.turn(target, int(operands[1]))
		"applymovement", "applymovementat", "applymovement_at":
			var map: Vector2i = _command_map(operands, 2)
			_moving_id = objects.events.var_get(int(operands[0])) & 0xFF
			_start_movement(_moving_id, map, int(operands[1]), event)
		"waitmovement", "waitmovementat", "waitmovement_at":
			var local_id: int = objects.events.var_get(int(operands[0])) & 0xFF
			if local_id != 0:
				_moving_id = local_id
			_wait_map = _command_map(operands, 1)
			_wait = "movement"


func _face_player() -> void:
	if _selected() != null:
		objects.set_held_movement(_selected(), avatar.action(&"face", Gen3ObjectEvents.OPPOSITE[avatar.object().facing]))


func _route(command: String, event: Dictionary) -> bool:
	if command in Gen3ScriptContext.WARP_COMMANDS or command.begins_with("set") and command.ends_with("warp"):
		_warp_command(event)
	elif command in Gen3ScriptContext.OBJECT_COMMANDS:
		_object_command(command, event["operands"])
	elif HANDLERS.has(command):
		call(HANDLERS[command], event)
	elif command in Gen3ScriptServices.COMMANDS:
		if not services.run(command, event["operands"], _executing):
			_executing.fail(int(event["offset"]), "unsupported_command", event)
	elif command in Gen3ScriptContext.PRESENTATION or command in Gen3ScriptContext.HOST_WAITS \
			or command in Gen3ScriptContext.STOPPING_COMMANDS:
		_present(event)
	else:
		return false
	return true


func _present(event: Dictionary) -> void:
	var command: String = event["command"]
	var operands: Array = event["operands"].duplicate()
	var through_vars: Array = Gen3ScriptContext.PRESENTATION.get(command, Gen3ScriptContext.HOST_WAITS.get(command, []))
	for index: int in through_vars:
		operands[index] = objects.events.var_get(int(operands[index]))
	if command == "setmaplayoutindex":
		_layout_id = int(operands[0])
		return
	if command == "textcolor":
		objects.events.var_set(VAR_TEXT_COLOR + 1, objects.events.var_get(VAR_TEXT_COLOR))
		objects.events.var_set(VAR_TEXT_COLOR, int(operands[0]))
		return
	if command in ["signmsg", "normalmsg"]:
		signpost = command == "signmsg"
		return
	if command in ["setweather", "resetweather", "doweather"] and _weather_command(command, operands):
		return
	if command == "savebgm" or command == "playbgm" and int(operands[1]) == 1:
		objects.events.saved_music = int(operands[0])
	if command in SPECIES_COMMANDS:
		operands[0] = objects.camera.data.gen3_species_number(int(operands[0]))
	if command in Gen3ScriptContext.HOST_WAITS:
		_wait = "host"
	if command != "savebgm":
		_output.append({"kind": command, "operands": operands})


func _weather_command(command: String, operands: Array) -> bool: # False without a field weather, leaving it to the caller.
	var weather: Gen3FieldWeather = objects.sprites.weather
	if weather == null:
		return false
	match command:
		"setweather": weather.set_saved(int(operands[0]))
		"resetweather": weather.set_saved_from_header(objects.camera.header)
		"doweather": weather.do_current()
	return true


func _menu_command(event: Dictionary) -> void:
	var command: String = event["command"]
	var operands: Array = event["operands"]
	var request: Dictionary = {"kind": "menu", "left": int(operands[0]), "top": int(operands[1])}
	objects.events.var_set(Gen3ScriptServices.VAR_RESULT, 0xFF)
	if command == "yesnobox":
		request["choices"] = ["YES", "NO"]
		request["yes_no"] = true
	else:
		request["choices"] = objects.camera.data.world_multichoice(int(operands[2]))
		request["default"] = int(operands[3]) if command == "multichoicedefault" else 0
		request["columns"] = int(operands[3]) if command == "multichoicegrid" else 1
		request["ignore_b"] = int(operands.back()) & 1 != 0 # FRLG's bit 1 only lets a quest log show the menu.
	_output.append(request)


func _mart_command(event: Dictionary) -> void:
	var command: String = event["command"]
	var at: int = Gen3Layout.rom_offset(int(event["operands"][0]))
	var row: Dictionary = objects.camera.data.gen3_mart(at) if command == "pokemart" else objects.camera.data.world_script_data("decoration_marts", at)
	if row.is_empty():
		_executing.fail(int(event["offset"]), "missing_mart", event)
		return
	_output.append({"kind": "mart", "mode": command, "items": row["entries"]})


func _braille_command(event: Dictionary) -> void:
	var row: Dictionary = objects.camera.data.world_script_data("braille", Gen3Layout.rom_offset(int(event["operands"][0])))
	if row.is_empty():
		_executing.fail(int(event["offset"]), "missing_text", event)
		return
	_output.append({"kind": "braillemessage", "bytes": PackedByteArray(row["bytes"])})


func _field_effect_command(event: Dictionary) -> void:
	var operands: Array = event["operands"]
	if event["command"] == "setfieldeffectargument":
		var value: int = objects.events.var_get(int(operands[1]))
		_field_arguments[int(operands[0])] = (value ^ 0x8000) - 0x8000 # gFieldEffectArguments holds (s16)VarGet.
		return
	_start_field_effect(objects.events.var_get(int(operands[0])))


func _start_field_effect(effect: int) -> void: # FieldEffectStart for what scripts run; `dofieldeffect` leaves what has no model.
	match effect:
		Gen3PlayerAvatar.FLDEFF_USE_DIG: _start_dig(_field_mon())
		Gen3PlayerAvatar.FLDEFF_USE_TELEPORT: _start_teleport(_field_mon())
		Gen3PlayerAvatar.FLDEFF_USE_SURF: _output.append_array(avatar.callv("use_surf", _field_mon()))
		Gen3PlayerAvatar.FLDEFF_USE_WATERFALL: avatar.callv("use_waterfall", _field_mon())
		Gen3PlayerAvatar.FLDEFF_USE_STRENGTH: # The script has no command of its own for the name it goes on to say.
			services.strings[0] = String(objects.events.party[int(_field_arguments.get(0, 0))]["nickname"])
			avatar.callv("use_field_move", [effect] + _field_mon())
		Gen3PlayerAvatar.FLDEFF_USE_DIVE: avatar.callv("use_dive", _field_mon())
		Gen3Fly.FLDEFF_NPCFLY_OUT: _output.append_array(objects.fly.npc_fly_out())
		Gen3HealMachine.FLDEFF_POKECENTER_HEAL, Gen3HealMachine.FLDEFF_HALL_OF_FAME_RECORD: objects.heal_machine.start(effect)
		Gen3ObjectEvents.FLDEFF_SPARKLE:
			objects.start_sparkle(Vector2i(int(_field_arguments.get(0, 0)), int(_field_arguments.get(1, 0))),
				int(_field_arguments.get(2, 0)), _output)
		_:
			if not (_start_frlg_effect(effect) if avatar.frlg else secret_base.start_effect(effect)) \
					and not avatar.callv("use_field_move", [effect] + _field_mon()):
				_output.append({"kind": "dofieldeffect", "effect": effect, "arguments": _field_arguments.duplicate()})


func _start_frlg_effect(effect: int) -> bool:
	match effect:
		FLDEFF_SMILEY_FACE_ICON: # SetIconSpriteData's lookup always finds the player, the only caller.
			objects.start_effect_sprite(avatar.object(), avatar.object_id, effect, Gen3ObjectEvents.ICON_PASSES, true, _output)
		FLDEFF_PHOTO_FLASH:
			var palette: Gen3Palette = objects.sprites.palette
			palette.blend(0, Gen3Palette.COLORS, 16, COLOR_WHITE)
			palette.begin_fade(Gen3Palette.ALL, -1, 15, 0, COLOR_WHITE)
		_:
			return false
	return true


func _field_mon() -> Array: # gPlayerParty[gFieldEffectArguments[0]]'s species, personality and OT id.
	return _mon_at(int(_field_arguments.get(0, 0)))


func _mon_at(slot: int) -> Array:
	var party: Array[Dictionary] = objects.events.party
	if slot < 0 or slot >= party.size():
		return [0, 0, 0]
	return [int(party[slot]["species"]), int(party[slot].get("personality", 0)), int(party[slot].get("ot_id", 0))]


func _trainer_command(event: Dictionary) -> void:
	match String(event["command"]):
		"trainerbattle": _configure_battle(event)
		"selectapproachingtrainer":
			selected_slot = int(trainers.approaching[trainers.approaching_id]["slot"])
		"dotrainerbattle", "trainerbattlebegin":
			_approached_slots.assign(trainers.approaching.map(func(row: Dictionary) -> int: return int(row["slot"])))
			_output.append(battle.begin(trainers.approaching.size()).merged(_facility_fight()))
			trainers.approaching.clear() # gNoOfApproachingTrainers ends here, unlike gTrainerApproachedPlayer.
		"gotopostbattlescript": _executing.offset = battle.end_script
		"gotobeatenscript":
			var script: int = battle.beaten_script()
			if script < 0:
				_release(false)
			_executing.offset = script


func _facility_fight() -> Dictionary: # Its trainers count as beaten from the start, whoever wins.
	var facility: Gen3Facility = battle_specials.tower
	if not facility.keeps_trainers():
		return {}
	var pair: bool = trainers.approaching.size() == 2
	var foe: Dictionary = facility.fight(pair)
	facility.beaten(battle.opponent_a, _selected())
	if pair:
		facility.beaten(battle.opponent_b, objects.objects[int(trainers.approaching[1]["slot"])])
	return {"opponent": foe}


func _configure_battle(event: Dictionary) -> void:
	var at: int = _executing.offset
	if not battle.configure(event["operands"], at, trainers.approaching_id):
		_executing.fail(int(event["offset"]), "unsupported_command", event)
		return
	if battle.rematch():
		battle.opponent_a = rematches.opponent(battle.opponent_a)
	if battle.sets_map_vars(trainers.approaching_id) and battle.local_id != 0:
		objects.events.var_set(VAR_LAST_TALKED, battle.local_id)
		var object: Gen3ObjectEvents.ObjectEvent = objects.by_identity(battle.local_id, objects.camera.number, objects.camera.group)
		selected_slot = objects.objects.find(object)
	if battle.mode in [Gen3TrainerBattle.Mode.SET_TRAINER_A, Gen3TrainerBattle.Mode.SET_TRAINER_B]:
		_executing.offset = -1
		return
	var frlg: bool = objects.events.game in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN]
	_executing.offset = objects.camera.data.world_trainer_battle_script(Gen3Script.trainer_script_index(battle.mode, frlg))


func _special_command(event: Dictionary) -> void:
	var operands: Array = event["operands"]
	var name: String = Gen3SpecialNames.of(input.engine, int(operands.back()))
	if name.is_empty():
		_executing.fail(int(event["offset"]), "unsupported_special", event)
		return
	var value: int = _run_special(name)
	if event["command"] == "specialvar":
		objects.events.var_set(int(operands[0]), value)


func _run_special(name: String) -> int: # Its return value, which `specialvar` stores.
	if name in SILENT_SPECIALS:
		_step_over_wait()
		return 0
	for group: Gen3Specials in specials:
		if group.rows().has(name):
			var value: int = group.run(name)
			_output.append_array(group.requests)
			if group.requests.any(func(row: Dictionary) -> bool: return row["kind"] == "message"): # Which a `waitmessage` outlasts as it does the script's own.
				message_visible = true
				message_running = true
			if not group.waits: # The script runs on beside one that does, up to its own `waitstate`.
				_step_over_wait()
			elif group.stops:
				_hold_script()
			return value
	return _special(name)


func _hold_script() -> void: # Until `resume()`; a following `waitstate` does it by itself.
	if objects.camera.data.world_script_instruction(_executing.offset).get("command", "") != "waitstate":
		_executing.state = Gen3ScriptContext.State.WAITING


func _bind_specials() -> void: # The groups hold the current map's avatar.
	objects.events.help_context = 0
	party_specials = Gen3PartySpecials.new(services, avatar)
	var timed: Gen3MapSpecials = Gen3MapSpecials.new(services, avatar)
	timed.warps = warps
	map_specials = timed
	battle_specials = Gen3BattleSpecials.new(services, avatar)
	battle_specials.battle = battle
	rematches.bind(avatar)
	scene_specials = Gen3SceneSpecials.new(services, avatar)
	secret_base = Gen3SecretBase.new(services, avatar)
	secret_base.warps = warps
	var facility: Gen3Facility = Gen3TrainerHill.new(services, avatar) if input.engine == &"emerald" else Gen3BattleTower.new(services, avatar)
	facility.warps = warps
	facility.battle = battle
	battle.stationed = facility.trainer_here
	objects.events.hall = facility.hall()
	wild.hall = facility.wild_floor()
	battle_specials.tower = facility
	trainer_tower = Gen3TrainerTower.new(services, avatar, battle_specials)
	trainer_tower.set_layout = _set_layout
	var television := Gen3TelevisionSpecials.new(services, avatar)
	television.tower = facility
	lilycove_lady = Gen3LilycoveLady.new(services, avatar)
	apprentice = Gen3Apprentice.new(services, avatar)
	specials = [television, lilycove_lady, apprentice, Gen3MauvilleMan.new(services, avatar), Gen3Walda.new(services, avatar), party_specials, map_specials, battle_specials, scene_specials, secret_base, battle_specials.tower, trainer_tower, Gen3ContestSpecials.new(services, avatar)]
	services.met_section = int(objects.camera.header.get("region_map_section", 0))
	services.map = Vector2i(objects.camera.group, objects.camera.number)
	var kind: int = step_callback.kind if step_callback != null else 0
	step_callback = Gen3StepCallback.new(avatar, input.engine)
	if kind != 0:
		step_callback.activate(kind)
	_tiles = null
	objects.map_entered = _enter_connected_map


func _set_layout(id: int) -> void: # `SetCurrentMapLayout`.
	_layout_id = id


func _special(name: String) -> int:
	var events: Gen3EventData = objects.events
	match name:
		"GetTrainerFlag": return int(battle_specials.tower.has_fought(_selected().local_id) if battle_specials.tower.keeps_trainers() else battle.flag_set(events))
		"GetTrainerBattleMode": return battle.mode
		"PlayTrainerEncounterMusic":
			_trainer_music()
		"SetTrainerFacingDirection":
			if _selected() != null:
				Gen3ObjectEvents.set_trainer_movement_type(_selected(), Gen3ObjectEvents.TRAINER_FACING_TYPES[_selected().facing])
		"ShowTrainerIntroSpeech": _show_intro()
		"ShowTrainerCantBattleSpeech": _show_trainer_speech(battle.cannot_speech)
		"HasEnoughMonsForDoubleBattle": events.var_set(Gen3ScriptServices.VAR_RESULT, services.doubles_state())
		"TryPrepareSecondApproachingTrainer":
			events.var_set(Gen3ScriptServices.VAR_RESULT, int(trainers.prepare_second_trainer()))
		"DoTrainerApproach": _output.append_array(trainers.start_approach())
		"ShouldTryRematchBattle": return int(rematches.should_try(battle.opponent_a))
		"IsTrainerReadyForRematch": return int(rematches.is_ready(battle.opponent_a))
		"PlayerFaceTrainerAfterBattle": _face_trainer_after_battle()
		"GetBattleOutcome": return events.battle_outcome
		"VsSeekerResetObjectMovementAfterChargeComplete": (rematches as Gen3VsSeeker).settle()
		"BattleSetup_StartRematchBattle":
			_output.append(battle.begin(1))
			_hold_script()
		"SetBattledTrainerFlag": events.flag_set(Gen3TrainerBattle.TRAINER_FLAGS_START + battle.opponent_a)
		_: return _field_special(name)
	return 0


func _field_special(name: String) -> int: # The specials field_control_avatar.c's scripts run.
	var events: Gen3EventData = objects.events
	match name:
		"SetHiddenItemFlag": events.flag_set(events.var_get(VAR_0X8004))
		"BufferTMHMMoveName": return services.buffer_tm_move(events.var_get(VAR_0X8004))
		"CheckAddCoins": return int(events.var_get(Gen3ScriptServices.VAR_RESULT) + events.var_get(VAR_0X8006) <= 9999)
		"TryFieldPoisonWhiteOut": _field_poison_white_out()
		"RockSmashWildEncounter":
			var map := Vector2i(objects.camera.group, objects.camera.number)
			var started: bool = _begin_wild_battle(wild.rock_smash(map, avatar.flags), _output)
			events.var_set(Gen3ScriptServices.VAR_RESULT, int(started))
		"TryUpdateRusturfTunnelState": return int(_update_rusturf_tunnel())
		"ResetHealLocationFromDewford":
			if events.last_heal_location == Gen3Warp.heal_location(events.game, HEAL_DEWFORD):
				events.set_heal_location(HEAL_PETALBURG)
		"DoFallWarp", "DoContestHallWarp": _begin_warp(SPECIAL_WARPS[name], true)
		"LookThroughPorthole": _look_through_porthole()
		"DoPicboxCancel": _close_message()
		"EnterSafariMode": input.enter_safari()
		"ExitSafariMode": input.exit_safari()
		"ResetSSTidalFlag": events.flag_clear(input.flags["cruise"])
		"DisableMsgBoxWalkaway": _walkaway_disabled = true
		"SetWalkingIntoSignVars":
			_sign_inhibit = Gen3FieldInput.SIGN_INHIBIT_FRAMES
			_sign_cancelable = true
		"IsWirelessAdapterConnected": return 0 # No wireless adapter; the script says so.
		"SetCB2WhiteOut": _output.append({"kind": "white_out"})
		_: return _player_special(name)
	return 0


func _look_through_porthole() -> void:
	var events: Gen3EventData = objects.events
	var at: Vector2i = avatar.object().current - Vector2i.ONE * Gen3MapGrid.MAP_OFFSET
	for flag: int in Gen3Porthole.FLAGS + [input.flags["cruise"]]:
		events.flag_set(flag)
	warps.dynamic = Gen3Warp.record(objects.camera.group, objects.camera.number, -1, at.x, at.y)
	warps.destination = Gen3Porthole.place(events, events.var_get(input.flags["cruise_steps"]))
	_begin_warp(Gen3Porthole.MODE, true)


func _party_special(name: String) -> int:
	var party: Array[Dictionary] = objects.events.party
	match name:
		"CalculatePlayerPartyCount": return party.size()
		"CountPartyNonEggMons": return party.filter(func(mon: Dictionary) -> bool: return not bool(mon["egg"])).size()
		"HealPlayerParty":
			for mon: Dictionary in party:
				Gen3Mon.heal(objects.camera.data, mon)
		"IsPokerusInParty": return int(party.any(func(mon: Dictionary) -> bool: return int(mon.get("pokerus", 0)) & 15 != 0))
		_: _screen_special(name)
	return 0


func _update_rusturf_tunnel() -> bool:
	var events: Gen3EventData = objects.events
	if Vector2i(objects.camera.group, objects.camera.number) != RUSTURF_TUNNEL or events.flag_get(FLAG_RUSTURF_TUNNEL_OPENED):
		return false
	for index: int in RUSTURF_ROCK_FLAGS.size():
		if events.flag_get(RUSTURF_ROCK_FLAGS[index]):
			events.var_set(VAR_RUSTURF_TUNNEL_STATE, 4 + index)
			return true
	return false


func _player_special(name: String) -> int:
	match name:
		"PlayerNotAtFacilityLobby": return int(Vector2i(objects.camera.group, objects.camera.number) != (TRAINER_TOWER_LOBBY if avatar.frlg else TRAINER_HILL_ENTRANCE))
		"DrawWholeMapView": _output.append({"kind": "redraw_map"})
		"GetPlayerBigGuyGirlString": services.strings[0] = "Big girl" if avatar.gender else "Big guy"
		"Script_FacePlayer": _face_player()
		"Script_ClearHeldMovement":
			if _selected() != null and _selected().held_movement_active:
				Gen3ObjectEvents.clear_held_movement(_selected())
		"CountPlayerTrainerStars": return Gen3TrainerCard.new(objects.camera.data, objects.events).stars
		_: return _party_special(name)
	return 0


func _screen_special(name: String) -> void: # Opens the screen [param name] does, which ends with resume(); a special this port lacks is reported and stepped over.
	if Gen3GameSpecials.ROWS.has(name):
		_output.append({"kind": "field_special", "name": name})
		_hold_script()
		return
	_output.append({"kind": "unsupported_special", "name": name})
	_step_over_wait()


func _step_over_wait() -> void: # A `waitstate` for a special that has already ended would never end.
	var next: Dictionary = objects.camera.data.world_script_instruction(_executing.offset)
	if next.get("command", "") == "waitstate":
		_executing.offset = int(next["next_offset"])


func _scripted_battle_command(event: Dictionary) -> void:
	var operands: Array = event["operands"]
	if event["command"] == "setwildbattle":
		battle_specials.set_wild(int(operands[0]), int(operands[1]), int(operands[2]))
		return
	_output.append(battle_specials.begin("wild"))


func choose_starter(index: int) -> Dictionary: # The bag's answer; what returns is the battle it leads to.
	return battle_specials.starter_chosen(index)


func _step_command(event: Dictionary) -> void:
	if event["command"] == "setstepcallback":
		step_callback.activate(int(event["operands"][0]))
	else:
		Gen3Clock.update(objects.events)


func _tile_puzzle_command(event: Dictionary) -> void: # rotating_tile_puzzle.c, which moves people itself.
	var map := Vector2i(objects.camera.group, objects.camera.number)
	match String(event["command"]):
		"initrotatingtilepuzzle":
			if _tiles == null:
				_tiles = Gen3RotatingTiles.new(avatar, objects.events.var_get(int(event["operands"][0])) != 0)
		"moverotatingtileobjects":
			var moved: Dictionary = _tiles.move(objects.events.var_get(int(event["operands"][0])))
			_moving_id = int(moved["last"])
			_wait_map = map
			objects.events.var_set(Gen3ScriptServices.VAR_RESULT, _moving_id)
			move_slots(moved["movements"])
		"turnrotatingtileobjects":
			if _tiles != null:
				move_slots(_tiles.turn())
		"freerotatingtilepuzzle":
			_tiles = null
			_release(false)


func move_slots(rows: Dictionary) -> void: # Object slot to the movement bytes it starts.
	for slot: int in rows:
		_movements[slot] = {"bytes": rows[slot], "at": 0, "finished": false}


func _field_poison_white_out() -> void: # field_poison.c::Task_TryFieldPoisonWhiteOut; the screen prints each faint, then resume().
	var events: Gen3EventData = objects.events
	var names: Array[String] = []
	for mon: Dictionary in events.party:
		if not bool(mon["egg"]) and int(mon["hp"]) == 0 and int(mon.get("status", 0)) & Gen3FieldInput.STATUS_POISONED != 0:
			Gen3Mon.adjust_friendship(objects.camera.data, mon, Gen3Mon.Friendship.FAINT_FIELD_POISON, int(objects.camera.header.get("region_map_section", 0)), events.random)
			mon["status"] = 0
			names.append(String(mon["nickname"]))
	events.var_set(Gen3ScriptServices.VAR_RESULT, 0 if services.usable_mons() != 0 else 2 if events.in_challenge() else 1) # `FLDPSN_*`.
	_output.append({"kind": "poison_fainted", "names": names})
	_hold_script()


func _trainer_music() -> void:
	if battle.mode not in Gen3TrainerBattle.NO_MUSIC_MODES:
		var id: int = battle.opponent_b if trainers.approaching_id != 0 else battle.opponent_a
		_output.append({"kind": "trainer_music", "trainer": id}.merged({"song": battle_specials.tower.song_of(id)} if battle_specials.tower.keeps_trainers() else {}))


func _show_intro() -> void: # `ShowTrainerIntroSpeech`.
	if not battle_specials.tower.keeps_trainers():
		_show_trainer_speech(battle.intro_speech(trainers.approaching_id))
		return
	var speaker: int = objects.events.var_get(VAR_LAST_TALKED)
	if trainers.approaching.size() > 1:
		speaker = objects.objects[int(trainers.approaching[trainers.approaching_id]["slot"])].local_id
	services.field_text = battle_specials.tower.greeting(speaker)
	_show_trainer_speech(Gen3Script.RAM_START)


func _show_trainer_speech(pointer: int) -> void:
	_show_message({"command": "message", "operands": [pointer], "offset": _executing.offset})


func _face_trainer_after_battle() -> void: # `PlayerFaceTrainerAfterBattle`: the trainer who spotted the player, else the way the player already faces.
	var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
	var direction: int = player.facing
	if trainers.approached_player and battle.face_index < _approached_slots.size():
		direction = Gen3ObjectEvents.OPPOSITE[objects.objects[_approached_slots[battle.face_index]].facing]
	var bytes := PackedByteArray([avatar.action(&"face", direction), MOVEMENT_STEP_END])
	_movements[objects.objects.find(player)] = {"bytes": bytes, "at": 0, "finished": false}
	_moving_id = Gen3ObjectEvents.LOCALID_PLAYER


func _map_coords(operands: Array, at: int) -> Vector2i:
	var x: int = objects.events.var_get(int(operands[at]))
	var y: int = objects.events.var_get(int(operands[at + 1]))
	return Vector2i((x ^ 0x8000) - 0x8000, (y ^ 0x8000) - 0x8000)


func _object_command(command: String, operands: Array) -> void:
	if command == "setmetatile":
		var at: Vector2i = _map_coords(operands, 0) + Vector2i.ONE * Gen3MapGrid.MAP_OFFSET
		var tile: int = objects.events.var_get(int(operands[2]))
		if objects.events.var_get(int(operands[3])) != 0:
			tile |= Gen3MapGrid.COLLISION_MASK
		objects.camera.grid.set_metatile_id(at.x, at.y, tile)
		return
	if command == "createvobject":
		objects.create_virtual(int(operands[1]), int(operands[0]), _map_coords(operands, 2), int(operands[4]), int(operands[5]))
		return
	if command == "turnvobject":
		objects.turn_virtual(int(operands[0]), int(operands[1]))
		return
	if command == "getplayerxy": # `gSaveBlock1Ptr->pos`, the way in already while the map's own scripts run.
		objects.events.var_set(int(operands[0]), objects.camera.pos.x)
		objects.events.var_set(int(operands[1]), objects.camera.pos.y)
		return
	var local_id: int = objects.events.var_get(int(operands[0])) & 0xFF
	var map: Vector2i = _command_map(operands, 1) if command.ends_with("at") or command.ends_with("priority") else Vector2i(objects.camera.group, objects.camera.number)
	var object: Gen3ObjectEvents.ObjectEvent = _movement_object(local_id, map)
	match command:
		"removeobject", "removeobjectat", "removeobject_at": objects.remove(local_id, map.y, map.x)
		"addobject", "addobjectat", "addobject_at":
			var template: Dictionary = objects.template_by_id(local_id, map.y, map.x)
			if not template.is_empty():
				objects.spawn(template, map.y, map.x)
		"setobjectxyperm": objects.set_template_coords(local_id, _map_coords(operands, 1))
		"setobjectmovementtype": objects.set_template_movement_type(local_id, int(operands[1]))
		"setobjectxy":
			if object != null:
				Gen3ObjectEvents.move_to_map_coords(object, _map_coords(operands, 1) + Vector2i.ONE * Gen3MapGrid.MAP_OFFSET)
		_:
			if object != null:
				_shown_object_command(command, operands, object)


func _shown_object_command(command: String, operands: Array, object: Gen3ObjectEvents.ObjectEvent) -> void:
	match command:
		"setobjectsubpriority", "setobjectpriority", "resetobjectsubpriority", "resetobjectpriority":
			if command.begins_with("reset"):
				Gen3ObjectEvents.free_priority(object)
			else:
				object.fixed_priority = true
				object.subpriority = int(operands[3]) + 83
		"copyobjectxytoperm", "moveobjectoffscreen": objects.override_template_coords(object)
		"showobjectat", "hideobjectat": object.invisible = command == "hideobjectat"


func _warp_command(event: Dictionary) -> void:
	var command: String = event["command"]
	var operands: Array = event["operands"]
	var target: Dictionary
	if command == "warphole":
		var at: Vector2i = avatar.object().current - Vector2i.ONE * Gen3MapGrid.MAP_OFFSET
		if int(operands[0]) == 0xFF and int(operands[1]) == 0xFF:
			target = warps.fall_destination(at)
		else:
			target = Gen3Warp.record(int(operands[0]), int(operands[1]), -1, at.x, at.y)
	else:
		target = Gen3Warp.record(int(operands[0]), int(operands[1]), int(operands[2]),
			objects.events.var_get(int(operands[3])), objects.events.var_get(int(operands[4])))
	match command:
		"setdynamicwarp": warps.dynamic = target
		"setdivewarp": warps.dive = target
		"setholewarp": warps.hole = target
		"setescapewarp": warps.escape = target
		"setwarp": warps.destination = target
		_:
			if target.is_empty() or objects.camera.data.world_map_header(int(target["group"]), int(target["number"])).is_empty():
				_executing.fail(int(event["offset"]), "missing_warp_map", event)
				return
			warps.destination = target
			_begin_warp(command, true)


func _begin_warp(mode: String, reset_avatar: bool, behavior: int = 0) -> void:
	warp_pending = true
	_warp_reset_avatar = reset_avatar
	_warp_keeps_people = mode in Gen3Warp.MOSSDEEP_GYM
	_warp_shows_pc = mode == Gen3SecretBase.NEW
	objects.events.controls_locked = true
	_output.append({"kind": "warp", "mode": mode, "behavior": behavior, "destination": warps.destination.duplicate()})


func _enter_connected_map(left: Gen3MapGrid) -> void: # The script half of `LoadMapFromCameraTransition`; [method take_crossing] hands on what the scripts ask for.
	var camera: Gen3FieldCamera = objects.camera
	var weather: Gen3FieldWeather = objects.sprites.weather
	warps.destination = Gen3Warp.record(camera.group, camera.number, -1, -1, -1)
	warps.commit()
	wild.restart_immunity()
	map_specials.stop_cycling()
	rematches.entered([camera.group, camera.number])
	services.met_section = int(camera.header.get("region_map_section", 0))
	Gen3Clock.update(objects.events)
	if weather != null:
		weather.set_saved_from_header(camera.header)
	step_callback.activate(0)
	objects.events.saved_music = 0
	objects.events.flash_level = Gen3FieldWindows.default_flash_level(input.engine, objects.events, camera.header)
	var entered: Gen3MapGrid = camera.grid
	camera.grid = left
	_layout_id = 0
	_crossing = [{"kind": "map_crossed", "group": camera.group, "number": camera.number}]
	_crossing.append_array(run_map_script(Gen3FieldScreen.MAP_SCRIPT_ON_TRANSITION))
	Gen3RenewableItems.enter(camera.data, objects.events, Vector2i(camera.group, camera.number))
	camera.grid = entered
	if _layout_id != 0:
		camera.grid = Gen3MapGrid.open(camera.data, camera.group, camera.number, left, _layout_id)
		camera.header["layout_id"] = _layout_id
	Gen3SecretBase.open_entrance(camera, objects.events)
	_crossing.append_array(run_map_script(Gen3FieldScreen.MAP_SCRIPT_ON_LOAD))
	Gen3Roamer.arrive(camera.data, objects.events, Vector2i(camera.group, camera.number), false)
	if weather != null:
		weather.do_current()
	_crossing.append_array(run_map_script(Gen3FieldScreen.MAP_SCRIPT_ON_RESUME))


func take_crossing() -> Array[Dictionary]:
	var out: Array[Dictionary] = _crossing
	_crossing = []
	return out


func complete_warp() -> Array[Dictionary]:
	if not warp_pending:
		return []
	wild.restart_immunity()
	var data: GameData = objects.camera.data
	var facility: Gen3Facility = battle_specials.tower
	var at: Vector2i = facility.entrance(Vector2i(int(warps.destination["group"]), int(warps.destination["number"])), warps.position(data))
	var camera: Gen3FieldCamera = Gen3FieldCamera.open(data, int(warps.destination["group"]), int(warps.destination["number"]), at)
	if camera == null:
		return [{"kind": "script_error", "reason": "missing_warp_map", "destination": warps.destination.duplicate()}]
	var events: Gen3EventData = objects.events
	var gender: int = avatar.gender
	var stored_direction: int = Gen3ObjectEvents.Direction.SOUTH if _warp_reset_avatar else avatar.object().facing
	var stored_flags: int = Gen3PlayerAvatar.Flag.ON_FOOT if _warp_reset_avatar else avatar.initial_flags()
	var palettes: Gen3Palette = objects.sprites.palette
	var weather: Gen3FieldWeather = objects.sprites.weather
	warps.location["x"] = avatar.object().current.x - Gen3MapGrid.MAP_OFFSET
	warps.location["y"] = avatar.object().current.y - Gen3MapGrid.MAP_OFFSET
	warps.commit()
	events.clear_temp()
	rematches.entered([camera.group, camera.number])
	Gen3Clock.update(events)
	var next_grid: Gen3MapGrid = camera.grid
	camera.grid = objects.camera.grid
	objects.camera = camera
	if not _warp_keeps_people:
		objects.load_templates()
		facility.people(objects.templates)
	context = Gen3ScriptContext.new(data, events)
	step_callback.activate(0) # ResetFieldTasksArgs; the scripts below may set another.
	_foreground_active = false
	_wait = ""
	_lock_task = false
	_movements.clear()
	selected_slot = -1
	message_visible = false
	message_running = false
	_layout_id = 0
	var previous_grid: Gen3MapGrid = camera.grid
	if weather != null:
		weather.set_saved_from_header(camera.header)
	if int(camera.header.get("map_type", 0)) in OUTDOOR_MAP_TYPES:
		events.flag_clear(Gen3FieldWindows.FLAG_FLASH[input.engine])
	events.saved_music = 0
	events.flash_level = Gen3FieldWindows.default_flash_level(input.engine, events, camera.header)
	var output: Array[Dictionary] = run_map_script(Gen3FieldScreen.MAP_SCRIPT_ON_TRANSITION)
	Gen3RenewableItems.enter(data, events, Vector2i(camera.group, camera.number))
	Gen3Roamer.arrive(data, events, Vector2i(camera.group, camera.number), true)
	camera.grid = next_grid # overworld.c::LoadMapFromWarp runs ON_TRANSITION before InitMap/ON_LOAD.
	if _layout_id != 0:
		camera.grid = Gen3MapGrid.open(data, camera.group, camera.number, previous_grid, _layout_id)
		camera.header["layout_id"] = _layout_id
	Gen3SecretBase.open_entrance(camera, events)
	facility.lay(camera.grid)
	output.append_array(run_map_script(Gen3FieldScreen.MAP_SCRIPT_ON_LOAD))
	if int(camera.header.get("map_type", 0)) in Gen3BattleSetup.INDOORS:
		Gen3Television.new(data, events).light_screens(camera)
		Gen3SecretBase.furnish(camera, events, not _warp_shows_pc)
	var templates: Array = objects.templates
	objects = Gen3ObjectEvents.new(camera, events, palettes)
	objects.templates = templates
	objects.sprites.weather = weather
	if weather != null: # ResumeMap: after InitObjectEventPalettes, whose reset would free the weather's slots.
		weather.start()
		weather.resume_paused()
	output.append_array(run_map_script(Gen3FieldScreen.MAP_SCRIPT_ON_RESUME)) # ResumeMap comes before InitObjectEventsLocal, so these scripts only change what spawns.
	var cell: Vector2i = at + Vector2i.ONE * Gen3MapGrid.MAP_OFFSET
	var behavior: int = camera.grid.behavior_at(cell.x, cell.y) & 0xFF
	var map := Vector2i(camera.group, camera.number)
	var initial: int = input.initial_flags(stored_flags, map, camera.header, data.world_surfable(behavior))
	var direction: int = input.initial_direction(stored_direction, stored_flags, initial, behavior, int(camera.header.get("map_type", 0)))
	avatar = Gen3PlayerAvatar.open(objects, cell, Gen3ObjectEvents.Direction.NORTH if _warp_shows_pc else direction, gender)
	avatar.transition(initial)
	avatar.track_camera()
	objects.spawn_in_view()
	trainers = Gen3TrainerSee.new(objects, avatar)
	_bind_specials()
	output.append_array(run_map_script(4))
	warp_pending = false
	events.controls_locked = false
	output.append({"kind": "map_loaded", "group": camera.group, "number": camera.number, "position": at})
	return output


func _command_map(operands: Array, at: int) -> Vector2i:
	return Vector2i(int(operands[at]), int(operands[at + 1])) if operands.size() > at else Vector2i(objects.camera.group, objects.camera.number)


func _show_message(event: Dictionary) -> void:
	if message_running and event["command"] != "messageinstant":
		return
	var pointer: int = int(event["operands"][0])
	message_visible = event["command"] != "pokenavcall"
	message_running = message_running or event["command"] != "messageinstant"
	if pointer >= Gen3Script.RAM_START and pointer < Gen3Script.RAM_END: # `gStringVar4`, the one buffer scripts print.
		_output.append({"kind": "message", "mode": event["command"], "color": text_color(), "text": services.filled(services.field_text)})
		return
	var row: Dictionary = objects.camera.data.world_script_data("texts", Gen3Layout.rom_offset(pointer))
	if row.is_empty():
		_executing.fail(int(event["offset"]), "missing_text", event)
		return
	var bytes := PackedByteArray(row["bytes"])
	var text: String = Gen3Text.decode_fixed(objects.events.game, bytes, 0, bytes.size())
	_output.append({"kind": "phone_call" if event["command"] == "pokenavcall" else "message", "mode": event["command"], "bytes": bytes, "color": text_color(),
		"text": services.filled(text)})


func text_color() -> int: # field_specials.c::ContextNpcGetTextColor, which only FRLG has.
	var color: int = objects.events.var_get(VAR_TEXT_COLOR)
	if not avatar.frlg:
		return TEXT_COLOR_NEUTRAL
	if color != TEXT_COLOR_DEFAULT:
		return color
	var selected: Gen3ObjectEvents.ObjectEvent = _selected()
	if selected == null:
		return TEXT_COLOR_NEUTRAL
	var table: PackedByteArray = objects.camera.data.world_text_box().get("colors", PackedByteArray())
	var at: int = selected.graphics_id >> 1
	return (table[at] >> ((selected.graphics_id & 1) << 2)) & 15 if at < table.size() else TEXT_COLOR_NEUTRAL


func _close_message() -> void:
	message_visible = false
	message_running = false
	_output.append({"kind": "close_message"})


func _selected() -> Gen3ObjectEvents.ObjectEvent:
	if selected_slot < 0 or selected_slot >= objects.objects.size():
		return null
	var object: Gen3ObjectEvents.ObjectEvent = objects.objects[selected_slot]
	return object if object.active else null


func _lock(with_selected: bool) -> void: # event_object_lock.c::FreezeObjects_WaitForPlayerAndSelected.
	var lock_selected: bool = with_selected and _selected() != null
	objects.freeze_except_player(selected_slot if lock_selected else -1)
	_player_frozen = false
	_selected_frozen = not lock_selected
	if lock_selected and not _selected().single_movement_active:
		Gen3ObjectEvents.freeze(_selected())
		_selected_frozen = true
	_lock_task = true
	_wait = "lock"


func _step_lock_task() -> void:
	if not _lock_task:
		return
	if not _player_frozen and avatar.tile_state != Gen3PlayerAvatar.Tile.TRANSITION:
		avatar.freeze_for_script()
		_player_frozen = true
	var selected: Gen3ObjectEvents.ObjectEvent = _selected()
	if not _selected_frozen and (selected == null or not selected.single_movement_active):
		if selected != null:
			Gen3ObjectEvents.freeze(selected)
		_selected_frozen = true
	if _player_frozen and _selected_frozen:
		_lock_task = false


func _release(with_selected: bool) -> void:
	_close_message()
	if with_selected and _selected() != null:
		Gen3ObjectEvents.clear_held_movement_if_finished(_selected())
	_unfreeze_objects()


func _unfreeze_objects() -> void: # `ScriptUnfreezeObjectEvents`.
	Gen3ObjectEvents.clear_held_movement_if_finished(avatar.object())
	for slot: int in _movements:
		Gen3ObjectEvents.unfreeze(objects.objects[slot])
	_movements.clear()
	objects.unfreeze_all()


func _native_complete(pressed: int) -> bool:
	if context.state != Gen3ScriptContext.State.NATIVE_WAIT:
		return false
	match _wait:
		"waitmessage": return not message_running
		"waitbuttonpress": return pressed in [PokeButton.A, PokeButton.B]
		"movement": return movement_finished(_moving_id, _wait_map)
		"done": return true
		"lock":
			if not _lock_task:
				avatar.stop_for_script()
				return true
	return false


func _movement_object(local_id: int, map: Vector2i) -> Gen3ObjectEvents.ObjectEvent:
	if local_id == Gen3ObjectEvents.LOCALID_PLAYER:
		return avatar.object() if avatar != null else null
	return objects.by_identity(local_id, map.y, map.x)


func movement_finished(local_id: int, map: Vector2i) -> bool:
	var object: Gen3ObjectEvents.ObjectEvent = _movement_object(local_id, map)
	if object == null:
		return true
	var slot: int = objects.objects.find(object)
	return not _movements.has(slot) or bool(_movements[slot]["finished"])


func _start_movement(local_id: int, map: Vector2i, pointer: int, event: Dictionary) -> void:
	var object: Gen3ObjectEvents.ObjectEvent = _movement_object(local_id, map)
	if object == null:
		return
	var slot: int = objects.objects.find(object)
	if _movements.has(slot) and not bool(_movements[slot]["finished"]):
		return
	var row: Dictionary = objects.camera.data.world_script_data("movements", Gen3Layout.rom_offset(pointer))
	if row.is_empty():
		_executing.fail(int(event["offset"]), "missing_movement", event)
		return
	_movements[slot] = {"bytes": PackedByteArray(row["bytes"]), "at": 0, "finished": false}


func _step_movements() -> void: # script_movement.c::ScriptMovement_TakeStep; a finished slot stays reserved until release.
	for slot: int in _movements:
		var object: Gen3ObjectEvents.ObjectEvent = objects.objects[slot]
		var row: Dictionary = _movements[slot]
		if object.held_movement_active and Gen3ObjectEvents.clear_held_movement_if_finished(object) == 0:
			continue
		var bytes: PackedByteArray = row["bytes"]
		var action: int = bytes[int(row["at"])]
		if action == Gen3Script.MOVEMENT_STEP_END:
			row["finished"] = true
			Gen3ObjectEvents.freeze(object)
		elif not objects.set_held_movement(object, action):
			row["at"] = int(row["at"]) + 1
