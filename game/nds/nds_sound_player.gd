class_name NdsSoundPlayer
extends RefCounted

## One playing sequence: the driver's player (`SNDPlayer`) and the side of it that the sound
## library moves once a frame, its volumes and fade (`NNSSndSeqPlayer`).

const TRACKS: int = 16
const TICK: int = 240 ## Of the tempo counter, a sequence tick; 48 of them are a beat.
const FULL: int = 127
const FINE: int = 8 ## Fraction bits of the fade.

var active: bool = false
var started: bool = false
var paused: bool = false
var bank: NdsSoundBank
var tempo: int = 120
var tempo_ratio: int = 256
var volume: int = FULL
var fader: int = 0 ## The library's level over the sequence's own.
var channel_priority: int = 64
var changed: bool = true

var sequence: int = NdsSoundArchive.NONE
var group: int = 0 ## The archive's player, which bounds how many play at once.
var priority: int = 0
var own_volume: int = FULL
var stopping: bool = false
var gain: float = 0.0 ## Decibels, for its channels.
var ticks: int = 0 ## Since the sequence began (`NNS_SndPlayerGetTick`).

var _tracks: Array[NdsSoundTrack] = []
var _counter: int = TICK
var _variables := PackedInt32Array()
var _fade_from: int = FULL << FINE
var _fade_to: int = FULL << FINE
var _fade_at: int = 1
var _fade_frames: int = 1


func _init() -> void:
	_tracks.resize(TRACKS)
	_variables.resize(TRACKS)


## `SND_PrepareSeq`: [param free] hands out the driver's idle tracks, null when none is left.
func open(data: PackedByteArray, instruments: NdsSoundBank, free: Callable) -> void:
	bank = instruments
	active = true
	started = false
	paused = false
	tempo = 120
	tempo_ratio = 256
	volume = FULL
	fader = 0
	_counter = TICK
	_variables.fill(-1)
	_tracks.fill(null)
	changed = true
	stopping = false
	own_volume = FULL
	gain = 0.0
	ticks = 0
	_fade_from = FULL << FINE
	fade_to(FULL, 1)
	var mask: int = 1
	var at: int = 0
	if data.size() > 2 and data[0] == 0xFE:
		mask = data.decode_u16(1) | 1
		at = 3
	for number: int in TRACKS:
		if mask >> number & 1:
			_tracks[number] = free.call()
	if _tracks[0] != null:
		_tracks[0].open(data, at)


func track(number: int) -> NdsSoundTrack:
	return _tracks[number] if number < TRACKS else null


## The tracks of a bit mask, for what the game sets on them.
func each_track(mask: int, action: Callable) -> void:
	for number: int in TRACKS:
		if mask >> number & 1 and _tracks[number] != null:
			action.call(_tracks[number])
			_tracks[number].changed = true


## `PlayerSeqMain` then `PlayerUpdateChannel`, once a driver step.
func step(driver: NdsSoundDriver) -> void:
	if not paused:
		while _counter >= TICK:
			_counter -= TICK
			if not _tick(driver):
				stop()
				return
		_counter += tempo * tempo_ratio >> 8
	for held: NdsSoundTrack in _tracks:
		if held != null:
			held.update_channels(self)
	changed = false


func _tick(driver: NdsSoundDriver) -> bool:
	var plays: bool = false
	ticks += 1
	for number: int in TRACKS:
		var held: NdsSoundTrack = _tracks[number]
		if held == null or not held.is_open():
			continue
		if held.tick(self, driver):
			plays = true
		else:
			_stop_track(number)
	return plays


func _stop_track(number: int) -> void:
	if _tracks[number] != null:
		_tracks[number].release_channels(self)
		_tracks[number].in_use = false
		_tracks[number] = null


func stop() -> void:
	for number: int in TRACKS:
		_stop_track(number)
	active = false


func pause(on: bool) -> void: ## `SND_PauseSeq`: what sounds is cut, not held.
	paused = on
	if on:
		each_track(0xFFFF, func(held: NdsSoundTrack) -> void: held.release_channels(self, 127))


func variable(number: int, driver: NdsSoundDriver) -> int: ## The first sixteen are its own, the rest everyone's.
	return _variables[number] if number < TRACKS else driver.globals[number & 15]


func _set_variable(number: int, value: int, driver: NdsSoundDriver) -> void:
	var held: int = ((value + 0x8000) & 0xFFFF) - 0x8000
	if number < TRACKS:
		_variables[number] = held
	else:
		driver.globals[number & 15] = held


## Commands 0xB0 to 0xBD; answers the condition, which the comparisons change.
func compute(command: int, number: int, value: int, driver: NdsSoundDriver, condition: bool) -> bool:
	var held: int = variable(number, driver)
	match command:
		0xB8:
			return held == value
		0xB9:
			return held >= value
		0xBA:
			return held > value
		0xBB:
			return held <= value
		0xBC:
			return held < value
		0xBD:
			return held != value
		0xB6:
			var most: int = driver.random() * (absi(value) + 1) >> 16
			_set_variable(number, -most if value < 0 else most, driver)
		_:
			_set_variable(number, _computed(command, held, value), driver)
	return condition


static func _computed(command: int, held: int, value: int) -> int:
	match command:
		0xB0:
			return value
		0xB1:
			return held + value
		0xB2:
			return held - value
		0xB3:
			return held * value
		0xB4:
			return held / value if value != 0 else held
		0xB5:
			return held << (value & 31) if value >= 0 else held >> (-value & 31)
	return held


func fade_to(target: int, frames: int) -> void: ## `NNSi_SndFaderSet`.
	_fade_from = _faded()
	_fade_to = target << FINE
	_fade_frames = frames
	_fade_at = 0


func _faded() -> int:
	if _fade_at >= _fade_frames:
		return _fade_to
	return _fade_from + (_fade_to - _fade_from) * _fade_at / _fade_frames


## `NNSi_SndPlayerMain` for this sequence, [param group_volume] that of its player; false when
## its fade to a stop has ended.
func frame(group_volume: int) -> bool:
	_fade_at = mini(_fade_at + 1, _fade_frames)
	set_fader(group_volume)
	return not stopping or _fade_at < _fade_frames


func set_fader(group_volume: int) -> void:
	var levels: PackedInt32Array = NdsSoundTables.levels
	var level: int = maxi(levels[own_volume] + levels[group_volume] + levels[_faded() >> FINE], NdsSoundTables.OFF)
	if level != fader:
		fader = level
		changed = true
