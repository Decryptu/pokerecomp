class_name Gen3MauvilleMan
extends Gen3Specials # mauville_old_man.c: the bard, hipster, trader, storyteller or giddy man the trainer's number brings to Mauville's Pokémon Center.

enum Man { BARD, HIPSTER, TRADER, STORYTELLER, GIDDY }

const ROWS: Dictionary = {
	"GetCurrentMauvilleMan": [&"_id"], "Script_GetCurrentMauvilleMan": [&"_id"], "SetMauvilleOldManObjEventGfx": [&"_dress"],
	"HasBardSongBeenChanged": [&"_answer", "changed"], "SaveBardSongLyrics": [&"_keep_song"], "PlayBardSong": [&"_sing"],
	"HasHipsterTaughtWord": [&"_answer", "taught"], "SetHipsterTaughtWord": [&"_note", "taught"], "HipsterTryTeachWord": [&"_teach"],
	"GiddyShouldTellAnotherTale": [&"_has_more"], "GenerateGiddyLine": [&"_ramble"],
	"StorytellerGetFreeStorySlot": [&"_count_stories"], "StorytellerStoryListMenu": [&"_list_stories"],
	"StorytellerDisplayStory": [&"_tell"], "Script_StorytellerDisplayStory": [&"_tell"], "StorytellerUpdateStat": [&"_catch_up"],
	"HasStorytellerAlreadyRecorded": [&"_asked", "recorded"],
	"StorytellerInitializeRandomStat": [&"_find_story"], "Script_StorytellerInitializeRandomStat": [&"_find_story"],
	"TraderMenuGetDecoration": [&"_show_goods"], "ScrSpecial_TraderMenuGetDecoration": [&"_show_goods"],
	"GetTraderTradedFlag": [&"_answer", "traded"], "ScrSpecial_GetTraderTradedFlag": [&"_answer", "traded"],
	"TraderShowDecorationMenu": [&"_ask_in_return"], "ScrSpecial_TraderMenuGiveDecoration": [&"_ask_in_return"],
	"IsDecorationCategoryFull": [&"_no_room"], "ScrSpecial_IsDecorationFull": [&"_no_room"],
	"TraderDoDecorationTrade": [&"_trade"], "ScrSpecial_TraderDoDecorationTrade": [&"_trade"],
}
const EMPTY: Dictionary = {"changed": 0, "lyrics": [], "taught": 0, "told": 0, "tales": [], "questions": [], "asked": 0, "recorded": 0, "stories": [], "traded": 0, "goods": []}
const VAR_LOOK: int = 0x4010 # `VAR_OBJ_GFX_ID_0`.
const BARD_LOOK: int = 69 # Ruby's others follow; Emerald's five share it.
const SONG: String = "song"
const TALES: int = 10
const QUESTIONS: int = 8
const ADJECTIVES: int = 8
const GIDDY_GROUPS: Array[int] = [0, 12, 13, 18, 19, 21] # The Pokémon seen, lifestyle, hobbies, both kinds of moves and the National Pokédex.
const SPECIES_GROUP: int = 0
const STORIES: int = 4
const STORY_BYTES: int = 16
const STORY_LIST := Rect2i(1, 1, 24, 0) # Ruby's, whose rows start a cell below its edge.
const GOODS_LIST := Rect2i(1, 2, 11, 10) # Ruby's.
const VAR_WANTED: int = Gen3ScriptHost.VAR_0X8004
const VAR_ROW: int = Gen3ScriptHost.VAR_0X8005
const VAR_GIVEN: int = Gen3ScriptHost.VAR_0X8006
const SAVED_GAME: int = 50 # What stands for the statistic 0, which would read as no story.


func rows() -> Dictionary:
	return ROWS if engine != &"firered" else {}


static func number(events_of: Gen3EventData) -> int: # `SetMauvilleOldMan`.
	return (events_of.trainer_id & 0xFFFF) % 10 / 2


func man() -> Dictionary:
	events.mauville_man.merge(EMPTY.duplicate(true))
	return events.mauville_man


func _id() -> void:
	result(number(events))


func _dress() -> void:
	events.var_set(VAR_LOOK, BARD_LOOK + (number(events) if engine == &"ruby" else 0))


func _asked(name: String) -> int:
	return int(man()[name])


func _answer(name: String) -> void:
	result(_asked(name))


func _note(name: String) -> void:
	man()[name] = 1


func _keep_song() -> void:
	events.easy_chat[SONG] = man()["lyrics"]
	_note("changed")


