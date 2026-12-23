extends GutTest

enum Song { NONE, TUNE, OTHER_TUNE, FANFARE, EFFECT }

const WAVE: int = 0x100
const CRY_WAVE: int = 0x180
const SONGS: int = 0x400
const TRACKS: int = 0x800
const VOICES: Array[Array] = [
	[0, 60, 0, 0, 0x00, 0x01, 0, 8, 255, 0, 255, 0],
	[1, 60, 0, 0, 2, 0, 0, 0, 0, 0, 15, 0],
	[0x80, 0, 0, 0, 0, 0, 0, 8, 0, 0, 0, 0],
]
const LOUD: Array[int] = [0xBB, 75, 0xBE, 127]
const LOOP: int = -1


func _bank(songs: Array[Dictionary]) -> Gen3SoundBank:
	return Gen3SoundBank.open(_assets(songs))


func _assets(songs: Array[Dictionary]) -> Gen3Assets:
	var sound := PackedByteArray()
	sound.resize(0x4000)
	for index: int in VOICES.size():
		_put(sound, index * 12, VOICES[index])
	_put(sound, WAVE, [0, 0, 0, 0x40, 0, 0xD0, 0x82, 0, 0, 0, 0, 0, 32, 0, 0, 0])
	for index: int in 33:
		sound[WAVE + 16 + index] = roundi(100.0 * sin(TAU * index / 32.0)) & 0xFF
	_put(sound, CRY_WAVE, [1, 0, 0, 0, 0, 0, 0xA4, 0, 0, 0, 0, 0, 128, 0, 0, 0, 10])
	sound[CRY_WAVE + 49] = 0x80
	for index: int in 32:
		sound[CRY_WAVE + 17 + index] = 0x01 if index == 0 else 0x11
		sound[CRY_WAVE + 50 + index] = 0x01 if index == 0 else 0x11
	var table := PackedByteArray()
	for id: int in songs.size():
		var tracks: Array = songs[id].get("tracks", [])
		var header: int = SONGS + id * 0x40
		_put(sound, header, [tracks.size(), 0, songs[id].get("priority", 0), 0, 0, 0, 0, 8])
		for index: int in tracks.size():
			var at: int = TRACKS + id * 0x400 + index * 0x40
			_put(sound, header + 8 + index * 4, _pointer(at))
			var code: Array = []
			for value: int in tracks[index]:
				code.append_array([0xB2] + _pointer(at) if value == LOOP else [value])
			_put(sound, at, code)
		table.append_array(_pointer(header) + [songs[id].get("player", 0), 0, songs[id].get("player", 0), 0])
	var players := PackedByteArray()
	for count: int in [10, 3, 9, 1]:
		players.append_array([0, 0, 0, 0, 0, 0, 0, 0, count, 0, 0, 0])
	return Gen3Assets.from_runs({
		"sound": sound, "songs": table, "players": players, "cry_ids": PackedByteArray(), "fanfares": PackedByteArray([Song.FANFARE, 0, 30, 0]),
		"cries": PackedByteArray([0x20, 60, 0, 0] + _pointer(CRY_WAVE) + [255, 0, 255, 0]),
		"reverse_cries": PackedByteArray([0x30, 60, 0, 0] + _pointer(CRY_WAVE) + [255, 0, 255, 0]),
	})


func _put(into: PackedByteArray, at: int, bytes: Array) -> void:
	for index: int in bytes.size():
		into[at + index] = bytes[index]


func _pointer(at: int) -> Array:
	return [at & 0xFF, at >> 8, 0, 8]


func _engine(tracks: Array) -> Gen3SoundEngine:
	var engine := Gen3SoundEngine.new(_bank([{"tracks": tracks}]))
	assert_true(engine.start_song(0))
	return engine


func _jukebox() -> Array[Dictionary]:
	var tune: Array = LOUD + [0xBD, 0, 0xE7, 69, 100, 0x98, LOOP]
	return [
		{}, {"tracks": [tune]}, {"tracks": [tune]},
		{"player": 2, "tracks": [[0xE7, 69, 100, 0x98, 0xB1]]}, {"player": 1, "tracks": [LOUD + [0xE7, 69, 100, 0x98, 0xB1]]},
	]


