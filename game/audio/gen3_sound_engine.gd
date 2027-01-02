class_name Gen3SoundEngine
extends RefCounted # m4a.c and m4a_1.s: the music players' sequencer and the mixer, a V-blank at a time. Needs no Node and no output.

enum Player { BGM, SE1, SE2, SE3, CRY_1, CRY_2 } # `gMPlayTable`'s four, then `gPokemonCryMusicPlayers`.

const PCM_PER_FRAME: int = 224 # SOUND_MODE_FREQ_13379.
const HOLD: int = 2 # Output samples a Direct Sound sample is held for, which leaves the Game Boy channels their upper octave.
const SAMPLES_PER_FRAME: int = PCM_PER_FRAME * HOLD
const FRAME_RATE: float = 16777216.0 / 280896.0
const MIX_RATE: float = SAMPLES_PER_FRAME * FRAME_RATE

const DIRECT_CHANNELS: int = 5 # What m4aSoundInit hands m4aSoundMode, with the volume.
const MASTER_VOLUME: int = 12
const FULL_SCALE: float = 1.0 / 128.0
const REVERB_FRAMES: int = 7 # `pcmDmaPeriod`: the frames `pcmBuffer` holds.
const REVERB_TAIL: int = 120 # Frames after the last note by which the echo has decayed out of hearing.
const CRY_TRACKS: int = 2

const PAUSED: int = 0x80000000 # `status` bits.
const TRACKS: int = 0xFFFF
const EXISTS: int = 0x80 # MPT_FLG_* bits.
const STARTS: int = 0x40
const VOLUME_CHANGED: int = 0x03
const PITCH_CHANGED: int = 0x0C
const VOLUME_SET: int = 0x01
const PITCH_SET: int = 0x04
const CENTRE: int = 0x40 # C_V.
const TEMPO_TICK: int = 150
const FULL_VOLUME: int = 256 # FADE_VOL_MAX, shifted.
const FADE_STEP: int = 16
const FADE_TEMPORARY: int = 0x01
const FADE_IN: int = 0x02

const VOICE_SPLIT: int = 0x40 # TONEDATA_TYPE_SPL and _RHY.
const VOICE_DRUMS: int = 0x80
const FIRST_COMMAND: int = 0xB1
const FIRST_RUNNING: int = 0xBD
const TIE: int = 0xCF
const WAITS: Array[int] = [
	0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24,
	28, 30, 32, 36, 40, 42, 44, 48, 52, 54, 56, 60, 64, 66, 68, 72, 76, 78, 80, 84, 88, 90, 92, 96,
] # `gClockTable`.
const KEY_RATIOS: Array[int] = [
	2147483648, 2275179671, 2410468894, 2553802834, 2705659852, 2866546760,
	3037000500, 3217589947, 3408917802, 3611622603, 3826380858, 4053909305,
] # `gFreqTable`.

var bank: Gen3SoundBank
var music_gain: float = 1.0
var effect_gain: float = 1.0
var stereo: bool = true:
	set(value): # `SetPokemonCryStereo`, which both generations of the SOUND option go through.
		stereo = value
		_cgb.stereo = value

var players: Array[MusicPlayer] = []
var tracks: Array[Track] = [] # In the address order the channel search compares.
var channels: Array[Gen3SoundChannel] = [] # Direct Sound's, then the four Game Boy ones.

var _cgb := Gen3CgbSound.new(MIX_RATE)
var _cgb_gains := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _commands: Array[Callable] = []
var _memory := PackedByteArray() # `gMPlayMemAccArea`.
var _reverb: int = 0
var _ring: Array[PackedVector2Array] = []
var _slot: int = 0
var _quiet: int = REVERB_TAIL


class MusicPlayer:
	var index: int = 0
	var header: int = -1
	var status: int = PAUSED
	var first_track: int = 0
	var track_count: int = 0
	var priority: int = 0
	var keeps_priority: bool = false
	var clock: int = 0
	var tempo: int = TEMPO_TICK # `tempoD`, scaled by `tempoU` into `tempoI`.
	var tempo_scale: int = 0x100
	var tempo_step: int = TEMPO_TICK
	var tempo_count: int = 0
	var fade_interval: int = 0
	var fade_count: int = 0
	var fade_volume: int = 0
	var code := PackedByteArray()
	var code_base: int = 0
	var voices := PackedByteArray()
	var voice_group: int = 0


