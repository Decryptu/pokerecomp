class_name SessionScreen
extends Control
## What [Gen3GameScreen] and [Gen4GameScreen] share: the slot the launcher chose, the buttons between two steps, and the ways out.

const LAUNCHER_SCENE: String = "res://game/main/main.tscn"
const SAVE_SCENE: String = "res://game/save/save_screen.tscn"
const MAX_CATCH_UP: int = 4 ## Hardware frames; past this the host stalled and the game does not run after it.

var _data: GameData
var _slot: Gen2SaveData
var _clock := Gen2WorldAnimation.FrameClock.new()
var _held: Array[int] = []
var _queued: Array[int] = []


func _ready() -> void:
	var input: Gen2InputRuntime = Gen2InputRuntime.instance()
	if input != null:
		input.back_requested.connect(_on_back_requested)
	if _data == null:
		_take_selected()


func _take_selected() -> void: ## The launcher's choice, for the scene entered through a scene change.
	var runtime: Gen2GameRuntime = Gen2GameRuntime.instance()
	var data: GameData = runtime.selected_data()
	var pending: Dictionary = runtime.take_pending_new_game()
	if int(pending["slot"]) >= 0:
		begin(data, int(pending["slot"]), String(pending["label"]))
	else:
		resume(data, runtime.selected_save())


func begin(_with: GameData, _number: int, _label: String = "") -> bool: ## A new game, whose slot is written the first time the player saves.
	return false


func resume(_with: GameData, _save: Gen2SaveData) -> bool:
	return false


func _on_back_requested() -> void:
	_leave()


func _take_buttons(known: Array[int]) -> Array[int]: ## What is newly down since the last step; [member _held] becomes what is.
	var held: Array[int] = []
	var pressed: Array[int] = _queued
	_queued = []
	for button: int in known:
		if PokeButton.held(button) or button in pressed:
			held.append(button)
			if button not in _held and button not in pressed:
				pressed.append(button)
	_held = held
	return pressed


func _queue_press(event: InputEvent, known: Array[int]) -> bool: ## A press shorter than a step is still a press.
	var button: int = PokeButton.pressed_in(event, known)
	if button == 0:
		return false
	if button not in _held and button not in _queued:
		_queued.append(button)
	get_viewport().set_input_as_handled()
	return true


func _acknowledge_reset(reset: bool) -> void:
	var options: Gen2Options = Gen2OptionsStore.current()
	options.soft_reset_acknowledged = true
	Gen2OptionsStore.save(options)
	if reset:
		Gen2GameRuntime.instance().soft_reset()


func _leave(scene: String = LAUNCHER_SCENE) -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file.call_deferred(scene)
