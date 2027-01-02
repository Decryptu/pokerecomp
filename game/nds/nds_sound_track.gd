class_name NdsSoundTrack
extends RefCounted

## One of the driver's 32 tracks (`SNDTrack`): reads a sequence's commands and plays its notes.

enum Mute { OFF, ON, RELEASE, STOP }
enum Value { BYTE, SHORT, LONG, VARIABLE, RANDOM } ## Where a command's last argument comes from.

const SOURCES: Dictionary = {0xB0: Value.SHORT, 0xC0: Value.BYTE, 0xD0: Value.BYTE, 0xE0: Value.SHORT} ## By a command's kind; the rest take a LONG.
const DEEPEST: int = 3 ## Calls and loops open at once.
const KEEP: int = 0xFF ## An envelope value the instrument's own stands for.
const UNSET: int = -1

var index: int
var in_use: bool = false
var channel_mask: int = 0xFFFF
var outer_level: int = 0 ## What the game adds: a level, a pan and a pitch.
var outer_pan: int = 0
var outer_pitch: int = 0
var changed: bool = true
var channels: Array[NdsSoundChannel] = [] ## The newest last.

var _data := PackedByteArray()
var _at: int = UNSET
var _stack := PackedInt32Array([0, 0, 0])
var _counts := PackedInt32Array([0, 0, 0])
var _depth: int = 0
var _wait: int = 0
var _note_waits: bool = true
var _waits_for_end: bool = false
var _muted: bool = false
var _tied: bool = false
var _slides: bool = false
var _condition: bool = true
var _program: int = 0
var _priority: int = 64
var _volume: int = 127
var _expression: int = 127
var _pan: int = 0
var _pan_range: int = 127
var _bend: int = 0
var _bend_range: int = 2
var _transpose: int = 0
var _attack: int = KEEP
var _decay: int = KEEP
var _sustain: int = KEEP
var _release: int = KEEP
var _slide_key: int = 60
var _slide_time: int = 0
var _sweep: int = 0
var _lfo_target: int = NdsSoundChannel.Lfo.PITCH
var _lfo_depth: int = 0
var _lfo_range: int = 1
var _lfo_speed: int = 16
var _lfo_delay: int = 0
var _squares: PackedInt32Array = NdsSoundTables.squares


func _init(number: int) -> void:
	index = number


func open(data: PackedByteArray, at: int) -> void:
	_data = data
	_at = at


func is_open() -> bool:
	return _at != UNSET


## `TrackUpdateChannel`: what the track sets on its notes, those that ran out released.
func update_channels(player: NdsSoundPlayer, releases: bool = true) -> void:
	if changed or player.changed:
		_set_channels(player)
		changed = false
	if releases:
		for channel: NdsSoundChannel in channels:
			if channel.length == 0 and channel.stage != NdsSoundChannel.Stage.RELEASE:
				channel.release()


func _set_channels(player: NdsSoundPlayer) -> void:
	var level: int = maxi(_squares[_volume & 0x7F] + _squares[_expression & 0x7F] + _squares[player.volume & 0x7F], NdsSoundTables.OFF)
	var fader: int = maxi(outer_level + player.fader, NdsSoundTables.OFF)
	var pitch: int = (_bend * (_bend_range << 6) >> 7) + outer_pitch
	var pan: int = _pan if _pan_range == 127 else (_pan * _pan_range + 0x40) >> 7
	pan = clampi(pan + outer_pan, -128, 127)
	for channel: NdsSoundChannel in channels:
		channel.fader = fader
		if channel.stage == NdsSoundChannel.Stage.RELEASE:
			continue
		channel.decay_level = level
		channel.pitch = pitch
		channel.pan = pan
		channel.pan_range = _pan_range
		channel.lfo_target = _lfo_target
		channel.lfo_depth = _lfo_depth
		channel.lfo_range = _lfo_range
		channel.lfo_speed = _lfo_speed
		channel.lfo_delay = _lfo_delay


