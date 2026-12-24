class_name Gen3TelevisionSpecials
extends Gen3Specials # tv.c's half that scripts run: who asks for an interview, what a set shows, and Gabby and Ty.

const Show := Gen3Television.Show
const Air := Gen3Television.Air
const ROWS: Dictionary = {
	"ResetTVShowState": [&"_reset"], "CheckForBigMovieOrEmergencyNewsOnTV": [&"_house_news"], "CheckForPlayersHouseNews": [&"_house_news"],
	"GetRandomActiveShowIdx": [&"_random_show"], "GetNonMassOutbreakActiveTVShow": [&"_other_show"], "GetNextActiveShowIfMassOutbreak": [&"_other_show"],
	"GetTVShowType": [&"_show_kind"], "GetSelectedTVShow": [&"_show_kind"], "DoTVShow": [&"_air_show"], "DoPokeNews": [&"_air_news"],
	"IsTVShowInSearchOfTrainersAiring": [&"_is_taped"], "IsGabbyAndTyShowOnTheAir": [&"_is_taped"], "DoTVShowInSearchOfTrainers": [&"_air_tape"],
	"TV_IsScriptShowKindAlreadyInQueue": [&"_is_queued"], "IsTVShowAlreadyInQueue": [&"_is_queued"],
	"GabbyAndTyGetBattleNum": [&"_battle_number"], "GabbyAndTyBeforeInterview": [&"_tape_battle"], "GabbyAndTyAfterInterview": [&"_tape_done"],
	"GabbyAndTyGetLastQuote": [&"_last_quote"], "GabbyAndTyGetLastBattleTrivia": [&"_last_battle"], "GetGabbyAndTyLocalIds": [&"_crew"],
	"SetContestCategoryStringVarForInterview": [&"_name_contest"], "InterviewBefore": [&"_ask"], "InterviewAfter": [&"_answered"], "TryPutNameRaterShowOnTheAir": [&"_rename"],
	"PutLilycoveContestLadyShowOnTheAir": [&"_air_lady"],
	"TurnOffTVScreen": [&"_screen", Gen3Television.TV_OFF], "TurnOnTVScreen": [&"_screen", Gen3Television.TV_ON], "GetMomOrDadStringForTVMessage": [&"_mom_or_dad"],
}
const WORDS: Dictionary = {Show.FAN_LETTER: 6, Show.HAPPENINGS: 6, Show.OPINIONS: 2, Show.CONTEST_PROFILE: 2, Show.TOWER_PROFILE: 1} # How many each interview asks for.
const PHRASE_ONE: int = 50 # States that print the player's words instead of a line.
const PHRASE_TWO: int = 51
const FIRST_RANK: int = 5 # `STDSTRING_NORMAL`, after the categories.
const FLAG_NO_INTERVIEW: int = 1 # `FLAG_TEMP_SKIP_GABBY_INTERVIEW`.
const STAT_INTERVIEWS: int = 6
const VAR_PARENT: int = 0x4003
const EVENING: int = 20
const CREWS: Array[Vector2i] = [Vector2i(14, 13), Vector2i(5, 6), Vector2i(18, 17), Vector2i(21, 22), Vector2i(8, 9), Vector2i(19, 20), Vector2i(23, 24), Vector2i(10, 11)] # Gabby and Ty as local ids, by battle.

var tv: Gen3Television
var tower: Gen3Facility
var state: int = 0 # `sTVShowState`.


func _init(host_services: Gen3ScriptServices, player: Gen3PlayerAvatar) -> void:
	super(host_services, player)
	tv = Gen3Television.new(data, events)


func rows() -> Dictionary:
	return {} if engine == &"firered" else ROWS


func _map() -> Vector2i:
	return Vector2i(avatar.objects.camera.group, avatar.objects.camera.number)


func _reset() -> void:
	state = 0


func _house_news() -> int:
	return tv.house_news(_map())


func _random_show() -> int:
	return tv.random_show()


func _other_show() -> int:
	return tv.unless_outbreak(events.var_get(0x8004))


func _show_kind() -> int:
	var at: int = events.var_get(0x8004)
	return int(tv.shows()[at]["kind"]) if at < tv.shows().size() else 0


func _is_queued() -> int:
	return int(tv.shows().any(func(show: Dictionary) -> bool: return int(show["kind"]) == events.var_get(0x8004)))


func _screen(metatile: int) -> void:
	Gen3Television.paint(avatar.objects.camera.grid, metatile)
	requests.append({"kind": "redraw_map"})


