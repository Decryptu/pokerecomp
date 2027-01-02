class_name Gen5AudioEngine
extends Gen4AudioEngine

## The same for Black, White and their sequels, whose archive has one player of songs, five of effects and one apart. What the field asks of its song
## waits in line, for a fade to end or the song before to be put aside; the song put aside goes on from where it was. A frame is a sixtieth.

enum Ask { FADE_IN, FADE_OUT, PUSH, POP, CHANGE, PLAY }
enum Phase { EMPTY, PLAYING, SILENT, FADING_OUT, FADING_IN, PUSHING, POPPING, POPPED, CHANGING_OUT, CHANGING_IN }

const SONG_PLAYER: int = 0
const APART: int = 6 ## The title's songs have a player to themselves.
const OWN_EFFECTS: Array[int] = [1, 2, 3, 4, 5] ## Handles and players alike.
const FIRST_SONG: int = 6 ## The handle of the song under all others.
const DEPTH: int = 6
const NOTHING: String = "SEQ_BGM_SILENCE_FIELD"
const JINGLE_FADES: Array[int] = [6, 0, 6] ## The song before it down, then nothing, then the song back.
const AFTER: Dictionary = { ## What may stand in line behind each.
	Ask.FADE_OUT: [Ask.FADE_IN, Ask.PLAY], Ask.PUSH: [Ask.POP, Ask.CHANGE, Ask.PLAY],
}
const IN_PHASE: Dictionary = { ## What each phase takes from the line; the others take nothing.
	Phase.EMPTY: [Ask.POP, Ask.CHANGE, Ask.PLAY], Phase.PLAYING: [Ask.FADE_IN, Ask.FADE_OUT, Ask.PUSH, Ask.POP, Ask.CHANGE, Ask.PLAY],
	Phase.SILENT: [Ask.FADE_IN, Ask.PLAY], Phase.CHANGING_OUT: [Ask.CHANGE], Phase.CHANGING_IN: [Ask.CHANGE],
}
const LOOPED: Array[String] = [ ## The noises of a place that go on until they are stopped, and come back after a script's song.
	"SEQ_SE_FLD_25", "SEQ_SE_FLD_31", "SEQ_SE_FLD_32", "SEQ_SE_FLD_84", "SEQ_SE_FLD_85", "SEQ_SE_FLD_111", "SEQ_SE_FLD_116", "SEQ_SE_FLD_174",
	"SEQ_SE_GYM_H02", "SEQ_SE_SW_CATTLEYA_03",
]
const HELD_BY_SCRIPT: int = 1
const HELD_BY_SONG: int = 2

var ensemble: Gen5Ensemble

var _phase: Phase = Phase.EMPTY
var _line: Array[Dictionary] = []
var _doing: Dictionary = {}
var _songs: Array[int] = [NONE] ## The last is the one heard.
var _jingle: bool = false
var _jingle_over: bool = false ## It has run, and the song before it is on its way back.
var _master := Vector4i(VOLUME_MAX, VOLUME_MAX, 0, 0) ## From, to, frames and the frame of the songs' own volume.
var _places: Dictionary[int, Array] = {} ## By player, a noise that goes on and its volume.
var _held: int = 0


func _init(archive: NdsSoundArchive, of_family: StringName, files: Gen4Files) -> void:
	super(archive, of_family, PackedByteArray(), FIRST_SONG + DEPTH)
	sound.most[SONG_PLAYER] = DEPTH
	frame_steps = DRIVER_STEPS / 2
	cries = Gen5AudioCries.new(self, files)
	ensemble = Gen5Ensemble.new(files)


func gain_of(player: int) -> float:
	return maxf(linear_to_db(music_gain if player in [SONG_PLAYER, APART] else effect_gain), NdsSoundTables.MUTE_DB)


func cry_gain() -> float:
	return gain_of(OWN_EFFECTS[0])


func _song() -> int: ## The handle.
	return FIRST_SONG + _songs.size() - 1


func _handle_of(id: int) -> int:
	var player: int = player_of(id)
	return player if player in OWN_EFFECTS else _song() if player != NdsSound.NONE else NdsSound.NONE


func ask(what: Ask, id: int = NONE, out: int = 0, back: int = 0, deep: bool = false) -> void:
	var before: Dictionary = _line.back() if not _line.is_empty() else _doing
	var allowed: Array = Ask.values()
	if not before.is_empty():
		allowed = AFTER.get(before["what"], allowed)
	elif IN_PHASE.has(_phase):
		allowed = IN_PHASE[_phase]
	if what in allowed:
		_line.append({"what": what, "id": id, "out": out, "in": back, "deep": deep})


func is_busy() -> bool:
	return not _line.is_empty() or not _doing.is_empty()


func play_music(id: int, _own_bank: bool = false) -> bool: ## Once what is in line is done.
	if id == NONE:
		stop_music()
		return true
	ask(Ask.PLAY, id)
	return player_of(id) != NdsSound.NONE


func enter_scene(_new_scene: int, id: int = NONE) -> bool:
	return id != NONE and play_music(id)


func swap_music(id: int) -> void:
	push_music(id, 0)


