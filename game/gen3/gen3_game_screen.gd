class_name Gen3GameScreen
extends SessionScreen # A Generation 3 slot in the window: [Gen3Boot] for a new one, then [Gen3Game], on the pad, the speaker and the save store.

var game: Gen3Game
var boot: Gen3Boot
var view: Gen3View
var _audio: Gen3AudioPlayer
var _boot_music: Gen3FieldMusic


func _exit_tree() -> void:
	_drop_view()
	Gen3Mods.close()


func _drop_view() -> void:
	if view != null:
		view.close()
		view = null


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
	var pressed: Array[int] = _take_buttons(PokeButton.ADVANCE)
	if game != null:
		game.frame(_held, pressed)
		if game.ended or game.left:
			_leave(LAUNCHER_SCENE if game.left else SAVE_SCENE)
			_drop_view()
			game.close()
			game = null
	elif boot != null:
		_step_boot(_held, pressed)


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


func _unhandled_input(event: InputEvent) -> void:
	if _queue_press(event, PokeButton.ADVANCE):
		return
	if view != null and view.handles(event):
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
