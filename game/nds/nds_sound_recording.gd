class_name NdsSoundRecording
extends RefCounted

## A STRM of a sound archive: a song recorded, or a long sound, that no sequence plays. Black 2's only one is its title's, in one block of 16-bit
## samples for each ear, which is all that is read here.

const HEADER: int = 0x68
const FORMAT_AT: int = 0x18 ## Then whether it loops, how many ears it is for, and its rate.
const SAMPLES_AT: int = 0x24
const PCM16: int = 1
const QUIET: float = -80.0

var _mixer: NdsSoundMixer
var _voices: Vector2i
var _gain: float
var _left: int = 0 ## Frames of its fade.
var _whole: int = 0
var _stopped: bool = false


static func open(bytes: PackedByteArray, mixer: NdsSoundMixer, gain: float) -> NdsSoundRecording: ## Null for one that is not like that.
	if bytes.size() <= HEADER or bytes[FORMAT_AT] != PCM16 or bytes.decode_u32(SAMPLES_AT + 8) != 1:
		return null
	var out := NdsSoundRecording.new()
	var ears: Array[AudioStreamWAV] = []
	var size: int = bytes.decode_u32(SAMPLES_AT) * 2
	for ear: int in 2:
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = bytes.decode_u16(FORMAT_AT + 4)
		var from: int = HEADER + size * mini(ear, bytes[FORMAT_AT + 2] - 1)
		stream.data = bytes.slice(from, from + size)
		if bytes[FORMAT_AT + 1] != 0:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = bytes.decode_u32(SAMPLES_AT - 4)
			stream.loop_end = bytes.decode_u32(SAMPLES_AT)
		ears.append(stream)
	out._mixer = mixer
	out._gain = gain
	out._voices = mixer.play_apart(ears[0], ears[1], gain)
	return out


func fade(frames: int) -> void: ## To its end.
	_whole = maxi(frames, 1)
	_left = _whole


func stop() -> void:
	if _stopped:
		return
	_stopped = true
	_mixer.hush(_voices, QUIET, true)


func frame() -> bool: ## Whether it goes on.
	if _whole > 0:
		_left -= 1
		_mixer.hush(_voices, _gain + linear_to_db(maxf(float(_left) / _whole, 0.0001)))
	if _mixer.is_heard(_voices) and (_whole == 0 or _left > 0):
		return true
	stop()
	return false
