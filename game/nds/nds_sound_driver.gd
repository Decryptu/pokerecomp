class_name NdsSoundDriver
extends RefCounted

## NitroSDK's ARM7 sound driver: sixteen sequence players share 32 tracks and sixteen channels,
## all stepped 192 times a second. Ported from pret's `SND_seq.c`, `SND_exChannel.c` and `SND_bank.c`.

const PLAYERS: int = 16
const TRACKS: int = 32
const ORDER: Array[int] = [4, 5, 6, 7, 2, 0, 3, 1, 8, 9, 10, 11, 14, 12, 15, 13] ## `sChannelAllocationOrder`.
const SQUARE_CHANNELS: int = 0x3F00
const NOISE_CHANNELS: int = 0xC000

var archive: NdsSoundArchive
var mixer := NdsSoundMixer.new()
var players: Array[NdsSoundPlayer] = []
var channels: Array[NdsSoundChannel] = []
var globals := PackedInt32Array()

var _tracks: Array[NdsSoundTrack] = []
var _locked: int = 0
var _random: int = 0x12345678


func _init(from: NdsSoundArchive) -> void:
	archive = from
	for index: int in PLAYERS:
		players.append(NdsSoundPlayer.new())
	for index: int in TRACKS:
		_tracks.append(NdsSoundTrack.new(index))
	for index: int in NdsSoundMixer.CHANNELS:
		channels.append(NdsSoundChannel.new(index))
	globals.resize(NdsSoundPlayer.TRACKS)
	globals.fill(-1)


func free_track() -> NdsSoundTrack: ## A fresh one, or null when all are in use.
	for index: int in TRACKS:
		if not _tracks[index].in_use:
			_tracks[index] = NdsSoundTrack.new(index)
			_tracks[index].in_use = true
			return _tracks[index]
	return null


func step() -> void:
	for player: NdsSoundPlayer in players:
		if player.active and player.started:
			player.step(self)
	for channel: NdsSoundChannel in channels:
		if channel.active and not channel.step(mixer):
			_end(channel)
	random()


func random() -> int: ## `SND_CalcRandom`, 16 bits.
	_random = (_random * 1664525 + 1013904223) & 0xFFFFFFFF
	return _random >> 16


## Null when the note has no sound, or no channel may give way to it.
func start_note(track: NdsSoundTrack, player: NdsSoundPlayer, note: PackedInt32Array, key: int, velocity: int, length: int) -> NdsSoundChannel:
	if note.is_empty():
		return null
	var allowed: int = 0xFFFF
	match note[NdsSoundBank.Note.KIND]:
		NdsSoundBank.Kind.PSG:
			allowed = SQUARE_CHANNELS
		NdsSoundBank.Kind.NOISE:
			allowed = NOISE_CHANNELS
	var channel: NdsSoundChannel = _allocate(allowed & track.channel_mask & ~_locked, track.priority_in(player))
	if channel == null:
		return null
	var wave: NdsSoundWave = _wave(note)
	if wave == null:
		channel.priority = 0
		return null
	channel.set_up(track.priority_in(player), track.index)
	channel.gain = player.gain
	channel.start(note, wave, key, velocity, length)
	return channel


func _wave(note: PackedInt32Array) -> NdsSoundWave:
	match note[NdsSoundBank.Note.KIND]:
		NdsSoundBank.Kind.PSG:
			return NdsSoundWave.square(note[NdsSoundBank.Note.WAVE] & 7)
		NdsSoundBank.Kind.NOISE:
			return NdsSoundWave.noise()
	return archive.wave(note[NdsSoundBank.Note.ARCHIVE], note[NdsSoundBank.Note.WAVE])


## `SND_AllocExChannel`: the least important channel of [param mask], the quieter of two alike.
func _allocate(mask: int, priority: int) -> NdsSoundChannel:
	var chosen: NdsSoundChannel = null
	for index: int in ORDER:
		if mask >> index & 1 == 0:
			continue
		var channel: NdsSoundChannel = channels[index]
		if chosen == null or channel.priority < chosen.priority \
				or channel.priority == chosen.priority and _loudness(channel) < _loudness(chosen):
			chosen = channel
	if chosen == null or priority < chosen.priority:
		return null
	_take(chosen)
	return chosen


static func _loudness(channel: NdsSoundChannel) -> int:
	return (channel.register & 0xFF) << 4 >> NdsSoundTables.SHIFTS[channel.register >> 8]


func _take(channel: NdsSoundChannel) -> void: ## Silences it, and its track forgets it.
	if channel.owner != NdsSoundArchive.NONE:
		_tracks[channel.owner].channels.erase(channel)
		channel.owner = NdsSoundArchive.NONE
	mixer.stop(channel.index)
	channel.active = false


func _end(channel: NdsSoundChannel) -> void:
	_take(channel)
	channel.priority = 0
	channel.register = 0


## Keeps [param mask] for what plays without a sequence.
func lock(mask: int) -> void:
	for channel: NdsSoundChannel in channels:
		if mask >> channel.index & 1:
			_end(channel)
	_locked |= mask


func unlock(mask: int) -> void:
	_locked &= ~mask


func set_stereo(on: bool) -> void:
	mixer.stereo = on
	for channel: NdsSoundChannel in channels:
		channel.stale = true


func set_gain(player: NdsSoundPlayer, gain: float) -> void: ## Decibels, on what already sounds too.
	player.gain = gain
	player.each_track(0xFFFF, func(track: NdsSoundTrack) -> void:
		for channel: NdsSoundChannel in track.channels:
			channel.gain = gain)