## Lets every note go, at [param speed] when one is given.
func release_channels(player: NdsSoundPlayer, speed: int = KEEP) -> void:
	update_channels(player, false)
	for channel: NdsSoundChannel in channels:
		if speed != KEEP:
			channel.set_release(speed)
		channel.release()
		channel.owner = NdsSoundArchive.NONE
	channels.clear()


func wobble(depth: int, speed: int) -> void:
	_lfo_depth = depth
	_lfo_speed = speed


func mute(player: NdsSoundPlayer, mode: int) -> void:
	_muted = mode != Mute.OFF
	if mode == Mute.RELEASE:
		_release_only(player)
	elif mode == Mute.STOP:
		release_channels(player, 127)


func _release_only(player: NdsSoundPlayer) -> void: ## The notes stay the track's while they fade.
	update_channels(player, false)
	for channel: NdsSoundChannel in channels:
		channel.release()


## `TrackStepTicks`: one tick of the sequence, false once the track has ended.
func tick(player: NdsSoundPlayer, driver: NdsSoundDriver) -> bool:
	for channel: NdsSoundChannel in channels:
		channel.tick()
	if _waits_for_end:
		if not channels.is_empty():
			return true
		_waits_for_end = false
	if _wait > 0:
		_wait -= 1
	var steps: int = 0
	while _wait == 0 and not _waits_for_end:
		steps += 1
		if steps > 4096:
			push_warning("NdsSoundTrack: exceeded 4096 commands in one tick.")
			return false
		if not _run(player, driver):
			return false
	return true


func _run(player: NdsSoundPlayer, driver: NdsSoundDriver) -> bool: ## One command; false for the track's end.
	var command: int = _byte()
	var runs: bool = true
	if command == 0xA2:
		command = _byte()
		runs = _condition
	var source: int = UNSET
	if command == 0xA0 or command == 0xA1:
		source = Value.RANDOM if command == 0xA0 else Value.VARIABLE
		command = _byte()
	var kind: int = command & 0xF0
	if kind == 0x90:
		_jump(command, runs, player)
		return true
	if kind == 0xF0:
		return not runs or _close(command)
	var first: int = _byte() if command < 0x80 or kind == 0xB0 else 0
	var value: int = _value(source if source != UNSET else SOURCES.get(kind, Value.LONG), player, driver)
	if runs:
		_execute(command, first, value, player, driver)
	return true


func _execute(command: int, first: int, value: int, player: NdsSoundPlayer, driver: NdsSoundDriver) -> void: ## [param first] is a note's velocity or a variable's number.
	if command < 0x80:
		_note(clampi(command + _transpose, 0, 127), first, value, player, driver)
		return
	match command & 0xF0:
		0x80:
			if command == 0x80:
				_wait = value
			elif command == 0x81 and value < 0x10000:
				_program = value
		0xB0:
			_condition = player.compute(command, first, _short(value), driver, _condition)
		0xC0, 0xD0:
			changed = true
			if not _set_common(command, value & 0xFF):
				_set_rare(command, value & 0xFF, player)
		0xE0:
			_set_short(command, _short(value), player)


func _byte() -> int: ## A sequence cut short ends.
	var at: int = _at
	_at = at + 1
	return _data[at] if at < _data.size() else 0xFF


static func _short(value: int) -> int:
	return ((value + 0x8000) & 0xFFFF) - 0x8000


func _offset() -> int:
	return _byte() | _byte() << 8 | _byte() << 16


func _value(source: int, player: NdsSoundPlayer, driver: NdsSoundDriver) -> int:
	match source:
		Value.BYTE:
			return _byte()
		Value.SHORT:
			return _byte() | _byte() << 8
		Value.VARIABLE:
			return player.variable(_byte(), driver)
		Value.RANDOM:
			var low: int = _short(_byte() | _byte() << 8)
			var high: int = _short(_byte() | _byte() << 8)
			return (driver.random() * (high - low + 1) >> 16) + low
	var out: int = 0
	while _at < _data.size():
		var byte: int = _byte()
		out = out << 7 | byte & 0x7F
		if byte < 0x80:
			break
	return out