func _sing() -> void:
	var words: Array = Gen3EasyChatPhrases.new(data, events).saved(SONG) if events.var_get(Gen3ScriptHost.VAR_0X8004) == 0 else man()["lyrics"]
	screen("PlayBardSong", {"words": words})
	stops = true


func _teach() -> void: # `UnlockRandomTrendySaying`.
	var taught: Array = Gen3EasyChat.trendy_words(events).map(func(word: Variant) -> int: return int(word))
	var unknown: Array = range(Gen3EasyChat.TRENDY_WORDS).filter(func(word: int) -> bool: return word not in taught)
	result(int(not unknown.is_empty()))
	if not unknown.is_empty():
		var word: int = unknown[events.random.next() % unknown.size()]
		events.easy_chat["trendy"] = taught + [word]
		services.strings[0] = Gen3EasyChat.new(data, events).text(Gen3EasyChat.number(Gen3EasyChat.TRENDY_GROUP, word))


func _has_more() -> void:
	var more: bool = int(man()["told"]) != TALES
	result(int(more))
	if not more:
		man()["told"] = 0


func _ramble() -> void:
	var told: int = int(man()["told"])
	if told == 0:
		_think()
	var word: int = int(man()["tales"][told])
	if word != Gen3EasyChat.NO_WORD:
		var joints: Array[String] = Gen3FieldAssets.texts(data, "giddy_joints")
		services.field_text = Gen3EasyChat.new(data, events).text(word) + joints[0] + Gen3FieldAssets.texts(data, "giddy_adjectives")[events.random.next() % ADJECTIVES] + joints[1]
	else:
		services.field_text = Gen3FieldAssets.texts(data, "giddy_questions")[int(man()["questions"][int(man()["asked"]) % QUESTIONS])]
		man()["asked"] = int(man()["asked"]) + 1
	man()["told"] = TALES if events.random.next() % 10 == 0 else told + 1
	result(1)


func _think() -> void: # `InitGiddyTaleList`, whose search for a word's group stops at the first from the seventh tale on.
	var questions: Array = range(QUESTIONS)
	for at: int in QUESTIONS:
		var other: int = events.random.next() % (at + 1)
		var held: int = questions[at]
		questions[at] = questions[other]
		questions[other] = held
	var chat := Gen3EasyChat.new(data, events)
	var counts: Array = GIDDY_GROUPS.map(func(group: int) -> int: return events.dex_seen.size() if group == SPECIES_GROUP else chat.group_words(group).size() if group in chat.groups() else 0)
	var total: int = counts.reduce(func(sum: int, count: int) -> int: return sum + count, 0)
	var tales: Array = []
	for tale: int in TALES:
		if events.random.next() % 10 < 3 and tales.count(Gen3EasyChat.NO_WORD) < QUESTIONS:
			tales.append(Gen3EasyChat.NO_WORD)
			continue
		var left: int = events.random.next() % maxi(total, 1)
		var at: int = 0
		while tale < counts.size():
			left -= int(counts[at])
			if left <= 0:
				break
			at += 1
		tales.append(_giddy_word(chat, GIDDY_GROUPS[at]))
	man().merge({"questions": questions, "tales": tales, "asked": 0}, true)


func _giddy_word(chat: Gen3EasyChat, group: int) -> int: # `GetRandomEasyChatWordFromUnlockedGroup`: of the Pokémon, one the player has seen.
	if group != SPECIES_GROUP:
		return chat.random_word(group)
	var at: int = events.random.next() % maxi(events.dex_seen.size(), 1)
	var seen: Array[int] = chat.group_words(group)
	return seen[at] if at < seen.size() else Gen3EasyChat.NO_WORD


func _stories() -> Array:
	return man()["stories"]


func _count_stories() -> int:
	return _stories().size()


func _row(stat: int) -> int: # `GetStoryByStat`.
	var table: PackedByteArray = data.gen3_assets(&"field").bytes("stories")
	for at: int in range(0, table.size(), STORY_BYTES):
		if table[at] == stat:
			return at / STORY_BYTES
	return table.size() / STORY_BYTES - 1


func _statistic(stat: int) -> int:
	return int(events.stats.get(0 if stat == SAVED_GAME else stat, 0))


