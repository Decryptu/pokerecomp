class_name Gen4Audio
extends Node

## The Nintendo DS games' music, effects, fanfares and cries in real time, over [Gen4AudioEngine].
## Wherever a sound is asked for, `id` is its number or the cartridge's own name for it, such as
## &"SEQ_SE_DP_SELECT"; an unknown name warns once and is silent. Frames are the game's own,
## thirty a second, pans -128 left to 127 right, volumes 0 to 127 and pitches 64ths of a semitone.

const HANDLERS: Dictionary = { ## What [method take] plays, by a row's kind.
	"sound": &"_take_sound", "stop_sound": &"_take_stop_sound", "stop_sounds": &"_take_stop_sounds", "pan_sounds": &"_take_pan_sounds",
	"adjust_sound": &"_take_adjust", "move_volume": &"_take_move_volume", "music": &"_take_music", "scene": &"_take_scene", "field_music": &"_take_field_music",
	"swap_music": &"_take_swap", "stop_music": &"_take_stop_music", "fade_out_music": &"_take_fade_out", "fade_in_music": &"_take_fade_in",
	"fade_to_music": &"_take_fade_to", "pause_music": &"_take_pause", "resume_music": &"_take_resume", "player_volume": &"_take_player_volume",
	"silence": &"_take_silence", "leave_field": &"_take_leave_field", "fanfare": &"_take_fanfare", "cry": &"_take_cry", "stop_cry": &"_take_stop_cry",
	"two_cries": &"_take_two_cries",
}
const VOLUME_MAX: int = Gen4AudioEngine.VOLUME_MAX
const DRIVER_STEPS: float = Gen4AudioEngine.DRIVER_STEPS / 2 ## In a sixtieth of a second.

var game_options: Dictionary = {} ## The running game's own OPTIONS choices, which come before the launcher's.
var volume_scale: float = 1.0: ## Over the player's own settings.
	set(value):
		volume_scale = maxf(value, 0.0)
		_apply_settings()

var chatot_cry: String = "": ## What the player's Chatot was taught, as [Gen4ChatotCry] keeps it.
	set(value):
		if value != chatot_cry:
			chatot_cry = value
			_do(_engine.cries.teach.bind(Gen4ChatotCry.samples_of(value)))

var _output := NdsSoundOutput.new()
var _engine: Gen4AudioEngine = _open_engine(Gen4Files.new(), RomRegistry.PLATINUM) ## Silent until a game is opened.
var _files: Gen4Files = null ## Which the archive reads.
var _data: GameData = null
var _lock := Mutex.new() ## Over `_engine`, which the output's thread steps.
var _late: Array[Callable] = [] ## Asked while the thread was busy with a step; it runs them before the next.
var _late_lock := Mutex.new()
var _ids: Dictionary = {}
var _answers: Dictionary = {} ## Since something was last asked of the sound.
var _steps_due: float = 0.0


func _init() -> void:
	_output.render = _render
	add_child(_output)


func _process(_delta: float) -> void:
	_apply_settings()


func open(data: GameData) -> bool: ## False, and silent from then on, when the cache has no sound.
	var files: Gen4Files = data.gen4_files()
	var opened: Gen4AudioEngine = _open_engine(files, data.id)
	_lock.lock()
	_run_late()
	_engine = opened
	_files = files
	_data = data
	_lock.unlock()
	_ids.clear()
	_answers.clear()
	chatot_cry = ""
	_apply_settings()
	return opened.sound.archive.sequence_count() > 0


static func _open_engine(files: Gen4Files, game: StringName) -> Gen4AudioEngine:
	var gb_songs: PackedByteArray = files.member(StringName(Gen4Tables.PREFIX + "gb_songs"))
	return Gen4AudioEngine.new(NdsSoundArchive.new(files.member), Gen4Layout.family(game), gb_songs)


func id_of(symbol: StringName) -> int: ## -1 when the open game has no sound of the name.
	if not _ids.has(symbol):
		_ids[symbol] = _engine.sound.archive.id_of(symbol)
		if _ids[symbol] == NdsSound.NONE:
			push_warning("%s is no sound of this game's." % symbol)
	return _ids[symbol]


func _number(id: Variant) -> int:
	return id_of(StringName(id)) if id is String or id is StringName else int(id)


func play_music(id: Variant, own_bank: bool = false) -> void: ## From the top, over what plays; see [method Gen4AudioEngine.play_music].
	_ask_for(&"play_music", id, [own_bank])


func enter_scene(scene: int, id: Variant = Gen4AudioEngine.NONE) -> void: ## [method Gen4AudioEngine.enter_scene].
	_do(_engine.enter_scene.bind(scene, _number(id)))


func swap_music(id: Variant) -> void: ## Over the field's song, which waits for the scene to be the field again.
	_ask_for(&"swap_music", id)


func song_ticks() -> int: ## [method Gen4AudioEngine.song_ticks]
	return _ask(&"song_ticks")


func delay() -> float: ## Seconds until what is drawn now is heard.
	return int(_output.status()["steps"]) * NdsSoundOutput.STEP_USEC / 1000000.0 + AudioServer.get_output_latency()


