class_name Gen3SoundChannel
extends RefCounted # `struct SoundChannel` and `struct CgbChannel`, with SoundMainRAM's Direct Sound envelope and mixing loops.

const START: int = 0x80 # The SOUND_CHANNEL_SF_* bits of [member status].
const STOP: int = 0x40
const ECHO: int = 0x04
const ENVELOPE: int = 0x03
const ON: int = START | STOP | ECHO | ENVELOPE
const ATTACK: int = 3
const DECAY: int = 2
const SUSTAIN: int = 1

const TYPE_CGB: int = 0x07 # The TONEDATA_TYPE_* bits of [member type].
const TYPE_FIX: int = 0x08
const TYPE_REVERSE: int = 0x10
const TYPE_COMPRESSED: int = 0x20

const FRACTION_BITS: int = 23
const ONE: int = 1 << FRACTION_BITS
const FRACTION_MASK: int = ONE - 1
const FRACTION: float = 1.0 / ONE
const FREQUENCY_STEP: int = 627 # `divFreq` at 13379 Hz.
const WAVE_LOOPS: int = 0xC0 # WAVE_DATA_FLAG_LOOP, in the header's fourth byte.
const BLOCK_SAMPLES: int = 64
const BLOCK_BYTES: int = 33
const DELTAS: Array[int] = [0, 1, 4, 9, 16, 25, 36, 49, -64, -49, -36, -25, -16, -9, -4, -1] # `gDeltaEncodingTable`.

var status: int = 0
var type: int = 0
var right_volume: int = 0
var left_volume: int = 0
var attack: int = 0
var decay: int = 0
var sustain: int = 0
var release: int = 0
var key: int = 0
var envelope_volume: int = 0
var echo_volume: int = 0
var echo_length: int = 0
var gate: int = 0
var midi_key: int = 0
var velocity: int = 0
var priority: int = 0
var rhythm_pan: int = 0
var frequency: int = 0
var wave: int = 0 # A Direct Sound or programmable wave's address, or a pulse's duty and a noise's width.
var start_at: int = 0 # `count` before the note begins: the samples skipped.
var track: int = -1 # The chain a track keeps of its channels, by index; -1 is NULL.
var next: int = -1
var previous: int = -1
var player: int = 0

var length: int = 0 # The CGB fields.
var sweep: int = 0
var envelope_goal: int = 0
var sustain_goal: int = 0
var envelope_counter: int = 0
var control: int = 0 # `n4`.
var pan: int = 0
var modify: int = 0

var _bytes := PackedByteArray()
var _first: int = 0
var _position: int = 0
var _end: int = 0
var _loop: int = 0
var _step: int = 0
var _packed: int = -1 # The DPCM wave's address, its samples landing in [member _bytes] as they are reached.
var _packed_size: int = 0
var _unpacked: int = 0


func on() -> bool:
	return status & ON != 0


func set_frequency(value: int) -> void:
	frequency = value
	_step = ONE if type & TYPE_FIX else maxi(value * FREQUENCY_STEP, 1)


func set_volume(track_right: int, track_left: int) -> void: # `ChnVolSetAsm`.
	right_volume = mini((0x80 + rhythm_pan) * velocity * track_right >> 14, 0xFF)
	left_volume = mini((0x7F - rhythm_pan) * velocity * track_left >> 14, 0xFF)


func advance(sound: PackedByteArray) -> bool: # SoundMainRAM's envelope for one frame; false on a channel that is off.
	if status & START:
		if status & STOP or not _begin(sound):
			status = 0
			return false
		_rise()
	elif status & ECHO:
		echo_length -= 1
		if echo_length <= 0:
			status = 0
	elif status & STOP:
		envelope_volume = envelope_volume * release >> 8
		if envelope_volume <= echo_volume:
			_begin_echo()
	elif status & ENVELOPE == DECAY:
		envelope_volume = envelope_volume * decay >> 8
		if envelope_volume <= sustain:
			envelope_volume = sustain
			if sustain == 0:
				_begin_echo()
			else:
				status -= 1
	elif status & ENVELOPE == ATTACK:
		_rise()
	return on()


func _rise() -> void:
	envelope_volume += attack
	if envelope_volume >= 0xFF:
		envelope_volume = 0xFF
		status -= 1


func _begin_echo() -> void: # The pseudo echo holds a released note at a set level.
	envelope_volume = echo_volume
	status = status | ECHO if echo_volume != 0 else 0


