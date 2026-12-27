extends GutTest

const Fixture := preload("res://tests/unit/nds_sound_fixture.gd")
const SECOND: int = 192 ## Steps of the driver, near enough.

var _files: Gen4Files


func _sound(code: Array, banks: Array = [[{}]], more: Array[Dictionary] = [], players: Array = []) -> NdsSound:
	var sequences: Array[Dictionary] = [{"name": "SEQ_TEST", "code": Fixture.TEMPO + code}]
	_files = Gen4Files.from_members(NdsSoundArchive.split(Fixture.sdat(sequences + more, banks, players)))
	return NdsSound.new(NdsSoundArchive.new(_files.member), 3)


func _heard(sound: NdsSound, steps: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for step: int in steps:
		out.append_array(sound.render())
	return out


func _loudest(samples: PackedVector2Array) -> float:
	var out: float = 0.0
	for sample: Vector2 in samples:
		out = maxf(out, maxf(absf(sample.x), absf(sample.y)))
	return out


func _pitch(samples: PackedVector2Array) -> float: ## In Hz, by the times the wave rises past a fifth of its height.
	var height: float = _loudest(samples) / 5.0
	var under: bool = false
	var rises := PackedInt32Array()
	for index: int in samples.size():
		if under and samples[index].x >= height:
			rises.append(index)
		under = samples[index].x < height and (under or samples[index].x < -height)
	return (rises.size() - 1) * AudioServer.get_mix_rate() / (rises[-1] - rises[0])


func _global(sound: NdsSound, number: int) -> int:
	return sound.driver.globals[number]


func test_an_archive_is_cut_into_members_a_song_reads_alone() -> void:
	var cut: Dictionary = NdsSoundArchive.split(Fixture.sdat([
		{"name": "SEQ_ONE", "code": [1, 2, 3], "bank": 1, "volume": 90, "channel_priority": 10, "player_priority": 20, "player": 1}, {},
		{"name": "SEQ_THREE", "code": [4]},
	], [[{}], [{}]], [[1, 0], [2, 0x7FF]]))
	assert_eq(cut[NdsSoundArchive.SEQUENCE], [PackedByteArray([1, 2, 3]), PackedByteArray([4])])
	assert_eq([cut[NdsSoundArchive.BANK].size(), cut[NdsSoundArchive.WAVE].size()], [2, 2])
	var files: Gen4Files = Gen4Files.from_members(cut)
	var archive := NdsSoundArchive.new(files.member)
	assert_eq([archive.id_of("SEQ_ONE"), archive.id_of("SEQ_THREE"), archive.id_of("SEQ_TWO"), archive.id_of("")], [0, 2, -1, -1])
	assert_eq([archive.has_sequence(0), archive.has_sequence(1), archive.has_sequence(3)], [true, false, false])
	assert_eq(range(NdsSoundArchive.Row.size()).map(func(row: int) -> int: return archive.field(0, row)), [0, 1, 90, 10, 20, 1])
	assert_eq([archive.most_sequences(1), archive.channel_mask(1), archive.most_sequences(9)], [2, 0x7FF, 1])
	assert_eq(archive.wave(0, 0).stream.data.size(), (32 + NdsSoundWave.LEAD + 1) * NdsSoundWave.HOLD * 2)
	assert_null(archive.wave(0, 2))
	assert_true(NdsSoundArchive.split(PackedByteArray([1, 2, 3])).is_empty())


func test_a_bank_finds_a_keys_instrument_in_every_kind_of_program() -> void:
	var instruments: Array = [
		{"root": 48}, Fixture.drums(36, [{"root": 1}, {"kind": 3, "root": 2}]), Fixture.keys([50, 70], [{"root": 3}, {"kind": 2, "wave": 4, "root": 5}]), {"kind": 0},
	]
	var bank: NdsSoundBank = _sound([], [instruments]).archive.bank(0)
	assert_eq(bank.note(0, 99), PackedInt32Array([1, 0, 0, 48, 127, 127, 127, 127, 64]))
	assert_eq([bank.note(1, 36)[3], bank.note(1, 37)[3], bank.note(1, 35).size(), bank.note(1, 38).size()], [1, 2, 0, 0])
	assert_eq([bank.note(2, 50)[3], bank.note(2, 51)[3], bank.note(2, 71).size()], [3, 5, 0])
	assert_eq([bank.note(3, 60).size(), bank.note(4, 60).size()], [0, 0])


func test_adpcm_decodes_and_every_sample_is_held() -> void:
	# From 0 at step 7: nibble 7 adds 0 + 1 + 3 + 7, nibble 0 an eighth of step 16, nibble 15 takes 1 + 3 + 7 + 14.
	var wave: NdsSoundWave = NdsSoundWave.decode(Fixture.wave(2, false, 1, PackedByteArray([0, 0, 0, 0, 0x07, 0x0F, 0, 0])))
	var data: PackedByteArray = wave.stream.data
	var lead: int = NdsSoundWave.ADPCM_LEAD
	var read: Callable = func(sample: int) -> Array: return range(NdsSoundWave.HOLD).map(func(part: int) -> int:
		return data.decode_s16(((lead + sample) * NdsSoundWave.HOLD + part) * 2))
	assert_eq(data.decode_s16((lead * NdsSoundWave.HOLD - 1) * 2), 0)
	assert_eq([read.call(0), read.call(1)], [[11, 11, 11, 11], [13, 13, 13, 13]])
	assert_eq(read.call(2)[0], -12)
	assert_false(wave.loops)


func test_the_tables_are_the_sdks() -> void:
	assert_eq([0, 108, 109, 126, 127].map(NdsSoundTables.attack), [255, 147, 143, 1, 0])
	assert_eq([0, 49, 50, 125, 126, 127].map(NdsSoundTables.decay), [1, 99, 101, 7680, 0x3C00, 0xFFFF])
	assert_eq([NdsSoundTables.squares[0], NdsSoundTables.squares[1], NdsSoundTables.squares[64], NdsSoundTables.squares[127]], [-32768, -722, -119, 0])
	assert_eq([NdsSoundTables.levels[64], NdsSoundTables.sine[32], NdsSoundTables.sine[96]], [-60, 127, -127])
	assert_eq([-723, -722, -241, -240, -121, -61, -60, -2, 0].map(func(level: int) -> int: return NdsSoundTables.registers[level - NdsSoundTables.FLOOR]),
		[0x300, 0x301, 0x37F, 0x220, 0x27E, 0x17E, 0x040, 0x07D, 0x07F])
	assert_eq([NdsSoundTables.timer(1000, 768), NdsSoundTables.timer(1000, -768), NdsSoundTables.timer(16, 768), NdsSoundTables.timer(1000, 19)], [500, 2000, 16, 983])


func test_a_note_sounds_at_its_pitch_with_no_click_where_its_wave_loops() -> void:
	var sound: NdsSound = _sound([60, 127, 0, Fixture.END])
	assert_true(sound.start(0, 0))
	var samples: PackedVector2Array = _heard(sound, SECOND)
	assert_almost_eq(_pitch(samples), 440.0, 1.0)
	var steepest: float = 0.0
	for index: int in range(2000, samples.size()):
		steepest = maxf(steepest, absf(samples[index].x - samples[index - 1].x))
	assert_lt(steepest, _loudest(samples) * TAU / 32.0 * 1.15, "no step is longer than the sine's own")


func test_bends_transpositions_and_the_games_pitch_add_up() -> void:
	for row: Array in [[[72], 880.0], [[0xC3, 12, 60], 880.0], [[0xC5, 12, 0xC4, 0x7F, 60], 440.0 * pow(2.0, 127.0 / 128.0)], [[0xC4, 0x80, 60], 440.0 * pow(2.0, -2.0 / 12.0)]]:
		var sound: NdsSound = _sound(row[0] + [127, 0, Fixture.END])
		sound.start(0, 0)
		assert_almost_eq(_pitch(_heard(sound, SECOND)), row[1], 2.0)
	var bent: NdsSound = _sound([60, 127, 0, Fixture.END])
	bent.start(0, 0)
	bent.set_pitch(0, -768)
	assert_almost_eq(_pitch(_heard(bent, SECOND)), 220.0, 1.0)


func test_a_slide_starts_at_the_key_before_and_ends_at_its_own() -> void:
	var sound: NdsSound = _sound([0xC9, 48, 0xCF, 20, 60, 127, 0, Fixture.END])
	sound.start(0, 0)
	var samples: PackedVector2Array = _heard(sound, SECOND)
	assert_almost_eq(_pitch(samples.slice(0, 4000)), 228.0, 6.0)
	assert_almost_eq(_pitch(samples.slice(samples.size() - 6000)), 440.0, 1.0)


func test_waits_loops_calls_and_jumps_keep_time() -> void:
	# Adds one to a variable on each of three turns of a loop, calls what adds ten, then jumps over an end.
	var code: Array = [
		0xB0, 16, 0, 0, 0xD4, 3, 0x80, 10, 0xB1, 16, 1, 0, 0xFC,
		0x95, 28, 0, 0, 0x94, 26, 0, 0, Fixture.END, Fixture.END,
		0x80, 5, Fixture.END, 0xB1, 16, 10, 0, 0xFD,
	]
	code[14] = Fixture.TEMPO.size() + 26
	code[18] = Fixture.TEMPO.size() + 23
	var sound: NdsSound = _sound(code)
	sound.start(0, 0)
	sound.driver.step()
	assert_eq(_global(sound, 0), 0)
	for expected: Array in [[10, 1], [10, 2], [9, 2], [1, 13], [4, 13]]:
		for step: int in expected[0]:
			sound.driver.step()
		assert_eq(_global(sound, 0), expected[1])
	assert_true(sound.driver.players[0].active)
	sound.driver.step()
	assert_false(sound.driver.players[0].active)


func test_variables_choose_and_random_ones_keep_to_their_range() -> void:
	var sound: NdsSound = _sound([
		0xB0, 16, 7, 0, 0xB3, 16, 3, 0, 0xB2, 16, 1, 0, 0xB4, 16, 4, 0,
		0xB8, 16, 5, 0, 0xA2, 0xB0, 17, 1, 0, 0xB9, 16, 6, 0, 0xA2, 0xB0, 18, 1, 0,
		0xA0, 0xB0, 19, 10, 0, 12, 0, 0xA1, 0xB0, 20, 16, 0xB5, 16, 2, 0, Fixture.END,
	])
	for turn: int in 20:
		sound.start(0, 0)
		sound.driver.step()
		assert_between(_global(sound, 3), 10, 12)
	assert_eq([_global(sound, 0), _global(sound, 1), _global(sound, 2), _global(sound, 4)], [20, 1, -1, 5])


func test_other_tracks_open_and_a_sequence_ends_with_its_last() -> void:
	var sound: NdsSound = _sound([0x93, 1, 14, 0, 0, 60, 100, 5, 0x80, 0, Fixture.END, 64, 100, 30, Fixture.END])
	var opened: Array = [0xFE, 3, 0] + Fixture.TEMPO + [0x93, 1, 15, 0, 0, 60, 100, 5, Fixture.END, 64, 100, 30, Fixture.END]
	_files.replace(NdsSoundArchive.SEQUENCE, 0, PackedByteArray(opened))
	sound.start(0, 0)
	sound.driver.step()
	assert_eq(sound.driver.channels.filter(func(channel: NdsSoundChannel) -> bool: return channel.active).size(), 2)
	for step: int in 10:
		sound.driver.step()
	assert_eq(sound.count(0), 1)
	for step: int in 25:
		sound.driver.step()
	sound.frame()
	assert_eq(sound.count(0), 0)


func test_an_envelope_rises_falls_to_its_sustain_and_lets_go() -> void:
	var sound: NdsSound = _sound([60, 127, 0x81, 0x00, Fixture.END], [[{"envelope": [100, 100, 64, 90]}]])
	sound.start(0, 0)
	var channel: NdsSoundChannel = sound.driver.channels[4]
	sound.driver.step()
	assert_eq([channel.stage, channel._envelope], [NdsSoundChannel.Stage.ATTACK, -((92544 * 155) >> 8)])
	for step: int in 99:
		sound.driver.step()
	assert_eq([channel.stage, channel._envelope], [NdsSoundChannel.Stage.SUSTAIN, -119 * 128])
	for step: int in 40:
		sound.driver.step()
	assert_eq(channel.stage, NdsSoundChannel.Stage.RELEASE)
	for step: int in 400:
		sound.driver.step()
	assert_false(channel.active)


func test_a_channel_goes_to_the_note_that_matters_more() -> void:
	var note: Array = Fixture.TEMPO + [60, 127, 0, Fixture.END]
	var sound: NdsSound = _sound([60, 127, 0, Fixture.END], [[{}]], [
		{"name": "SEQ_LESS", "code": note, "channel_priority": 10, "player": 1}, {"name": "SEQ_MORE", "code": note, "channel_priority": 90, "player": 2},
	], [[1, 0x10], [1, 0x10], [1, 0x10]])
	var first: Callable = func(sequence: int) -> int:
		sound.start(sequence, sequence)
		sound.driver.step()
		return sound.driver.channels[4].priority
	assert_eq([first.call(0), first.call(1), first.call(2)], [128, 128, 154])
	assert_eq(sound.driver.channels.filter(func(channel: NdsSoundChannel) -> bool: return channel.active).size(), 1)


func test_a_player_makes_room_for_what_matters_as_much() -> void:
	var note: Array = Fixture.TEMPO + [60, 127, 0, Fixture.END]
	var sound: NdsSound = _sound([60, 127, 0, Fixture.END], [[{}]], [{"name": "SEQ_LESS", "code": note, "player_priority": 10}, {"name": "SEQ_SAME", "code": note}], [[1, 0]])
	assert_true(sound.start(0, 0))
	assert_false(sound.start(1, 1))
	assert_eq([sound.sequence_of(0), sound.sequence_of(1)], [0, -1])
	assert_true(sound.start(1, 2))
	assert_eq([sound.sequence_of(0), sound.sequence_of(1), sound.count(0)], [-1, 2, 1])


func test_volumes_fade_by_the_frame_and_a_fade_to_a_stop_ends() -> void:
	var sound: NdsSound = _sound([60, 127, 0, Fixture.END])
	sound.start(0, 0)
	sound.move_volume(0, 0, 10)
	for frame: int in 5:
		sound.frame()
	assert_eq(sound.held(0).fader, NdsSoundTables.levels[(127 << 8) / 2 >> 8])
	for frame: int in 5:
		sound.frame()
	assert_eq(sound.held(0).fader, NdsSoundTables.OFF)
	sound.move_volume(0, 127, 0)
	sound.frame()
	assert_eq(sound.held(0).fader, 0)
	sound.stop(0, 3)
	assert_eq(sound.count(0), 1)
	for frame: int in 3:
		sound.frame()
	assert_eq(sound.count(0), 0)


func test_a_paused_sequence_is_silent_and_goes_on_from_there() -> void:
	var sound: NdsSound = _sound([0xC7, 0, 0x80, 20, 0xB0, 16, 1, 0, 60, 127, 0, 0x80, 0x87, 0x68, Fixture.END])
	sound.start(0, 0)
	_heard(sound, 10)
	sound.pause(0, true)
	_heard(sound, 40)
	assert_eq(_global(sound, 0), -1)
	sound.pause(0, false)
	assert_gt(_loudest(_heard(sound, 20)), 0.1)
	assert_eq(_global(sound, 0), 1)
	sound.pause(0, true)
	_heard(sound, 200)
	assert_eq(_loudest(_heard(sound, 5)), 0.0)


func test_a_pan_moves_the_sound_and_mono_does_not() -> void:
	var sound: NdsSound = _sound([60, 127, 0, Fixture.END])
	sound.start(0, 0)
	sound.set_pan(0, -128)
	_heard(sound, 2)
	var left: Vector2 = Vector2.ZERO
	for sample: Vector2 in _heard(sound, 8):
		left = left.max(sample.abs())
	assert_gt(left.x, 0.3)
	assert_almost_eq(left.y, 0.0, 0.001)
	sound.driver.set_stereo(false)
	_heard(sound, 2)
	for sample: Vector2 in _heard(sound, 4):
		assert_eq(sample.x, sample.y)


func test_an_echo_comes_back_softer_and_keeps_its_channels() -> void:
	var sound: NdsSound = _sound([60, 127, 2, 0x80, 0x87, 0x68, Fixture.END], [[{"wave": Fixture.SHORT}]])
	sound.set_echo(64)
	assert_eq(sound.driver._locked, NdsSound.ECHO_CHANNELS)
	sound.start(0, 0)
	var delay: int = int(NdsSound.ECHO_SECONDS * AudioServer.get_mix_rate())
	var samples: PackedVector2Array = _heard(sound, 40)
	var struck: float = _loudest(samples.slice(0, 2000))
	assert_almost_eq(_loudest(samples.slice(delay, delay + 2000)), struck / 2.0, 0.01)
	sound.set_echo(0)
	assert_eq(sound.driver._locked, 0)


func test_the_output_comes_back_from_a_pause_of_the_application() -> void:
	var holder := Node.new()
	var output := RenderedOutput.new()
	holder.add_child(output)
	add_child_autofree(holder)
	holder.propagate_notification(NOTIFICATION_APPLICATION_PAUSED) # As Android tells every node, none of which may gain a child meanwhile.
	assert_false(output.status()["running"])
	holder.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)
	assert_true(output.status()["running"] and output._player.playing)
	assert_not_null(output._playback)