class Track:
	var index: int = 0
	var flags: int = 0
	var wait: int = 0
	var pattern_level: int = 0
	var repeats: int = 0
	var gate: int = 0
	var key: int = 0
	var velocity: int = 0
	var running: int = 0
	var key_offset: int = 0 # `keyM`, with `pitM` the fraction below it.
	var pitch: int = 0
	var key_shift: int = 0
	var extra_key_shift: int = 0
	var tune: int = 0
	var extra_pitch: int = 0
	var bend: int = 0
	var bend_range: int = 2
	var right: int = 0
	var left: int = 0
	var volume: int = 0
	var extra_volume: int = 64
	var pan: int = 0
	var extra_pan: int = 0
	var modulation: int = 0 # `modM`, what the LFO adds now.
	var depth: int = 0
	var target: int = 0 # `modT`: pitch, volume or pan.
	var lfo_speed: int = 22
	var lfo_phase: int = 0
	var lfo_delay: int = 0
	var lfo_wait: int = 0
	var priority: int = 0
	var echo_volume: int = 0
	var echo_length: int = 0
	var timer: int = 0
	var sample_start: int = 0
	var at: int = 0
	var channel: int = -1
	var returns: Array[int] = [0, 0, 0]
	var voice := PackedByteArray([1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])

	func clear() -> void: # MPlayMain's reset of a track that starts.
		flags = EXISTS
		wait = 0
		pattern_level = 0
		repeats = 0
		key = 0
		velocity = 0
		running = 0
		key_offset = 0
		pitch = 0
		key_shift = 0
		extra_key_shift = 0
		tune = 0
		extra_pitch = 0
		bend = 0
		bend_range = 2
		volume = 0
		extra_volume = 64
		pan = 0
		extra_pan = 0
		modulation = 0
		depth = 0
		target = 0
		lfo_speed = 22
		lfo_phase = 0
		lfo_delay = 0
		lfo_wait = 0
		priority = 0
		echo_volume = 0
		echo_length = 0
		timer = 0
		sample_start = 0
		channel = -1
		voice = PackedByteArray([1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])


func _init(sound_bank: Gen3SoundBank) -> void:
	bank = sound_bank
	_memory.resize(256)
	for index: int in REVERB_FRAMES:
		var buffer := PackedVector2Array()
		buffer.resize(PCM_PER_FRAME)
		_ring.append(buffer)
	for index: int in DIRECT_CHANNELS:
		channels.append(Gen3SoundChannel.new())
	channels.append_array(_cgb.channels)
	for index: int in Player.size():
		var cry: bool = index >= Player.CRY_1
		if not cry and index >= bank.player_count():
			_open_player(0, false)
		else:
			_open_player(CRY_TRACKS if cry else bank.player_tracks(index), not cry and bank.player_keeps_priority(index))
	_commands.resize(TIE - FIRST_COMMAND)
	_commands.fill(_fine)
	for command: Array in [
		[0xB2, _goto], [0xB3, _pattern], [0xB4, _pattern_end], [0xB5, _repeat], [0xB9, _memory_access], [0xBA, _set_priority],
		[0xBB, _set_tempo], [0xBC, _set_key_shift], [0xBD, _set_voice], [0xBE, _set_volume], [0xBF, _set_pan], [0xC0, _set_bend],
		[0xC1, _set_bend_range], [0xC2, _set_lfo_speed], [0xC3, _set_lfo_delay], [0xC4, _set_depth], [0xC5, _set_target],
		[0xC8, _set_tune], [0xCC, _port], [0xCD, _extended], [0xCE, _end_tie],
	]:
		_commands[int(command[0]) - FIRST_COMMAND] = command[1]


func _open_player(count: int, keeps_priority: bool) -> void:
	var player := MusicPlayer.new()
	player.first_track = tracks.size()
	player.track_count = count
	player.keeps_priority = keeps_priority
	player.index = players.size()
	players.append(player)
	for _track: int in count:
		tracks.append(Track.new())
		tracks[-1].index = tracks.size() - 1


func render_frame(out: PackedVector2Array) -> void: # `m4aSoundMain`, into [constant SAMPLES_PER_FRAME] samples.
	_sequence()
	_mix_direct(_ring[_slot])
	_hold(_ring[_slot], out)
	_slot = (_slot + 1) % REVERB_FRAMES
	if _cgb.any_on():
		for index: int in _cgb.channels.size():
			_cgb_gains[index] = _gain(_cgb.channels[index]) * FULL_SCALE
		_cgb.render(out, _cgb_gains)


func skip_frame() -> void: # The same frame unheard, for a driver with no output to fill.
	_sequence()
	for index: int in DIRECT_CHANNELS:
		if channels[index].on() and channels[index].advance(bank.sound):
			channels[index].skip(PCM_PER_FRAME)
	_cgb.skip(SAMPLES_PER_FRAME)