func _render(engine: Gen3SoundEngine, frames: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var block := PackedVector2Array()
	block.resize(Gen3SoundEngine.SAMPLES_PER_FRAME)
	for frame: int in frames:
		engine.render_frame(block)
		out.append_array(block)
	return out


func _hertz(samples: PackedVector2Array) -> float:
	var crossings: Array[int] = []
	for index: int in range(1, samples.size()):
		if samples[index - 1].x <= 0.0 and samples[index].x > 0.0:
			crossings.append(index)
	return (crossings.size() - 1) * Gen3SoundEngine.MIX_RATE / (crossings[-1] - crossings[0])


func _peak(samples: PackedVector2Array) -> Vector2:
	var peak := Vector2.ZERO
	for sample: Vector2 in samples:
		peak = peak.max(sample.abs())
	return peak


func _frames_of(engine: Gen3SoundEngine) -> int:
	var frames: int = 0
	while frames < 500 and (engine.is_starting(Gen3SoundEngine.Player.BGM) or engine.is_playing(Gen3SoundEngine.Player.BGM)):
		engine.skip_frame()
		frames += 1
	return frames


func test_a_sample_and_a_pulse_both_sound_at_the_pitch_of_their_key() -> void:
	for voice: int in 2:
		var engine: Gen3SoundEngine = _engine([LOUD + [0xBD, voice, 0xCF, 69, 127, 0xB0]])
		assert_almost_eq(_hertz(_render(engine, 60)), 440.0, 2.0)
	var bent: Gen3SoundEngine = _engine([LOUD + [0xBD, 0, 0xBC, 12, 0xC1, 2, 0xC0, 127, 0xCF, 69, 127, 0xB0]])
	assert_almost_eq(_hertz(_render(bent, 60)), 440.0 * pow(2.0, 14.0 / 12.0), 6.0, "KEYSH's octave, then the wheel at the top of its two semitones.")


func test_a_released_note_falls_silent_and_a_panned_one_leaves_a_side() -> void:
	var engine: Gen3SoundEngine = _engine([LOUD + [0xBD, 0, 0xBF, 0, 0xD7, 69, 127, 0xB0]])
	var peak: Vector2 = _peak(_render(engine, 8))
	assert_gt(peak.x, 0.2)
	assert_lt(peak.y, peak.x / 50.0)
	_render(engine, 2)
	assert_eq(_peak(_render(engine, 4)), Vector2.ZERO)


func test_a_song_lasts_its_ticks_at_its_tempo_through_patterns_and_repeats() -> void:
	assert_eq(_frames_of(_engine([[0xBB, 75, 0x98, 0xB1]])), 26, "24 ticks at one a frame, FINE's own, and the one that finds no track left.")
	assert_eq(_frames_of(_engine([[0xBB, 150, 0x98, 0xB1]])), 14, "Two a frame, from the frame after the one that sets them.")
	var nested: Array = [0xBB, 75, 0xB3] + _pointer(TRACKS + 0x30) + [0xB3] + _pointer(TRACKS + 0x30) + [0x86, 0xB5, 3] + _pointer(TRACKS + 12) + [0xB1]
	nested.resize(0x30)
	nested = nested.map(func(value: Variant) -> int: return 0 if value == null else value)
	assert_eq(_frames_of(_engine([nested + [0x8C, 0xB4]])), 12 * 2 + 6 * 3 + 2)
	assert_eq(_frames_of(_engine([[0xBB, 75, 0x98, LOOP]])), 500)


func test_a_note_past_the_five_channels_takes_the_least_priority_or_is_lost() -> void:
	var tracks: Array = []
	for priority: int in [5, 5, 1, 5, 5, 5, 0]:
		tracks.append(LOUD + [0xBA, priority, 0xBD, 0, 0xCF, 60 + tracks.size(), 127, 0xB0])
	var engine: Gen3SoundEngine = _engine(tracks)
	engine.skip_frame()
	var keys: Array = engine.channels.slice(0, Gen3SoundEngine.DIRECT_CHANNELS).map(func(channel: Gen3SoundChannel) -> int: return channel.midi_key)
	keys.sort()
	assert_eq(keys, [60, 61, 63, 64, 65])


func test_a_drum_kit_plays_the_row_of_the_key_at_that_rows_own_pitch() -> void:
	var engine: Gen3SoundEngine = _engine([LOUD + [0xBD, 2, 0xCF, 0, 127, 0xB0]])
	assert_almost_eq(_hertz(_render(engine, 60)), 261.6, 2.0)


func test_a_fade_takes_sixteen_steps_and_a_temporary_one_can_be_taken_up_again() -> void:
	var engine: Gen3SoundEngine = _engine([LOUD + [0xBD, 0, 0xCF, 69, 127, 0xB0, LOOP]])
	engine.skip_frame()
	engine.fade_out(Gen3SoundEngine.Player.BGM, 2, true)
	assert_eq(_frames_of(engine), 34, "The flag in its low bit costs it a seventeenth step.")
	assert_true(engine.has_tracks(Gen3SoundEngine.Player.BGM))
	engine.fade_in(Gen3SoundEngine.Player.BGM, 1)
	assert_true(engine.is_playing(Gen3SoundEngine.Player.BGM))
	engine.fade_out(Gen3SoundEngine.Player.BGM, 1)
	assert_eq(_frames_of(engine), 16)
	assert_false(engine.has_tracks(Gen3SoundEngine.Player.BGM))


func test_a_compressed_cry_unpacks_forwards_and_backwards() -> void:
	var sound: PackedByteArray = _bank([]).sound
	var heard: Array[Array] = []
	for type: int in [0x28, 0x38]:
		var channel := Gen3SoundChannel.new()
		channel.type = type
		channel.wave = CRY_WAVE
		channel.attack = 255
		channel.set_frequency(0)
		channel.status = Gen3SoundChannel.START
		assert_true(channel.advance(sound))
		var out := PackedVector2Array()
		out.resize(128)
		channel.mix(sound, out, Vector2.ONE)
		heard.append(Array(out).map(func(sample: Vector2) -> int: return roundi(sample.x)))
	assert_eq(heard[0], range(10, 74) + range(-128, -64))
	heard[1].reverse()
	assert_eq(heard[1], heard[0])


func test_a_fanfare_holds_the_music_for_its_own_count_then_lets_it_go_on() -> void:
	var sound := Gen3Sound.new(_bank(_jukebox()), &"emerald")
	sound.play_music(Song.TUNE)
	for frame: int in 5:
		sound.frame()
	sound.play_fanfare(Song.EFFECT)
	assert_true(sound.is_sound_playing(), "What is no fanfare plays the first one.")
	var frames: int = 0
	while sound.is_fanfare_playing() and frames < 100:
		assert_true(sound.is_music_silent())
		sound.frame()
		frames += 1
	assert_eq(frames, 31)
	assert_false(sound.is_music_silent())
	assert_eq(sound.engine.players[Gen3SoundEngine.Player.BGM].clock, 6)


func test_music_carries_on_when_asked_for_again_and_changes_after_its_fade() -> void:
	var sound := Gen3Sound.new(_bank(_jukebox()), &"emerald")
	sound.play_music(Song.TUNE)
	for frame: int in 5:
		sound.frame()
		sound.play_music(Song.TUNE)
	assert_eq(sound.engine.players[Gen3SoundEngine.Player.BGM].clock, 5)
	sound.fade_to(Song.OTHER_TUNE, 1)
	assert_false(sound.is_settled())
	for frame: int in 18:
		sound.frame()
	assert_true(sound.is_settled())
	assert_eq(sound.map_music, Song.OTHER_TUNE)
	assert_false(sound.is_music_silent())
	sound.play_music(Gen3Sound.MUSIC_NONE)
	sound.frame()
	assert_true(sound.is_music_silent())


func test_a_cry_lowers_the_music_until_it_ends_except_in_a_double_release() -> void:
	var sound := Gen3Sound.new(_bank(_jukebox()), &"ruby")
	var music: Gen3SoundEngine.Track = sound.engine.tracks[0]
	sound.play_music(Song.TUNE)
	sound.frame()
	sound.play_cry(1)
	assert_eq(music.extra_volume, Gen3Sound.DUCKED_VOLUME / 4)
	var frames: int = 0
	while sound.is_cry_playing() and frames < 100:
		sound.frame()
		frames += 1
	assert_between(frames, 2, 10)
	assert_eq(music.extra_volume, 64)
	sound.play_cry(1, Gen3Sound.Cry.DOUBLES)
	assert_eq(music.extra_volume, 64)
	assert_true(sound.is_cry_playing())


func test_a_screen_spending_its_own_frames_waits_an_effect_out() -> void:
	var data := GameData.new()
	data.id = RomRegistry.FIRERED
	data.generation = RomRegistry.GEN3
	data._gen3_assets[&"audio"] = _assets(_jukebox())
	var player: Gen3AudioPlayer = autofree(Gen3AudioPlayer.new())
	assert_true(player.open(data))
	player.play_sound(Song.EFFECT, -64)
	var frames: int = 0
	while player.sound_playing() and frames < 100:
		player.advance_frame()
		frames += 1
	assert_eq(frames, 26)


func test_names_answer_each_engines_own_numbers() -> void:
	assert_eq(Gen3SoundNames.id(&"emerald", "select"), 5)
	assert_eq(Gen3SoundNames.id(&"firered", "SE_DOOR"), 241)
	assert_eq(Gen3SoundNames.id(&"ruby", "door"), 8)
	assert_eq(Gen3SoundNames.id(&"ruby", "mus_vs_wild"), 457)
	assert_eq(Gen3SoundNames.id(&"emerald", "mus_vs_wild"), 474)
	assert_eq(Gen3SoundNames.id(&"emerald", "no_such_sound"), -1)