func push_music(id: int, frames: int = JINGLE_FADES[0]) -> void: ## The song heard is put aside, and [param id] played if there is one.
	ask(Ask.PUSH, NONE, frames)
	if id != NONE:
		ask(Ask.PLAY, id)


func pop_music(out: int, back: int) -> void:
	ask(Ask.POP, NONE, out, back)


func change_music(id: int, out: int, back: int) -> void: ## Nothing when it is heard already.
	ask(Ask.CHANGE, id, out, back)


func fade_out_music(_volume: int, frames: int) -> void:
	ask(Ask.FADE_OUT, NONE, frames)
	ask(Ask.PLAY, sound.archive.id_of(NOTHING))


func fade_in_music(_volume: int, frames: int, _from_silence: bool = true) -> void:
	ask(Ask.FADE_IN, NONE, 0, frames)


func fade_to_music(id: int, out_frames: int, _wait_frames: int = 0, in_frames: int = 0) -> void:
	if in_frames > 0:
		change_music(id, out_frames, in_frames)
		return
	ask(Ask.FADE_OUT, NONE, out_frames)
	ask(Ask.PLAY, id)


func stop_music(frames: int = 0, _id: int = NONE) -> void:
	if frames > 0:
		ask(Ask.FADE_OUT, NONE, frames)
		return
	_line.clear()
	_doing = {}
	_fade_left = 0
	_jingle = false
	_jingle_over = false
	_cut()
	_phase = Phase.EMPTY


func _cut() -> void:
	sound.stop(_song())
	_songs[-1] = NONE
	music = NONE


func pause_music(on: bool, _player: int = NdsSound.NONE) -> void:
	sound.pause(_song(), on)


func fade_songs(volume: int, frames: int) -> void: ## All the songs' own volume, whichever plays: `FieldSound_SetPlayerVolumeFade`.
	_master = Vector4i(_songs_volume(), volume, frames, 0)
	if frames == 0:
		sound.set_group_volume(SONG_PLAYER, volume)


func _songs_volume() -> int:
	return _master.y if _master.w >= _master.z else _master.x + (_master.y - _master.x) * _master.w / _master.z


func set_tracks(tracks: int, volume: int) -> void: ## Of the song heard.
	sound.set_track_volume(_song(), volume, tracks)


func bend_song(change: Dictionary) -> void:
	_bend(_song(), change)


func adjust(id: int, change: Dictionary) -> void: ## `player`, when there is one, is one of the five effects'.
	var player: int = change.get("player", NdsSound.NONE)
	_bend(OWN_EFFECTS[player] if player >= 0 and player < OWN_EFFECTS.size() else _handle_of(id), change)


func play_recording(id: int) -> bool:
	return sound.play_recording(id, gain_of(APART))


func stop_recording(frames: int) -> void:
	if sound.recording == null:
		return
	if frames <= 0:
		sound.recording.stop()
		sound.recording = null
		return
	sound.recording.fade(frames)


func is_recording_playing() -> bool:
	return sound.recording != null


func play_fanfare(id: int) -> void:
	if not _jingle:
		ask(Ask.PUSH, NONE, JINGLE_FADES[0], 0, true)
	_jingle = true
	_jingle_over = false
	ask(Ask.PLAY, id)


func is_fanfare_playing() -> bool:
	return _jingle


func is_song_playing() -> bool:
	return is_busy() or music != NONE and sound.sequence_of(_song()) == music


func song_ticks() -> int:
	var player: NdsSoundPlayer = sound.held(_song())
	return player.ticks if player != null and player.active else 0


func play_effect(id: int, player: int = NdsSound.NONE, pan: int = 0, _with_song: bool = false, _for_ever: bool = false) -> bool:
	var on: int = OWN_EFFECTS[player] if player >= 0 and player < OWN_EFFECTS.size() else player_of(id)
	if on not in OWN_EFFECTS or not start(on, id, on):
		return false
	if pan != 0:
		sound.set_pan(on, pan)
	return true


func stop_player(player: int) -> void:
	if player >= 0 and player < OWN_EFFECTS.size():
		sound.stop(OWN_EFFECTS[player])


func stop_effects() -> void:
	for handle: int in OWN_EFFECTS:
		sound.stop(handle)


func pan_effects(pan: int) -> void:
	for handle: int in OWN_EFFECTS:
		sound.set_pan(handle, pan)


func is_any_effect_playing() -> bool: ## But for the noises of a place, which never end.
	return OWN_EFFECTS.any(func(player: int) -> bool:
		return sound.count(player) > 0 and (not _places.has(player) or sound.sequence_of(player) != int(_places[player][0])))


func play_ambience(id: int, volume: int = NdsSound.NONE) -> void: ## `FieldSound_PlayAmbienceEx`.
	var player: int = player_of(id)
	if LOOPED.any(func(symbol: String) -> bool: return sound.archive.id_of(symbol) == id):
		_places[player] = [id, volume]
	if _held == 0:
		_play_at(id, volume)


func _play_at(id: int, volume: int) -> void:
	if play_effect(id) and volume != NdsSound.NONE:
		sound.move_volume(player_of(id), volume, 0)


