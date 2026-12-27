class_name NdsSound
extends RefCounted

## The sound library a Nintendo DS game calls (`NNS_SND`): plays an archive's sequences by number and moves their volumes once a frame, over
## [NdsSoundDriver]. A handle names the sequence last started through it. Ported from the disassembly of `NNS_SND_player.s` and `NNS_SND_fader.s`.

const NONE: int = NdsSoundArchive.NONE
const EVERY_TRACK: int = 0xFFFF
const ECHO_CHANNELS: int = 0xA ## The two that play what the hardware captures.
const ECHO_SECONDS: float = 1024.0 / 16000.0

var archive: NdsSoundArchive
var driver: NdsSoundDriver
var channel_masks := PackedInt32Array() ## By the archive's player: where its next sequence may sound.
var most: Dictionary[int, int] = {} ## How many sequences a player may hold, where a game does not leave that to the archive.

var recording: NdsSoundRecording ## The one played, if any.
var _handles: Array[NdsSoundPlayer] = []
var _volumes := PackedInt32Array()
var _order: Array[NdsSoundPlayer] = [] ## Those playing, the first to give way first.
var _due: float = 0.0
var _out := PackedVector2Array()


func _init(from: NdsSoundArchive, handles: int) -> void:
	archive = from
	driver = NdsSoundDriver.new(from)
	_handles.resize(handles)
	for player: int in NdsSoundDriver.PLAYERS:
		channel_masks.append(archive.channel_mask(player))
	_volumes.resize(NdsSoundDriver.PLAYERS)
	_volumes.fill(NdsSoundPlayer.FULL)


## `NNS_SndArcPlayerStartSeqEx`: [param group] and [param bank] stand in for the sequence's own
## player and bank. False when it is unknown, or what plays there matters more.
func start(handle: int, sequence: int, group: int = NONE, bank: int = NONE) -> bool:
	if not archive.has_sequence(sequence):
		return false
	var into: int = group if group != NONE else archive.field(sequence, NdsSoundArchive.Row.PLAYER)
	var player: NdsSoundPlayer = _allocate(into, archive.field(sequence, NdsSoundArchive.Row.PLAYER_PRIORITY))
	_handles[handle] = null
	if player == null:
		return false
	var instruments: int = bank if archive.bank_member(bank) != NONE else archive.field(sequence, NdsSoundArchive.Row.BANK)
	player.open(archive.sequence(sequence), archive.bank(instruments), driver.free_track)
	if channel_masks[into] != 0:
		player.each_track(EVERY_TRACK, func(track: NdsSoundTrack) -> void: track.channel_mask = channel_masks[into])
	player.sequence = sequence
	player.own_volume = archive.field(sequence, NdsSoundArchive.Row.VOLUME) & 0x7F
	player.channel_priority = archive.field(sequence, NdsSoundArchive.Row.CHANNEL_PRIORITY)
	player.set_fader(_volumes[into])
	player.started = true
	_handles[handle] = player
	return true


func _allocate(group: int, priority: int) -> NdsSoundPlayer:
	if group < 0 or group >= _volumes.size():
		return null
	var held: Array[NdsSoundPlayer] = _order.filter(func(player: NdsSoundPlayer) -> bool: return player.group == group)
	if held.size() >= int(most.get(group, archive.most_sequences(group))) and not _give_way(held[0], priority) \
			or _order.size() >= NdsSoundDriver.PLAYERS and not _give_way(_order[0], priority):
		return null
	for player: NdsSoundPlayer in driver.players:
		if player not in _order:
			player.group = group
			player.priority = priority
			_insert(player)
			return player
	return null


func _give_way(player: NdsSoundPlayer, priority: int) -> bool:
	if priority < player.priority:
		return false
	_cut(player)
	return true


func _insert(player: NdsSoundPlayer) -> void:
	var at: int = 0
	while at < _order.size() and _order[at].priority <= player.priority:
		at += 1
	_order.insert(at, player)


## Ends a sequence without the tail of its notes.
func _cut(player: NdsSoundPlayer) -> void:
	if player.active:
		player.fader = NdsSoundTables.FLOOR
		player.changed = true
		player.stop()
	_forget(player)


func _forget(player: NdsSoundPlayer) -> void:
	_order.erase(player)
	for handle: int in _handles.size():
		if _handles[handle] == player:
			_handles[handle] = null


## The sequence under a handle, null once it has ended.
func held(handle: int) -> NdsSoundPlayer:
	return _handles[handle]


func let_go(handle: int) -> void: ## The sequence plays on, out of the handle's reach.
	_handles[handle] = null


func sequence_of(handle: int) -> int:
	return _handles[handle].sequence if _handles[handle] != null else NONE


