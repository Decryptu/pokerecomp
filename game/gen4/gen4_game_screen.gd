class_name Gen4GameScreen
extends SessionScreen

## A Generation 4 slot in the window: [Gen4Game] on the pad, the pen, the speaker and the save store.

const FRAMES_PER_STEP: int = 2 ## `NitroMain` waits for two of them a loop.
const NO_FINGER: int = -1

var game: Gen4Game
var _owed: int = 0
var _pad := Gen4Pad.new()
var _pen := Gen4Pad.NO_TOUCH
var _finger: int = NO_FINGER ## The one that is the pen, while others hold buttons.
var _stick := Gen4StickPen.new()
var _tapped: bool = false ## The pen has been down since the last step, however briefly.


func _exit_tree() -> void:
	_share_panel(false)
	if game != null:
		game.close()
		game = null


func _take_selected() -> void:
	var runtime: Gen2GameRuntime = Gen2GameRuntime.instance()
	var sender: Dictionary = runtime.take_pending_migration()
	if sender.is_empty():
		super()
	else:
		migrate(runtime.selected_data(), runtime.selected_save(), GameData.open(sender["game"]), int(sender["slot"]))


func begin(data: GameData, slot: int, label: String = "") -> bool:
	if data == null:
		_leave()
		return false
	_data = data
	_slot = Gen2SaveData.new()
	_slot.game_id = data.id
	_slot.rom_sha1 = data.sha1
	_slot.slot = slot
	_slot.label = label
	var session: Gen4Game = _make_game(_make_state())
	play(session)
	session.push(_make_boot(session.state), func(_answer: Dictionary) -> void:
		Gen2GameRuntime.instance().announce_new_save(_slot)
		session.enter_field())
	return true


func resume(data: GameData, save: Gen2SaveData) -> bool:
	if not _open_save(data, save):
		return false
	game.enter_field()
	return true


func migrate(data: GameData, save: Gen2SaveData, from: GameData, number: int) -> bool: ## MIGRATE FROM slot [param number] of [param from], then the save screen again.
	var sender: Dictionary = {"ok": false} if from == null else Gen2SaveStore.load_result(from.id, from.sha1, number, from)
	if not bool(sender["ok"]):
		_leave()
		return false
	if not _open_save(data, save):
		return false
	var session: Gen4Game = game
	var migration := Gen4Migration.new(data, session.state, from, sender["save"])
	migration.keep = _store
	session.push(Gen4MigrationPage.new(migration), func(_answer: Dictionary) -> void: session.ended = true)
	return true


func _open_save(data: GameData, save: Gen2SaveData) -> bool:
	if data == null or save == null or not bool(Gen4State.validate(save.gen4, data)["ok"]):
		_leave()
		return false
	_data = data
	_slot = save
	var session: Gen4Game = _make_game(_make_state(save.gen4))
	session.has_save = true
	play(session)
	return true


func _make_state(saved: Dictionary = {}) -> Gen4State: ## A new game's, or the one [param saved].
	return Gen4State.new(_data.id) if saved.is_empty() else Gen4State.from_dict(saved)


func _make_game(state: Gen4State) -> Gen4Game:
	return Gen4Game.new(_data, state)


func _make_boot(state: Gen4State) -> Gen4Page:
	return Gen4Boot.new(_data, state)


func _make_audio() -> Gen4Audio:
	return Gen4Audio.new()


func play(session: Gen4Game) -> void:
	game = session
	_data = session.data
	if game.audio == null:
		var audio: Gen4Audio = _make_audio()
		add_child(audio)
		audio.open(_data)
		game.audio = audio
	game.save = _store
	game.around = func() -> Array[Gen4Peer]: return Gen4Peer.others(_slot, _data)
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
	var frames: int = mini(_clock.tick(delta), MAX_CATCH_UP)
	if frames == 0:
		return
	_owed += frames
	var changed: bool = _owed >= FRAMES_PER_STEP
	while _owed >= FRAMES_PER_STEP and game != null:
		_owed -= FRAMES_PER_STEP
		_step()
	if game == null:
		return
	if _owed > 0 and game.page() != null and game.page().halfway():
		changed = true
	if changed:
		(%Screen as Gen4Display).refresh()


func _step() -> void:
	var pressed: Array[int] = _take_buttons(PokeButton.DUAL)
	var aimed: Vector2i = _stick.step(game.page().pen_pace if game.page() != null else Gen4StickPen.PACE)
	(%Screen as Gen4Display).pen_mark = _stick.mark()
	game.step(_pad.step(_held, pressed, _pen if _pen != Gen4Pad.NO_TOUCH else aimed))
	if _tapped:
		_tapped = false
		_pen = Gen4Pad.NO_TOUCH
	(%Screen as Gen4Display).show_page(game.page())
	if game.page() is Gen4TakeoverPage:
		(game.page() as Gen4TakeoverPage).mount(%Screen)
	if game.ended or game.left:
		_leave(LAUNCHER_SCENE if game.left else SAVE_SCENE)
		game.close()
		game = null


func _unhandled_input(event: InputEvent) -> void:
	if _queue_press(event, PokeButton.DUAL):
		return
	if event is InputEventScreenTouch:
		_touch(event)
	elif event is InputEventScreenDrag:
		if (event as InputEventScreenDrag).index == _finger:
			_move_pen((event as InputEventScreenDrag).position, true)
	elif event.device == InputEvent.DEVICE_ID_EMULATION: # The mouse made of the first finger, which may be on a button.
		return
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_move_pen((event as InputEventMouseButton).position, (event as InputEventMouseButton).pressed)
	elif event is InputEventMouseMotion and _pen != Gen4Pad.NO_TOUCH:
		_move_pen((event as InputEventMouseMotion).position, true)


func _touch(event: InputEventScreenTouch) -> void:
	if not event.pressed:
		if event.index == _finger:
			_finger = NO_FINGER
			_lift_pen()
	elif _finger in [NO_FINGER, event.index] and (%Screen as Gen4Display).pen_at(event.position) != Gen4Pad.NO_TOUCH:
		_finger = event.index
		_move_pen(event.position, true)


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
	var field: NdsFieldPage = game.page() as NdsFieldPage
	_queued.append(PokeButton.X if field != null and field.stands_free() else PokeButton.B)


func claim_soft_reset() -> bool: ## The first reset chord ever asks, where the field has room for the question.
	var options: Gen2Options = Gen2OptionsStore.current()
	var field: NdsFieldPage = game.page() as NdsFieldPage if game != null else null
	if field == null or options.soft_reset_acknowledged or not field.stands_free():
		return false
	field.ask_reset(_acknowledge_reset)
	return true
