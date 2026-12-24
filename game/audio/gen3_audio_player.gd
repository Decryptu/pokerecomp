class_name Gen3AudioPlayer
extends Node # [Gen3Sound] in real time: a thread of its own renders it into a generator stream, so a long game frame is not heard.

const BUFFER_SECONDS: float = 0.1 # The generator's depth; [member _target_frames] is how much of it is kept filled.
const TARGET_FRAMES_MIN: int = 3 # 50 ms from a request to its sound, raised each time the output runs dry.
const TARGET_FRAMES_MAX: int = 7
const SERVICE_MSEC: int = 4
const FRAME_USEC: int = 16743
const STARVED_USEC: int = 100000 # How long the output may take nothing before the model runs on unheard, so that no wait on it hangs.
const STALL_USEC: int = 500000 # And before the output is rebuilt.
const RESUME_GRACE_USEC: int = 100000

var game_options: Dictionary = {} # The running game's own OPTION choices, which come before the launcher's.
var volume_scale: float = 1.0: # Over the player's own settings.
	set(value):
		volume_scale = maxf(value, 0.0)
		_apply_settings()

var _sound := Gen3Sound.new(Gen3SoundBank.new(), &"emerald")
var _data: GameData = null
var _lock := Mutex.new() # Over everything below, and `_sound`.
var _thread: Thread = null
var _running: bool = false
var _held: bool = false
var _driven: bool = false
var _player: AudioStreamPlayer = null
var _playback: AudioStreamGeneratorPlayback = null
var _buffer := PackedVector2Array()
var _silence := PackedVector2Array()
var _target_frames: int = TARGET_FRAMES_MIN
var _capacity: int = 0 # The generator's depth in samples, which Godot rounds: the most that has been free.
var _fed: bool = false
var _taken_at: int = 0 # When the output last took a frame, and the starved model's own clock.
var _ticked_at: int = 0
var _underruns: int = 0
var _restarts: int = 0


func _init() -> void:
	_buffer.resize(Gen3SoundEngine.SAMPLES_PER_FRAME)
	_silence.resize(Gen3SoundEngine.SAMPLES_PER_FRAME)


func _ready() -> void:
	_apply_settings()
	_start_output()


func _exit_tree() -> void:
	_stop_output()


func _process(_delta: float) -> void:
	_apply_settings()
	if _running and not _driven and Time.get_ticks_usec() - _taken_at >= STALL_USEC:
		_restarts += 1
		_stop_output()
		_start_output()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_stop_output()
		NOTIFICATION_APPLICATION_RESUMED:
			_start_output()
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_taken_at = mini(_taken_at, Time.get_ticks_usec() - STALL_USEC + RESUME_GRACE_USEC)


func open(data: GameData) -> bool: # False, and silent from then on, when the cache has no sound.
	var bank: Gen3SoundBank = Gen3SoundBank.open(data.gen3_assets(&"audio"))
	_lock.lock()
	_data = data
	_sound = Gen3Sound.new(bank, Gen3FieldInput.ENGINES[data.id])
	_lock.unlock()
	_apply_settings()
	return bank.song_count() > 0


func sound_id(sound_name: String) -> int: # [method Gen3SoundNames.id] for the open game, -1 when it has none of the name.
	return Gen3SoundNames.id(Gen3FieldInput.ENGINES[_data.id], sound_name) if _data != null else -1


func play_music(id: int) -> void:
	_do(_sound.play_music.bind(id))


func restart_music(id: int) -> void: # `PlayBGM`: from the top, even over itself, and not noted as the map's.
	_do(_sound.play_bgm.bind(id))


func current_music() -> int: # `GetCurrentMapMusic`.
	return _sound.map_music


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
		_do(_sound.play_cry.bind(_data.gen3_species_id(species), mode, options))


func stop_cry() -> void:
	_do(_sound.stop_cry)


func cry_playing() -> bool:
	return _do(_sound.is_cry_playing)


func pause() -> void: # Everything stands where it is, unheard, until [method resume].
	_held = true


func resume() -> void:
	_held = false


func advance_frame() -> void: # A frame on the clock of a caller that spends its own; the output then stands aside for good.
	_driven = true
	_do(_sound.frame)


func status() -> Dictionary:
	return {"target_frames": _target_frames, "underruns": _underruns, "restarts": _restarts, "running": _running}


func _do(action: Callable) -> Variant:
	_lock.lock()
	var out: Variant = action.call()
	_lock.unlock()
	return out


func _apply_settings() -> void:
	var options: Gen2Options = Gen2OptionsStore.current()
	var engine: Gen3SoundEngine = _sound.engine
	engine.music_gain = float(options.music_volume) / Gen2Options.MAX_VOLUME * volume_scale
	engine.effect_gain = float(options.sfx_volume) / Gen2Options.MAX_VOLUME * volume_scale
	var stereo: bool = bool(game_options.get("stereo", options.stereo))
	if engine.stereo != stereo:
		_do(engine.set.bind(&"stereo", stereo))


func _start_output() -> void:
	if _running or not is_inside_tree():
		return
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = Gen3SoundEngine.MIX_RATE
	generator.buffer_length = BUFFER_SECONDS
	_player = AudioStreamPlayer.new()
	_player.stream = generator
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	_capacity = 0
	_fed = false
	_taken_at = Time.get_ticks_usec()
	_ticked_at = _taken_at
	_running = true
	_thread = Thread.new()
	_thread.start(_run, Thread.PRIORITY_HIGH)


func _stop_output() -> void:
	if not _running:
		return
	_running = false
	_thread.wait_to_finish()
	_thread = null
	_playback = null
	_player.stop()
	_player.stream = null
	remove_child(_player)
	_player.queue_free()
	_player = null


func _run() -> void:
	while _running:
		if not _driven:
			_service()
		OS.delay_msec(SERVICE_MSEC)


func _service() -> void: # Fills the generator to [member _target_frames]: the output's own clock is the driver's.
	var now: int = Time.get_ticks_usec()
	var free: int = _playback.get_frames_available() if _playback != null else 0
	if _fed and free >= _capacity:
		_underruns += 1
		_target_frames = mini(_target_frames + 1, TARGET_FRAMES_MAX)
	_capacity = maxi(_capacity, free)
	var target: int = mini(_target_frames * Gen3SoundEngine.SAMPLES_PER_FRAME, _capacity)
	while free >= Gen3SoundEngine.SAMPLES_PER_FRAME and _capacity - free < target:
		if not _held:
			_step(_buffer)
		_playback.push_buffer(_silence if _held else _buffer)
		free = _playback.get_frames_available()
		_fed = true
		_taken_at = now
		_ticked_at = now
	while not _held and now - _ticked_at >= STARVED_USEC + FRAME_USEC:
		_ticked_at += FRAME_USEC
		_step(PackedVector2Array())


func _step(out: PackedVector2Array) -> void: # Reaches `_sound` under the lock, for [method open] replaces it.
	_lock.lock()
	_sound.frame(out)
	_lock.unlock()
