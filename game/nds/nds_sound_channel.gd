class_name NdsSoundChannel
extends RefCounted

## What NitroSDK's ARM7 driver keeps for one hardware channel (`SNDExChannel`): the note's
## envelope, sweep and vibrato, turned into the channel's registers at each step.

enum Stage { ATTACK, DECAY, SUSTAIN, RELEASE }
enum Lfo { PITCH, VOLUME, PAN }

const START: int = -92544 ## 128ths of a level.
const DEFAULT_KEY: int = 60
const FULL: int = 127
const LFO_TURN: int = 0x8000

var index: int
var active: bool = false
var owner: int = NdsSoundArchive.NONE ## The track it sounds for.
var priority: int = 0
var length: int = 0 ## In sequence ticks, -1 for a note with no end.
var stage: Stage = Stage.ATTACK
var key: int = DEFAULT_KEY
var velocity: int = FULL
var register: int = 0
var gain: float = 0.0: ## Decibels.
	set(value):
		stale = stale or value != gain
		gain = value

var stale: bool = false ## Its level must reach the mixer again.

var sweep_pitch: int = 0
var sweep_length: int = 0
var sweep_at: int = 0
var sweeps_itself: bool = true

var decay_level: int = 0 ## `userDecay` to `panRange`, which the track sets.
var fader: int = 0
var pitch: int = 0
var pan: int = 0
var pan_range: int = FULL
var lfo_target: int = Lfo.PITCH
var lfo_depth: int = 0
var lfo_range: int = 1
var lfo_speed: int = 16
var lfo_delay: int = 0

var _wave: NdsSoundWave
var _starting: bool = false
var _even_timer: bool = false ## A square's lowest two timer bits are off.
var _root: int = DEFAULT_KEY
var _own_pan: int = 0
var _attack: int = 0
var _decay: int = 0
var _sustain: int = 0
var _release: int = 0
var _envelope: int = 0
var _lfo_counter: int = 0
var _lfo_waited: int = 0
var _pitched: int = 0
var _timer: int = 0
var _panned: int = 0

var _squares: PackedInt32Array = NdsSoundTables.squares
var _sine: PackedInt32Array = NdsSoundTables.sine
var _registers: PackedInt32Array = NdsSoundTables.registers


func _init(number: int) -> void:
	index = number


func set_up(new_priority: int, track: int) -> void: ## `ExChannelSetup`.
	owner = track
	priority = new_priority
	register = FULL
	_starting = false
	sweeps_itself = true
	fader = 0


## `SND_NoteOn`, for a [param note] of [NdsSoundBank] and the wave it names.
func start(note: PackedInt32Array, wave: NdsSoundWave, new_key: int, new_velocity: int, new_length: int) -> void:
	_wave = wave
	_even_timer = note[NdsSoundBank.Note.KIND] == NdsSoundBank.Kind.PSG
	key = new_key
	_root = note[NdsSoundBank.Note.ROOT]
	velocity = new_velocity
	set_attack(note[NdsSoundBank.Note.ATTACK])
	set_decay(note[NdsSoundBank.Note.DECAY])
	set_sustain(note[NdsSoundBank.Note.SUSTAIN])
	var endless: bool = note[NdsSoundBank.Note.RELEASE] == 0xFF
	set_release(0 if endless else note[NdsSoundBank.Note.RELEASE])
	length = -1 if endless else new_length
	_own_pan = note[NdsSoundBank.Note.PAN] - NdsSoundMixer.MONO
	_envelope = START
	stage = Stage.ATTACK
	_lfo_counter = 0
	_lfo_waited = 0
	_timer = 0
	_starting = true
	active = true


func set_attack(value: int) -> void:
	_attack = NdsSoundTables.attack(value & 0x7F)


func set_decay(value: int) -> void:
	_decay = NdsSoundTables.decay(value & 0x7F)


func set_sustain(value: int) -> void:
	_sustain = _squares[value & 0x7F] << 7


func set_release(value: int) -> void:
	_release = NdsSoundTables.decay(value & 0x7F)


## The least priority there is, so that any note may take the channel.
func release() -> void:
	priority = 1
	stage = Stage.RELEASE


func tick() -> void: ## One of the sequence's.
	if length > 0:
		length -= 1
	if not sweeps_itself and sweep_at < sweep_length:
		sweep_at += 1


## `SND_ExChannelMain` for this channel; false once it has ended.
func step(mixer: NdsSoundMixer) -> bool:
	if not _starting and not _wave.loops and not mixer.is_sounding(index):
		return false
	_step_envelope()
	var level: int = _squares[velocity] + (_envelope >> 7) + decay_level + fader
	var tone: int = (key - _root) * 64 + pitch
	if sweep_pitch != 0 and sweep_at < sweep_length:
		tone += sweep_pitch * (sweep_length - sweep_at) / sweep_length
		sweep_at += int(sweeps_itself)
	var side: int = _own_pan
	var swing: int = _step_lfo()
	if swing != 0:
		match lfo_target:
			Lfo.VOLUME:
				level += swing if level > NdsSoundTables.OFF else 0
			Lfo.PAN:
				side += swing
			Lfo.PITCH:
				tone += swing
	if stage == Stage.RELEASE and level <= NdsSoundTables.FLOOR:
		return false
	if pan_range != FULL:
		side = (side * pan_range + 0x40) >> 7
	_play(mixer, _registers[clampi(level, NdsSoundTables.FLOOR, 0) - NdsSoundTables.FLOOR], clampi(side + pan + NdsSoundMixer.MONO, 0, 127), tone)
	return true


func _play(mixer: NdsSoundMixer, volume: int, side: int, tone: int) -> void:
	var timer: int = _timer
	if tone != _pitched or timer == 0:
		timer = NdsSoundTables.timer(_wave.timer, tone) & (0xFFFC if _even_timer else 0xFFFF)
		_pitched = tone
	if _starting:
		mixer.start(index, _wave, volume, side, timer, gain)
	else:
		if volume != register or side != _panned or stale:
			mixer.set_level(index, volume, side, gain)
		if timer != _timer:
			mixer.set_timer(index, timer)
	_starting = false
	stale = false
	register = volume
	_panned = side
	_timer = timer


func _step_envelope() -> void:
	match stage:
		Stage.SUSTAIN:
			return
		Stage.ATTACK:
			_envelope = -((-_envelope * _attack) >> 8)
			if _envelope == 0:
				stage = Stage.DECAY
		Stage.DECAY:
			_envelope -= _decay
			if _envelope <= _sustain:
				_envelope = _sustain
				stage = Stage.SUSTAIN
		Stage.RELEASE:
			_envelope -= _release


func _step_lfo() -> int:
	if _lfo_waited < lfo_delay:
		_lfo_waited += 1
		return 0
	var swing: int = 0
	if lfo_depth != 0:
		swing = _sine[_lfo_counter >> 8] * lfo_depth * lfo_range
		swing = (swing * 60 if lfo_target == Lfo.VOLUME else swing << 6) >> 14
	_lfo_counter = (_lfo_counter + (lfo_speed << 6)) % LFO_TURN
	return swing
