extends GutTest # Story n of three is told by statistic 10 + n, whose title, deed and text read "T n", "D n" and "N of STR_VAR_3: STR_VAR_1".

const Man := Gen3MauvilleMan.Man
const RESULT: int = Gen3ScriptServices.VAR_RESULT
const NEW_SONG: Array = [1 << 9, 1 << 9, 1 << 9, 1 << 9, 1 << 9, 1 << 9] # Six times "WORD 1 0".

var field: Gen3FieldScreen
var events: Gen3EventData
var scripts: Gen3MauvilleMan


func _texts(lines: Array) -> PackedByteArray:
	var out := PackedByteArray()
	for line: String in lines:
		out.append_array(Gen3Text.encode(line))
	return out


func _meet(man: int, game: StringName = RomRegistry.EMERALD) -> void:
	field = Gen3FieldScreen.open(Gen3FieldFixture.cartridge_with_maps(game).with_text(), 0, 0, Vector2i(3, 3))
	var stories := PackedByteArray()
	var texts := PackedByteArray()
	for story: int in 3:
		texts.append_array(Gen3Text.encode("%d of " % story).slice(0, -1) + PackedByteArray([Gen3Text.PLACEHOLDER, 4]) + Gen3Text.encode(": ").slice(0, -1) + PackedByteArray([Gen3Text.PLACEHOLDER, 2, Gen3Text.EOS]))
		stories.append_array([10 + story, 2])
		stories.resize((story + 1) * Gen3MauvilleMan.STORY_BYTES)
	(field.data as Gen3FieldFixture).sections[&"field"] = Gen3Assets.from_runs({"stories": stories, "list_end": _texts(["EXIT"]), "giddy_joints": _texts([" is ", "."]),
		"story_titles": _texts(["T 0", "T 1", "T 2"]), "story_actions": _texts(["D 0", "D 1", "D 2"]), "story_texts": texts,
		"giddy_adjectives": _texts(range(8).map(func(at: int) -> String: return "ADJ %d" % at)), "giddy_questions": _texts(range(8).map(func(at: int) -> String: return "ASK %d" % at)), "bard": _bank(game),
		"decorations": _decorations(), "trader_goods": PackedByteArray([1, 2, 3, 4]), "trader_names": _texts(["ANN", "BOB", "CAT", "DAN"]), "decor_kinds": _texts(range(8).map(func(at: int) -> String: return "KIND %d" % at))})
	events = field.host.objects.events
	events.player_name = "MAY"
	events.trainer_id = man * 2 + 1
	for group: Gen3Specials in field.host.specials:
		if group is Gen3MauvilleMan:
			scripts = group


func _bank(game: StringName) -> PackedByteArray: # Every word sounds 3 for four frames, then goes on with it for five.
	var tables: Dictionary = Gen3BardSong.TABLES[Gen3FieldInput.ENGINES[game]]
	var out := PackedByteArray()
	out.resize(0x15300)
	var base: int = int(Gen3BardSong.BASES[game]) | 0x08000000
	for word: int in 5:
		for sound: int in Gen3BardSong.SOUNDS:
			out[0x4000 + (word * Gen3BardSong.SOUNDS + sound) * Gen3BardSong.SOUND_BYTES] = [3, Gen3BardSong.HELD, Gen3BardSong.SILENT][mini(sound, 2)]
	for group: int in Gen3EasyChat.GROUPS:
		out.encode_u32(int(tables["groups"]) + group * 4, base + 0x4000)
	out.encode_s32(int(tables["lengths"]) + 3 * 4, 4)
	out.encode_s32(int(tables["lengths"]) + Gen3BardSong.HELD * 4, 5)
	for table: int in 5:
		out.encode_u32(int(tables["pitches"]) + (Gen3BardSong.PITCHES + table) * 4, base + 0x5000)
	return out


func _decorations() -> PackedByteArray: # Number n is "DECOR n", of category n % 8.
	var out := PackedByteArray()
	for id: int in Gen3FieldAssets.DECOR_COUNT:
		var row: PackedByteArray = PackedByteArray([id]) + Gen3Text.encode("DECOR %d" % id)
		row.resize(Gen3FieldAssets.DECOR_BYTES)
		row[19] = id % 8
		out.append_array(row)
	return out


