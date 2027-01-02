class_name NdsSoundWave
extends RefCounted

## A sound the hardware can loop, as a stream the engine's own mixer plays. A DS channel holds each sample until its timer runs out and the engine
## draws a line to the next, so a sample is stored [member HOLD] times over, which keeps the edges, and the brightness, of the hardware.

enum Format { PCM8, PCM16, ADPCM }

const HEADER: int = 12
const HOLD: int = 4
const STREAM_RATE: int = 32768 ## Nominal: [method speed] gives the real one.
const LEAD: int = 3 ## Samples a channel stays silent for once started, and an ADPCM one, with its header's eight.
const ADPCM_LEAD: int = 11
const SQUARE_HOLD: int = 16
const SQUARE_TIMER: int = 8006 ## Of the square and noise channels, at key 60.
const SQUARE_STEPS: int = 8
const SQUARE_PERIODS: int = 8
const NOISE_STEPS: int = 0x7FFF
const LOUD: int = 0x7FFF
const LAST_STEP: int = 88 ## Of the 89 IMA-ADPCM step sizes, each a tenth over the last but for three.
const STEP_SEED: int = 0x776D2
const STEP_EXCEPTIONS: Dictionary = {3: 10, 4: 11, 88: 0x7FFF}

var stream: AudioStreamWAV
var timer: int = SQUARE_TIMER
var hold: int = HOLD
var loops: bool = false

static var _drawn: Dictionary = {} ## The eight squares and the noise, by duty.
static var _steps: PackedInt32Array ## IMA-ADPCM: index and nibble to the change, then to the next index.
static var _next: PackedInt32Array


static func stored_size(bytes: PackedByteArray, at: int) -> int: ## Of a wave's samples.
	return (bytes.decode_u16(at + 6) + bytes.decode_u32(at + 8)) * 4


static func decode(bytes: PackedByteArray) -> NdsSoundWave: ## An SWAV's header and samples.
	var out := NdsSoundWave.new()
	if bytes.size() < HEADER:
		return out
	out.timer = bytes.decode_u16(4)
	out.loops = bytes[1] != 0
	var samples: PackedByteArray = bytes.slice(HEADER)
	var start: int = bytes.decode_u16(6) * 4
	match bytes[0]:
		Format.PCM8:
			out._draw(samples, 1, LEAD, start)
		Format.PCM16:
			out._draw(samples, 2, LEAD, start / 2)
		Format.ADPCM:
			out._draw(_unpacked(samples), 2, ADPCM_LEAD, maxi(start - 4, 0) * 2)
	return out


static func once(samples: PackedByteArray) -> NdsSoundWave: ## Of PCM8 samples, for what no sequence plays.
	var out := NdsSoundWave.new()
	out._draw(samples, 1, LEAD)
	return out


static func square(duty: int) -> NdsSoundWave: ## The PSG's, low for 7 - [param duty] steps of 8.
	if not _drawn.has(duty):
		var samples := PackedInt32Array()
		for step: int in SQUARE_STEPS * SQUARE_PERIODS:
			samples.append(LOUD if duty < 7 and step % SQUARE_STEPS >= 7 - duty else -LOUD)
		_drawn[duty] = _generated(samples)
	return _drawn[duty]


static func noise() -> NdsSoundWave:
	if not _drawn.has(&"noise"):
		var samples := PackedInt32Array()
		samples.resize(NOISE_STEPS)
		var register: int = 0x7FFF
		for step: int in NOISE_STEPS:
			var carry: bool = register & 1 == 1
			register >>= 1
			if carry:
				register ^= 0x6000
			samples[step] = -LOUD if carry else LOUD
		_drawn[&"noise"] = _generated(samples)
	return _drawn[&"noise"]


func speed(period: int) -> float: ## The stream's, for a channel whose timer is [param period].
	return float(NdsSoundTables.CLOCK * hold) / (period * STREAM_RATE)


func size() -> int:
	return stream.data.size() if stream != null else 0


static func _generated(samples: PackedInt32Array) -> NdsSoundWave:
	var out := NdsSoundWave.new()
	out.loops = true
	out.hold = SQUARE_HOLD
	out._draw(_narrowed(samples), 2, 0)
	return out


## [param width] is a sample's bytes, [param lead] the silence before the first and [param start] the loop's first. The sample after the last is the
## loop's first again, or silence, for the line the engine draws there.
func _draw(samples: PackedByteArray, width: int, lead: int, start: int = 0) -> void:
	if width == 2 and samples.size() & 1 != 0:
		samples = samples.slice(0, samples.size() - 1)
	var held := PackedByteArray()
	held.resize(lead * width)
	held.append_array(samples)
	var count: int = held.size() / width
	var after: PackedByteArray = samples.slice(start * width, (start + 1) * width) if loops else PackedByteArray()
	after.resize(width)
	held.append_array(after)
	stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS if width == 1 else AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = STREAM_RATE
	stream.data = _held(held, width, count + 1)
	if loops:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = (lead + start) * hold
		stream.loop_end = count * hold


func _held(samples: PackedByteArray, width: int, count: int) -> PackedByteArray: ## A picture one sample wide, stretched.
	var picture := Image.create_from_data(1, count, false, Image.FORMAT_R8 if width == 1 else Image.FORMAT_RG8, samples)
	picture.resize(hold, count, Image.INTERPOLATE_NEAREST)
	return picture.get_data()


static func _narrowed(samples: PackedInt32Array) -> PackedByteArray: ## The low half of each, by the same means.
	var picture := Image.create_from_data(2, samples.size(), false, Image.FORMAT_RG8, samples.to_byte_array())
	return picture.get_region(Rect2i(0, 0, 1, samples.size())).get_data()


static func _unpacked(bytes: PackedByteArray) -> PackedByteArray:
	if bytes.size() <= 4:
		return PackedByteArray()
	if _steps.is_empty():
		_make_steps()
	var steps: PackedInt32Array = _steps
	var next: PackedInt32Array = _next
	var out := PackedInt32Array()
	out.resize((bytes.size() - 4) * 2)
	var value: int = bytes.decode_s16(0)
	var state: int = mini(bytes.decode_u16(2), LAST_STEP) << 4
	var at: int = 0
	for pair: int in bytes.slice(4):
		state |= pair & 15
		value += steps[state]
		if value > LOUD:
			value = LOUD
		elif value < -LOUD:
			value = -LOUD
		out[at] = value
		state = next[state] | pair >> 4
		value += steps[state]
		if value > LOUD:
			value = LOUD
		elif value < -LOUD:
			value = -LOUD
		out[at + 1] = value
		state = next[state]
		at += 2
	return _narrowed(out)


static func _make_steps() -> void:
	var steps := PackedInt32Array()
	var next := PackedInt32Array()
	var grown: int = STEP_SEED
	for index: int in LAST_STEP + 1:
		var step: int = STEP_EXCEPTIONS.get(index, grown >> 16)
		for nibble: int in 16:
			var change: int = (step >> 3) + (step >> 2) * (nibble & 1) + (step >> 1) * (nibble >> 1 & 1) + step * (nibble >> 2 & 1)
			steps.append(-change if nibble & 8 else change)
			next.append(clampi(index + ((nibble & 3) * 2 + 2 if nibble & 4 else -1), 0, LAST_STEP) << 4)
		grown += grown / 10
	_next = next
	_steps = steps