func silent() -> bool:
	if _quiet < REVERB_TAIL or _cgb.any_on():
		return false
	return players.all(func(player: MusicPlayer) -> bool: return player.status & PAUSED or not player.status & TRACKS)


func _sequence() -> void:
	for player: MusicPlayer in players:
		if not player.status & PAUSED:
			_play(player)
	_cgb.update(bank.sound)


func _gain(channel: Gen3SoundChannel) -> float:
	return music_gain if channel.player == Player.BGM else effect_gain


func _mix_direct(out: PackedVector2Array) -> void:
	_quiet += 1
	if _reverb > 0 and _quiet < REVERB_TAIL:
		var following: PackedVector2Array = _ring[(_slot + 1) % REVERB_FRAMES]
		var scale: float = _reverb / 512.0
		for index: int in PCM_PER_FRAME:
			var echo: Vector2 = out[index] + following[index]
			var level: float = (echo.x + echo.y) * scale
			out[index] = Vector2(level, level)
	else:
		out.fill(Vector2.ZERO)
	for index: int in DIRECT_CHANNELS:
		var channel: Gen3SoundChannel = channels[index]
		if not channel.on() or not channel.advance(bank.sound):
			continue
		_quiet = 0
		var level: int = (MASTER_VOLUME + 1) * channel.envelope_volume >> 4
		var gain := Vector2(channel.left_volume * level >> 8, channel.right_volume * level >> 8) * _gain(channel) / 256.0
		if gain == Vector2.ZERO:
			channel.skip(PCM_PER_FRAME)
			continue
		channel.mix(bank.sound, out, gain if stereo else Vector2.ONE * (gain.x + gain.y) / 2.0)


func _hold(from: PackedVector2Array, out: PackedVector2Array) -> void:
	if _quiet >= REVERB_TAIL:
		out.fill(Vector2.ZERO)
		return
	for index: int in PCM_PER_FRAME:
		var sample: Vector2 = from[index] * FULL_SCALE
		out[index * HOLD] = sample
		out[index * HOLD + 1] = sample


func start_song(id: int) -> bool: # `m4aSongNumStart`.
	var header: int = bank.song_header(id)
	if header < 0:
		return false
	var parts: Array[int] = []
	for part: int in bank.sound[header]:
		parts.append(bank.address(bank.sound.decode_u32(header + 8 + part * 4)))
	var player: MusicPlayer = players[bank.song_player(id)]
	if not _may_start(player, bank.sound[header + 2]):
		return false
	player.code = bank.sound
	player.code_base = bank.base
	player.voices = bank.sound
	player.voice_group = bank.address(bank.sound.decode_u32(header + 4)) if not parts.is_empty() else 0
	_start(player, header, bank.sound[header + 2], bank.sound[header + 3], parts)
	return true


func start_song_or_change(id: int) -> void: # `m4aSongNumStartOrChange`.
	var header: int = bank.song_header(id)
	if header >= 0 and (players[bank.song_player(id)].header != header or not is_playing(bank.song_player(id))):
		start_song(id)


func stop_song(id: int) -> void: # `m4aSongNumStop`.
	var header: int = bank.song_header(id)
	if header >= 0 and players[bank.song_player(id)].header == header:
		stop(bank.song_player(id))


func _may_start(player: MusicPlayer, priority: int) -> bool: # MPlayStart's test.
	if not player.keeps_priority or player.priority <= priority:
		return true
	var starting: bool = player.header >= 0 and tracks[player.first_track].flags & STARTS != 0
	return not starting and (not player.status & TRACKS or player.status & PAUSED != 0)


func _start(player: MusicPlayer, header: int, priority: int, reverb: int, parts: Array[int]) -> void: # `MPlayStart`.
	player.status = 0
	player.header = header
	player.priority = priority
	player.clock = 0
	player.tempo = TEMPO_TICK
	player.tempo_step = TEMPO_TICK
	player.tempo_scale = 0x100
	player.tempo_count = 0
	player.fade_interval = 0
	for index: int in player.track_count:
		var track: Track = tracks[player.first_track + index]
		_stop_track(track)
		track.flags = EXISTS | STARTS if index < parts.size() else 0
		if index < parts.size():
			track.channel = -1
			track.at = parts[index]
	if reverb & 0x80:
		_reverb = reverb & 0x7F


func stop(which: Player) -> void: # `m4aMPlayStop`.
	var player: MusicPlayer = players[which]
	player.status |= PAUSED
	for track: Track in _tracks_of(player):
		_stop_track(track)


func resume(which: Player) -> void: # `MPlayContinue`.
	players[which].status &= ~PAUSED