func set_field_music(id: Variant) -> void: ## The map's own song, before one is played.
	_do(_engine.set.bind(&"field_music", _number(id)))


func current_music() -> int: ## 0 for none.
	return _ask(&"get", [&"music"])


func stop_music(frames: int = 0) -> void:
	_do(_engine.stop_music.bind(frames))


func fade_out_music(frames: int, volume: int = 0) -> void:
	_do(_engine.fade_out_music.bind(volume, frames))


func fade_in_music(frames: int, volume: int = VOLUME_MAX, from_silence: bool = true) -> void:
	_do(_engine.fade_in_music.bind(volume, frames, from_silence))


func fade_to_music(id: Variant, out_frames: int, wait_frames: int = 0, in_frames: int = 0) -> void:
	_ask_for(&"fade_to_music", id, [out_frames, wait_frames, in_frames])


func is_music_fading() -> bool:
	return _ask(&"is_fading")


## Of what plays where [param id] would, or of the music, over [param frames]: no fade that anything waits for.
func move_volume(volume: int, frames: int, id: Variant = null) -> void:
	_do(_engine.move_volume.bind(_number(id) if id != null else NdsSound.NONE, volume, frames))


func pause_music(player: int = NdsSound.NONE) -> void: ## Of one of the two music players, by default the one that plays.
	_do(_engine.pause_music.bind(true, player))


func resume_music(player: int = NdsSound.NONE) -> void:
	_do(_engine.pause_music.bind(false, player))


func silence() -> void: ## `Sound_StopWaveOutAndSequences`: everything, at once.
	_do(_engine.silence)


func leave_field() -> void: ## `FieldBGM_Stop`: everything, and no field song waits any more.
	_do(_engine.leave_field)


func set_player_volume(player: Gen4AudioEngine.Player, volume: int) -> void: ## `Sound_SetPlayerVolume`: over all it plays from then on.
	_do(_engine.sound.set_group_volume.bind(player, volume))


func set_gb_songs(on: bool) -> void: ## HeartGold and SoulSilver's GB Sounds.
	_do(_engine.set_gb_songs.bind(on))


## On its own player of the archive's, or on [param player].
func play_effect(id: Variant, pan: int = 0, player: int = NdsSound.NONE, with_song: bool = false, for_ever: bool = false) -> void:
	_ask_for(&"play_effect", id, [player, pan, with_song, for_ever])


func stop_effect(id: Variant, frames: int = 0) -> void:
	_ask_for(&"stop_effect", id, [frames])


func stop_effects() -> void:
	_do(_engine.stop_effects)


func pan_effects(pan: int) -> void:
	_do(_engine.pan_effects.bind(pan))


## Bends what plays: [param change] may hold `pan`, `pitch`, `volume`, `tempo` (256 is its own)
## and `tracks`, a bit mask.
func adjust(id: Variant, change: Dictionary) -> void:
	_ask_for(&"adjust", id, [change])


func is_effect_playing(id: Variant = null) -> bool: ## Of any effect when none is named.
	return _ask(&"is_any_effect_playing") if id == null else _ask(&"is_effect_playing", [_number(id)])


func play_fanfare(id: Variant) -> void: ## Over the music, which waits for it.
	_ask_for(&"play_fanfare", id)


func is_fanfare_playing() -> bool: ## Until the music is back.
	return _ask(&"is_fanfare_playing")


## [param variation] is a [enum Gen4AudioCries.Way]; only an [param own] Chatot says what it was taught.
func play_cry(
	species: int, form: int = 0, variation: Gen4AudioCries.Way = Gen4AudioCries.Way.NORMAL,
	volume: int = Gen4AudioCries.ARCHIVE_VOLUME, pan: int = 0, delay: int = 0, own: bool = true
) -> void:
	_do(_engine.cries.play.bind(_data.species_like(species) if _data != null else species, form, variation, volume, pan, delay, own))


func stop_cry(frames: int = 0) -> void:
	_do(_engine.cries.stop.bind(frames))


func is_cry_playing() -> bool: ## Or waiting for its delay.
	return _ask(&"is_cry_playing")


func playing(channel: StringName) -> bool: ## For a script's wait.
	match channel:
		&"effect":
			return is_effect_playing()
		&"fanfare":
			return is_fanfare_playing()
		&"cry":
			return is_cry_playing()
		&"music":
			return is_music_fading()
		&"song":
			return _ask(&"is_song_playing")
	return false


func take(row: Dictionary) -> bool: ## Plays what [param row] asks for; false when its kind is nothing heard.
	var handler: StringName = HANDLERS.get(row.get("kind", ""), &"")
	if handler != &"":
		call(handler, row)
	return handler != &""


func pause() -> void: ## Everything stands where it is, unheard, until [method resume].
	_output.held = true


func resume() -> void:
	_output.held = false


func advance_frame() -> void: ## A sixtieth of a second on the clock of a caller that spends its own; the output then stands aside for good.
	_output.driven = true
	_steps_due += DRIVER_STEPS
	while _steps_due >= 1.0:
		_steps_due -= 1.0
		_render()


