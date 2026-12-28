class_name Gen4AudioEngine
extends RefCounted

## What the games ask of their sound, over [NdsSound]: pret's `sound.c`, `sound_playback.c` and `sound_system.c`, which Diamond, Pearl, HeartGold and
## SoulSilver share but for a few channels. A frame here is one turn of the game's main loop, a thirtieth of a second.

enum Handle { FIELD, CRY, FANFARE, EFFECT_1, EFFECT_2, EFFECT_3, EFFECT_4, MUSIC, ECHO } ## `SoundHandleType`.
enum Player { CRY, FIELD, FANFARE, EFFECT_1, EFFECT_2, EFFECT_3, EFFECT_4, MUSIC } ## The archive's.
enum Scene { NONE, TITLE, INTRO, FIELD = 4, BATTLE, FRESH = 11, ENDING = 14, SUB = 51, SUB_SONG = 68 } ## The few of `SoundScene` that act apart; from SUB on, the music goes on.
enum State { IDLE, PLAYING, FADE_IN, FADE_OUT, FADE_THEN_PLAY, FADE_THEN_FADE_IN }

const NONE: int = 0 ## `SEQ_NONE`.
const BICYCLE: Dictionary = {&"diamond": "SEQ_BICYCLE", &"platinum": "SEQ_BICYCLE", &"heartgold": "SEQ_GS_BICYCLE"}
const RADAR: String = "SEQ_KUSAGASA" ## Never set aside for a battle; HeartGold has no such song.
const VOLUME_MAX: int = 127
const HANDLES: Array[int] = [Handle.CRY, Handle.FIELD, Handle.FANFARE, Handle.EFFECT_1, Handle.EFFECT_2, Handle.EFFECT_3, Handle.EFFECT_4, Handle.MUSIC]
const EFFECTS: Array[int] = [Handle.EFFECT_1, Handle.EFFECT_2, Handle.EFFECT_3, Handle.EFFECT_4]
const EFFECT_PLAYERS: Array[int] = [Player.EFFECT_1, Player.EFFECT_2, Player.EFFECT_3, Player.EFFECT_4]
const MUSIC_PLAYERS: Array[int] = [Player.FIELD, Player.MUSIC]
const MUSIC_CHANNELS: Dictionary = {&"diamond": 0x7FF, &"platinum": 0x7FF, &"heartgold": 0xA7FE}
const TITLE_CHANNELS: Dictionary = {&"diamond": 0x7FFF, &"platinum": 0x7FFF, &"heartgold": 0x3FFF}
const TITLE_ECHO: Dictionary = {&"diamond": 30, &"platinum": 30, &"heartgold": 0}
const ENDING_ECHO: Dictionary = {&"diamond": 15, &"platinum": 15, &"heartgold": 0}
const LOW_TRACKS: int = 0xF ## HeartGold's `GBSounds_SetAllocatableChannels`.
const GB_BANK: int = 701 ## `BANK_GAMEBOY`.
const FANFARE_REST: int = 15
const FIELD_RETURN: int = 40
const DRIVER_STEPS: float = 2.0 * 560190 / NdsSoundTables.TICK_CYCLES ## A frame's: two screens of 560190 cycles.

var sound: NdsSound
var family: StringName
var cries: Gen4AudioCries
var music: int = NONE ## The song playing, by the number it was asked for.
var next_music: int = NONE
var field_music: int = NONE ## The map's own song, whose instruments every field song uses.
var scene: int = Scene.NONE
var sub_scene: int = Scene.NONE
var gb_songs: bool = false ## HeartGold's GB Sounds.
var music_gain: float = 1.0
var effect_gain: float = 1.0

var _state: State = State.IDLE
var _paused: Dictionary = {Player.FIELD: false, Player.MUSIC: false}
var _fade_left: int = 0
var _wait_left: int = 0
var _fade_in_frames: int = 0
var _fanfare: bool = false
var _fanfare_rest: int = 0
var _gb_versions: Dictionary = {}
var _radio: bool = false ## The song playing has its own bank: `SndRadio_StopSeq` ends it for any other.
var _endless: int = NONE ## The noise of a place, started last.
var frame_steps: float = DRIVER_STEPS ## In a frame of the game's own.
var _steps: float = 0.0


## [param gb_pairs] is HeartGold's table of songs and their Game Boy versions, empty elsewhere.
func _init(archive: NdsSoundArchive, of_family: StringName, gb_pairs := PackedByteArray(), handles: int = Handle.size()) -> void:
	sound = NdsSound.new(archive, handles)
	family = of_family
	cries = Gen4AudioCries.new(self)
	for at: int in range(0, gb_pairs.size(), 4):
		_gb_versions.get_or_add(gb_pairs.decode_u16(at), gb_pairs.decode_u16(at + 2))