func _mom_or_dad() -> void:
	if _map() == Gen3Television.HOUSES[events.gender]:
		events.var_set(VAR_PARENT, 1)
	var kept: int = events.var_get(VAR_PARENT)
	if kept == 0:
		kept = 1 if events.random.next() % 2 != 0 else 2
		events.var_set(VAR_PARENT, kept)
	services.strings[0] = "MOM" if kept == 1 or kept > 2 and kept % 2 == 0 else "DAD"


func _ask() -> void:
	var kind: int = events.var_get(0x8005)
	var slot: int = tv.reserve(kind) if WORDS.has(kind) else 0
	result(int(slot < 0))
	if not WORDS.has(kind):
		return
	events.var_set(0x8006, slot)
	if slot < 0:
		return
	tv.blank(WORDS[kind])
	var lead: Dictionary = _lead()
	if kind == Show.FAN_LETTER or kind == Show.OPINIONS:
		services.strings[0] = species_name(int(lead["species"]))
	if kind == Show.OPINIONS:
		services.strings[1] = String(lead["nickname"])


func _lead() -> Dictionary: # `GetLeadMonIndex`.
	for mon: Dictionary in events.party:
		if not bool(mon["egg"]):
			return mon
	return events.party[0]


func _answered() -> void:
	var kind: int = events.var_get(0x8005)
	var words: Array = tv.words().duplicate()
	match kind:
		Show.FAN_LETTER: tv.file(kind, {"species": int(_lead()["species"]), "words": words})
		Show.HAPPENINGS: tv.file(kind, {"words": words})
		Show.OPINIONS: tv.file(kind, {"species": int(_lead()["species"]), "nickname": String(_lead()["nickname"]), "question": events.var_get(0x8007), "words": words})
		Show.CONTEST_PROFILE:
			if not (tv.kept("contest") as Dictionary).is_empty():
				tv.file(kind, (tv.kept("contest") as Dictionary).merged({"words": words}))
				events.television["contest"] = {}
		Show.TOWER_PROFILE: tv.file(kind, (tv.kept("tower") as Dictionary).merged(tower.interview()).merged({"content": int(events.var_get(0x8004) == 0), "words": words}))


func _rename() -> int: # `TryPutNameRaterShowOnTheAir`, against what `ChangePokemonNickname` kept.
	var mon: Dictionary = events.party[events.var_get(0x8004)]
	var nickname: String = String(mon["nickname"])
	services.strings[0] = nickname
	if services.strings[2] == nickname:
		return 0
	var slot: int = tv.reserve(Show.NAME_RATER)
	result(int(slot < 0))
	events.var_set(0x8006, slot)
	if slot >= 0 and events.player_name.length() > 1 and nickname.length() > 1:
		tv.file(Show.NAME_RATER, {"species": int(mon["species"]), "nickname": nickname, "rating": events.random.next() % 3})
	return 1


func _tell(group: String, line: int) -> void:
	say(Gen3FieldAssets.texts(data, group)[line])


func _phrase(words: Array) -> void: # `ConvertEasyChatWordsToString`, as the letters are read out.
	say("\n".join(Gen3EasyChat.new(data, events).lines(words, 2, 2)))


func _word(words: Array, at: int) -> String:
	return Gen3EasyChat.new(data, events).text(int(words[at]))


func _any_word(words: Array) -> String: # `GetRandomWordFromShow`.
	var from: int = events.random.next() % words.size()
	for step: int in words.size():
		var at: int = (from + step) % words.size()
		if int(words[at]) != Gen3EasyChat.NO_WORD:
			return _word(words, at)
	return ""


func _air_lady() -> void:
	result(int(tv.shows().size() >= Gen3Television.SLOTS))
	if tv.shows().size() < Gen3Television.SLOTS:
		tv.file(Show.CONTEST_LADY, events.lilycove_lady)


func _air_show() -> void:
	var show: Dictionary = tv.shows()[events.var_get(0x8004)]
	var strings: Array[String] = services.strings
	var line: int = state
	result(0)
	match int(show["kind"]):
		Show.FAN_LETTER: line = _fan_letter(show, strings)
		Show.HAPPENINGS: line = _happenings(show, strings)
		Show.OPINIONS: _opinions(show, strings)
		Show.NAME_RATER: line = _name_rater(show, strings)
		Show.CONTEST_PROFILE: _contest_profile(show, strings)
		Show.TOWER_PROFILE: _tower_profile(show, strings)
		Show.CONTEST_LADY: _contest_lady(show, strings)
		Show.OUTBREAK: _swarm_news(show, strings)
	if line == PHRASE_ONE or line == PHRASE_TWO:
		_phrase((show["words"] as Array).slice(0, 4))
	else:
		_tell("tv_%s" % String(Show.find_key(int(show["kind"]))).to_lower(), line)