func _ask(special: String) -> int:
	scripts.run(special)
	return events.var_get(RESULT)


func test_the_trainers_number_brings_the_man() -> void:
	for game: StringName in [RomRegistry.RUBY, RomRegistry.EMERALD]:
		for man: int in 5:
			_meet(man, game)
			assert_eq(_ask("GetCurrentMauvilleMan"), man)
			scripts.run("SetMauvilleOldManObjEventGfx")
			assert_eq(events.var_get(Gen3MauvilleMan.VAR_LOOK), Gen3MauvilleMan.BARD_LOOK + (man if game == RomRegistry.RUBY else 0), "Emerald's look is told by the man")


func test_the_hipster_teaches_a_new_word_until_none_is_left() -> void:
	_meet(Man.HIPSTER)
	assert_eq(_ask("HasHipsterTaughtWord"), 0)
	for lesson: int in Gen3EasyChat.TRENDY_WORDS:
		assert_eq(_ask("HipsterTryTeachWord"), 1)
	scripts.run("SetHipsterTaughtWord")
	assert_eq([_ask("HasHipsterTaughtWord"), _ask("HipsterTryTeachWord")], [1, 0])
	var words: Array = Gen3EasyChat.trendy_words(events).duplicate()
	words.sort()
	assert_eq(words, range(Gen3EasyChat.TRENDY_WORDS), "each of them once")


func test_the_giddy_man_goes_on_until_his_tales_run_out() -> void:
	_meet(Man.GIDDY)
	var said: Array[String] = []
	while _ask("GiddyShouldTellAnotherTale") == 1 and said.size() < 20:
		assert_eq(_ask("GenerateGiddyLine"), 1)
		said.append(scripts.services.field_text)
	assert_between(said.size(), 1, 10)
	for line: String in said:
		assert_true(line.begins_with("ASK ") or " is ADJ " in line, line)
	assert_eq(_ask("GiddyShouldTellAnotherTale"), 1, "and starts over the next time")


func test_the_storyteller_makes_a_legend_of_what_the_player_did() -> void:
	_meet(Man.STORYTELLER)
	events.stats[10] = 1
	assert_eq(scripts.run("Script_StorytellerInitializeRandomStat"), 0, "one is not enough for a tale")
	events.stats[11] = 7
	assert_eq([scripts.run("StorytellerGetFreeStorySlot"), scripts.run("HasStorytellerAlreadyRecorded")], [0, 0])
	assert_eq(scripts.run("Script_StorytellerInitializeRandomStat"), 1)
	assert_eq([scripts.services.strings[0], scripts.services.strings[1]], ["7", "D 1"])
	assert_eq([scripts.run("StorytellerGetFreeStorySlot"), scripts.run("HasStorytellerAlreadyRecorded")], [1, 1])
	scripts.run("StorytellerStoryListMenu")
	var list: Dictionary = scripts.requests[0]
	assert_eq(list["choices"], ["T 1", "EXIT"])
	assert_eq([1, 0, Gen3FieldMenu.B_RESULT].map(func(row: int) -> int: return (list["then"] as Callable).call(row)), [0, 1, 0])
	scripts.run("Script_StorytellerDisplayStory")
	assert_eq(scripts.requests[0]["text"], "1 of MAY: 7")
	assert_eq(scripts.run("StorytellerUpdateStat"), 0)
	events.stats[11] = 9
	assert_eq(scripts.run("StorytellerUpdateStat"), 1, "the player has outdone the legend")
	scripts.run("Script_StorytellerDisplayStory")
	assert_eq(scripts.requests[0]["text"], "1 of MAY: 9")