func stop_all() -> void: # `m4aMPlayAllStop`.
	for which: int in players.size():
		stop(which)


func resume_all() -> void:
	for which: int in players.size():
		resume(which)


func is_starting(which: Player) -> bool: # A song started since the last frame, whose tracks `status` does not count yet.
	return players[which].status == 0


func has_tracks(which: Player) -> bool:
	return players[which].status & TRACKS != 0


func is_paused(which: Player) -> bool:
	return players[which].status & PAUSED != 0


func is_playing(which: Player) -> bool:
	return has_tracks(which) and not is_paused(which)


func fade_out(which: Player, speed: int, temporary: bool = false) -> void: # `m4aMPlayFadeOut` and `m4aMPlayFadeOutTemporarily`; a step every [param speed] frames, sixteen to silence.
	_fade(players[which], speed, FULL_VOLUME | (FADE_TEMPORARY if temporary else 0))


func fade_in(which: Player, speed: int) -> void: # `m4aMPlayFadeIn`.
	_fade(players[which], speed, FADE_IN)
	resume(which)


func _fade(player: MusicPlayer, speed: int, volume: int) -> void:
	player.fade_count = speed
	player.fade_interval = speed
	player.fade_volume = volume


func ready_tracks(which: Player) -> void: # `m4aMPlayImmInit`: a song just started takes the settings below at once.
	for track: Track in _tracks_of(players[which]):
		if track.flags & EXISTS and track.flags & STARTS:
			track.clear()


func set_track_volume(which: Player, volume: int) -> void: # `m4aMPlayVolumeControl` over every track; [constant FULL_VOLUME] is untouched.
	for track: Track in _tracks_of(players[which]):
		if track.flags & EXISTS:
			track.extra_volume = volume / 4
			track.flags |= VOLUME_CHANGED


func set_track_pan(which: Player, pan: int) -> void: # `m4aMPlayPanpotControl`, -128 left to 127 right.
	for track: Track in _tracks_of(players[which]):
		if track.flags & EXISTS:
			track.extra_pan = pan
			track.flags |= VOLUME_CHANGED


func set_track_pitch(which: Player, pitch: int) -> void: # `m4aMPlayPitchControl`, in 256ths of a semitone.
	for track: Track in _tracks_of(players[which]):
		if track.flags & EXISTS:
			track.extra_key_shift = pitch >> 8
			track.extra_pitch = pitch & 0xFF
			track.flags |= PITCH_CHANGED


func set_tempo_scale(which: Player, scale: int) -> void: # `m4aMPlayTempoControl`, 0x100 being the song's own.
	players[which].tempo_scale = scale
	players[which].tempo_step = players[which].tempo * scale >> 8


func start_cry(cry: int, settings: Dictionary) -> Player: # `SetPokemonCryTone` over the SetPokemonCry* [param settings]: `volume`, `pan`, `pitch`, `length`, `release`, `chorus`, `priority`, `reverse`.
	var which: Player = _cry_player()
	var player: MusicPlayer = players[which]
	var pitch: int = int(settings["pitch"]) + 0x80
	var tune: int = pitch >> 1 & 0x7F
	var chorus: int = int(settings["chorus"])
	var length: int = int(settings["length"])
	var code := PackedByteArray([0xC8, tune, 0xB2, 9, 0, 0, 0, 0xC8, tune + chorus & 0x7F])
	code.append_array([0xBD, 0, 0xBE, int(settings["volume"]) & 0x7F, 0xCD, 0x07, int(settings["release"]), 0xBF, int(settings["pan"]) + CENTRE & 0x7F])
	code.append_array([TIE, pitch >> 8 & 0x7F, 127, 0xCD, 0x0C, length & 0xFF, length >> 8, 0xCE, FIRST_COMMAND])
	player.code = code
	player.code_base = 0
	player.voices = bank.reverse_cries if settings["reverse"] else bank.cries
	player.voice_group = cry * Gen3AudioAssets.VOICE_BYTES
	var parts: Array[int] = [0]
	if chorus != 0:
		parts.append(7)
	_start(player, cry, int(settings["priority"]), 0, parts)
	return which


func _cry_player() -> Player: # A free one, else the one that has run longest.
	var oldest: Player = Player.CRY_1
	for which: Player in [Player.CRY_1, Player.CRY_2]:
		var track: Track = tracks[players[which].first_track]
		if track.flags == 0 and not is_cry_playing(which):
			return which
		if players[which].clock > players[oldest].clock:
			oldest = which
	return oldest


func is_cry_playing(which: Player) -> bool: # `IsPokemonCryPlaying`.
	var first: int = players[which].first_track
	return tracks[first].channel >= 0 and channels[tracks[first].channel].track == first