func _jump(command: int, runs: bool, player: NdsSoundPlayer) -> void:
	match command:
		0x93:
			var number: int = _byte()
			var at: int = _offset()
			var track: NdsSoundTrack = player.track(number) if runs else null
			if track != null and track != self:
				track.release_channels(player)
				track.open(_data, at)
		0x94:
			var at: int = _offset()
			_at = at if runs else _at
		0x95:
			var at: int = _offset()
			if runs and _depth < DEEPEST:
				_stack[_depth] = _at
				_depth += 1
				_at = at


func _set_common(command: int, value: int) -> bool:
	match command:
		0xC0:
			_pan = value - 0x40
		0xC1:
			_volume = value
		0xC4:
			_bend = value - (value >> 7) * 0x100
		0xC5:
			_bend_range = value
		0xCA:
			_lfo_depth = value
		0xCB:
			_lfo_speed = value
		0xCC:
			_lfo_target = value
		0xCD:
			_lfo_range = value
		0xD0:
			_attack = value
		0xD1:
			_decay = value
		0xD2:
			_sustain = value
		0xD3:
			_release = value
		0xD5:
			_expression = value
		_:
			return false
	return true


func _set_rare(command: int, value: int, player: NdsSoundPlayer) -> void:
	match command:
		0xC2:
			player.volume = value
			player.changed = true
		0xC3:
			_transpose = value - (value >> 7) * 0x100
		0xC6:
			_priority = value
		0xC7:
			_note_waits = value != 0
		0xC8:
			_tied = value != 0
			release_channels(player)
		0xC9:
			_slide_key = value + _transpose & 0xFF
			_slides = true
		0xCE:
			_slides = value != 0
		0xCF:
			_slide_time = value
		0xD4:
			if _depth < DEEPEST:
				_stack[_depth] = _at
				_counts[_depth] = value
				_depth += 1
		0xD7:
			mute(player, value)


func _set_short(command: int, value: int, player: NdsSoundPlayer) -> void:
	match command:
		0xE0:
			_lfo_delay = value & 0xFFFF
			changed = true
		0xE1:
			player.tempo = value & 0xFFFF
		0xE3:
			_sweep = value


func _close(command: int) -> bool: ## The end of a call, of a loop, or of the track.
	if command == 0xFD and _depth > 0:
		_depth -= 1
		_at = _stack[_depth]
	elif command == 0xFC and _depth > 0:
		if _counts[_depth - 1] == 1:
			_depth -= 1
		else:
			_counts[_depth - 1] = maxi(_counts[_depth - 1] - 1, 0)
			_at = _stack[_depth - 1]
	return command != 0xFF


func _note(key: int, velocity: int, length: int, player: NdsSoundPlayer, driver: NdsSoundDriver) -> void:
	if not _muted:
		_play(key, velocity, length if length > 0 else -1, player, driver)
	_slide_key = key
	if _note_waits:
		_wait = length
		_waits_for_end = length == 0


func _play(key: int, velocity: int, length: int, player: NdsSoundPlayer, driver: NdsSoundDriver) -> void: ## `TrackPlayNote`.
	var channel: NdsSoundChannel = channels.back() if _tied and not channels.is_empty() else null
	if channel != null:
		channel.key = key
		channel.velocity = velocity
	else:
		channel = driver.start_note(self, player, player.bank.note(_program, key), key, velocity, -1 if _tied else length)
		if channel == null:
			return
		channels.append(channel)
	changed = true
	if _attack != KEEP:
		channel.set_attack(_attack)
	if _decay != KEEP:
		channel.set_decay(_decay)
	if _sustain != KEEP:
		channel.set_sustain(_sustain)
	if _release != KEEP:
		channel.set_release(_release)
	channel.sweep_pitch = _sweep + ((_slide_key - key) * 64 if _slides else 0)
	channel.sweep_at = 0
	channel.sweep_length = length
	channel.sweeps_itself = _slide_time != 0
	if _slide_time != 0:
		channel.sweep_length = _slide_time * _slide_time * absi(channel.sweep_pitch) >> 11


func priority_in(player: NdsSoundPlayer) -> int:
	return player.channel_priority + _priority
