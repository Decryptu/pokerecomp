class_name NdsMicrophone
extends RefCounted

## The console's microphone, over the player's own: opened when a game listens, closed once it has heard enough.

signal filled ## With each buffer of [member heard], for a game that listens on (`loop_enable`).

enum State { SHUT, ASKING, OPEN }

const SETTING: String = "audio/driver/enable_input" ## Off in the project: Core Audio would then open its input at launch, and give no sound at all where there is none.
const LAUNCH_ONLY: Array[String] = ["macOS", "iOS"]
const GAIN: float = 4.0 ## `PM_AMPGAIN_80` over a quiet capsule, beside a level the player's system has set already.
const PATIENCE: int = 1200 ## Frames for an answer from the player.

var state: State = State.SHUT
var heard := PackedByteArray() ## Signed 8-bit samples.
var _rate: float = 0.0
var _size: int = 0
var _goes_on: bool = false
var _at: float = 0.0 ## The next sample's place in what is heard next.
var _patience: int = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and state != State.SHUT:
		AudioServer.set_input_device_active(false)


func listen(rate: float, size: int, goes_on: bool = false) -> void: ## `MIC_StartAutoSampling`: [member state] says whether it does.
	close()
	heard = PackedByteArray()
	_rate = rate
	_size = size
	_goes_on = goes_on
	_at = 0.0
	_patience = PATIENCE
	if _open() == ERR_UNAUTHORIZED: # Android asks the player.
		state = State.ASKING
		_tree().on_request_permissions_result.connect(_on_answer, CONNECT_ONE_SHOT)
	if state != State.SHUT:
		_tree().process_frame.connect(_step)


func close() -> void:
	if state == State.SHUT:
		return
	AudioServer.set_input_device_active(false)
	state = State.SHUT
	_tree().process_frame.disconnect(_step)


func hear(frames: PackedVector2Array, rate: float) -> void: ## What came in at [param rate], of which the console takes a sample now and then.
	while _at < frames.size() and state == State.OPEN:
		var frame: Vector2 = frames[int(_at)]
		heard.append(clampi(roundi((frame.x + frame.y) * 64.0 * GAIN), -128, 127) & 0xFF)
		_at += rate / _rate
		if heard.size() < _size:
			continue
		if not _goes_on:
			close()
			return
		filled.emit()
		heard.clear()
	_at -= frames.size()


func _open() -> Error:
	if OS.get_name() in LAUNCH_ONLY:
		return ERR_UNAVAILABLE
	ProjectSettings.set_setting(SETTING, true)
	var error: Error = AudioServer.set_input_device_active(true)
	if error == OK:
		state = State.OPEN
	else:
		AudioServer.set_input_device_active(false) # It counts as active even so.
	return error


func _on_answer(_permission: String, granted: bool) -> void:
	if state == State.ASKING and not (granted and _open() == OK):
		close()


func _step() -> void:
	if state == State.ASKING:
		_patience -= 1
		if _patience == 0:
			close()
		return
	hear(AudioServer.get_input_frames(AudioServer.get_input_frames_available()), AudioServer.get_input_mix_rate())


static func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree
