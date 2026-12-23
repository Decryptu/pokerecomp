class_name Gen3CgbSound
extends RefCounted # m4a.c's CgbSound over the four Game Boy channels, and those channels' own oscillators.

enum Step { NEXT, HELD, OFF } # Where CgbSound's envelope code leaves a channel: count this frame, count nothing, or silence.

const MODIFY_VOLUME: int = 0x01 # CGB_CHANNEL_MO_VOL.
const MODIFY_PITCH: int = 0x02
const ENVELOPE_RISES: int = 0x08
const WAVE_CHANNEL: int = 2
const NOISE_CHANNEL: int = 3
const C15_FRAMES: int = 15 # The envelope runs twice every fifteenth frame to keep pace with the hardware's 64 Hz.
const WAVE_LEVELS: Array[float] = [0.0, 0.0, 0.25, 0.25, 0.25, 0.25, 0.5, 0.5, 0.5, 0.5, 0.75, 0.75, 0.75, 0.75, 1.0, 1.0] # `gCgb3Vol`.
const DUTIES: Array[int] = [1, 2, 4, 6] # Eighths of a period a pulse is high.
const PULSE_UNIT: float = 2.0 # A pulse of volume 15 swings 0x78 either way where Direct Sound's 128 swings 0x200, so this is a volume step in 8-bit units.
const WAVE_UNIT: float = 4.0
const FREQUENCIES: Array[int] = [-2004, -1891, -1785, -1685, -1591, -1501, -1417, -1337, -1262, -1192, -1125, -1062] # `gCgbFreqTable`.

static var _tables: Dictionary = {} # Running sums of each fixed waveform, by name.

var stereo: bool = true
var channels: Array[Gen3SoundChannel] = []

var _rate: float
var _oscillators: Array[Oscillator] = []
var _c15: int = 0
var _waves: Dictionary = {}


class Oscillator:
	var on: bool = false
	var left: bool = false
	var right: bool = false
	var envelope: int = 0 # NRx2's low nibble.
	var volume: int = 0
	var level: float = 0.0
	var clock: float = 0.0
	var register: int = 0 # NRx3, with NRx4's three bits above it.
	var width: int = 0 # NR43's bit 3.
	var length: float = 0.0 # Output samples left; zero reloads on a trigger.
	var full_length: float = 0.0
	var length_on: bool = false
	var sweep: int = 0
	var sweep_shadow: int = 0
	var sweep_clock: float = 0.0
	var table := PackedFloat32Array()
	var position: float = 0.0


func _init(rate: float) -> void:
	_rate = rate
	for index: int in 4:
		channels.append(Gen3SoundChannel.new())
		_oscillators.append(Oscillator.new())
		_oscillators[index].full_length = (256.0 if index == WAVE_CHANNEL else 64.0) * rate / 256.0
	_fixed_table("noise0")


static func key_frequency(channel: int, key: int, fine: int) -> int: # `MidiKeyToCgbFreq`; the noise channel's is an NR43 byte out of `gNoiseTable`.
	if channel == NOISE_CHANNEL:
		var row: int = clampi(key - 21, 0, 59)
		return (0xD0 - (row >> 2 << 4)) | (7 - (row & 3)) if row < 56 else 59 - row
	var step: int = key - 36
	if step < 0:
		step = 0
		fine = 0
	elif step > 130:
		step = 130
		fine = 255
	var low: int = FREQUENCIES[step % 12] >> (step / 12)
	var high: int = FREQUENCIES[(step + 1) % 12] >> ((step + 1) / 12)
	return low + (fine * (high - low) >> 8) + 2048


func silence(channel: int) -> void: # `CgbOscOff`.
	_oscillators[channel].on = false


func any_on() -> bool:
	for oscillator: Oscillator in _oscillators:
		if oscillator.on:
			return true
	return false


func update(sound: PackedByteArray) -> void:
	_c15 = _c15 - 1 if _c15 > 0 else C15_FRAMES - 1
	for index: int in 4:
		var channel: Gen3SoundChannel = channels[index]
		if not channel.on():
			continue
		var step: Step = _envelope(channel, index, sound)
		if step == Step.NEXT:
			channel.envelope_counter = (channel.envelope_counter - 1) & 0xFF
			if _c15 == 0:
				step = _envelope_step(channel, index)
				if step == Step.NEXT:
					channel.envelope_counter = (channel.envelope_counter - 1) & 0xFF
		if step == Step.OFF:
			silence(index)
			channel.status = 0
		else:
			_apply_pitch(channel, index)
			_apply_volume(channel, index)
		channel.modify = 0


func _envelope(channel: Gen3SoundChannel, index: int, sound: PackedByteArray) -> Step:
	if channel.status & Gen3SoundChannel.START:
		if channel.status & Gen3SoundChannel.STOP:
			return Step.OFF
		_start(channel, index, sound)
		channel.envelope_counter = channel.attack
		if channel.attack == 0:
			return _begin_decay(channel, index)
		channel.envelope_volume = 0
		return Step.NEXT
	if channel.status & Gen3SoundChannel.ECHO:
		channel.echo_length -= 1
		return Step.HELD if channel.echo_length > 0 else Step.OFF
	if channel.status & Gen3SoundChannel.STOP and channel.status & Gen3SoundChannel.ENVELOPE:
		channel.status &= ~Gen3SoundChannel.ENVELOPE
		channel.envelope_counter = channel.release
		if channel.release == 0:
			return _begin_echo(channel, index)
		channel.modify |= MODIFY_VOLUME
		_oscillators[index].envelope = channel.release & 0x0F
		return Step.NEXT
	return _envelope_step(channel, index)


func _envelope_step(channel: Gen3SoundChannel, index: int) -> Step:
	if channel.envelope_counter != 0:
		return Step.NEXT
	if index == WAVE_CHANNEL:
		channel.modify |= MODIFY_VOLUME
	_set_goal(channel, index)
	match channel.status & Gen3SoundChannel.ENVELOPE:
		0:
			channel.envelope_volume -= 1
			if channel.envelope_volume <= 0:
				return _begin_echo(channel, index)
			channel.envelope_counter = channel.release
		Gen3SoundChannel.SUSTAIN:
			_hold(channel)
		Gen3SoundChannel.DECAY:
			channel.envelope_volume -= 1
			if channel.envelope_volume <= channel.sustain_goal:
				return _begin_sustain(channel, index)
			channel.envelope_counter = channel.decay
		_:
			channel.envelope_volume += 1
			if channel.envelope_volume >= channel.envelope_goal:
				return _begin_decay(channel, index)
			channel.envelope_counter = channel.attack
	return Step.NEXT


func _begin_decay(channel: Gen3SoundChannel, index: int) -> Step:
	channel.status -= 1
	channel.envelope_counter = channel.decay
	if channel.decay == 0:
		return _begin_sustain(channel, index)
	channel.modify |= MODIFY_VOLUME
	channel.envelope_volume = channel.envelope_goal
	_oscillators[index].envelope = channel.decay & 0x0F
	return Step.NEXT


func _begin_sustain(channel: Gen3SoundChannel, index: int) -> Step:
	if channel.sustain == 0:
		channel.status &= ~Gen3SoundChannel.ENVELOPE
		return _begin_echo(channel, index)
	channel.status -= 1
	channel.modify |= MODIFY_VOLUME
	_oscillators[index].envelope = ENVELOPE_RISES
	_hold(channel)
	return Step.NEXT


func _hold(channel: Gen3SoundChannel) -> void:
	channel.envelope_volume = channel.sustain_goal
	channel.envelope_counter = 7


func _begin_echo(channel: Gen3SoundChannel, index: int) -> Step:
	channel.envelope_volume = (channel.envelope_goal * channel.echo_volume + 0xFF) >> 8
	if channel.envelope_volume == 0:
		return Step.OFF
	channel.status |= Gen3SoundChannel.ECHO
	channel.modify |= MODIFY_VOLUME
	_oscillators[index].envelope = ENVELOPE_RISES
	return Step.HELD


func _set_goal(channel: Gen3SoundChannel, index: int) -> void: # `CgbModVol` and `CgbPan`: a note is left, right or both, never between.
	var left: int = channel.left_volume
	var right: int = channel.right_volume
	channel.pan = 0xFF
	if stereo and right >= left and right / 2 >= left:
		channel.pan = 0x0F
	elif stereo and left > right and left / 2 >= right:
		channel.pan = 0xF0
	channel.envelope_goal = mini((left + right) / 16, 15)
	channel.sustain_goal = (channel.envelope_goal * channel.sustain + 15) >> 4
	channel.pan &= 0x11 << index


