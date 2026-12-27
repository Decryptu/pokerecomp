class_name RenderedOutput
extends Node
## Puts what [method _render] draws, a step at a time, on the speakers: a thread of its own fills a generator
## stream, so a long game frame is not heard. Its clock is the output's.

const BUFFER_SECONDS: float = 0.1 ## The generator's depth; [member _steps] is how much of it is kept filled.
const SERVICE_MSEC: int = 4
const STARVED_USEC: int = 100000 ## How long the output may take nothing before steps run on unheard, so that no wait on them hangs.
const STALL_USEC: int = 500000 ## And before the output is rebuilt.
const RESUME_GRACE_USEC: int = 100000

var held: bool = false ## Silence, and no steps.
var driven: bool = false ## The caller steps, and nothing is heard.

var _step_usec: int = 0
var _room: int = 0 ## The most samples a step draws.
var _steps: int = 0 ## Kept ready; raised by [member _steps_more], up to [member _steps_max], each time the output runs dry.
var _steps_max: int = 0
var _steps_more: int = 1
var _silence := PackedVector2Array() ## As long as a step.
var _thread: Thread = null
var _running: bool = false
var _player: AudioStreamPlayer = null
var _playback: AudioStreamGeneratorPlayback = null
var _capacity: int = 0 ## The generator's depth in samples, which Godot rounds: the most that has been free.
var _fed: bool = false
var _taken_at: int = 0 ## When the output last took a step, and when a step last ran.
var _stepped_at: int = 0
var _underruns: int = 0
var _restarts: int = 0


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	add_child(_player) # For good: a child can neither come nor go while the application is told of a pause.
	_start_output()


func _exit_tree() -> void:
	_stop_output()


func _process(_delta: float) -> void:
	if _running and not driven and Time.get_ticks_usec() - _taken_at >= STALL_USEC:
		_restarts += 1
		_stop_output()
		_start_output()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_stop_output()
		NOTIFICATION_APPLICATION_RESUMED:
			_start_output()
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_taken_at = mini(_taken_at, Time.get_ticks_usec() - STALL_USEC + RESUME_GRACE_USEC)


func status() -> Dictionary:
	return {"steps": _steps, "underruns": _underruns, "restarts": _restarts, "running": _running}


func _prepare() -> float: ## Sizes the steps for an output about to start; the rate they are drawn at.
	return AudioServer.get_mix_rate()


func _render(_heard: bool) -> PackedVector2Array: ## A step's samples, which nobody hears when not [param _heard]; called on the thread.
	return _silence


func _start_output() -> void:
	if _running or not is_inside_tree():
		return
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = _prepare()
	generator.buffer_length = BUFFER_SECONDS
	_player.stream = generator
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	_capacity = 0
	_fed = false
	_taken_at = Time.get_ticks_usec()
	_stepped_at = _taken_at
	_running = true
	_thread = Thread.new()
	_thread.start(_run, Thread.PRIORITY_HIGH)


func _stop_output() -> void:
	if not _running:
		return
	_running = false
	_thread.wait_to_finish()
	_thread = null
	_playback = null
	_player.stop()
	_player.stream = null


func _run() -> void:
	while _running:
		if not driven:
			_service()
		OS.delay_msec(SERVICE_MSEC)


func _service() -> void: ## Fills the generator to [member _steps].
	var now: int = Time.get_ticks_usec()
	var free: int = _playback.get_frames_available() if _playback != null else 0
	if _fed and free >= _capacity:
		_underruns += 1
		_steps = mini(_steps + _steps_more, _steps_max)
	_capacity = maxi(_capacity, free)
	var target: int = mini(_steps * _silence.size(), _capacity - _room)
	while _running and free >= _room and _capacity - free < target:
		_playback.push_buffer(_silence if held else _render(true))
		free = _playback.get_frames_available()
		_fed = true
		_taken_at = now
		_stepped_at = now
	while _running and not held and now - _stepped_at >= STARVED_USEC + _step_usec:
		_stepped_at += _step_usec
		_render(false)
