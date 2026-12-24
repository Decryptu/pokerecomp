extends GutTest # Line n of a show called "tv_x" reads "x n", with spaces for underscores.

const Show := Gen3Television.Show
const News := Gen3Television.News
const Kind := Gen3EasyChatScreen.Kind
const ROUTE: int = 17 # Where the only swarm of these cartridges is, a map number.
const LINES: Dictionary = {"tv_news_soon": 5, "tv_news_now": 5, "tv_news_ending": 5, "tv_fan_letter": 8, "tv_happenings": 6, "tv_opinions": 5, "tv_outbreak": 1,
	"tv_tower_profile": 15, "tv_name_rater": 19, "tv_tape": 9, "tv_contest_profile": 9, "tv_contest_lady": 4, "lady_friends": 10}
const WORD: int = 5 << 9 # A group's first word, spelled "WORD 5 0".

var field: Gen3FieldScreen
var events: Gen3EventData
var scripts: Gen3TelevisionSpecials
var tv: Gen3Television


func _open(game: StringName) -> void:
	field = Gen3FieldFixture.stand(game)
	var runs: Dictionary = {"outbreaks": PackedByteArray([25, 0, 33, 0, 45, 0, 0, 0, 0, 0, 9, ROUTE])}
	for group: String in LINES:
		var texts := PackedByteArray()
		for line: int in int(LINES[group]):
			texts.append_array(Gen3Text.encode("%s %d" % [group.trim_prefix("tv_"), line]))
		runs[group] = texts
	(field.data as Gen3FieldFixture).sections[&"field"] = Gen3Assets.from_runs(runs)
	events = field.host.objects.events
	events.player_name = "MAY"
	events.party.assign([Gen3MenuFixture.mon("PIKA", {"species": 25})])
	scripts = field.host.specials[0]
	tv = scripts.tv


func _run(special: String, vars: Dictionary = {}) -> int:
	for id: int in vars:
		events.var_set(id, vars[id])
	return scripts.run(special)


func _result() -> int:
	return events.var_get(Gen3ScriptServices.VAR_RESULT)


func _interview(kind: int, chat: int, words: Array, more: Dictionary = {}) -> void:
	_run("InterviewBefore", {0x8005: kind})
	assert_eq(_result(), 0)
	events.var_set(0x8006, 0)
	Gen3EasyChatPhrases.new(field.data, events).keep(chat, {"words": words}, scripts.services.strings)
	_run("InterviewAfter", {0x8005: kind}.merged(more))


func _watch(special: String = "DoTVShow") -> Array: # What the set says until the script's loop lets go.
	var said: Array = []
	_run("ResetTVShowState")
	while said.size() < 20:
		_run(special)
		said.append(scripts.requests[0]["text"])
		if _result() == 1:
			return said
	return said


func _clear() -> void:
	events.flag_set(Gen3Television.GAME_CLEAR[tv.engine])


func test_an_interview_airs_once_and_the_reporter_comes_back_after_that() -> void:
	for game: StringName in [RomRegistry.RUBY, RomRegistry.EMERALD]:
		_open(game)
		assert_eq(_run("GetRandomActiveShowIdx"), Gen3Television.NOTHING)
		_interview(Show.HAPPENINGS, Kind.INTERVIEW, [WORD, WORD, WORD, Gen3EasyChat.NO_WORD])
		_run("InterviewBefore", {0x8005: Show.HAPPENINGS})
		assert_eq(_result(), 1, "The last one is still to be seen.")
		assert_eq(_run("GetRandomActiveShowIdx"), 0)
		assert_eq(_run("GetSelectedTVShow" if game == RomRegistry.EMERALD else "GetTVShowType", {0x8004: 0}), Show.HAPPENINGS)
		var said: Array = _watch()
		assert_eq([said[0], said[1], said[2], said[-1]], ["happenings 0", "WORD 5 0 WORD 5 0\nWORD 5 0 ", "happenings 1", "happenings 5"], game)
		assert_eq(said.size(), 5)
		assert_eq(scripts.services.strings[0], "MAY")
		assert_eq(_run("GetRandomActiveShowIdx"), Gen3Television.NOTHING, "Nobody repeats it.")
		_run("InterviewBefore", {0x8005: Show.HAPPENINGS})
		assert_eq([_result(), events.var_get(0x8006)], [0, 0])