func set_ambience_volume(id: int, volume: int) -> void:
	for player: int in _places:
		if _places[player][0] == id:
			_places[player][1] = volume
			sound.move_volume(player, volume, 0)


func stop_ambience(id: int) -> void:
	var player: int = player_of(id)
	if _places.has(player) and _places[player][0] == id:
		_places.erase(player)
	sound.stop(player)


func hold_ambience(by: int = HELD_BY_SCRIPT) -> void: ## Until [method resume_ambience].
	if _held == 0:
		for player: int in _places:
			sound.stop(player)
	_held |= by


func resume_ambience(by: int = HELD_BY_SCRIPT) -> void:
	if _held & by == 0:
		return
	_held &= ~by
	if _held == 0:
		for player: int in _places:
			_play_at(_places[player][0], _places[player][1])


func silence() -> void:
	stop_music()
	while _songs.size() > 1:
		_songs.pop_back()
		_cut()
	sound.stop_all()
	stop_recording(0)
	cries.stop()
	_places.clear()
	_held = 0
	fade_songs(VOLUME_MAX, 0)


func stop_all() -> void:
	silence()


func leave_field() -> void:
	silence()


func set_gb_songs(_on: bool) -> void:
	pass


func frame() -> void:
	_fade_left = maxi(_fade_left - 1, 0)
	_step_line()
	_step_jingle()
	ensemble.frame(music, self)
	if _master.w < _master.z:
		_master.w += 1
		sound.set_group_volume(SONG_PLAYER, _songs_volume())
	cries.frame()
	sound.frame()


func _step_jingle() -> void: ## Nobody has to ask for the song back.
	if not _jingle or is_song_playing() and not _jingle_over or is_busy():
		return
	if _jingle_over or _songs.size() == 1:
		_jingle = false
		_jingle_over = false
		return
	_cut()
	_phase = Phase.EMPTY
	_jingle_over = true
	ask(Ask.POP, NONE, JINGLE_FADES[1], JINGLE_FADES[2])


func _step_line() -> void:
	if not _line.is_empty() and _line[0]["what"] in IN_PHASE.get(_phase, []):
		_doing = _line.pop_front()
		_begin()
	if _fade_left == 0:
		_go_on()


func _begin() -> void:
	var id: int = _doing["id"]
	var plays: bool = _phase == Phase.PLAYING
	match _doing["what"]:
		Ask.FADE_IN:
			if not plays:
				_fade_in(_doing["in"])
				_phase = Phase.FADING_IN
			else:
				_doing = {}
		Ask.FADE_OUT:
			_fade_out(Phase.FADING_OUT)
		Ask.PUSH:
			_fade_out(Phase.PUSHING)
		Ask.POP:
			_fade_out(Phase.POPPING)
		Ask.CHANGE:
			if plays and id == music:
				_doing = {}
			elif _phase not in [Phase.CHANGING_IN, Phase.CHANGING_OUT]:
				_fade_out(Phase.CHANGING_OUT)
		Ask.PLAY:
			if not plays or id != music:
				_start_song(id)
			_phase = Phase.PLAYING
			_doing = {}


func _go_on() -> void:
	match _phase:
		Phase.FADING_OUT:
			_end(Phase.SILENT)
		Phase.PUSHING:
			_put_aside()
			_end(Phase.EMPTY)
		Phase.POPPING:
			_take_back()
			_fade_in(_doing["in"])
			_phase = Phase.POPPED
		Phase.FADING_IN, Phase.POPPED:
			_end(Phase.PLAYING)
			if _songs.size() == 1:
				resume_ambience(HELD_BY_SONG)
		Phase.CHANGING_OUT:
			_start_song(_doing["id"])
			_fade_in(_doing["in"])
			_phase = Phase.CHANGING_IN
		Phase.CHANGING_IN:
			if int(_doing["id"]) != music:
				_fade_out(Phase.CHANGING_OUT)
			else:
				_end(Phase.PLAYING)


func _end(phase: Phase) -> void:
	_phase = phase
	_doing = {}


func _fade_out(phase: Phase) -> void:
	sound.move_volume(_song(), 0, _doing["out"])
	_fade_left = _doing["out"]
	_phase = phase


func _fade_in(frames: int) -> void:
	sound.pause(_song(), false)
	sound.move_volume(_song(), 0, 0)
	sound.move_volume(_song(), VOLUME_MAX, frames)
	_fade_left = frames


func _start_song(id: int) -> void:
	sound.stop(_song())
	start(_song(), id, APART if player_of(id) == APART else SONG_PLAYER)
	_songs[-1] = id
	music = id


func _put_aside() -> void: ## The field keeps one song so; a jingle may come over a second.
	if music == NONE or _songs.size() > (DEPTH - 1 if _doing["deep"] else 1):
		return
	sound.pause(_song(), true)
	hold_ambience(HELD_BY_SONG)
	_songs.append(NONE)
	music = NONE


func _take_back() -> void:
	if _songs.size() > 1:
		sound.stop(_song())
		_songs.pop_back()
		music = _songs[-1]