func player_of(id: int) -> int: ## `Sound_GetPlayerForSequence`, -1 for none.
	return sound.archive.field(id, NdsSoundArchive.Row.PLAYER)


## Starts a sequence through a handle, at the level the launcher's options give its kind.
func start(handle: int, id: int, player: int = NdsSound.NONE, bank: int = NdsSound.NONE) -> bool:
	if not sound.start(handle, id, player, bank):
		return false
	_set_gain(sound.held(handle))
	if family == &"heartgold" and handle in [Handle.FIELD, Handle.FANFARE, Handle.MUSIC]:
		sound.set_channels(handle, MUSIC_CHANNELS[family], LOW_TRACKS)
	return true


func _set_gain(player: NdsSoundPlayer) -> void:
	sound.driver.set_gain(player, gain_of(player.group))


func gain_of(player: int) -> float: ## Decibels.
	var gain: float = music_gain if player in MUSIC_PLAYERS or player > Player.MUSIC else effect_gain
	return maxf(linear_to_db(gain), NdsSoundTables.MUTE_DB)


func cry_gain() -> float:
	return gain_of(Player.CRY)


func set_gains(of_music: float, of_effects: float) -> void:
	music_gain = of_music
	effect_gain = of_effects
	for player: NdsSoundPlayer in sound.driver.players:
		if player.active:
			_set_gain(player)


## `Sound_PlayBGM`. A field song takes the instruments of [member field_music]; with [param own_bank], `Sound_PlayBasicBGM`, every song keeps its own.
func play_music(id: int, own_bank: bool = false) -> bool:
	var player: int = player_of(id)
	if player == NdsSound.NONE or not own_bank and player not in MUSIC_PLAYERS:
		return false
	var bank: int = NdsSound.NONE
	if player == Player.FIELD and not own_bank:
		bank = _field_bank()
	if _radio and player != Player.MUSIC:
		sound.stop(Handle.MUSIC)
	_radio = own_bank
	var heard: int = _gb_versions.get(id, id) if gb_songs and not own_bank else id
	var started: bool = start(HANDLES[player], heard, player if heard != id else NdsSound.NONE, GB_BANK if heard != id else bank)
	music = id
	next_music = NONE
	_state = State.PLAYING
	return started


func _field_bank() -> int:
	return sound.archive.field(field_music, NdsSoundArchive.Row.BANK) if field_music != NONE else NdsSound.NONE


## `Sound_SetSceneAndPlayBGM`: nothing when the game is in [param new_scene] already. A field song a battle paused comes back where it was.
func enter_scene(new_scene: int, id: int = NONE) -> bool:
	if new_scene >= Scene.SUB:
		var changes: bool = sub_scene != new_scene
		sub_scene = new_scene
		if changes and new_scene == Scene.SUB_SONG and family == &"heartgold":
			play_music(id)
		return changes
	if scene == new_scene:
		return false
	scene = new_scene
	sub_scene = Scene.NONE
	match new_scene:
		Scene.NONE:
			return false
		Scene.FIELD:
			_set_up_channels(MUSIC_CHANNELS, 0)
			_play_field(id)
			_fanfare_rest = 0
			return true
		Scene.BATTLE:
			_set_field_aside()
		Scene.TITLE:
			_set_up_channels(TITLE_CHANNELS, TITLE_ECHO[family])
			silence()
		Scene.INTRO:
			_set_up_channels(MUSIC_CHANNELS, 0)
			silence()
		Scene.FRESH:
			silence()
			_clear_pauses()
		Scene.ENDING:
			_set_up_channels(TITLE_CHANNELS, ENDING_ECHO[family])
			silence()
		_:
			silence()
	play_music(id)
	return true


func _set_up_channels(masks: Dictionary, echo: int) -> void:
	sound.channel_masks[Player.MUSIC] = masks[family]
	sound.set_echo(echo)


func _play_field(id: int) -> void: ## `Sound_Impl_PlayFieldBGM`.
	var held: int = _song_in(Handle.FIELD)
	var was_paused: bool = _paused[Player.FIELD]
	if not was_paused and held == id and next_music != sound.archive.id_of(BICYCLE[family]):
		return
	stop_all()
	if held != id:
		pause_music(false, Player.FIELD)
		silence()
		play_music(id)
	elif was_paused:
		pause_music(false, Player.FIELD)
		fade_in_music(VOLUME_MAX, FIELD_RETURN)
	else:
		play_music(id)


