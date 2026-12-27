extends GutTest

const Fixture := preload("res://tests/unit/nds_sound_fixture.gd")
const NOTE: Array[int] = [60, 127, 0, Fixture.END]
const CUE: Array[int] = [60, 127, 40, Fixture.END] ## 40 steps of the driver, six frames and a bit.

enum Song { NOTHING, CRY, TOWN, ROUTE, BATTLE, FANFARE, SELECT, SAVE }

var _audio: Gen4Audio
var _engine: Gen4AudioEngine


func before_each() -> void:
	var data := GameData.new()
	data.id = RomRegistry.PLATINUM
	data._species.resize(Gen4ChatotCry.SPECIES)
	data._gen4_files = Gen4Files.from_members(NdsSoundArchive.split(Fixture.sdat([
		{},
		_row("SEQ_PV001", CUE, Gen4AudioEngine.Player.CRY),
		_row("SEQ_TOWN", NOTE, Gen4AudioEngine.Player.FIELD, 1),
		_row("SEQ_ROUTE", NOTE, Gen4AudioEngine.Player.FIELD, 2),
		_row("SEQ_BA_POKE", NOTE, Gen4AudioEngine.Player.MUSIC),
		_row("SEQ_FANFA1", CUE, Gen4AudioEngine.Player.FANFARE),
		_row("SEQ_SE_DP_SELECT", CUE, Gen4AudioEngine.Player.EFFECT_1),
		_row("SEQ_SE_DP_SAVE", CUE, Gen4AudioEngine.Player.EFFECT_3),
	], [[{}], [{"root": 48}], [{"root": 72}]], range(8).map(func(_player: int) -> Array: return [2, 0]))))
	_audio = autofree(Gen4Audio.new())
	assert_true(_audio.open(data))
	_engine = _audio._engine
	_engine.set_gains(1.0, 1.0)


func _row(name: String, code: Array[int], player: int, bank: int = 0) -> Dictionary:
	return {"name": name, "code": Fixture.TEMPO + code, "player": player, "bank": bank}


func _frames(count: int) -> void: ## Of the game's, two screens each.
	for frame: int in count * 2:
		_audio.advance_frame()


func _frames_while(question: Callable) -> int:
	var out: int = 0
	while question.call() and out < 200:
		_frames(1)
		out += 1
	return out


func test_a_sound_goes_by_its_number_or_its_name() -> void:
	assert_eq(_audio.id_of(&"SEQ_SE_DP_SELECT"), Song.SELECT)
	for id: Variant in [Song.SELECT, &"SEQ_SE_DP_SELECT", "SEQ_SE_DP_SELECT"]:
		assert_true(_audio.take({"kind": "sound", "id": id}))
		assert_true(_audio.is_effect_playing(id))
		assert_false(_audio.is_effect_playing(&"SEQ_SE_DP_SAVE"))
		_audio.take({"kind": "stop_sound", "id": id})
		assert_false(_audio.playing(&"effect"))


func test_an_unknown_name_warns_once_and_changes_nothing() -> void:
	_audio.play_music(&"SEQ_TOWN")
	for turn: int in 2:
		_audio.play_music(&"SEQ_NOWHERE")
		_audio.take({"kind": "sound", "id": "SEQ_NOWHERE"})
	assert_push_warning_count(1)
	assert_eq(_audio.current_music(), Song.TOWN)
	assert_false(_audio.is_effect_playing())
	assert_false(_audio.take({"kind": "text", "id": 1}))


func test_an_effect_ends_by_itself() -> void:
	_audio.play_effect(Song.SAVE)
	assert_between(_frames_while(_audio.is_effect_playing), 6, 8)


func test_a_fanfare_holds_the_music_and_gives_it_back() -> void:
	_audio.play_music(Song.TOWN)
	_frames(3)
	_audio.take({"kind": "fanfare", "id": &"SEQ_FANFA1"})
	assert_true(_engine.sound.held(Gen4AudioEngine.Handle.FIELD).paused)
	assert_between(_frames_while(_audio.is_fanfare_playing), 6 + Gen4AudioEngine.FANFARE_REST, 9 + Gen4AudioEngine.FANFARE_REST)
	assert_false(_engine.sound.held(Gen4AudioEngine.Handle.FIELD).paused)
	assert_eq(_audio.current_music(), Song.TOWN)