func _done(show: Dictionary) -> void: # `TVShowDone`.
	result(1)
	state = 0
	show["active"] = 0


func _fan_letter(show: Dictionary, strings: Array[String]) -> int:
	var line: int = state
	match line:
		0:
			strings[0] = String(show["player"])
			strings[1] = species_name(int(show["species"]))
			state = PHRASE_ONE
		1:
			var roll: int = events.random.next() % 4 + 1
			state = 2 if roll == 1 else roll + 2
		2: state = PHRASE_TWO
		3: state += events.random.next() % 3 + 1
		7:
			strings[2] = str(events.random.next() % 31 + 70)
			_done(show)
		PHRASE_ONE: state = 1
		PHRASE_TWO: state = 3
		_:
			strings[2] = _any_word(show["words"])
			state = 7
	return line


func _happenings(show: Dictionary, strings: Array[String]) -> int:
	var line: int = state
	match line:
		0:
			strings[0] = String(show["player"])
			strings[2] = _any_word(show["words"])
			state = PHRASE_ONE
		1: state += events.random.next() % 3 + 1
		5: _done(show)
		PHRASE_ONE: state = 1
		_: state = 5
	return line


func _opinions(show: Dictionary, strings: Array[String]) -> void:
	strings[0] = String(show["player"])
	match state:
		0:
			strings[1] = species_name(int(show["species"]))
			strings[2] = String(show["nickname"])
			state = int(show["question"]) + 1
		4:
			strings[2] = _word(show["words"], 1)
			_done(show)
		_:
			strings[1] = species_name(int(show["species"]))
			strings[2] = _word(show["words"], 0)
			state = 4


func _name_rater(show: Dictionary, strings: Array[String]) -> int: # The lines past the twelfth are never reached.
	var line: int = state
	var nickname: String = String(show["nickname"])
	match line:
		0:
			strings.assign([String(show["player"]), species_name(int(show["species"])), nickname])
			var sum: int = 0
			for code: int in Gen3Text.encode(nickname):
				sum += code if code != Gen3Text.EOS else 0
			state = (sum & 7) + 1
		9, 10, 11:
			strings.assign([nickname, nickname.substr(0, 1), nickname.substr(1, 1)])
			state = 12
		12:
			line = 18
			strings[0] = nickname
			_done(show)
		_:
			strings[0] = String(show["player"])
			state = 9 + int(show["rating"])
	return line


func _name_contest() -> void: # `SetContestCategoryStringVarForInterview`.
	var show: Dictionary = tv.shows()[events.var_get(0x8004)] if events.var_get(0x8004) < tv.shows().size() else tv.kept("contest")
	services.strings[1] = data.world_std_string(int(show.get("category", 0)))


func _contest_profile(show: Dictionary, strings: Array[String]) -> void: # `DoTVShowBravoTrainerPokemonProfile`.
	var species: String = species_name(int(show["species"]))
	var category: String = data.world_std_string(int(show["category"]))
	var place: int = int(show["place"])
	strings[0] = String(show["player"])
	match state:
		0:
			strings[1] = category
			strings[2] = data.world_std_string(FIRST_RANK + int(show["rank"]))
			state = 8 if String(show["nickname"]) == species else 1
		1:
			strings.assign([species, String(show["nickname"]), category])
			state = 2
		2: state = 3 if place == 0 else 4
		3, 4:
			strings[1] = _word(show["words"], 0)
			strings[2] = str(place + 1)
			state = 5
		5:
			strings[1] = category
			strings[2] = _word(show["words"], 1)
			state = 6 if int(show["move"]) != 0 else 7
		6:
			strings.assign([species, String(data.move(int(show["move"])).get("name", "")), _word(show["words"], 1)])
			state = 7
		7:
			strings[1] = species
			_done(show)
		8:
			strings[0] = species
			state = 2


func _contest_lady(show: Dictionary, strings: Array[String]) -> void: # `DoTVShowLilycoveContestLady`.
	var good: int = int(show["good"])
	if state == 0:
		strings[0] = Gen3ScriptServices.CONTEST_NAMES[int(show["category"])]
		state = 1 if good >= Gen3LilycoveLady.ENOUGH else 3 if good == 0 else 2
		return
	strings[1] = Gen3FieldAssets.texts(data, "lady_friends")[int(show["category"])]
	if state != 3:
		strings[2] = String(show["player"])
	_done(show)


