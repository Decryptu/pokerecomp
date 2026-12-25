class_name Gen3GameScreen
extends Control # A Generation 3 slot in the window: [Gen3Boot] for a new one, then [Gen3Game], on the pad, the speaker and the save store.

const LAUNCHER_SCENE: String = "res://game/main/main.tscn"
const SAVE_SCENE: String = "res://game/save/save_screen.tscn"
const MAX_CATCH_UP: int = 4

var game: Gen3Game
var boot: Gen3Boot
var view: Gen3View
var _data: GameData
var _slot: Gen2SaveData
var _audio: Gen3AudioPlayer
var _boot_music: Gen3FieldMusic
var _clock := Gen2WorldAnimation.FrameClock.new()
var _held: Array[int] = []
var _queued: Array[int] = []


func _ready() -> void:
	var input: Gen2InputRuntime = Gen2InputRuntime.instance()
	if input != null:
		input.back_requested.connect(_on_back_requested)
	if _data == null:
		_take_selected()


func _exit_tree() -> void:
	_drop_view()
	Gen3Mods.close()


func _drop_view() -> void:
	if view != null:
		view.close()
		view = null


func _take_selected() -> void: # The launcher's choice, for the scene entered through a scene change.
	var runtime: Gen2GameRuntime = Gen2GameRuntime.instance()
	var data: GameData = runtime.selected_data()
	var pending: Dictionary = runtime.take_pending_new_game()
	if int(pending["slot"]) >= 0:
		begin(data, int(pending["slot"]), String(pending["label"]))
	else:
		resume(data, runtime.selected_save())


func begin(data: GameData, slot: int, label: String = "") -> bool: # A new game, whose slot is written the first time the player saves.
	if data == null:
		_leave()
		return false
	_data = data
	_slot = Gen2SaveData.new()
	_slot.game_id = data.id
	_slot.rom_sha1 = data.sha1
	_slot.slot = slot
	_slot.label = label
	_open_audio()
	boot = Gen3Boot.new(data)
	_boot_music = Gen3FieldMusic.new(data, _audio)
	return true


func resume(data: GameData, save: Gen2SaveData) -> bool:
	var field: Gen3FieldScreen = null
	if data != null and save != null:
		_data = data
		_slot = save
		field = Gen3SaveState.restore(data, save.gen3)
	if field == null:
		_leave()
		return false
	_open_audio()
	_play(field)
	game.has_save = true
	game.saved = save.gen3
	game.music.play_map()
	return true


func walk(field: Gen3FieldScreen) -> void: # A field someone else opened, which nothing saves.
	_data = field.data
	_open_audio()
	_play(field)
	game.save = Callable()
	game.music.play_map()


func _open_audio() -> void:
	_audio = Gen3AudioPlayer.new()
	add_child(_audio)
	_audio.open(_data)


func _play(field: Gen3FieldScreen) -> void:
	game = Gen3Game.new(field, _audio)
	game.save = _store
	boot = null
	view = Gen3View.new(%Screen, game)


func _process(delta: float) -> void:
	var frames: int = mini(_clock.tick(delta), MAX_CATCH_UP)
	if frames == 0 or game == null and boot == null:
		return
	for index: int in frames:
		_step()
	if game != null or boot != null:
		(%Screen as Gen3Display).show_picture(view.picture() if game != null else boot.picture())


func _step() -> void:
	var held: Array[int] = []
	var pressed: Array[int] = _queued
	_queued = []
	for button: int in PokeButton.ADVANCE:
		if PokeButton.held(button) or button in pressed:
			held.append(button)
			if button not in _held and button not in pressed:
				pressed.append(button)
	_held = held
	if game != null:
		game.frame(held, pressed)
		if game.ended or game.left:
			get_tree().change_scene_to_file.call_deferred(LAUNCHER_SCENE if game.left else SAVE_SCENE)
			_drop_view()
			game = null
	elif boot != null:
		_step_boot(held, pressed)


func _step_boot(held: Array[int], pressed: Array[int]) -> void:
	boot.frame(held, pressed)
	for row: Dictionary in boot.take_sounds():
		_boot_music.take(row)
	if boot.finished:
		Gen2GameRuntime.instance().announce_new_save(_slot)
		var events: Gen3EventData = Gen3NewGame.events(_data, boot.result["names"], boot.result["options"])
		var greeted: bool = boot.helper.greeted
		_play(Gen3NewGame.open(_data, events))
		game.help.greeted = greeted


func _unhandled_input(event: InputEvent) -> void: # A press shorter than a frame is still a press.
	var button: int = PokeButton.pressed_in(event, PokeButton.ADVANCE)
	if button != 0:
		if button not in _held and button not in _queued:
			_queued.append(button)
		get_viewport().set_input_as_handled()
	elif view != null and view.handles(event):
		get_viewport().set_input_as_handled()


func _store(row: Dictionary) -> bool:
	Gen3SaveState.store_in(_slot, row)
	return bool(Gen2SaveStore.save(_slot, _data).get("ok", false))


func _on_back_requested() -> void: # B, or START where the field has nothing to close, as in the other generations' overworld.
	if game == null:
		_leave()
	else:
		_queued.append(PokeButton.START if game.page() == null and game.field.stands_free() else PokeButton.B)


func claim_soft_reset() -> bool: # The first reset chord ever asks, where the field has room for the question.
	var options: Gen2Options = Gen2OptionsStore.current()
	if game == null or options.soft_reset_acknowledged or game.page() != null or not game.field.stands_free():
		return false
	Gen3GameMenus.new(game).ask(Gen3GameMenus.RESET_ASK, _acknowledge_reset.bind(true), _acknowledge_reset.bind(false))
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
