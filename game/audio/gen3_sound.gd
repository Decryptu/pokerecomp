class_name Gen3Sound
extends RefCounted # sound.c over [Gen3SoundEngine]: map music, fanfares, cries and the ducking under them, a frame at a time and without a Node.

enum MapMusic { NONE, START, PLAYING, STOPPING = 5, NEXT_AFTER_FADE, NEXT_FADES_IN } # `sMapMusicState`.
enum Cry { NORMAL, DOUBLES, ENCOUNTER, HIGH_PITCH, ECHO_START, FAINT, ECHO_END, ROAR_1, ROAR_2, GROWL_1, GROWL_2, WEAK, WEAK_DOUBLES } # CRY_MODE_*; Ruby has the first six.
enum Duck { RESTORE, HOLD, NONE } # Lowers the music until the cry ends, until the next cry's restores it, or not at all.

const MUSIC_NONE: int = 0xFFFF # MUS_NONE, which plays the empty song 0 as `StopMapMusic` does.
const DUCKED_VOLUME: int = 85
const DUCK_FRAMES: int = 2 # `gPokemonCryBGMDuckingCounter`.
const CRY_PRIORITY: int = 10 # CRY_PRIORITY_NORMAL; the field's ambient cries pass 1.
const CRY_VOLUME: Dictionary = {&"ruby": 125, &"firered": 120, &"emerald": 120}
const CRY_DEFAULTS: Dictionary = {"length": 140, "release": 0, "pitch": 15360, "chorus": 0, "reverse": false}
const CRY_MODES: Dictionary = { # `PlayCryInternal`'s switch.
	Cry.DOUBLES: {"length": 20, "release": 225},
	Cry.ENCOUNTER: {"release": 225, "pitch": 15600, "chorus": 20, "volume": 90},
	Cry.HIGH_PITCH: {"length": 50, "release": 200, "pitch": 15800, "chorus": 20, "volume": 90},
	Cry.ECHO_START: {"length": 25, "reverse": true, "release": 100, "pitch": 15600, "chorus": 192, "volume": 90},
	Cry.FAINT: {"release": 200, "pitch": 14440},
	Cry.ECHO_END: {"release": 220, "pitch": 15555, "chorus": 192, "volume": 70},
	Cry.ROAR_1: {"length": 10, "release": 100, "pitch": 14848},
	Cry.ROAR_2: {"length": 60, "release": 225, "pitch": 15616},
	Cry.GROWL_1: {"length": 15, "reverse": true, "release": 125, "pitch": 15200},
	Cry.GROWL_2: {"length": 100, "release": 225, "pitch": 15200},
	Cry.WEAK: {"pitch": 15000},
	Cry.WEAK_DOUBLES: {"length": 20, "release": 225, "pitch": 15000},
}
const ENGINE_CRY_MODES: Dictionary = {
	&"ruby": {
		Cry.ENCOUNTER: {"length": 30, "release": 225, "pitch": 15600, "chorus": 20, "volume": 80},
		Cry.HIGH_PITCH: {"length": 50, "release": 200, "pitch": 14800},
		Cry.ECHO_START: {"length": 20, "release": 220, "pitch": 15800},
		Cry.FAINT: {"release": 200, "pitch": 14500},
	},
	&"firered": {Cry.ECHO_END: {"release": 220, "pitch": 15555, "chorus": 192, "volume": 90}},
}

var engine: Gen3SoundEngine
var map_music: int = 0 # `sCurrentMapMusic`.

var _game: StringName
var _state: MapMusic = MapMusic.NONE
var _next_music: int = 0
var _fade_in_speed: int = 0
var _fanfare: bool = false # `Task_Fanfare`, and its counter.
var _fanfare_frames: int = 0
var _ducking: bool = false # `Task_DuckBGMForPokemonCry`, and its counter.
var _duck_frames: int = 0
var _cry: Gen3SoundEngine.Player = Gen3SoundEngine.Player.CRY_1


func _init(bank: Gen3SoundBank, game: StringName) -> void: # [param game] is one of [constant Gen3FieldInput.ENGINES]' values.
	engine = Gen3SoundEngine.new(bank)
	_game = game


