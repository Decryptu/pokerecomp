extends GutTest

const Fixture := preload("res://tests/unit/nds_sound_fixture.gd")
const NOTE: Array[int] = [0xE1, 240, 0, 60, 127, 40, 0x94, 3, 0, 0] ## Again and again.
const TWO_TRACKS: Array[int] = [0xFE, 1, 1, 0x93, 8, 8, 0, 0, 0xE1, 240, 0, 60, 127, 40, 0x94, 11, 0, 0]
const CUE: Array[int] = [0xE1, 240, 0, 60, 127, 40, Fixture.END] ## 40 steps of the driver, a dozen frames.
const JINGLE: int = 60 ## Frames, both fades and its forty steps.

enum Song { NOTHING, TOWN, ROUTE, BATTLE, ITEM, SILENCE, SELECT, STREAM }

var _audio: Gen5Audio
var _engine: Gen5AudioEngine


func before_each() -> void:
	var data := GameData.new()
	data.id = RomRegistry.BLACK2
	var members: Dictionary = NdsSoundArchive.split(Fixture.sdat([
		{}, _row("SEQ_BGM_T_01", NOTE, 0), _row("SEQ_BGM_R_A", TWO_TRACKS, 0), _row("SEQ_BGM_VS", TWO_TRACKS, 0), _row("SEQ_ME_ITEM", CUE, 0),
		_row("SEQ_BGM_SILENCE_FIELD", NOTE, 0), _row("SEQ_SE_SELECT1", CUE, 1), _row("SEQ_SE_FLD_25", NOTE, 2),
	], [[{}]], range(8).map(func(_player: int) -> Array: return [1, 0])))
	members[&"bgm_info"] = [PackedByteArray([2, Song.ROUTE, 0, Gen5Ensemble.Kind.ROAD, Song.BATTLE, 0, Gen5Ensemble.Kind.VOICES])]
	members[&"iss_switch"] = [_voices(Song.BATTLE, [1, 0x100], 10)]
	data._gen4_files = Gen4Files.from_members(members)
	_audio = autofree(Gen5Audio.new())
	assert_true(_audio.open(data))
	_engine = _audio._engine
	_engine.set_gains(1.0, 1.0)


func _row(name: String, code: Array[int], player: int) -> Dictionary:
	return {"name": name, "code": code, "player": player, "bank": 0}


func _voices(song: int, tracks: Array[int], frames: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(25)
	out.encode_u32(0, song)
	for voice: int in tracks.size():
		out.encode_u16(4 + voice * 2, tracks[voice])
	out.encode_u16(22, frames)
	return out


func _frames(count: int) -> void:
	for frame: int in count:
		_audio.advance_frame()


func _play(row: Dictionary, frames: int = 2) -> void:
	assert_true(_audio.take(row))
	_frames(frames)


func test_a_jingle_puts_the_song_aside_and_the_song_comes_back() -> void:
	_play({"kind": "music", "id": Song.TOWN}, 10)
	var town: NdsSoundPlayer = _engine.sound.held(Gen5AudioEngine.FIRST_SONG)
	_play({"kind": "fanfare", "id": &"SEQ_ME_ITEM"}, 12)
	assert_true(_audio.playing(&"fanfare"))
	assert_eq(_audio.current_music(), Song.ITEM)
	assert_true(town.paused)
	_frames(JINGLE)
	assert_false(_audio.playing(&"fanfare"))
	assert_eq(_audio.current_music(), Song.TOWN)
	assert_same(_engine.sound.held(Gen5AudioEngine.FIRST_SONG), town)
	assert_false(town.paused)


func test_what_is_asked_of_a_song_waits_in_line() -> void:
	_play({"kind": "music", "id": Song.TOWN})
	_play({"kind": "push_music", "id": Song.BATTLE, "frames": 10}, 5)
	assert_eq(_audio.current_music(), Song.TOWN)
	_frames(10)
	assert_eq(_audio.current_music(), Song.BATTLE)
	_play({"kind": "pop_music", "out": 0, "in": 4}, 8)
	assert_eq(_audio.current_music(), Song.TOWN)
	_play({"kind": "music", "id": Song.TOWN, "out": 30, "in": 0})
	assert_false(_audio.playing(&"fade"), "the song is the same")
	_audio.take({"kind": "fade_out_music", "frames": 6})
	_play({"kind": "music", "id": Song.BATTLE, "out": 6, "in": 0}, 40)
	assert_eq(_audio.current_music(), Song.BATTLE)


func test_the_noise_of_a_place_comes_back_after_a_song() -> void:
	_play({"kind": "music", "id": Song.TOWN})
	_play({"kind": "ambience", "id": Song.STREAM})
	assert_true(_audio.is_effect_playing(Song.STREAM))
	assert_false(_audio.playing(&"effect"), "nobody waits for it")
	_play({"kind": "push_music", "id": Song.BATTLE, "frames": 0})
	assert_false(_audio.is_effect_playing(Song.STREAM))
	_play({"kind": "pop_music"}, 4)
	assert_true(_audio.is_effect_playing(Song.STREAM))


func test_the_drums_of_a_route_join_whoever_walks() -> void:
	_play({"kind": "music", "id": Song.ROUTE}, 4)
	var drums: NdsSoundTrack = _engine.sound.held(Gen5AudioEngine.FIRST_SONG).track(8)
	assert_eq(drums.outer_level, NdsSoundTables.levels[0])
	for step: int in 40:
		_play({"kind": "listener", "zone": 1, "at": Vector3(step, 0, 0)}, 2)
	assert_eq(drums.outer_level, NdsSoundTables.levels[Gen5Ensemble.FULL])
	_frames(40)
	assert_eq(drums.outer_level, NdsSoundTables.levels[0])


func test_a_voice_wished_for_before_its_song_is_there_from_the_start() -> void:
	_audio.take({"kind": "song_voices", "song": Song.BATTLE, "on": {1: true}})
	_play({"kind": "music", "id": Song.BATTLE}, 4)
	var second: NdsSoundTrack = _engine.sound.held(Gen5AudioEngine.FIRST_SONG).track(8)
	assert_eq(second.outer_level, NdsSoundTables.levels[Gen5Ensemble.FULL])
	_play({"kind": "song_voice", "voice": 1, "on": false}, 12)
	assert_eq(second.outer_level, NdsSoundTables.levels[0])