func _song_in(handle: int) -> int: ## What a handle holds, by the number it was asked for.
	var held: int = sound.sequence_of(handle)
	var asked: Variant = _gb_versions.find_key(held)
	return asked if asked != null else held


func _set_field_aside() -> void: ## `Sound_Impl_PauseOrStopFieldBGM`.
	if _fade_left == 0 and sound.sequence_of(Handle.FIELD) != NdsSound.NONE and music != sound.archive.id_of(RADAR):
		stop_all()
		pause_music(true, Player.FIELD)
	else:
		silence()


func swap_music(id: int) -> void: ## `Sound_SwapBGM`: over a field song that waits for its scene to return.
	_set_field_aside()
	play_music(id)


func stop_music(frames: int = 0, id: int = NONE) -> void: ## `Sound_StopBGM`, of the song playing when no other is named.
	var stopped: int = id if id != NONE else music
	sound.stop_sequence(stopped, frames)
	if _gb_versions.has(stopped):
		sound.stop_sequence(_gb_versions[stopped], frames)
	if player_of(stopped) in MUSIC_PLAYERS:
		sound.let_go(HANDLES[player_of(stopped)])
	_forget_music()


func _forget_music() -> void:
	music = NONE
	next_music = NONE
	_state = State.IDLE


func fade_in_music(volume: int, frames: int, from_silence: bool = true) -> void: ## `Sound_FadeInBGM`.
	if player_of(music) == NdsSound.NONE:
		return
	if from_silence:
		sound.move_volume(HANDLES[player_of(music)], 0, 0)
	sound.move_volume(HANDLES[player_of(music)], volume, frames)
	_fade_left = frames
	_state = State.FADE_IN


func fade_out_music(volume: int, frames: int) -> void: ## `Sound_FadeOutBGM`, which leaves a fade under way alone.
	if player_of(music) == NdsSound.NONE:
		return
	if _fade_left == 0:
		sound.move_volume(HANDLES[player_of(music)], volume, frames)
		_fade_left = frames
	_state = State.FADE_OUT


## `Sound_FadeOutAndPlayBGM`, or with [param in_frames] `Sound_FadeToBGM`.
func fade_to_music(id: int, out_frames: int, wait_frames: int = 0, in_frames: int = 0) -> void:
	fade_out_music(0, out_frames)
	music = NONE
	next_music = id
	_wait_left = wait_frames
	_fade_in_frames = in_frames
	_state = State.FADE_THEN_FADE_IN if in_frames > 0 else State.FADE_THEN_PLAY
	if in_frames == 0:
		sub_scene = Scene.NONE


func is_fading() -> bool: ## `Sound_IsFadeActive`.
	return _fade_left > 0


func pause_music(on: bool, player: int = NdsSound.NONE) -> void: ## `Sound_SetBGMPlayerPaused`, of the song playing when no [param player] is named.
	var paused: int = player if player != NdsSound.NONE else player_of(music)
	if paused not in MUSIC_PLAYERS:
		return
	if not on:
		music = maxi(_song_in(HANDLES[paused]), NONE)
	sound.pause(HANDLES[paused], on)
	_paused[paused] = on


## [param pan] is -128 left to 127 right. A few of HeartGold's play [param with_song], on the instruments of
## [member field_music] (`sub_02006088`); those of a place go on for ever, and nobody waits for them.
func play_effect(id: int, player: int = NdsSound.NONE, pan: int = 0, with_song: bool = false, for_ever: bool = false) -> bool:
	var on: int = player if player != NdsSound.NONE else player_of(id)
	if on < 0 or on >= HANDLES.size() or not start(HANDLES[on], id, player, _field_bank() if with_song else NdsSound.NONE):
		return false
	if pan != 0:
		sound.set_pan(HANDLES[on], pan)
	if for_ever:
		_endless = id
	return true


func stop_effect(id: int, frames: int = 0) -> void:
	sound.stop_sequence(id, frames)


func stop_effects() -> void:
	for handle: int in EFFECTS:
		sound.stop(handle)


func is_effect_playing(id: int) -> bool: ## `Sound_IsEffectPlaying`: whether anything plays where the effect would.
	return sound.count(player_of(id)) > 0


func is_song_playing() -> bool: ## `SndRadio_CountPlayingSeq`: not over yet, for one that does not go on for ever.
	return music != NONE and sound.count(player_of(music)) > 0