func _start(channel: Gen3SoundChannel, index: int, sound: PackedByteArray) -> void:
	var oscillator: Oscillator = _oscillators[index]
	channel.status = Gen3SoundChannel.ATTACK
	channel.modify = MODIFY_PITCH | MODIFY_VOLUME
	_set_goal(channel, index)
	channel.control = 0x40 if channel.length != 0 else 0
	oscillator.sweep = channel.sweep if index == 0 else 0
	oscillator.length = (1.0 - (channel.length & (0xFF if index == WAVE_CHANNEL else 0x3F)) / (256.0 if index == WAVE_CHANNEL else 64.0)) * oscillator.full_length
	oscillator.envelope = (channel.attack + ENVELOPE_RISES) & 0x0F
	match index:
		WAVE_CHANNEL:
			channel.control |= 0x80
			oscillator.table = _wave_table(sound, channel.wave)
		NOISE_CHANNEL:
			oscillator.width = channel.wave & 1
			oscillator.table = _fixed_table("noise%d" % oscillator.width)
		_:
			oscillator.table = _fixed_table("pulse%d" % (channel.wave & 3))


func _apply_pitch(channel: Gen3SoundChannel, index: int) -> void:
	if not channel.modify & MODIFY_PITCH:
		return
	if index != NOISE_CHANNEL and channel.type & Gen3SoundChannel.TYPE_FIX:
		channel.frequency = (channel.frequency + 1) & 0x7FE
	_oscillators[index].register = channel.frequency & 0x7FF
	channel.control = (channel.control & 0xC0) | (channel.frequency >> 8 & 0xFF)
	_oscillators[index].length_on = channel.control & 0x40 != 0


func _apply_volume(channel: Gen3SoundChannel, index: int) -> void:
	if not channel.modify & MODIFY_VOLUME:
		return
	var oscillator: Oscillator = _oscillators[index]
	oscillator.left = channel.pan & 0xF0 != 0
	oscillator.right = channel.pan & 0x0F != 0
	oscillator.volume = channel.envelope_volume & 0x0F
	if index == WAVE_CHANNEL:
		oscillator.level = WAVE_LEVELS[oscillator.volume]
		if channel.control & 0x80:
			oscillator.position = 0.0
			channel.control &= 0x7F
			_trigger(oscillator, true)
		return
	oscillator.register = (oscillator.register & 0xFF) | ((channel.control & 7) << 8)
	oscillator.clock = 0.0
	if index == NOISE_CHANNEL:
		oscillator.position = 0.0
	_trigger(oscillator, oscillator.volume > 0 or oscillator.envelope & ENVELOPE_RISES != 0)


func _trigger(oscillator: Oscillator, powered: bool) -> void:
	if oscillator.length <= 0.0:
		oscillator.length = oscillator.full_length
	oscillator.sweep_shadow = oscillator.register
	oscillator.sweep_clock = (oscillator.sweep >> 4 & 7) * _rate / 128.0
	oscillator.on = powered and (oscillator.sweep & 7 == 0 or _swept(oscillator) <= 2047)


func skip(samples: int) -> void:
	for index: int in 4:
		var oscillator: Oscillator = _oscillators[index]
		if oscillator.on:
			_advance_envelope(oscillator, index, samples)
			_advance_length(oscillator, samples)


func render(out: PackedVector2Array, gains: PackedFloat32Array) -> void: # Adds a frame; one gain a channel over 8-bit units.
	for index: int in 4:
		var oscillator: Oscillator = _oscillators[index]
		if not oscillator.on:
			continue
		_advance_envelope(oscillator, index, out.size())
		var gain: float = gains[index] * (oscillator.level if index == WAVE_CHANNEL else oscillator.volume * PULSE_UNIT)
		var side := Vector2(gain if oscillator.left else 0.0, gain if oscillator.right else 0.0)
		var audible: int = mini(out.size(), ceili(oscillator.length)) if oscillator.length_on else out.size()
		if index == 0 and oscillator.sweep & 0x70:
			_render_swept(oscillator, out, audible, side)
		else:
			_render_run(oscillator, out, 0, audible, _step(oscillator, index), side)
		_advance_length(oscillator, out.size())


func _advance_envelope(oscillator: Oscillator, index: int, samples: int) -> void: # The hardware's own 64 Hz ramp between CgbSound's writes.
	var pace: int = oscillator.envelope & 7
	if index == WAVE_CHANNEL or pace == 0:
		return
	oscillator.clock += samples * 64.0 / _rate
	while oscillator.clock >= pace:
		oscillator.clock -= pace
		oscillator.volume = clampi(oscillator.volume + (1 if oscillator.envelope & ENVELOPE_RISES else -1), 0, 15)