func frame(out: PackedVector2Array = PackedVector2Array()) -> void: # The tasks, `MapMusicMain` and `m4aSoundMain`; renders when [param out] holds [constant Gen3SoundEngine.SAMPLES_PER_FRAME].
	_run_fanfare()
	_run_ducking()
	_run_map_music()
	if out.size() == Gen3SoundEngine.SAMPLES_PER_FRAME:
		engine.render_frame(out)
	else:
		engine.skip_frame()


func play_bgm(id: int) -> void: # `PlayBGM`: starts over, and leaves the map's music noted as it was.
	engine.start_song(0 if id == MUSIC_NONE else id)


func play_music(id: int) -> void: # `PlayNewMapMusic` without its frame's wait, and nothing at all for the song already on.
	id = 0 if id == MUSIC_NONE else id
	if id == map_music and _is_on(id):
		return
	_set_map_music(id, MapMusic.PLAYING)
	play_bgm(id)


func _is_on(id: int) -> bool:
	var player: Gen3SoundEngine.MusicPlayer = engine.players[Gen3SoundEngine.Player.BGM]
	return is_settled() and player.header == engine.bank.song_header(id) \
		and (_is_running(Gen3SoundEngine.Player.BGM) or (_fanfare and engine.has_tracks(Gen3SoundEngine.Player.BGM)))


func _is_running(which: Gen3SoundEngine.Player) -> bool: # From the call that starts it: a caller's frame can end before the driver's next.
	return engine.is_playing(which) or engine.is_starting(which)


func _set_map_music(id: int, state: MapMusic, next_music: int = 0, fade_in_speed: int = 0) -> void:
	map_music = id
	_state = state
	_next_music = next_music
	_fade_in_speed = fade_in_speed


func stop_music() -> void: # `StopMapMusic`.
	_set_map_music(0, MapMusic.START)


func fade_out_music(speed: int) -> void: # `FadeOutMapMusic`: sixteen steps of [param speed] frames.
	if is_settled():
		engine.fade_out(Gen3SoundEngine.Player.BGM, speed)
	_set_map_music(0, MapMusic.STOPPING)


func fade_to(id: int, speed: int) -> void: # `FadeOutAndPlayNewMapMusic`.
	fade_out_music(speed)
	_set_map_music(0, MapMusic.NEXT_AFTER_FADE, id)


func fade_to_fading_in(id: int, out_speed: int, in_speed: int) -> void: # `FadeOutAndFadeInNewMapMusic`.
	fade_out_music(out_speed)
	_set_map_music(0, MapMusic.NEXT_FADES_IN, id, in_speed)


func fade_in_new(id: int, speed: int) -> void: # `FadeInNewBGM`.
	id = 0 if id == MUSIC_NONE else id
	engine.start_song(id)
	engine.ready_tracks(Gen3SoundEngine.Player.BGM)
	engine.set_track_volume(Gen3SoundEngine.Player.BGM, 0)
	engine.stop_song(id)
	engine.fade_in(Gen3SoundEngine.Player.BGM, speed)


func fade_out_temporarily(speed: int) -> void: # `FadeOutBGMTemporarily`: paused where [method fade_in] takes it up.
	engine.fade_out(Gen3SoundEngine.Player.BGM, speed, true)


func fade_in(speed: int) -> void: # `FadeInBGM`.
	engine.fade_in(Gen3SoundEngine.Player.BGM, speed)


func is_settled() -> bool: # `IsNotWaitingForBGMStop`, which is the overworld's `BGMusicStopped`.
	return _state < MapMusic.STOPPING


func is_music_silent() -> bool: # `IsBGMPausedOrStopped`.
	return not _is_running(Gen3SoundEngine.Player.BGM)


func _run_map_music() -> void: # `MapMusicMain`.
	if _state == MapMusic.START:
		_state = MapMusic.PLAYING
		play_bgm(map_music)
		return
	if is_settled() or engine.has_tracks(Gen3SoundEngine.Player.BGM):
		return
	if _state == MapMusic.STOPPING:
		_state = MapMusic.NONE
	elif not _fanfare:
		if _state == MapMusic.NEXT_FADES_IN:
			fade_in_new(_next_music, _fade_in_speed)
		else:
			play_bgm(_next_music)
		_set_map_music(_next_music, MapMusic.PLAYING)