func test_a_field_song_waits_for_the_end_of_a_battle() -> void:
	_audio.set_field_music(Song.TOWN)
	_audio.enter_scene(Gen4AudioEngine.Scene.FIELD, Song.TOWN)
	var town: NdsSoundPlayer = _engine.sound.held(Gen4AudioEngine.Handle.FIELD)
	_audio.take({"kind": "music", "id": Song.BATTLE, "scene": Gen4AudioEngine.Scene.BATTLE})
	assert_eq([_audio.current_music(), town.paused], [Song.BATTLE, true])
	_audio.enter_scene(Gen4AudioEngine.Scene.FIELD, Song.TOWN)
	assert_same(_engine.sound.held(Gen4AudioEngine.Handle.FIELD), town)
	assert_eq([_audio.current_music(), town.paused, _audio.is_music_fading()], [Song.TOWN, false, true])
	assert_between(_frames_while(_audio.is_music_fading), Gen4AudioEngine.FIELD_RETURN, Gen4AudioEngine.FIELD_RETURN + 1)
	assert_eq(town.fader, NdsSoundTables.levels[NdsSoundPlayer.FULL])


func test_the_maps_song_lends_its_instruments_to_every_field_song() -> void:
	_audio.set_field_music(Song.TOWN)
	_audio.play_music(Song.ROUTE)
	assert_same(_engine.sound.held(Gen4AudioEngine.Handle.FIELD).bank, _engine.sound.archive.bank(1))
	_audio.play_music(Song.ROUTE, true)
	assert_same(_engine.sound.held(Gen4AudioEngine.Handle.FIELD).bank, _engine.sound.archive.bank(2))


func test_music_fades_to_the_next_song() -> void:
	_audio.play_music(Song.TOWN)
	_audio.take({"kind": "fade_to_music", "id": Song.BATTLE, "frames": 10, "wait": 4, "fade_in": 5})
	assert_true(_audio.playing(&"music"))
	assert_between(_frames_while(func() -> bool: return _audio.current_music() != Song.BATTLE), 12, 15)
	assert_between(_frames_while(_audio.is_music_fading), 5, 6)
	_audio.stop_music()
	assert_eq([_audio.current_music(), _engine.sound.sequence_of(Gen4AudioEngine.Handle.MUSIC)], [0, -1])


func test_a_cry_sings_with_its_species_instruments() -> void:
	_audio.take({"kind": "cry", "species": 2})
	var cry: NdsSoundPlayer = _engine.sound.held(Gen4AudioEngine.Handle.CRY)
	assert_same(cry.bank, _engine.sound.archive.bank(2))
	assert_eq(cry.own_volume, 127)
	assert_between(_frames_while(_audio.is_cry_playing), 6, 8)
	_audio.play_cry(1, 0, Gen4AudioCries.Way.NORMAL, 80, 0, 5)
	assert_false(_engine.cries.is_playing())
	assert_true(_audio.is_cry_playing())
	_frames(5)
	assert_eq(_engine.sound.held(Gen4AudioEngine.Handle.CRY).own_volume, 80)


func test_a_cry_is_bent_doubled_cut_or_turned_around() -> void:
	_audio.play_cry(1, 0, Gen4AudioCries.Way.FIELD_EVENT)
	assert_eq(_engine.sound.count(Gen4AudioEngine.Player.CRY), 2)
	assert_eq(_engine.sound.held(Gen4AudioEngine.Handle.ECHO).own_volume, 127 - Gen4AudioCries.QUIETER)
	assert_eq(_engine.sound.held(Gen4AudioEngine.Handle.CRY).track(0).outer_pitch, 64)
	_audio.stop_cry()
	_audio.play_cry(1, 0, Gen4AudioCries.Way.HYPER_VOICE_1)
	assert_true(_audio.is_cry_playing())
	assert_eq(_engine.sound.count(Gen4AudioEngine.Player.CRY), 0)
	assert_eq(_engine.sound.driver._locked, 0xC000)
	_audio.stop_cry()
	assert_eq(_engine.sound.driver._locked, 0)
	assert_false(_audio.is_cry_playing())


