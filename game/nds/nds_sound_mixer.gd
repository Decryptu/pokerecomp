class_name NdsSoundMixer
extends RefCounted

## The sixteen hardware channels, mixed by the engine's own native mixer: a polyphonic playback for each ear, called for one driver step's samples at
## a time. A new voice starts at its full level, a change is drawn over the step, and a stopped voice fades out over it.

const CHANNELS: int = 16
const SLOTS: int = 64 ## A playback's voices: those sounding, and those stopped in the same step.
const MONO: int = 64
const NO_VOICE: int = AudioStreamPlaybackPolyphonic.INVALID_ID

var rate: float = AudioServer.get_mix_rate()
var stereo: bool = true

var _left: AudioStreamPlaybackPolyphonic = _open()
var _right: AudioStreamPlaybackPolyphonic = _open()
var _left_voices := PackedInt64Array()
var _right_voices := PackedInt64Array()
var _waves: Array[NdsSoundWave] = []
var _active_channels: int = 0
var _apart: int = 0 ## Of [method play_apart]'s, those not ended.
var _register_db: PackedFloat32Array = NdsSoundTables.register_db
var _left_db: PackedFloat32Array = NdsSoundTables.left_db
var _right_db: PackedFloat32Array = NdsSoundTables.right_db
var _echo := PackedVector2Array()
var _echo_at: int = 0
var _echo_gain: float = 0.0
var _heard: bool = false ## Whether the last step had a voice, so the next must still draw its end.


func _init() -> void:
	_left_voices.resize(CHANNELS)
	_left_voices.fill(NO_VOICE)
	_right_voices = _left_voices.duplicate()
	_waves.resize(CHANNELS)


static func _open() -> AudioStreamPlaybackPolyphonic:
	var stream := AudioStreamPolyphonic.new()
	stream.polyphony = SLOTS
	var out: AudioStreamPlaybackPolyphonic = stream.instantiate_playback()
	out.start()
	return out


## [param register] is the channel's volume with its divisor above 8 bits, [param pan] 0 to 127, [param gain] decibels over them.
func start(channel: int, wave: NdsSoundWave, register: int, pan: int, timer: int, gain: float) -> void:
	stop(channel)
	var speed: float = wave.speed(timer)
	var side: int = pan if stereo else MONO
	var level: float = _register_db[register] + gain
	_left_voices[channel] = _left.play_stream(wave.stream, 0.0, level + _left_db[side], speed)
	_right_voices[channel] = _right.play_stream(wave.stream, 0.0, level + _right_db[side], speed)
	_waves[channel] = wave
	_active_channels += 1


## Beside the channels: a wave for each ear, [method hush] with the voices this gives sets how loud, in decibels, or ends them.
func play_apart(left: AudioStream, right: AudioStream, level: float) -> Vector2i:
	_apart += 1
	return Vector2i(_left.play_stream(left, 0.0, level), _right.play_stream(right, 0.0, level))


func hush(voices: Vector2i, level: float, ended: bool = false) -> void:
	if ended:
		_left.stop_stream(voices.x)
		_right.stop_stream(voices.y)
		_apart = maxi(_apart - 1, 0)
		return
	_left.set_stream_volume(voices.x, level)
	_right.set_stream_volume(voices.y, level)


func is_heard(voices: Vector2i) -> bool:
	return _left.is_stream_playing(voices.x)


func set_level(channel: int, register: int, pan: int, gain: float) -> void:
	if _left_voices[channel] == NO_VOICE:
		return
	var side: int = pan if stereo else MONO
	var level: float = _register_db[register] + gain
	_left.set_stream_volume(_left_voices[channel], level + _left_db[side])
	_right.set_stream_volume(_right_voices[channel], level + _right_db[side])


func set_timer(channel: int, timer: int) -> void:
	if _left_voices[channel] == NO_VOICE:
		return
	var speed: float = _waves[channel].speed(timer)
	_left.set_stream_pitch_scale(_left_voices[channel], speed)
	_right.set_stream_pitch_scale(_right_voices[channel], speed)


func stop(channel: int) -> void:
	if _left_voices[channel] == NO_VOICE:
		return
	_left.stop_stream(_left_voices[channel])
	_right.stop_stream(_right_voices[channel])
	_left_voices[channel] = NO_VOICE
	_right_voices[channel] = NO_VOICE
	_active_channels = maxi(_active_channels - 1, 0)


func is_sounding(channel: int) -> bool: ## False once a wave that does not loop has ended.
	return _left_voices[channel] != NO_VOICE and _left.is_stream_playing(_left_voices[channel])


## Plays back what was heard [param seconds] ago at [param gain], which is heard again in its turn; no gain ends it.
func set_echo(seconds: float, gain: float) -> void:
	_echo_gain = gain
	_echo_at = 0
	_echo = PackedVector2Array()
	_echo.resize(int(seconds * rate) if gain > 0.0 else 0)


## Fills [param out] with its own length of sound.
func mix(out: PackedVector2Array) -> void:
	var sounding: bool = _active_channels > 0 or _apart > 0
	if not sounding and not _heard and _echo.is_empty():
		out.fill(Vector2.ZERO)
		return
	_heard = sounding
	var left: PackedVector2Array = _left.mix_audio(1.0, out.size())
	var right: PackedVector2Array = _right.mix_audio(1.0, out.size())
	if not _echo.is_empty():
		_mix_echo(out, left, right)
		return
	for index: int in out.size():
		out[index] = Vector2(left[index].x, right[index].x)


func _mix_echo(out: PackedVector2Array, left: PackedVector2Array, right: PackedVector2Array) -> void:
	var echo: PackedVector2Array = _echo
	var at: int = _echo_at
	var size: int = echo.size()
	var gain: float = _echo_gain
	for index: int in out.size():
		var heard: Vector2 = echo[at] * gain + Vector2(left[index].x, right[index].x)
		out[index] = heard
		echo[at] = heard
		at += 1
		if at == size:
			at = 0
	_echo_at = at