func _tracks_of(player: MusicPlayer) -> Array[Track]:
	return tracks.slice(player.first_track, player.first_track + player.track_count)


func _stop_track(track: Track) -> void: # `TrackStop`.
	if not track.flags & EXISTS:
		return
	var index: int = track.channel
	while index >= 0:
		var channel: Gen3SoundChannel = channels[index]
		if channel.status != 0:
			if index >= DIRECT_CHANNELS:
				_cgb.silence(index - DIRECT_CHANNELS)
			channel.status = 0
		channel.track = -1
		index = channel.next
	track.channel = -1


func _unlink(channel: Gen3SoundChannel) -> void: # `RealClearChain`.
	if channel.track < 0:
		return
	if channel.previous >= 0:
		channels[channel.previous].next = channel.next
	else:
		tracks[channel.track].channel = channel.next
	if channel.next >= 0:
		channels[channel.next].previous = channel.previous
	channel.track = -1


func _play(player: MusicPlayer) -> void: # `MPlayMain`.
	_advance_fade(player)
	if player.status & PAUSED:
		return
	player.tempo_count += player.tempo_step
	while player.tempo_count >= TEMPO_TICK:
		var running: int = 0
		for index: int in player.track_count:
			var track: Track = tracks[player.first_track + index]
			if track.flags & EXISTS:
				running |= 1 << index
				_tick(player, track)
		player.clock += 1
		if running == 0:
			player.status = PAUSED
			return
		player.status = running
		player.tempo_count -= TEMPO_TICK
	for index: int in player.track_count:
		var track: Track = tracks[player.first_track + index]
		if track.flags & EXISTS and track.flags & (VOLUME_CHANGED | PITCH_CHANGED):
			_apply_track(track)


func _advance_fade(player: MusicPlayer) -> void: # `FadeOutBody`.
	if player.fade_interval == 0:
		return
	player.fade_count -= 1
	if player.fade_count > 0:
		return
	player.fade_count = player.fade_interval
	if player.fade_volume & FADE_IN:
		player.fade_volume += FADE_STEP
		if player.fade_volume >= FULL_VOLUME:
			player.fade_volume = FULL_VOLUME
			player.fade_interval = 0
	else:
		player.fade_volume -= FADE_STEP
		if player.fade_volume <= 0:
			_end_fade(player)
			return
	for track: Track in _tracks_of(player):
		if track.flags & EXISTS:
			track.extra_volume = player.fade_volume >> 2
			track.flags |= VOLUME_CHANGED


func _end_fade(player: MusicPlayer) -> void:
	var temporary: bool = player.fade_volume & FADE_TEMPORARY != 0
	for track: Track in _tracks_of(player):
		_stop_track(track)
		if not temporary:
			track.flags = 0
	player.status = player.status | PAUSED if temporary else PAUSED
	player.fade_interval = 0


func _tick(player: MusicPlayer, track: Track) -> void:
	_tick_gates(track)
	if track.flags & STARTS:
		track.clear()
	var steps: int = 0
	while track.wait == 0:
		steps += 1
		if steps > 4096:
			_fine(player, track)
			return
		_command(player, track)
		if track.flags == 0:
			return
	track.wait -= 1
	if track.lfo_speed != 0 and track.depth != 0:
		_tick_lfo(track)


func _tick_gates(track: Track) -> void:
	var index: int = track.channel
	while index >= 0:
		var channel: Gen3SoundChannel = channels[index]
		if not channel.on():
			_unlink(channel)
		elif channel.gate > 0:
			channel.gate -= 1
			if channel.gate == 0:
				channel.status |= Gen3SoundChannel.STOP
		index = channel.next


func _tick_lfo(track: Track) -> void:
	if track.lfo_wait > 0:
		track.lfo_wait -= 1
		return
	var phase: int = track.lfo_phase + track.lfo_speed
	track.lfo_phase = phase & 0xFF
	var wave: int = 0x80 - phase if _signed(phase - 0x40) >= 0 else _signed(phase)
	var modulation: int = _signed(track.depth * wave >> 6)
	if modulation != track.modulation:
		track.modulation = modulation
		track.flags |= PITCH_CHANGED if track.target == 0 else VOLUME_CHANGED


static func _signed(value: int) -> int:
	return (value & 0xFF ^ 0x80) - 0x80


func _command(player: MusicPlayer, track: Track) -> void:
	var command: int = player.code[track.at]
	if command < 0x80:
		command = track.running
	else:
		track.at += 1
		if command >= FIRST_RUNNING:
			track.running = command
	if command >= TIE:
		_note(player, track, command)
	elif command >= FIRST_COMMAND:
		_commands[command - FIRST_COMMAND].call(player, track)
	else:
		track.wait = WAITS[maxi(command - 0x80, 0)]


