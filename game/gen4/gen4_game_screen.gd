class_name Gen4GameScreen
extends Control

## A Generation 4 slot in the window: [Gen4Game] on the pad, the pen, the speaker and the save store.

const LAUNCHER_SCENE: String = "res://game/main/main.tscn"
const SAVE_SCENE: String = "res://game/save/save_screen.tscn"
const MAX_CATCH_UP: int = 4 ## Hardware frames; past this the host stalled and the game does not run after it.
const FRAMES_PER_STEP: int = 2 ## `NitroMain` waits for two of them a loop.

var game: Gen4Game
var _data: GameData
var _slot: Gen2SaveData
var _clock := Gen2WorldAnimation.FrameClock.new()
var _owed: int = 0
var _pad := Gen4Pad.new()
var _held: Array[int] = []
var _queued: Array[int] = []
var _pen := Gen4Pad.NO_TOUCH
var _stick := Gen4StickPen.new()
var _tapped: bool = false ## The pen has been down since the last step, however briefly.


func _ready() -> void:
	var input: Gen2InputRuntime = Gen2InputRuntime.instance()
	if input != null:
		input.back_requested.connect(_on_back_requested)
	if _data == null:
		_take_selected()


func _exit_tree() -> void:
	_share_panel(false)
	if game != null:
		game.close()
		game = null


func _take_selected() -> void: ## The launcher's choice, for the scene entered through a scene change.
	var runtime: Gen2GameRuntime = Gen2GameRuntime.instance()
	var data: GameData = runtime.selected_data()
	var pending: Dictionary = runtime.take_pending_new_game()
	if int(pending["slot"]) >= 0:
		begin(data, int(pending["slot"]), String(pending["label"]))
	else:
		resume(data, runtime.selected_save())


func begin(data: GameData, slot: int, label: String = "") -> bool: ## A new game, whose slot is written the first time the player saves.
	if data == null:
		_leave()
		return false
	_data = data
	_slot = Gen2SaveData.new()
	_slot.game_id = data.id
	_slot.rom_sha1 = data.sha1
	_slot.slot = slot
	_slot.label = label
	var session := Gen4Game.new(data, Gen4State.new(data.id))
	play(session)
	session.push(Gen4Boot.new(data, session.state), func(_answer: Dictionary) -> void:
		Gen2GameRuntime.instance().announce_new_save(_slot)
		session.enter_field())
	return true


func resume(data: GameData, save: Gen2SaveData) -> bool:
	if data == null or save == null or not bool(Gen4State.validate(save.gen4, data)["ok"]):
		_leave()
		return false
	_data = data
	_slot = save
	var session := Gen4Game.new(data, Gen4State.from_dict(save.gen4))
	session.has_save = true
	play(session)
	session.enter_field()
	return true


func play(session: Gen4Game) -> void:
	game = session
	_data = session.data
	if game.audio == null:
		var audio := Gen4Audio.new()
		add_child(audio)
		audio.open(_data)
		game.audio = audio
	game.save = _store
	var options: Gen2Options = Gen2OptionsStore.current()
	var display := %Screen as Gen4Display
	display.layout = maxi(Gen2Options.DUAL_LAYOUTS.find(options.dual_layout), 0) as Gen4Display.Layout
	display.sharp = options.dual_detail == &"sharp"
	_share_panel(true)


func _share_panel(on: bool) -> void: ## The handheld's own lower panel, where there is one.
	var runtime: Gen2GameRuntime = Gen2GameRuntime.instance()
	var panel: Gen2SecondScreen = runtime.second_screen() if runtime != null else null
	if panel == null or on == (panel.guest != null):
		return
	var display := %Screen as Gen4Display
	display.alone = on
	panel.guest = display.screen(1) if on else null
	if on:
		panel.pen_moved.connect(_on_panel_pen)
	else:
		panel.pen_moved.disconnect(_on_panel_pen)