func status() -> Dictionary:
	return _output.status()


func _render() -> PackedVector2Array: ## Reaches `_engine` under the lock, for [method open] replaces it.
	_lock.lock()
	_run_late()
	var out: PackedVector2Array = _engine.render()
	_lock.unlock()
	return out


func _ask_for(method: StringName, id: Variant, rest: Array = []) -> void:
	var number: int = _number(id)
	if number != NdsSound.NONE:
		_do(Callable(_engine, method).bindv([number] + rest))


## Never waits: a song's first step decodes its samples, which a game's frame has no time for.
func _do(action: Callable) -> void:
	_answers.clear()
	if _lock.try_lock():
		_run_late()
		action.call()
		_lock.unlock()
		return
	_late_lock.lock()
	_late.append(action)
	_late_lock.unlock()


func _run_late() -> void: ## Under `_lock`.
	_late_lock.lock()
	var actions: Array[Callable] = _late
	_late = []
	_late_lock.unlock()
	for action: Callable in actions:
		action.call()


## The last answer stands while the thread is busy, unless something was asked of the sound since.
func _ask(question: StringName, about: Array = []) -> Variant:
	var asked: Array = [question, about]
	if not _lock.try_lock():
		if _answers.has(asked):
			return _answers[asked]
		_lock.lock()
	_run_late()
	_answers[asked] = _engine.callv(question, about)
	_lock.unlock()
	return _answers[asked]


func _apply_settings() -> void:
	var options: Gen2Options = Gen2OptionsStore.current()
	var music: float = float(options.music_volume) / Gen2Options.MAX_VOLUME * volume_scale
	var effects: float = float(options.sfx_volume) / Gen2Options.MAX_VOLUME * volume_scale
	if music != _engine.music_gain or effects != _engine.effect_gain:
		_do(_engine.set_gains.bind(music, effects))
	var stereo: bool = bool(game_options.get("stereo", options.stereo))
	if stereo != _engine.sound.driver.mixer.stereo:
		_do(_engine.sound.driver.set_stereo.bind(stereo))


func _take_sound(row: Dictionary) -> void:
	play_effect(row["id"], row.get("pan", 0), row.get("player", NdsSound.NONE), row.get("with_song", false), row.get("for_ever", false))
	if row.has("pitch") or row.has("volume"):
		adjust(row["id"], row)


func _take_stop_sound(row: Dictionary) -> void:
	stop_effect(row["id"], row.get("frames", 0))


func _take_stop_sounds(_row: Dictionary) -> void:
	stop_effects()


func _take_pan_sounds(row: Dictionary) -> void:
	pan_effects(row["pan"])


func _take_adjust(row: Dictionary) -> void:
	adjust(row["id"], row)


func _take_move_volume(row: Dictionary) -> void:
	move_volume(row["volume"], row.get("frames", 0), row.get("id"))


func _take_music(row: Dictionary) -> void: ## With a `scene`, as entering it does.
	if row.has("scene"):
		enter_scene(row["scene"], row["id"])
	else:
		play_music(row["id"], row.get("own_bank", false))


func _take_scene(row: Dictionary) -> void:
	enter_scene(row["scene"], row.get("id", Gen4AudioEngine.NONE))


func _take_field_music(row: Dictionary) -> void:
	set_field_music(row["id"])


func _take_swap(row: Dictionary) -> void:
	swap_music(row["id"])


func _take_stop_music(row: Dictionary) -> void:
	stop_music(row.get("frames", 0))


func _take_fade_out(row: Dictionary) -> void:
	fade_out_music(row["frames"], row.get("volume", 0))


func _take_fade_in(row: Dictionary) -> void:
	fade_in_music(row["frames"], row.get("volume", VOLUME_MAX), row.get("from_silence", true))


func _take_fade_to(row: Dictionary) -> void:
	fade_to_music(row["id"], row["frames"], row.get("wait", 0), row.get("fade_in", 0))


func _take_pause(row: Dictionary) -> void:
	pause_music(row.get("player", NdsSound.NONE))


func _take_resume(row: Dictionary) -> void:
	resume_music(row.get("player", NdsSound.NONE))


func _take_silence(_row: Dictionary) -> void:
	silence()


func _take_leave_field(_row: Dictionary) -> void:
	leave_field()


func _take_player_volume(row: Dictionary) -> void:
	set_player_volume(row["player"], row["volume"])


func _take_fanfare(row: Dictionary) -> void:
	play_fanfare(row["id"])


func _take_cry(row: Dictionary) -> void:
	play_cry(
		row["species"], row.get("form", 0), row.get("variation", Gen4AudioCries.Way.NORMAL),
		row.get("volume", Gen4AudioCries.ARCHIVE_VOLUME), row.get("pan", 0), row.get("delay", 0), row.get("own", true)
	)


func _take_stop_cry(row: Dictionary) -> void:
	stop_cry(row.get("frames", 0))


func _take_two_cries(row: Dictionary) -> void: ## `Sound_Set2PokemonCriesAllowed`
	_do(_engine.cries.set.bind(&"two_at_once", row["on"]))