func _read(player: MusicPlayer, track: Track) -> int:
	track.at += 1
	return player.code[track.at - 1]


func _fine(_player: MusicPlayer, track: Track) -> void:
	var index: int = track.channel
	while index >= 0:
		var channel: Gen3SoundChannel = channels[index]
		if channel.on():
			channel.status |= Gen3SoundChannel.STOP
		_unlink(channel)
		index = channel.next
	track.flags = 0


func _goto(player: MusicPlayer, track: Track) -> void:
	track.at = player.code.decode_u32(track.at) - player.code_base


func _pattern(player: MusicPlayer, track: Track) -> void:
	if track.pattern_level >= 3:
		_fine(player, track)
		return
	track.returns[track.pattern_level] = track.at + 4
	track.pattern_level += 1
	_goto(player, track)


func _pattern_end(_player: MusicPlayer, track: Track) -> void:
	if track.pattern_level > 0:
		track.pattern_level -= 1
		track.at = track.returns[track.pattern_level]


func _repeat(player: MusicPlayer, track: Track) -> void: # A count of zero repeats for good.
	var count: int = _read(player, track)
	if count > 0:
		track.repeats += 1
		if track.repeats >= count:
			track.repeats = 0
			track.at += 4
			return
	_goto(player, track)


func _memory_access(player: MusicPlayer, track: Track) -> void:
	var operation: int = _read(player, track)
	var at: int = _read(player, track)
	var value: int = _read(player, track)
	if operation in [3, 4, 5] or operation >= 12:
		value = _memory[value]
	match operation:
		0, 3: _memory[at] = value
		1, 4: _memory[at] = _memory[at] + value & 0xFF
		2, 5: _memory[at] = _memory[at] - value & 0xFF
		_:
			if operation > 17:
				return
			if _compare((operation - 6) % 6, _memory[at], value):
				_goto(player, track)
			else:
				track.at += 4


static func _compare(test: int, left: int, right: int) -> bool:
	return [left == right, left != right, left > right, left >= right, left <= right, left < right][test]


func _set_priority(player: MusicPlayer, track: Track) -> void:
	track.priority = _read(player, track)


func _set_tempo(player: MusicPlayer, track: Track) -> void:
	player.tempo = _read(player, track) * 2
	player.tempo_step = player.tempo * player.tempo_scale >> 8


func _set_key_shift(player: MusicPlayer, track: Track) -> void:
	track.key_shift = _signed(_read(player, track))
	track.flags |= PITCH_CHANGED


func _set_voice(player: MusicPlayer, track: Track) -> void:
	var at: int = player.voice_group + _read(player, track) * Gen3AudioAssets.VOICE_BYTES
	if at >= 0 and at + Gen3AudioAssets.VOICE_BYTES <= player.voices.size():
		track.voice = player.voices.slice(at, at + Gen3AudioAssets.VOICE_BYTES)


func _set_volume(player: MusicPlayer, track: Track) -> void:
	track.volume = _read(player, track)
	track.flags |= VOLUME_CHANGED


func _set_pan(player: MusicPlayer, track: Track) -> void:
	track.pan = _read(player, track) - CENTRE
	track.flags |= VOLUME_CHANGED


func _set_bend(player: MusicPlayer, track: Track) -> void:
	track.bend = _read(player, track) - CENTRE
	track.flags |= PITCH_CHANGED


func _set_bend_range(player: MusicPlayer, track: Track) -> void:
	track.bend_range = _read(player, track)
	track.flags |= PITCH_CHANGED


func _set_lfo_speed(player: MusicPlayer, track: Track) -> void:
	track.lfo_speed = _read(player, track)
	if track.lfo_speed == 0:
		_clear_modulation(track)


func _set_lfo_delay(player: MusicPlayer, track: Track) -> void:
	track.lfo_delay = _read(player, track)


func _set_depth(player: MusicPlayer, track: Track) -> void:
	track.depth = _read(player, track)
	if track.depth == 0:
		_clear_modulation(track)


func _set_target(player: MusicPlayer, track: Track) -> void:
	var target: int = _read(player, track)
	if target != track.target:
		track.target = target
		track.flags |= VOLUME_CHANGED | PITCH_CHANGED


func _set_tune(player: MusicPlayer, track: Track) -> void:
	track.tune = _read(player, track) - CENTRE
	track.flags |= PITCH_CHANGED


func _port(_player: MusicPlayer, track: Track) -> void: # Pokes a sound register, which no song does.
	track.at += 2