func count(group: int) -> int: ## How many sequences the archive's player holds.
	var out: int = 0
	for player: NdsSoundPlayer in _order:
		out += int(player.group == group)
	return out


func stop(handle: int, frames: int = 0) -> void:
	_stop(_handles[handle], frames)


func stop_sequence(sequence: int, frames: int = 0) -> void:
	for player: NdsSoundPlayer in _order.duplicate():
		if player.sequence == sequence:
			_stop(player, frames)


func stop_all(frames: int = 0) -> void:
	for player: NdsSoundPlayer in _order.duplicate():
		_stop(player, frames)


func _stop(player: NdsSoundPlayer, frames: int) -> void:
	if player == null:
		return
	if frames == 0:
		_cut(player)
		return
	player.fade_to(0, frames)
	player.priority = 0
	player.stopping = true
	_order.erase(player)
	_insert(player)


func pause(handle: int, on: bool) -> void:
	var player: NdsSoundPlayer = _handles[handle]
	if player != null and player.paused != on:
		player.pause(on)


func move_volume(handle: int, volume: int, frames: int) -> void: ## 0 to 127.
	var player: NdsSoundPlayer = _handles[handle]
	if player != null and not player.stopping:
		player.fade_to(volume, frames)


func set_own_volume(handle: int, volume: int) -> void: ## In place of the archive's for the sequence.
	if _handles[handle] != null:
		_handles[handle].own_volume = clampi(volume, 0, NdsSoundPlayer.FULL)


func set_group_volume(group: int, volume: int) -> void:
	_volumes[group] = clampi(volume, 0, NdsSoundPlayer.FULL)


func set_pan(handle: int, pan: int, tracks: int = EVERY_TRACK) -> void: ## -128 to 127, over the tracks' own.
	if _handles[handle] != null:
		_handles[handle].each_track(tracks, func(track: NdsSoundTrack) -> void: track.outer_pan = pan)


func set_pitch(handle: int, pitch: int, tracks: int = EVERY_TRACK) -> void: ## 64 is a semitone.
	if _handles[handle] != null:
		_handles[handle].each_track(tracks, func(track: NdsSoundTrack) -> void: track.outer_pitch = pitch)


func set_track_volume(handle: int, volume: int, tracks: int = EVERY_TRACK) -> void: ## Over what the sequence itself gives them.
	if _handles[handle] != null:
		var level: int = NdsSoundTables.levels[clampi(volume, 0, NdsSoundPlayer.FULL)]
		_handles[handle].each_track(tracks, func(track: NdsSoundTrack) -> void: track.outer_level = level)


func set_wobble(handle: int, depth: int, speed: int, tracks: int = EVERY_TRACK) -> void: ## Until the sequence sets its own.
	if _handles[handle] != null:
		_handles[handle].each_track(tracks, func(track: NdsSoundTrack) -> void: track.wobble(depth, speed))


func play_recording(id: int, gain: float) -> bool: ## `NNS_SndArcStrmStart`; [param gain] in decibels.
	if recording != null:
		recording.stop()
	recording = NdsSoundRecording.open(archive.recording(id), driver.mixer, gain)
	return recording != null


func set_tempo(handle: int, ratio: int) -> void: ## 256 is the sequence's own.
	if _handles[handle] != null:
		_handles[handle].tempo_ratio = ratio


func set_channels(handle: int, mask: int, tracks: int = EVERY_TRACK) -> void:
	if _handles[handle] != null:
		_handles[handle].each_track(tracks, func(track: NdsSoundTrack) -> void: track.channel_mask = mask)


## `NNS_SndCaptureStartReverb` at [param volume], 0 to 127; 0 ends it.
func set_echo(volume: int) -> void:
	driver.mixer.set_echo(ECHO_SECONDS, volume / 128.0)
	if volume > 0:
		driver.lock(ECHO_CHANNELS)
	else:
		driver.unlock(ECHO_CHANNELS)


## `NNS_SndMain`, once a frame of the game's sound system.
func frame() -> void:
	if recording != null and not recording.frame():
		recording = null
	for player: NdsSoundPlayer in _order.duplicate():
		if not player.active:
			_forget(player)
		elif not player.frame(_volumes[player.group]):
			_cut(player)


## One step of the driver and its sound, some 230 samples at 44100 Hz; the array is used again by the next call.
func render() -> PackedVector2Array:
	driver.step()
	_due += driver.mixer.rate * NdsSoundTables.TICK_CYCLES / NdsSoundTables.TICK_CLOCK
	var samples: int = int(_due)
	_due -= samples
	if _out.size() != samples:
		_out.resize(samples)
	driver.mixer.mix(_out)
	return _out