func _begin(sound: PackedByteArray) -> bool:
	if wave < 0 or wave + Gen3AudioAssets.WAVE_HEADER > sound.size():
		return false
	status = ATTACK
	envelope_volume = 0
	var size: int = sound.decode_u32(wave + 12)
	_position = start_at << FRACTION_BITS
	_end = size << FRACTION_BITS
	_loop = (size - sound.decode_u32(wave + 8)) << FRACTION_BITS if sound[wave + 3] & WAVE_LOOPS else 0
	_first = wave + Gen3AudioAssets.WAVE_HEADER
	_packed = -1
	_bytes = sound
	if type & (TYPE_COMPRESSED | TYPE_REVERSE):
		_begin_special(sound, size)
	return start_at < size and _first + size < _bytes.size()


func _begin_special(sound: PackedByteArray, size: int) -> void:
	if sound.decode_u16(wave) == 0:
		if type & TYPE_REVERSE and size > 0 and _first + size <= sound.size():
			_bytes = sound.slice(_first, _first + size)
			_bytes.reverse()
			_bytes.append(_bytes[size - 1])
			_first = 0
		return
	var blocks: int = (size + BLOCK_SAMPLES - 1) / BLOCK_SAMPLES
	if size <= 0 or _first + blocks * BLOCK_BYTES > sound.size():
		_bytes = PackedByteArray()
		return
	_packed = _first
	_packed_size = size
	_unpacked = 0
	_first = 0
	_bytes = PackedByteArray()
	_bytes.resize(size + BLOCK_SAMPLES)


func _unpack(sound: PackedByteArray, until: int) -> void: # `SoundMainRAM_Unk2`, a block at a time in playing order.
	var blocks: int = (_packed_size + BLOCK_SAMPLES - 1) / BLOCK_SAMPLES
	while _unpacked < mini(until, _packed_size):
		var done: int = (_unpacked + BLOCK_SAMPLES - 1) / BLOCK_SAMPLES
		if not type & TYPE_REVERSE:
			_unpack_block(sound, done, _unpacked, 1)
			_unpacked += BLOCK_SAMPLES
			continue
		var block: int = blocks - 1 - done
		var target: int = _packed_size - 1 - block * BLOCK_SAMPLES
		_unpack_block(sound, block, target, -1)
		_unpacked = target + 1


func _unpack_block(sound: PackedByteArray, block: int, target: int, direction: int) -> void:
	var at: int = _packed + block * BLOCK_BYTES
	var level: int = sound[at]
	if target >= 0:
		_bytes[target] = level
	for index: int in range(1, BLOCK_SAMPLES):
		var pair: int = sound[at + 1 + (index >> 1)]
		level += DELTAS[pair & 0x0F if index & 1 else pair >> 4]
		target += direction
		if target >= 0:
			_bytes[target] = level & 0xFF


func skip(samples: int) -> void: # A frame nobody hears, so a wait on the sound still ends.
	_position += _step * samples
	_wrap()


func _wrap() -> void:
	if _position < _end:
		return
	if _loop <= 0:
		status = 0
		return
	_position = _end - _loop + (_position - _end) % _loop


func mix(sound: PackedByteArray, out: PackedVector2Array, gain: Vector2) -> void: # Adds a frame of samples, in 8-bit units.
	var index: int = 0
	var total: int = out.size()
	while index < total and status != 0:
		var run: int = mini(total - index, (_end - _position + _step - 1) / _step)
		if _packed >= 0:
			_unpack(sound, (_position + _step * run >> FRACTION_BITS) + 2)
		_mix_run(out, index, index + run, gain)
		index += run
		_wrap()


func _mix_run(out: PackedVector2Array, from: int, to: int, gain: Vector2) -> void:
	var bytes: PackedByteArray = _bytes
	var first: int = _first
	var position: int = _position
	var step: int = _step
	if step == ONE and (position & FRACTION_MASK) == 0:
		var at: int = first + (position >> FRACTION_BITS)
		for index: int in range(from, to):
			out[index] += gain * ((bytes[at] ^ 0x80) - 0x80)
			at += 1
		_position = position + (to - from) * ONE
		return
	for index: int in range(from, to):
		var at: int = first + (position >> FRACTION_BITS)
		var sample: int = bytes[at] ^ 0x80
		out[index] += gain * (sample - 0x80 + ((bytes[at + 1] ^ 0x80) - sample) * (position & FRACTION_MASK) * FRACTION)
		position += step
	_position = position