func test_a_fan_clubs_questions_each_keep_their_own_word() -> void:
	_open(RomRegistry.EMERALD)
	_run("InterviewBefore", {0x8005: Show.OPINIONS})
	assert_eq(scripts.services.strings.slice(0, 2), ["MON25", "PIKA"])
	var phrases := Gen3EasyChatPhrases.new(field.data, events)
	for answer: int in 2:
		events.var_set(0x8006, answer)
		phrases.keep(Kind.FAN_CLUB, {"words": [WORD + answer * 2]}, scripts.services.strings)
	_run("InterviewAfter", {0x8005: Show.OPINIONS, 0x8007: 2})
	events.var_set(0x8004, 0)
	assert_eq(_watch(), ["opinions 0", "opinions 3", "opinions 4"])
	assert_eq(scripts.services.strings[2], "WORD 5 2")


func test_a_contest_is_told_of_once_with_its_place_and_last_move() -> void:
	for row: Array in [[{"place": 0, "move": 33, "nickname": "PIKA"}, [0, 1, 2, 3, 5, 6, 7]], [{"place": 2, "move": 0, "nickname": "MON25"}, [0, 8, 2, 4, 5, 7]]]:
		_open(RomRegistry.EMERALD)
		events.television["contest"] = {"category": 1, "rank": 2, "species": 25}.merged(row[0])
		_interview(Show.CONTEST_PROFILE, Kind.CONTEST, [WORD, WORD + 2])
		assert_eq(_watch(), row[1].map(func(line: int) -> String: return "contest profile %d" % line))
		_interview(Show.CONTEST_PROFILE, Kind.CONTEST, [WORD, WORD])
		assert_eq(tv.shows(), [], "One contest makes one show.")


func test_the_contest_ladys_show_tells_how_her_friend_did() -> void:
	for row: Array in [[5, 0, 1], [1, 5, 2], [0, 5, 3]]:
		_open(RomRegistry.EMERALD)
		events.lilycove_lady = {"id": Gen3LilycoveLady.Lady.CONTEST, "category": 2, "good": row[0], "other": row[1], "given": 1}
		_run("PutLilycoveContestLadyShowOnTheAir")
		events.var_set(0x8004, 0)
		assert_eq(_watch(), ["contest lady 0", "contest lady %d" % row[2]], str(row))
		assert_eq(scripts.services.strings.slice(0, 2), ["CUTENESS CONTEST", "lady friends 2"])


func test_a_new_nickname_makes_the_name_raters_show() -> void:
	_open(RomRegistry.RUBY)
	scripts.services.strings[2] = "PIKA"
	assert_eq(_run("TryPutNameRaterShowOnTheAir", {0x8004: 0}), 0, "The same name as before.")
	assert_true(tv.shows().is_empty())
	scripts.services.strings[2] = "MON25"
	assert_eq(_run("TryPutNameRaterShowOnTheAir", {0x8004: 0}), 1)
	var said: Array = _watch()
	assert_eq([said.size(), said[0], said[-1]], [4, "name rater 0", "name rater 18"])


func test_a_swarm_is_announced_the_next_day_and_meets_whoever_walks_there() -> void:
	_open(RomRegistry.EMERALD)
	for battle: int in 2000:
		tv.after_battle()
	assert_true(tv.shows().is_empty(), "Not before the League is beaten.")
	_clear()
	while tv.shows().is_empty():
		tv.after_battle()
	assert_eq(_run("GetRandomActiveShowIdx"), Gen3Television.NOTHING, "It is for tomorrow.")
	tv.pass_days(1)
	assert_eq(_run("GetRandomActiveShowIdx"), 0)
	assert_true(tv.swarm(Vector2i(0, ROUTE)).is_empty(), "Nobody has heard of it yet.")
	_run("DoTVShow", {0x8004: 0})
	assert_eq([scripts.requests[0]["text"], scripts.services.strings[1], _result()], ["outbreak 0", "MON25", 1])
	var met: Array = range(200).map(func(_try: int) -> Dictionary: return tv.swarm(Vector2i(0, ROUTE))).filter(func(mon: Dictionary) -> bool: return not mon.is_empty())
	assert_between(met.size(), 60, 140)
	assert_eq(met[0], {"species": 25, "level": 9, "moves": [33, 45, 0, 0]})
	assert_true(range(50).all(func(_try: int) -> bool: return tv.swarm(Vector2i(0, ROUTE + 1)).is_empty()))
	tv.pass_days(1)
	assert_false(tv.outbreak().is_empty())
	tv.pass_days(1)
	assert_true(tv.outbreak().is_empty(), "Two days, and they are gone.")