func _list_stories() -> void:
	var titles: Array[String] = Gen3FieldAssets.texts(data, "story_titles")
	var choices: Array = _stories().map(func(story: Dictionary) -> String: return titles[_row(int(story["stat"]))])
	choices.append(Gen3FieldAssets.texts(data, "list_end")[0])
	var window: Rect2i = Rect2i(STORY_LIST.position, Vector2i(STORY_LIST.size.x, choices.size() * 2 + 1)) if engine == &"ruby" else Rect2i()
	menu(choices, window, {"then": _pick_story, "first": 8} if engine == &"ruby" else {"then": _pick_story})


func _pick_story(row: int) -> int:
	if row >= _stories().size():
		return 0
	man()["story"] = row
	return 1


func _tell() -> void:
	var story: Dictionary = _stories()[int(man()["story"])]
	var at: int = _row(int(story["stat"]))
	services.strings.assign([str(int(story["value"])), Gen3FieldAssets.texts(data, "story_actions")[at], String(story["name"])])
	say(Gen3FieldAssets.texts(data, "story_texts")[at])


func _catch_up() -> int: # Whether the player has outdone the story just told.
	var story: Dictionary = _stories()[int(man()["story"])]
	if _statistic(int(story["stat"])) <= int(story["value"]):
		return 0
	_record(int(man()["story"]), int(story["stat"]))
	return 1


func _record(slot: int, stat: int) -> void: # `StorytellerRecordNewStat`.
	var story: Dictionary = {"stat": stat, "name": events.player_name, "value": _statistic(stat)}
	if slot < _stories().size():
		_stories()[slot] = story
	else:
		_stories().append(story)
	services.strings[0] = str(int(story["value"]))
	services.strings[1] = Gen3FieldAssets.texts(data, "story_actions")[_row(stat)]


func _find_story() -> int: # `StorytellerInitializeRandomStat`: the first of the shuffled stories the player has lived and nobody told.
	var table: PackedByteArray = data.gen3_assets(&"field").bytes("stories")
	var order: Array = range(table.size() / STORY_BYTES)
	for swap: int in order.size():
		var one: int = events.random.next() % order.size()
		var other: int = events.random.next() % order.size()
		var held: int = order[one]
		order[one] = order[other]
		order[other] = held
	for row: int in order:
		var stat: int = table[row * STORY_BYTES]
		if _statistic(stat) >= table[row * STORY_BYTES + 1] and not _stories().any(func(story: Dictionary) -> bool: return int(story["stat"]) == stat):
			_note("recorded")
			_record(_stories().size() if _stories().size() < STORIES else int(man().get("story", 0)), stat)
			return 1
	return 0


func _goods() -> Array: # `TraderSetup`: what the trader holds, each with whoever it came from.
	if (man()["goods"] as Array).is_empty():
		var names: Array[String] = Gen3FieldAssets.texts(data, "trader_names")
		var ids: PackedByteArray = data.gen3_assets(&"field").bytes("trader_goods")
		man()["goods"] = range(ids.size()).map(func(at: int) -> Dictionary: return {"id": ids[at], "name": names[at]})
	return man()["goods"]


func _show_goods() -> void: # `CreateAvailableDecorationsMenu`.
	var choices: Array = _goods().map(func(row: Dictionary) -> String: return _decoration(int(row["id"]))["name"])
	choices.append(Gen3FieldAssets.texts(data, "list_end")[0])
	menu(choices, GOODS_LIST if engine == &"ruby" else Rect2i(1, 1, 0, 0), {"then": _pick_good})


func _pick_good(row: int) -> int:
	events.var_set(VAR_WANTED, 0)
	if row < _goods().size():
		events.var_set(VAR_ROW, row)
		events.var_set(VAR_WANTED, int(_goods()[row]["id"]))
		services.strings[0] = String(_goods()[row]["name"])
	return row


func _decoration(id: int) -> Dictionary:
	return Gen3FieldAssets.decoration(data, id)


func _ask_in_return() -> void:
	screen("TraderShowDecorationMenu")


func _no_room() -> void: # One of another kind needs a place of its own.
	var category: int = int(_decoration(events.var_get(VAR_WANTED))["category"])
	var full: bool = category != int(_decoration(events.var_get(VAR_GIVEN))["category"]) and not services.decor("checkdecorspace", events.var_get(VAR_WANTED))
	if full:
		services.strings[1] = Gen3FieldAssets.texts(data, "decor_kinds")[category]
	result(int(full))


func _trade() -> void:
	services.decor("removedecoration", events.var_get(VAR_GIVEN))
	services.decor("adddecoration", events.var_get(VAR_WANTED))
	_goods()[events.var_get(VAR_ROW)] = {"id": events.var_get(VAR_GIVEN), "name": events.player_name}
	_note("traded")