func _tower_profile(show: Dictionary, strings: Array[String]) -> void:
	var content: bool = int(show["content"]) != 0
	strings[0] = String(show["opponent"])
	match state:
		0:
			strings[0] = String(show["player"])
			strings[1] = species_name(int(show["species"]))
			state = 1 if int(show["fights"]) >= Gen3BattleTower.BATTLES else 2
		1:
			strings[0] = String(show["level"])
			strings[1] = str(int(show["fights"]))
			state = 3 if int(show["won"]) != 0 else 4
		2:
			strings[1] = str(int(show["fights"]) + 1)
			state = 5 if content else 6
		3, 4:
			strings[1] = species_name(int(show["defeated"]))
			state = 5 if content else 6
		5, 6: state = 11
		11:
			strings[0] = _word(show["words"], 0)
			state = 12 if content else 13
		12, 13:
			strings.assign([_word(show["words"], 0), String(show["player"]), String(show["opponent"])])
			state = 14
		14:
			strings[0] = String(show["player"])
			strings[1] = species_name(int(show["species"]))
			_done(show)


func _swarm_news(show: Dictionary, strings: Array[String]) -> void:
	strings[0] = Gen3SummaryFacts.new(data, events).place(int(show["map"])) # The routes' map numbers are their sections' too.
	strings[1] = species_name(int(show["species"]))
	_done(show)
	tv.break_out(show)


func _air_news() -> void:
	var at: int = tv.headline()
	result(int(at >= 0))
	if at < 0:
		return
	var row: Dictionary = tv.news()[at]
	var left: int = int(row["days"])
	row["state"] = Air.NOW if left == 0 else Air.OFF
	services.strings[0] = str(left)
	_tell("tv_news_soon" if left != 0 else "tv_news_now" if int(Gen3Clock.local(events)["hours"]) < EVENING else "tv_news_ending", int(row["kind"]))


func _is_taped() -> int:
	return int(tv.tape()["on_air"])


func _battle_number() -> int:
	var count: int = int(tv.tape()["battles"])
	return count % 3 + 6 if count >= 6 else count


func _tape_battle() -> void:
	var fight: Dictionary = events.battle_results
	var count: int = int(tv.tape()["battles"])
	tv.record({"mons": fight.get("fought", [0, 0]), "move": int(fight.get("last_move", 0)), "battles": mini(count + 1, Gen3Television.MOST_BATTLES),
		"hurt": int(fight.get("hurt", 0)), "lost": int(fight.get("lost", 0)), "healed": int(fight.get("healed", 0)), "on_air": 0})
	if int(fight.get("last_move", 0)) == 0:
		events.flag_set(FLAG_NO_INTERVIEW)


func _tape_done() -> void:
	var tape: Dictionary = tv.tape()
	tv.record({"told": {"hurt": tape["hurt"], "lost": tape["lost"], "healed": tape["healed"]}, "on_air": 1, "place": map_section()})
	events.increment_stat(STAT_INTERVIEWS)


func _last_quote() -> int:
	var word: int = int(tv.tape()["quote"])
	if word == Gen3EasyChat.NO_WORD:
		return 0
	services.strings[0] = Gen3EasyChat.new(data, events).text(word)
	tv.record({"quote": Gen3EasyChat.NO_WORD})
	return 1


func _last_battle() -> int: # 2 would be for a ball thrown at them, which a trainer always blocks before it counts.
	var told: Dictionary = tv.tape()["told"]
	if int(told.get("hurt", 0)) == 0:
		return 1
	if int(told.get("healed", 0)) != 0:
		return 3
	return 4 if int(told.get("lost", 0)) != 0 else 0


func _crew() -> void:
	var number: int = _battle_number()
	if number >= 1 and number <= CREWS.size():
		events.var_set(0x8004, CREWS[number - 1].x)
		events.var_set(0x8005, CREWS[number - 1].y)


func _air_tape() -> void:
	var tape: Dictionary = tv.tape()
	var line: int = state
	result(0)
	match line:
		0:
			services.strings[0] = Gen3SummaryFacts.new(data, events).place(int(tape["place"]))
			state = 1 if int(tape["battles"]) > 1 else 2
		1: state = 2
		2: state = 4 if int(tape["hurt"]) == 0 else 6 if int(tape["healed"]) != 0 else 7 if int(tape["lost"]) != 0 else 3
		3:
			services.strings.assign([species_name(int(tape["mons"][0])), String(data.move(int(tape["move"])).get("name", "")), species_name(int(tape["mons"][1]))])
			state = 8
		8:
			services.strings.assign([Gen3EasyChat.new(data, events).text(int(tape["quote"])), species_name(int(tape["mons"][0])), species_name(int(tape["mons"][1]))])
			state = 0
			result(1)
			tv.record({"on_air": 0})
		_: state = 8
	_tell("tv_tape", line)