func test_the_news_counts_down_to_a_sale_that_lasts_the_day() -> void:
	_open(RomRegistry.EMERALD)
	_clear()
	tv.news().append({"kind": News.LILYCOVE, "state": Gen3Television.Air.SOON, "days": 4})
	_run("DoPokeNews")
	assert_eq(_result(), 0, "Too early to say.")
	for left: int in [2, 1]:
		tv.pass_days(4 - left if left == 2 else 1)
		_run("DoPokeNews")
		assert_eq([_result(), scripts.requests[0]["text"], scripts.services.strings[0]], [1, "news soon 3", str(left)])
		_run("DoPokeNews")
		assert_eq(_result(), 0, "Once a day is enough.")
	assert_false(tv.news_active(News.LILYCOVE, Gen3Television.ROOFTOP[&"emerald"]))
	tv.pass_days(1)
	_run("DoPokeNews")
	assert_true(String(scripts.requests[0]["text"]) in ["news now 3", "news ending 3"])
	assert_true(tv.news_active(News.LILYCOVE, Gen3Television.ROOFTOP[&"emerald"]))
	assert_false(tv.news_active(News.LILYCOVE, Gen3Television.SLATEPORT))
	tv.pass_days(1)
	assert_false(tv.news_active(News.LILYCOVE, Gen3Television.ROOFTOP[&"emerald"]))


func test_gabby_and_ty_remember_the_last_battle_and_move_on() -> void:
	_open(RomRegistry.RUBY)
	assert_eq(_run("GabbyAndTyGetBattleNum"), 0)
	events.battle_results = {"fought": [25, 26], "last_move": 33, "hurt": 1, "healed": 0, "lost": 1}
	_run("GabbyAndTyBeforeInterview")
	assert_false(events.flag_get(Gen3TelevisionSpecials.FLAG_NO_INTERVIEW))
	assert_eq(_run("GabbyAndTyGetLastQuote"), 0)
	Gen3EasyChatPhrases.new(field.data, events).keep(Kind.GABBY, {"words": [WORD]}, scripts.services.strings)
	_run("GabbyAndTyAfterInterview")
	assert_eq([_run("IsTVShowInSearchOfTrainersAiring"), _run("GabbyAndTyGetLastBattleTrivia"), _run("GabbyAndTyGetBattleNum")], [1, 4, 1])
	_run("GetGabbyAndTyLocalIds")
	assert_eq([events.var_get(0x8004), events.var_get(0x8005)], [14, 13])
	assert_eq(_watch("DoTVShowInSearchOfTrainers"), ["tape 0", "tape 2", "tape 7", "tape 8"])
	assert_eq(scripts.services.strings, ["WORD 5 0", "MON25", "MON26"])
	assert_eq(_run("IsTVShowInSearchOfTrainersAiring"), 0)
	assert_eq([_run("GabbyAndTyGetLastQuote"), _run("GabbyAndTyGetLastQuote")], [1, 0], "They quote it once.")
	events.battle_results = {}
	_run("GabbyAndTyBeforeInterview")
	assert_true(events.flag_get(Gen3TelevisionSpecials.FLAG_NO_INTERVIEW), "Won without a move of the player's.")
	for battle: int in 6:
		_run("GabbyAndTyBeforeInterview")
	assert_eq(_run("GabbyAndTyGetBattleNum"), 8)


func test_a_screen_lights_up_only_while_something_is_on() -> void:
	_open(RomRegistry.EMERALD)
	var camera: Gen3FieldCamera = field.host.objects.camera
	camera.group = 9
	tv.light_screens(camera)
	assert_true(events.flag_get(tv.tv_flag(Gen3Television.TV_WATCH)))
	_interview(Show.HAPPENINGS, Kind.INTERVIEW, [WORD, WORD, WORD, WORD])
	tv.light_screens(camera)
	assert_true(events.flag_get(tv.tv_flag(Gen3Television.TV_WATCH)), "Not before the player knows of it.")
	events.flag_set(tv.tv_flag(Gen3Television.TV_START))
	tv.light_screens(camera)
	assert_false(events.flag_get(tv.tv_flag(Gen3Television.TV_WATCH)))


func test_what_is_on_the_air_survives_a_save() -> void:
	_open(RomRegistry.EMERALD)
	_interview(Show.FAN_LETTER, Kind.INTERVIEW, [WORD, WORD, WORD, WORD])
	tv.record({"battles": 3})
	var row: Dictionary = JSON.parse_string(JSON.stringify(events.to_row()))
	var loaded := Gen3EventData.new(RomRegistry.EMERALD)
	loaded.from_row(field.data, row)
	var after := Gen3Television.new(field.data, loaded)
	assert_eq(after.shows(), tv.shows())
	assert_eq(after.tape()["battles"], 3)