func song_ticks() -> int: ## `Sound_GetTicksForHandle` of a song that is no map's, 48 to a beat; 0 without one.
	var player: NdsSoundPlayer = sound.held(Handle.MUSIC)
	return player.ticks if player != null and player.active else 0


func is_any_effect_playing() -> bool:
	return EFFECT_PLAYERS.any(func(player: int) -> bool:
		return sound.count(player) > int(_endless != NONE and sound.sequence_of(HANDLES[player]) == _endless))


func pan_effects(pan: int) -> void:
	for handle: int in EFFECTS:
		sound.set_pan(handle, pan)


func _handle_of(id: int) -> int: ## Of the player [param id] sounds on, -1 for none.
	var player: int = player_of(id)
	return HANDLES[player] if player >= 0 and player < HANDLES.size() else NdsSound.NONE


func move_volume(id: int, volume: int, frames: int) -> void: ## `Sound_FadeVolumeForHandle`, of the music for an [param id] of -1.
	var handle: int = _handle_of(id if id != NdsSound.NONE else music)
	if handle != NdsSound.NONE:
		sound.move_volume(handle, volume, frames)


## What [param change] sets on the sequence that plays where [param id] would.
func adjust(id: int, change: Dictionary) -> void:
	_bend(_handle_of(id), change)


func _bend(handle: int, change: Dictionary) -> void:
	if handle == NdsSound.NONE:
		return
	var tracks: int = change.get("tracks", NdsSound.EVERY_TRACK)
	if change.has("pan"):
		sound.set_pan(handle, change["pan"], tracks)
	if change.has("pitch"):
		sound.set_pitch(handle, change["pitch"], tracks)
	if change.has("volume"):
		sound.set_own_volume(handle, change["volume"])
	if change.has("tempo"):
		sound.set_tempo(handle, change["tempo"])
	if change.has("mod_depth"):
		sound.set_wobble(handle, change["mod_depth"], change["mod_speed"], tracks)


## `Sound_PlayFanfare`. The song it pauses comes back by itself once it has rested.
func play_fanfare(id: int) -> void:
	_fanfare_rest = FANFARE_REST
	_fanfare = true
	pause_music(true)
	start(Handle.FANFARE, id)


func is_fanfare_playing() -> bool: ## `Sound_IsBGMPausedByFanfare`: its rest counts.
	return _fanfare


func is_cry_playing() -> bool: ## Or waiting for its delay.
	return cries.is_playing() or cries.is_waiting()


func silence() -> void: ## `Sound_StopWaveOutAndSequences`.
	sound.stop_all()
	cries.stop_waves()
	_state = State.IDLE


func stop_all() -> void: ## `Sound_StopAll`, which spares the field's song.
	sound.stop(Handle.MUSIC)
	_forget_music()
	stop_effects()
	cries.stop()


func leave_field() -> void: ## `FieldBGM_Stop`.
	silence()
	_clear_pauses()
	scene = Scene.NONE
	sub_scene = Scene.NONE


func _clear_pauses() -> void:
	_paused = {Player.FIELD: false, Player.MUSIC: false}


func set_gb_songs(on: bool) -> void: ## `SoundSys_ToggleGBSounds`.
	if on == gb_songs:
		return
	gb_songs = on
	if next_music == NONE and _gb_versions.has(music):
		play_music(music)


func frame() -> void: ## `SoundSystem_Tick`.
	_step_fanfare()
	if not _fanfare:
		_fade_left = maxi(_fade_left - 1, 0)
		_step_state()
	cries.frame()
	sound.frame()


func _step_fanfare() -> void:
	if not _fanfare or sound.count(Player.FANFARE) > 0:
		return
	if _fanfare_rest > 0:
		_fanfare_rest -= 1
		return
	_fanfare = false
	sound.stop(Handle.FANFARE)
	pause_music(false)


func _step_state() -> void:
	if _fade_left > 0:
		return
	if _state == State.FADE_IN or _state == State.FADE_OUT:
		_state = State.PLAYING
	elif _state == State.FADE_THEN_PLAY or _state == State.FADE_THEN_FADE_IN:
		_wait_left = maxi(_wait_left - 1, 0)
		if _wait_left == 0:
			var fades_in: bool = _state == State.FADE_THEN_FADE_IN
			sound.stop(Handle.MUSIC)
			play_music(next_music)
			if fades_in:
				fade_in_music(VOLUME_MAX, _fade_in_frames)


## One step of the driver, about 5.2 ms of sound; see [method NdsSound.render].
func render() -> PackedVector2Array:
	_steps += 1.0
	if _steps >= frame_steps:
		_steps -= frame_steps
		frame()
	return sound.render()
