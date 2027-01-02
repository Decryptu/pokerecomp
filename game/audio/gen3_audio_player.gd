class_name Gen3AudioPlayer
extends RenderedOutput # [Gen3Sound] in real time, a frame to a step.

const STEPS_MIN: int = 3 # 50 ms from a request to its sound.
const STEPS_MAX: int = 7
const FRAME_USEC: int = 16743

var game_options: Dictionary = {} # The running game's own OPTION choices, which come before the launcher's.
var volume_scale: float = 1.0: # Over the player's own settings.
	set(value):
		volume_scale = maxf(value, 0.0)
		_apply_settings()

var _sound := Gen3Sound.new(Gen3SoundBank.new(), &"emerald")
var _data: GameData = null
var _lock := Mutex.new() # Over `_sound` and `_data`.
var _buffer := PackedVector2Array()
var _applied_music: float = -1.0
var _applied_effect: float = -1.0
var _applied_stereo: int = -1


func _init() -> void:
	_buffer.resize(Gen3SoundEngine.SAMPLES_PER_FRAME)
	_silence.resize(Gen3SoundEngine.SAMPLES_PER_FRAME)
	_room = Gen3SoundEngine.SAMPLES_PER_FRAME
	_step_usec = FRAME_USEC
	_steps = STEPS_MIN
	_steps_max = STEPS_MAX


func _ready() -> void:
	_apply_settings()
	super()


func _process(delta: float) -> void:
	_apply_settings()
	super(delta)


func open(data: GameData) -> bool: # False, and silent from then on, when the cache has no sound.
	var bank: Gen3SoundBank = Gen3SoundBank.open(data.gen3_assets(&"audio"))
	_lock.lock()
	_data = data
	_sound = Gen3Sound.new(bank, Gen3FieldInput.ENGINES[data.id])
	_lock.unlock()
	_applied_music = -1.0
	_applied_effect = -1.0
	_applied_stereo = -1
	_apply_settings()
	return bank.song_count() > 0


func sound_id(sound_name: String) -> int: # [method Gen3SoundNames.id] for the open game, -1 when it has none of the name.
	return Gen3SoundNames.id(Gen3FieldInput.ENGINES[_data.id], sound_name) if _data != null else -1


func play_music(id: int) -> void:
	_do(_sound.play_music.bind(id))


func restart_music(id: int) -> void: # `PlayBGM`: from the top, even over itself, and not noted as the map's.
	_do(_sound.play_bgm.bind(id))


func current_music() -> int: # `GetCurrentMapMusic`.
	return int(_do(func() -> int: return _sound.map_music))


func stop_music() -> void:
	_do(_sound.stop_music)


func fade_out_music(speed: int) -> void: # [param speed] frames to each of sixteen steps, here and below.
	_do(_sound.fade_out_music.bind(speed))


func fade_new(id: int, out_speed: int, in_speed: int = 0) -> void: # The next song after the fade, itself faded in at an [param in_speed].
	if in_speed > 0:
		_do(_sound.fade_to_fading_in.bind(id, out_speed, in_speed))
	else:
		_do(_sound.fade_to.bind(id, out_speed))


func fade_out_temporarily(speed: int) -> void:
	_do(_sound.fade_out_temporarily.bind(speed))


func fade_in(speed: int) -> void: # The music [method fade_out_temporarily] left.
	_do(_sound.fade_in.bind(speed))


func fade_in_new(id: int, speed: int) -> void: # From the top.
	_do(_sound.fade_in_new.bind(id, speed))


func music_settled() -> bool: # No fade to a stop or to another song is still running.
	return _do(_sound.is_settled)


func music_silent() -> bool:
	return _do(_sound.is_music_silent)


func set_music_volume(volume: int) -> void: # 256 is the song's own.
	_do(_sound.set_music_volume.bind(volume))


func set_music_tempo(scale: int) -> void: # 256 is the song's own.
	_do(_sound.engine.set_tempo_scale.bind(Gen3SoundEngine.Player.BGM, scale))


func set_sound_pitch(pitch: int, first: bool = false) -> void: # Of the second effect player, or the [param first], in 256ths of a semitone.
	_do(_sound.engine.set_track_pitch.bind(Gen3SoundEngine.Player.SE1 if first else Gen3SoundEngine.Player.SE2, pitch))


func set_sound_volume(volume: int) -> void: # Of the same player; 256 is the sound's own.
	_do(_sound.engine.set_track_volume.bind(Gen3SoundEngine.Player.SE2, volume))


func fade_out_sound(speed: int) -> void:
	_do(_sound.engine.fade_out.bind(Gen3SoundEngine.Player.SE2, speed, true))


func play_sound(id: int, pan: int = 0) -> void: # [param pan] is -64 left to 63 right.
	_do(_sound.play_sound.bind(id, pan))


func pan_sounds(pan: int) -> void:
	_do(_sound.pan_sounds.bind(pan))


func stop_sound(id: int) -> void:
	_do(_sound.engine.stop_song.bind(id))


func stop_sounds() -> void: # Both effect players at once.
	_do(_sound.stop_sounds)


func sound_playing() -> bool:
	return _do(_sound.is_sound_playing)


func play_fanfare(id: int) -> void:
	_do(_sound.play_fanfare.bind(id))


func fanfare_playing() -> bool:
	return _do(_sound.is_fanfare_playing)


func play_cry(species: int, mode: int = Gen3Sound.Cry.NORMAL, options: Dictionary = {}) -> void: # [param species] is the national number; the rest is [method Gen3Sound.play_cry]'s.
	if _data != null:
		_do(_sound.play_cry.bind(_data.gen3_species_id(_data.species_like(species)), mode, options))


func stop_cry() -> void:
	_do(_sound.stop_cry)


func cry_playing() -> bool:
	return _do(_sound.is_cry_playing)


func pause() -> void: # Everything stands where it is, unheard, until [method resume].
	held = true


func resume() -> void:
	held = false


func advance_frame() -> void: # A frame on the clock of a caller that spends its own; the output then stands aside for good.
	driven = true
	_do(_sound.frame)


func _do(action: Callable) -> Variant:
	_lock.lock()
	var out: Variant = action.call()
	_lock.unlock()
	return out


func _apply_settings() -> void:
	var options: Gen2Options = Gen2OptionsStore.current()
	var music: float = float(options.music_volume) / Gen2Options.MAX_VOLUME * volume_scale
	var effect: float = float(options.sfx_volume) / Gen2Options.MAX_VOLUME * volume_scale
	var stereo: bool = bool(game_options.get("stereo", options.stereo))
	var stereo_flag: int = 1 if stereo else 0
	if music == _applied_music and effect == _applied_effect and stereo_flag == _applied_stereo:
		return
	_applied_music = music
	_applied_effect = effect
	_applied_stereo = stereo_flag
	_lock.lock()
	var engine: Gen3SoundEngine = _sound.engine
	engine.music_gain = music
	engine.effect_gain = effect
	engine.stereo = stereo
	_lock.unlock()


func _prepare() -> float:
	return Gen3SoundEngine.MIX_RATE


func _render(heard: bool) -> PackedVector2Array: # Reaches `_sound` under the lock, for [method open] replaces it.
	_lock.lock()
	_sound.frame(_buffer if heard else PackedVector2Array())
	_lock.unlock()
	return _buffer