func test_the_players_chatot_says_what_it_was_taught() -> void:
	var state := Gen4State.new(RomRegistry.PLATINUM)
	Gen4ChatotCry.store(state, PackedByteArray([100, 100, 156, 156]))
	_audio.chatot_cry = state.extra[Gen4ChatotCry.KEY]
	_audio.take({"kind": "cry", "species": Gen4ChatotCry.SPECIES, "variation": Gen4AudioCries.Way.FAINT})
	assert_eq(_engine.sound.driver._locked, 0x4000)
	assert_between(_frames_while(_audio.is_cry_playing), 23, 31)
	_frames(1)
	assert_eq(_engine.sound.driver._locked, 0)
	for other: Dictionary in [{"own": false}, {"variation": Gen4AudioCries.Way.POKEDEX}]:
		_audio.take({"kind": "cry", "species": Gen4ChatotCry.SPECIES}.merged(other))
		assert_eq(_engine.sound.driver._locked, 0)


func test_two_cries_sound_together_while_a_battle_opens() -> void:
	for together: bool in [false, true]:
		_audio.take({"kind": "two_cries", "on": together})
		for species: int in [1, 2]:
			_audio.take({"kind": "cry", "species": species, "delay": 1})
			_frames(2)
		assert_eq(_engine.sound.count(Gen4AudioEngine.Player.CRY), 1 + int(together))
		_audio.stop_cry()
		_frames(10)


func test_the_launchers_volumes_reach_each_kind_of_sound() -> void:
	var options: Gen2Options = Gen2OptionsStore.current()
	var was: Array = [options.music_volume, options.sfx_volume, options.stereo]
	options.music_volume = Gen2Options.MAX_VOLUME
	options.sfx_volume = 0
	options.stereo = false
	_audio.play_music(Song.TOWN)
	_audio.play_effect(Song.SELECT)
	_audio._apply_settings()
	assert_almost_eq(_engine.sound.held(Gen4AudioEngine.Handle.FIELD).gain, 0.0, 0.001)
	assert_eq(_engine.sound.held(Gen4AudioEngine.Handle.EFFECT_1).gain, NdsSoundTables.MUTE_DB)
	assert_false(_engine.sound.driver.mixer.stereo)
	_audio.game_options = {"stereo": true}
	_audio.volume_scale = 0.5
	assert_almost_eq(_engine.sound.held(Gen4AudioEngine.Handle.FIELD).gain, linear_to_db(0.5), 0.001)
	assert_true(_engine.sound.driver.mixer.stereo)
	options.music_volume = was[0]
	options.sfx_volume = was[1]
	options.stereo = was[2]


func test_a_cache_with_no_sound_is_silent() -> void:
	var data := GameData.new()
	data.id = RomRegistry.DIAMOND
	data._gen4_files = Gen4Files.new()
	assert_false(_audio.open(data))
	_audio.enter_scene(Gen4AudioEngine.Scene.TITLE, 5)
	_audio.play_music(5)
	_audio.play_fanfare(5)
	_audio.play_cry(25, 0, Gen4AudioCries.Way.UPROAR_1)
	_audio.play_effect(5)
	_frames(30)
	assert_eq([_audio.is_fanfare_playing(), _audio.is_cry_playing(), _audio.is_effect_playing()], [false, false, false])


func test_the_output_steps_the_sound_from_its_own_thread() -> void:
	add_child(_audio)
	_audio.play_effect(Song.SELECT)
	var waited: int = Time.get_ticks_msec()
	while _audio.is_effect_playing() and Time.get_ticks_msec() - waited < 3000:
		await get_tree().process_frame
	assert_false(_audio.is_effect_playing())
	assert_true(_audio.status()["running"])
	remove_child(_audio)
	assert_false(_audio.status()["running"])