func _on_panel_pen(at: Vector2i) -> void:
	if at == Gen2SecondScreen.NO_PEN:
		_lift_pen()
	else:
		_tapped = false
		_pen = at


func _process(delta: float) -> void:
	if game == null:
		return
	_owed += mini(_clock.tick(delta), MAX_CATCH_UP)
	if _owed < FRAMES_PER_STEP:
		return
	while _owed >= FRAMES_PER_STEP and game != null:
		_owed -= FRAMES_PER_STEP
		_step()
	if game != null:
		(%Screen as Gen4Display).refresh()


func _step() -> void:
	var held: Array[int] = []
	var pressed: Array[int] = _queued
	_queued = []
	for button: int in PokeButton.DUAL:
		if PokeButton.held(button) or button in pressed:
			held.append(button)
			if button not in _held and button not in pressed:
				pressed.append(button)
	_held = held
	var aimed: Vector2i = _stick.step()
	(%Screen as Gen4Display).pen_mark = _stick.mark()
	game.step(_pad.step(held, pressed, _pen if _pen != Gen4Pad.NO_TOUCH else aimed))
	if _tapped:
		_tapped = false
		_pen = Gen4Pad.NO_TOUCH
	(%Screen as Gen4Display).show_page(game.page())
	if game.page() is Gen4TakeoverPage:
		(game.page() as Gen4TakeoverPage).mount(%Screen)
	if game.ended or game.left:
		get_tree().change_scene_to_file.call_deferred(LAUNCHER_SCENE if game.left else SAVE_SCENE)
		game.close()
		game = null


func _unhandled_input(event: InputEvent) -> void: ## A press shorter than a step is still a press.
	var button: int = PokeButton.pressed_in(event, PokeButton.DUAL)
	if button != 0:
		if button not in _held and button not in _queued:
			_queued.append(button)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_move_pen((event as InputEventMouseButton).position, (event as InputEventMouseButton).pressed)
	elif event is InputEventMouseMotion and _pen != Gen4Pad.NO_TOUCH:
		_move_pen((event as InputEventMouseMotion).position, true)


func _move_pen(point: Vector2, down: bool) -> void:
	if not down:
		_lift_pen()
		return
	var at: Vector2i = (%Screen as Gen4Display).pen_at(point)
	if at != Gen4Pad.NO_TOUCH:
		_tapped = false
		_pen = at
		get_viewport().set_input_as_handled()


func _lift_pen() -> void: ## A tap shorter than a step is still a tap.
	_tapped = _pen != Gen4Pad.NO_TOUCH and _pad.touch == Gen4Pad.NO_TOUCH
	if not _tapped:
		_pen = Gen4Pad.NO_TOUCH


func _store(state: Gen4State) -> bool:
	state.store_in(_slot)
	return bool(Gen2SaveStore.save(_slot, _data).get("ok", false))


func _on_back_requested() -> void: ## B, or the START menu where the field has nothing to close, as in the other generations' overworld.
	if game == null:
		_leave()
		return
	var field: Gen4FieldPage = game.page() as Gen4FieldPage
	_queued.append(PokeButton.X if field != null and field.stands_free() else PokeButton.B)


func claim_soft_reset() -> bool: ## The first reset chord ever asks, where the field has room for the question.
	var options: Gen2Options = Gen2OptionsStore.current()
	var field: Gen4FieldPage = game.page() as Gen4FieldPage if game != null else null
	if field == null or options.soft_reset_acknowledged or not field.stands_free():
		return false
	field.menus.ask(Gen3GameMenus.RESET_ASK, _acknowledge_reset)
	return true


func _acknowledge_reset(reset: bool) -> void:
	var options: Gen2Options = Gen2OptionsStore.current()
	options.soft_reset_acknowledged = true
	Gen2OptionsStore.save(options)
	if reset:
		Gen2GameRuntime.instance().soft_reset()


func _leave() -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file.call_deferred(LAUNCHER_SCENE)