func _extended(player: MusicPlayer, track: Track) -> void: # `gXcmdTable`; the ones past the volume write the track's own copy of its voice.
	var command: int = _read(player, track)
	match command:
		1:
			for index: int in 4:
				track.voice[4 + index] = _read(player, track)
		2: track.voice[0] = _read(player, track)
		4, 5, 6, 7: track.voice[command + 4] = _read(player, track)
		8: track.echo_volume = _read(player, track)
		9: track.echo_length = _read(player, track)
		10: track.voice[2] = _read(player, track)
		11: track.voice[3] = _read(player, track)
		12: _wait_long(player, track)
		13:
			track.sample_start = player.code.decode_u32(track.at)
			track.at += 4
		_: _fine(player, track)


func _wait_long(player: MusicPlayer, track: Track) -> void: # `ply_xwait`, which reads itself again every tick until its count is up.
	if track.timer < player.code.decode_u16(track.at):
		track.timer += 1
		track.at -= 2
		track.wait = 1
	else:
		track.timer = 0
		track.at += 2


func _end_tie(player: MusicPlayer, track: Track) -> void:
	if player.code[track.at] < 0x80:
		track.key = _read(player, track)
	var index: int = track.channel
	while index >= 0:
		var channel: Gen3SoundChannel = channels[index]
		if channel.status & (Gen3SoundChannel.START | Gen3SoundChannel.ENVELOPE) and not channel.status & Gen3SoundChannel.STOP \
				and channel.midi_key == track.key:
			channel.status |= Gen3SoundChannel.STOP
			return
		index = channel.next


func _clear_modulation(track: Track) -> void:
	track.modulation = 0
	track.lfo_phase = 0
	track.flags |= PITCH_CHANGED if track.target == 0 else VOLUME_CHANGED


func _apply_track(track: Track) -> void: # The last part of MPlayMain: a changed track moves the notes it still holds.
	_set_volume_and_pitch(track)
	var index: int = track.channel
	while index >= 0:
		var channel: Gen3SoundChannel = channels[index]
		if not channel.on():
			_unlink(channel)
			index = channel.next
			continue
		if track.flags & VOLUME_CHANGED:
			channel.set_volume(track.right, track.left)
			channel.modify |= Gen3CgbSound.MODIFY_VOLUME
		if track.flags & PITCH_CHANGED:
			_tune(channel, index, track)
			channel.modify |= Gen3CgbSound.MODIFY_PITCH
		index = channel.next
	track.flags &= 0xF0


func _tune(channel: Gen3SoundChannel, index: int, track: Track) -> void:
	var key: int = maxi(channel.key + track.key_offset, 0)
	if index >= DIRECT_CHANNELS:
		channel.frequency = Gen3CgbSound.key_frequency(index - DIRECT_CHANNELS, key, track.pitch)
	elif channel.wave >= 0:
		channel.set_frequency(key_frequency(bank.sound.decode_u32(channel.wave + 4), key, track.pitch))


static func key_frequency(wave_frequency: int, key: int, fine: int) -> int: # `MidiKeyToFreq`, whose wave frequencies are in 1024ths of a hertz at middle C.
	if key > 178:
		key = 178
		fine = 255
	var low: int = KEY_RATIOS[key % 12] >> (14 - key / 12)
	var high: int = KEY_RATIOS[(key + 1) % 12] >> (14 - (key + 1) / 12)
	return wave_frequency * (low + ((high - low) * fine >> 8)) >> 32


func _set_volume_and_pitch(track: Track) -> void: # `TrkVolPitSet`.
	if track.flags & VOLUME_SET:
		var volume: int = track.volume * track.extra_volume >> 5
		if track.target == 1:
			volume = volume * (track.modulation + 128) >> 7
		var pan: int = 2 * track.pan + track.extra_pan + (track.modulation if track.target == 2 else 0)
		pan = clampi(pan, -128, 127)
		track.right = ((pan + 128) * volume >> 8) & 0xFF
		track.left = ((127 - pan) * volume >> 8) & 0xFF
	if track.flags & PITCH_SET:
		var pitch: int = (track.tune + track.bend * track.bend_range) * 4 + (track.key_shift + track.extra_key_shift << 8) + track.extra_pitch
		if track.target == 0:
			pitch += 16 * track.modulation
		track.key_offset = _signed(pitch >> 8)
		track.pitch = pitch & 0xFF
	track.flags &= ~(VOLUME_SET | PITCH_SET)


