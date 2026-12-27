class_name NdsSoundTables
extends RefCounted

## NitroSDK's sound tables. The SDK ships them as numbers; these formulas give the same ones,
## all 128 entries of each. Levels are tenths of a decibel.

const CLOCK: int = 16756991 ## What a channel's timer divides, in Hz.
const TICK_CYCLES: int = 64 * 2728 ## Of [constant TICK_CLOCK], from one driver step to the next: about 192 Hz.
const TICK_CLOCK: int = 33513982
const OFF: int = -32768
const FLOOR: int = -723 ## The quietest level a channel can play.
const OCTAVE: int = 768 ## Pitch units; 64 are a semitone.
const FASTEST: Array[int] = [0, 1, 5, 14, 26, 38, 51, 63, 73, 84, 92, 100, 109, 116, 123, 127, 132, 137, 143] ## Attack 127 down to 109.
const SHIFTS: Array[int] = [0, 1, 2, 4] ## Of the channel register's four divisors.
const MUTE_DB: float = -200.0

static var squares: PackedInt32Array = _levels(400.0) ## `SNDi_DecibelSquareTable`, of a velocity or volume.
static var levels: PackedInt32Array = _levels(200.0) ## `SNDi_DecibelTable`, of a fader.
static var sine: PackedInt32Array = _sine() ## `SND_SinIdx`, 128 steps a turn.
static var registers: PackedInt32Array = _registers() ## Level minus [constant FLOOR] to volume, with the divisor over 8.
static var register_db: PackedFloat32Array = _register_db()
static var left_db: PackedFloat32Array = _pan_db(true)
static var right_db: PackedFloat32Array = _pan_db(false)
static var _pitches: PackedInt32Array = _octave() ## `SVC_GetPitchTable`, with the whole over 16.


static func attack(value: int) -> int: ## The share, in 256ths, of its attenuation a note keeps each tick.
	return 255 - value if value < 109 else FASTEST[127 - value]


static func decay(value: int) -> int: ## `CalcDecayCoeff`: 128ths of a level lost each tick.
	if value >= 126:
		return 0xFFFF if value == 127 else 0x3C00
	return value * 2 + 1 if value < 50 else 0x1E00 / (126 - value)


static func timer(base: int, pitch: int) -> int: ## `SND_CalcTimer`.
	var down: int = posmod(-pitch, OCTAVE)
	var shift: int = 16 + (pitch + down) / OCTAVE
	var out: int = base * _pitches[down]
	return clampi(out >> shift if shift >= 0 else out << -shift, 0x10, 0xFFFF)


static func _octave() -> PackedInt32Array:
	var out := PackedInt32Array()
	for step: int in OCTAVE:
		out.append(roundi(0x10000 * pow(2.0, step / float(OCTAVE))))
	return out


static func _levels(scale: float) -> PackedInt32Array:
	var out := PackedInt32Array([OFF])
	for value: int in range(1, 128):
		out.append(maxi(roundi(scale * log(value / 127.0) / log(10.0)), FLOOR + 1))
	return out


static func _sine() -> PackedInt32Array:
	var out := PackedInt32Array()
	for step: int in 128:
		out.append(roundi(127.0 * sin(step * PI / 64.0)))
	return out


static func _registers() -> PackedInt32Array:
	var out := PackedInt32Array()
	for level: int in range(FLOOR, 1):
		var divisor: int = 3 if level < -240 else 2 if level < -120 else 1 if level < -60 else 0
		var share: int = roundi(128.0 * pow(10.0, level / 200.0) * (1 << SHIFTS[divisor]))
		out.append(share - int(share > 126) | divisor << 8) # As [method _share] counts.
	return out


static func _register_db() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for register: int in 0x400:
		out.append(_db(_share(register & 0x7F) / (1 << SHIFTS[register >> 8])))
	return out


static func _pan_db(left: bool) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for pan: int in 128:
		out.append(_db(1.0 - _share(pan) if left else _share(pan)))
	return out


static func _share(value: int) -> float: ## The hardware counts 127 as 128.
	return (value + int(value == 127)) / 128.0


static func _db(gain: float) -> float:
	return maxf(linear_to_db(gain), MUTE_DB)