func _advance_length(oscillator: Oscillator, samples: int) -> void:
	if oscillator.length_on:
		oscillator.length -= samples
		oscillator.on = oscillator.on and oscillator.length > 0.0


func _step(oscillator: Oscillator, index: int) -> float: # Table entries an output sample spans.
	if index == NOISE_CHANNEL:
		var divider: int = oscillator.register & 7
		return (1048576.0 if divider == 0 else 524288.0 / divider) / (2 << (oscillator.register >> 4 & 0x0F)) / _rate
	return (2097152.0 if index == WAVE_CHANNEL else 1048576.0) / (2048 - oscillator.register) / _rate


func _render_swept(oscillator: Oscillator, out: PackedVector2Array, count: int, side: Vector2) -> void:
	var from: int = 0
	while from < count and oscillator.on:
		var to: int = mini(count, from + maxi(1, ceili(oscillator.sweep_clock)))
		_render_run(oscillator, out, from, to, _step(oscillator, 0), side)
		oscillator.sweep_clock -= to - from
		from = to
		if oscillator.sweep_clock <= 0.0:
			_sweep(oscillator)


func _sweep(oscillator: Oscillator) -> void:
	oscillator.sweep_clock += (oscillator.sweep >> 4 & 7) * _rate / 128.0
	var register: int = _swept(oscillator)
	if register > 2047:
		oscillator.on = false
	elif oscillator.sweep & 7:
		oscillator.sweep_shadow = register
		oscillator.register = register


func _swept(oscillator: Oscillator) -> int:
	var change: int = oscillator.sweep_shadow >> (oscillator.sweep & 7)
	return oscillator.sweep_shadow + (-change if oscillator.sweep & 8 else change)


func _render_run(oscillator: Oscillator, out: PackedVector2Array, from: int, to: int, step: float, side: Vector2) -> void: # Each sample is the waveform's mean over its own span, so a high note does not alias.
	var table: PackedFloat32Array = oscillator.table
	var size: float = table.size() - 1.0
	if step >= size or side == Vector2.ZERO:
		return
	var gain: Vector2 = side / step
	var position: float = oscillator.position
	var at: int = int(position)
	var last: float = table[at] + (table[at + 1] - table[at]) * (position - at)
	for index: int in range(from, to):
		position += step
		if position >= size:
			position -= size
		at = int(position)
		var sum: float = table[at]
		sum += (table[at + 1] - sum) * (position - at)
		out[index] += gain * (sum - last)
		last = sum
	oscillator.position = position


static func _fixed_table(name: String) -> PackedFloat32Array:
	if not _tables.has(name):
		var kind: int = int(name[-1])
		_tables[name] = _running_sums(_noise_levels(kind) if name.begins_with("noise") else _pulse_levels(kind))
	return _tables[name]


static func _pulse_levels(duty: int) -> PackedFloat32Array:
	var levels := PackedFloat32Array()
	for step: int in 8:
		levels.append(1.0 if step < DUTIES[duty] else -1.0)
	return levels


static func _noise_levels(narrow: int) -> PackedFloat32Array: # NR43's bit 3 shortens the shift register from fifteen bits to seven.
	var shift: int = 0x40 if narrow else 0x4000
	var feedback: int = 0x60 if narrow else 0x6000
	var levels := PackedFloat32Array()
	for step: int in 127 if narrow else 32767:
		var carry: int = shift & 1
		shift = shift >> 1 ^ (feedback if carry else 0)
		levels.append(1.0 if carry else -1.0)
	return levels


func _wave_table(sound: PackedByteArray, wave: int) -> PackedFloat32Array:
	if not _waves.has(wave):
		var levels := PackedFloat32Array()
		for step: int in 32:
			var pair: int = sound[wave + (step >> 1)] if wave >= 0 and wave + 16 <= sound.size() else 0
			levels.append((pair & 0x0F if step & 1 else pair >> 4) * WAVE_UNIT)
		_waves[wave] = _running_sums(levels)
	return _waves[wave]


static func _running_sums(levels: PackedFloat32Array) -> PackedFloat32Array: # Less the mean, as the console's output capacitor leaves it, so the last entry meets the first.
	var mean: float = 0.0
	for level: float in levels:
		mean += level / levels.size()
	var out := PackedFloat32Array([0.0])
	var sum: float = 0.0
	for level: float in levels:
		sum += level - mean
		out.append(sum)
	return out