func _note(player: MusicPlayer, track: Track, command: int) -> void: # `ply_note`.
	track.gate = WAITS[command - TIE]
	if player.code[track.at] < 0x80:
		track.key = _read(player, track)
		if player.code[track.at] < 0x80:
			track.velocity = _read(player, track)
			if player.code[track.at] < 0x80:
				track.gate = track.gate + _read(player, track) & 0xFF
	var voice: PackedByteArray = track.voice
	var key: int = track.key
	var pan: int = 0
	if voice[0] & (VOICE_SPLIT | VOICE_DRUMS):
		voice = _sub_voice(voice, key)
		if voice.is_empty():
			return
		if track.voice[0] & VOICE_DRUMS:
			key = voice[1]
			pan = (voice[3] - 0xC0) * 2 if voice[3] & 0x80 else 0
	var priority: int = mini(player.priority + track.priority, 0xFF)
	var index: int = _free_channel(voice[0] & Gen3SoundChannel.TYPE_CGB, priority, track.index)
	if index < 0:
		return
	var channel: Gen3SoundChannel = channels[index]
	_link(channel, index, track)
	channel.player = player.index
	channel.priority = priority
	channel.key = key
	channel.rhythm_pan = pan
	_begin_note(channel, index, track, voice)


func _sub_voice(voice: PackedByteArray, key: int) -> PackedByteArray: # A key split's or a drum kit's row; empty is no note.
	var row: int = key
	if voice[0] & VOICE_SPLIT:
		var split: int = voice.decode_u32(8) - bank.base + key
		if split < 0 or split >= bank.sound.size():
			return PackedByteArray()
		row = bank.sound[split]
	var at: int = voice.decode_u32(4) - bank.base + row * Gen3AudioAssets.VOICE_BYTES
	if at < 0 or at + Gen3AudioAssets.VOICE_BYTES > bank.sound.size() or bank.sound[at] & (VOICE_SPLIT | VOICE_DRUMS):
		return PackedByteArray()
	return bank.sound.slice(at, at + Gen3AudioAssets.VOICE_BYTES)


func _free_channel(cgb: int, priority: int, owner: int) -> int: # -1 when nothing of a lower or the same priority can be taken.
	if cgb == 0:
		return _free_direct_channel(priority, owner)
	if cgb > 4:
		return -1
	var channel: Gen3SoundChannel = channels[DIRECT_CHANNELS + cgb - 1]
	if channel.on() and not channel.status & Gen3SoundChannel.STOP \
			and (channel.priority > priority or (channel.priority == priority and channel.track < owner)):
		return -1
	return DIRECT_CHANNELS + cgb - 1


func _free_direct_channel(priority: int, owner: int) -> int: # An idle one, else a releasing one, else the least, and of equals the one whose track lies furthest on.
	var best: int = -1
	var releasing: bool = false
	for index: int in DIRECT_CHANNELS:
		var channel: Gen3SoundChannel = channels[index]
		if not channel.on():
			return index
		var stopped: bool = channel.status & Gen3SoundChannel.STOP != 0
		if releasing and not stopped:
			continue
		var takes: bool = channel.priority < priority or (channel.priority == priority and channel.track >= owner)
		if stopped and not releasing:
			releasing = true
			takes = true
		if takes:
			priority = channel.priority
			owner = channel.track
			best = index
	return best


func _link(channel: Gen3SoundChannel, index: int, track: Track) -> void:
	_unlink(channel)
	channel.previous = -1
	channel.next = track.channel
	if track.channel >= 0:
		channels[track.channel].previous = index
	track.channel = index
	channel.track = track.index


func _begin_note(channel: Gen3SoundChannel, index: int, track: Track, voice: PackedByteArray) -> void:
	track.lfo_wait = track.lfo_delay
	if track.lfo_delay != 0:
		_clear_modulation(track)
	_set_volume_and_pitch(track)
	channel.gate = track.gate
	channel.midi_key = track.key
	channel.velocity = track.velocity
	channel.type = voice[0]
	channel.attack = voice[8]
	channel.decay = voice[9]
	channel.sustain = voice[10]
	channel.release = voice[11]
	channel.echo_volume = track.echo_volume
	channel.echo_length = track.echo_length
	channel.set_volume(track.right, track.left)
	channel.wave = voice.decode_u32(4)
	if index < DIRECT_CHANNELS or index == DIRECT_CHANNELS + Gen3CgbSound.WAVE_CHANNEL:
		channel.wave = bank.address(channel.wave)
	channel.length = voice[2]
	channel.sweep = 8 if voice[3] & 0x80 or not voice[3] & 0x70 else voice[3]
	channel.start_at = track.sample_start
	_tune(channel, index, track)
	channel.status = Gen3SoundChannel.START
	track.flags &= 0xF0