func test_the_bard_keeps_new_words_once_the_player_likes_them() -> void:
	_meet(Man.BARD)
	var phrases := Gen3EasyChatPhrases.new(field.data, events)
	phrases.keep(Gen3EasyChatScreen.Kind.SONG, {"words": NEW_SONG}, scripts.services.strings)
	events.var_set(Gen3ScriptHost.VAR_0X8004, 1)
	scripts.run("PlayBardSong")
	assert_eq(scripts.requests[0]["words"], NEW_SONG)
	assert_true(scripts.stops, "the script has no waitstate of its own there")
	events.var_set(Gen3ScriptHost.VAR_0X8004, 0)
	scripts.run("PlayBardSong")
	assert_ne(scripts.requests[0]["words"], NEW_SONG)
	assert_eq(_ask("HasBardSongBeenChanged"), 0)
	scripts.run("SaveBardSongLyrics")
	assert_eq(_ask("HasBardSongBeenChanged"), 1)
	scripts.run("PlayBardSong")
	assert_eq(scripts.requests[0]["words"], NEW_SONG)


func test_a_song_is_heard_word_by_word_and_gives_the_music_back() -> void:
	for game: StringName in [RomRegistry.RUBY, RomRegistry.EMERALD]:
		_meet(Man.BARD, game)
		var song := Gen3BardSong.new(field, NEW_SONG, Gen3EasyChat.new(field.data, events))
		assert_eq(song.sounds_of(NEW_SONG[0]).map(func(row: Array) -> int: return row[1]), [4, 5])
		assert_eq(song.sounds_of(Gen3EasyChat.NO_WORD), [])
		var heard: Array = []
		var over: bool = false
		for frame: int in 2000:
			over = song.step(heard)
			if over:
				break
		assert_true(over)
		var kinds: Array = heard.map(func(row: Dictionary) -> String: return row["kind"])
		assert_eq([kinds.count("sound"), kinds.count("stop"), kinds.count("song_over"), kinds[0], kinds[-1]], [6, 6, 1, "fadeoutbgm", "song_over"], "a held sound is not struck again")
		assert_eq(heard.filter(func(row: Dictionary) -> bool: return row["kind"] == "sound")[0]["id"], int(Gen3BardSong.TABLES[Gen3FieldInput.ENGINES[game]]["first"]) + 3)


func test_the_trader_swaps_one_decoration_once() -> void:
	for game: StringName in [RomRegistry.RUBY, RomRegistry.EMERALD]:
		var prefix: String = "ScrSpecial_" if game == RomRegistry.RUBY else ""
		_meet(Man.TRADER, game)
		events.decorations.append(9)
		scripts.run(prefix + "TraderMenuGetDecoration")
		var menu: Dictionary = scripts.requests.back()
		assert_eq(menu["choices"], ["DECOR 1", "DECOR 2", "DECOR 3", "DECOR 4", "EXIT"])
		(menu["then"] as Callable).call(4)
		assert_eq(events.var_get(Gen3MauvilleMan.VAR_WANTED), 0, "EXIT")
		(menu["then"] as Callable).call(1)
		assert_eq([events.var_get(Gen3MauvilleMan.VAR_WANTED), scripts.services.strings[0]], [2, "BOB"])
		events.var_set(Gen3MauvilleMan.VAR_GIVEN, 9)
		assert_eq(_ask(prefix + "GetTraderTradedFlag"), 0)
		scripts.run(prefix + "TraderDoDecorationTrade")
		assert_eq([events.decorations, _ask(prefix + "GetTraderTradedFlag")], [[2] as Array[int], 1])
		scripts.run(prefix + "TraderMenuGetDecoration")
		menu = scripts.requests.back()
		(menu["then"] as Callable).call(1)
		assert_eq([menu["choices"][1], scripts.services.strings[0]], ["DECOR 9", "MAY"], "the next one comes from the player")


func test_the_trader_needs_room_for_another_kind() -> void:
	_meet(Man.TRADER)
	events.var_set(Gen3MauvilleMan.VAR_WANTED, 2)
	events.decorations.assign(range(10).map(func(_at: int) -> int: return 10))
	for row: Array in [[9, 1], [10, 0]]:
		events.var_set(Gen3MauvilleMan.VAR_GIVEN, row[0])
		assert_eq(_ask("IsDecorationCategoryFull"), row[1])
	assert_eq(scripts.services.strings[1], "KIND 2")
