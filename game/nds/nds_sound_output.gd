class_name NdsSoundOutput
extends Node

## Puts what [member render] draws, a driver step at a time, on the speakers: a thread of its own
## fills a generator stream, so a long game frame is not heard. Its clock is the output's.

const BUFFER_SECONDS: float = 0.1
const STEP_USEC: int = 5210
const STEPS_MIN: int = 10 ## Kept ready, 52 ms; raised each time the output runs dry.
const STEPS_MAX: int = 22
const STEPS_MORE: int = 3
const LONGEST_STEP: float = 0.0053 ## Seconds, over any step's own.
const SERVICE_MSEC: int = 4
const STARVED_USEC: int = 100000 ## How long the output may take nothing before steps run on unheard, so that no wait on them hangs.
const STALL_USEC: int = 500000 ## And before the output is rebuilt.
const RESUME_GRACE_USEC: int = 100000

var render: Callable ## Answers a step's samples; called on the thread.
var held: bool = false ## Silence, and no steps.
var driven: bool = false ## The caller steps, and nothing is heard.

var _thread: Thread = null
var _running: bool = false
var _player: AudioStreamPlayer = null
var _playback: AudioStreamGeneratorPlayback = null
var _silence := PackedVector2Array()
var _steps: int = STEPS_MIN
var _capacity: int = 0 ## The generator's depth, which Godot rounds: the most that has been free.
var _fed: bool = false
var _taken_at: int = 0 ## When the output last took a step, and when a step last ran.
var _stepped_at: int = 0
var _underruns: int = 0
var _restarts: int = 0


func _ready() -> void:
	_start()


func _exit_tree() -> void:
	_stop()


func _process(_delta: float) -> void:
	if _running and not driven and Time.get_ticks_usec() - _taken_at >= STALL_USEC:
		_restarts += 1
		_stop()
		_start()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_stop()
		NOTIFICATION_APPLICATION_RESUMED:
			_start()
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_taken_at = mini(_taken_at, Time.get_ticks_usec() - STALL_USEC + RESUME_GRACE_USEC)


func status() -> Dictionary:
	return {"steps": _steps, "underruns": _underruns, "restarts": _restarts, "running": _running}


func _start() -> void:
	if _running or not is_inside_tree():
		return
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = AudioServer.get_mix_rate()
	generator.buffer_length = BUFFER_SECONDS
	_silence.resize(int(generator.mix_rate * STEP_USEC / 1000000.0))
	_player = AudioStreamPlayer.new()
	_player.stream = generator
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	_capacity = 0
	_fed = false
	_taken_at = Time.get_ticks_usec()
	_stepped_at = _taken_at
	_running = true
	_thread = Thread.new()
	_thread.start(_run, Thread.PRIORITY_HIGH)


func _stop() -> void:
	if not _running:
		return
	_running = false
	_thread.wait_to_finish()
	_thread = null
	_playback = null
	_player.stop()
	_player.stream = null
	remove_child(_player)
	_player.queue_free()
	_player = null


func _run() -> void:
	while _running:
		if not driven:
			_service()
		OS.delay_msec(SERVICE_MSEC)


func _service() -> void:
	var now: int = Time.get_ticks_usec()
	var free: int = _playback.get_frames_available() if _playback != null else 0
	if _fed and free >= _capacity:
		_underruns += 1
		_steps = mini(_steps + STEPS_MORE, STEPS_MAX)
	_capacity = maxi(_capacity, free)
	var room: int = ceili(LONGEST_STEP * AudioServer.get_mix_rate())
	var target: int = mini(_steps * _silence.size(), _capacity - room)
	while _running and free >= room and _capacity - free < target:
		_playback.push_buffer(_silence if held else render.call())
		free = _playback.get_frames_available()
		_fed = true
		_taken_at = now
		_stepped_at = now
	while _running and not held and now - _stepped_at >= STARVED_USEC + STEP_USEC:
		_stepped_at += STEP_USEC
		render.call()