func play_sound(id: int, pan: int = 0) -> void: # `PlaySE`, or `PlaySE12WithPanning` with -64 left to 63 right.
	engine.start_song(id)
	if pan != 0:
		engine.ready_tracks(Gen3SoundEngine.Player.SE1)
		engine.ready_tracks(Gen3SoundEngine.Player.SE2)
		pan_sounds(pan)


func stop_sounds() -> void:
	engine.stop(Gen3SoundEngine.Player.SE1)
	engine.stop(Gen3SoundEngine.Player.SE2)


func pan_sounds(pan: int) -> void: # `SE12PanpotControl`.
	engine.set_track_pan(Gen3SoundEngine.Player.SE1, pan)
	engine.set_track_pan(Gen3SoundEngine.Player.SE2, pan)


func is_sound_playing() -> bool: # `IsSEPlaying`, whose two players a fanfare shares.
	return _is_running(Gen3SoundEngine.Player.SE1) or _is_running(Gen3SoundEngine.Player.SE2)


func play_fanfare(id: int) -> void: # `PlayFanfare`; a song that is no fanfare plays the first of them.
	var fanfares: Dictionary = engine.bank.fanfares
	var song: int = id if fanfares.has(id) else engine.bank.first_fanfare
	engine.stop(Gen3SoundEngine.Player.BGM)
	engine.start_song(song)
	_fanfare_frames = int(fanfares.get(song, 0))
	_fanfare = true


func is_fanfare_playing() -> bool:
	return _fanfare


func _run_fanfare() -> void:
	if not _fanfare:
		return
	if _fanfare_frames > 0:
		_fanfare_frames -= 1
		return
	engine.resume(Gen3SoundEngine.Player.BGM)
	_fanfare = false


func play_cry(internal_species: int, mode: Cry = Cry.NORMAL, options: Dictionary = {}) -> void: # `PlayCry_ByMode` and its kin; [param options] are `pan`, `volume`, `priority` and `duck`, a [enum Duck].
	var cry: int = engine.bank.cry_id(internal_species)
	if not engine.bank.has_cry(cry):
		return
	var settings: Dictionary = CRY_DEFAULTS.duplicate()
	settings.merge({"pan": 0, "volume": CRY_VOLUME[_game], "priority": CRY_PRIORITY})
	settings.merge(options, true)
	var modes: Dictionary = ENGINE_CRY_MODES.get(_game, {})
	settings.merge(modes.get(mode, CRY_MODES.get(mode, {})), true)
	var duck: Duck = options.get("duck", Duck.NONE if mode == Cry.DOUBLES else Duck.RESTORE)
	if duck != Duck.NONE:
		engine.set_track_volume(Gen3SoundEngine.Player.BGM, DUCKED_VOLUME)
		_duck_frames = DUCK_FRAMES
	_cry = engine.start_cry(cry, settings)
	_ducking = _ducking or duck == Duck.RESTORE


func set_music_volume(volume: int) -> void: # `m4aMPlayVolumeControl` over the music, which ends a [constant Duck.HOLD] with [constant Gen3SoundEngine.FULL_VOLUME].
	engine.set_track_volume(Gen3SoundEngine.Player.BGM, volume)


func stop_cry() -> void: # `StopCry`.
	engine.stop(_cry)


func is_cry_playing() -> bool: # `IsCryPlaying`, and `IsCryFinished`'s wait for the music to come back.
	return _ducking or engine.is_starting(_cry) or engine.is_cry_playing(_cry)


func _run_ducking() -> void:
	if not _ducking:
		return
	if _duck_frames > 0:
		_duck_frames -= 1
	elif not engine.is_cry_playing(_cry):
		engine.set_track_volume(Gen3SoundEngine.Player.BGM, Gen3SoundEngine.FULL_VOLUME)
		_ducking = false
