class_name Gen3LilycoveLady
extends Gen3Specials # lilycove_lady.c: the quiz, favor or contest lady the trainer's number brings to Lilycove's Pokémon Center, whom only Emerald has. Each deals with a player once until records are mixed.

enum Lady { QUIZ, FAVOR, CONTEST }
enum State { READY, COMPLETED, PRIZE }
enum Author { PLAYER, OTHER, LADY }

const ROWS: Dictionary = {
	"Script_GetLilycoveLadyId": [&"_id"], "SetLilycoveLadyGfx": [&"_dress"],
	"GetFavorLadyState": [&"_state"], "GetQuizLadyState": [&"_state"], "BufferFavorLadyRequest": [&"_tell_request"],
	"HasAnotherPlayerGivenFavorLadyItem": [&"_had_gift"], "BufferFavorLadyItemName": [&"_tell_gift"], "BufferFavorLadyPlayerName": [&"_had_gift"],
	"DidFavorLadyLikeItem": [&"_liked"], "Script_FavorLadyOpenBagMenu": [&"_page", "Script_FavorLadyOpenBagMenu"], "Script_DoesFavorLadyLikeItem": [&"_take_gift"],
	"IsFavorLadyThresholdMet": [&"_is_pleased"], "FavorLadyGetPrize": [&"_reward"], "SetFavorLadyState_Complete": [&"_part"],
	"GetQuizAuthor": [&"_author"], "BufferQuizAuthorNameAndCheckIfLady": [&"_is_her_own"], "IsQuizLadyWaitingForChallenger": [&"_is_waiting"],
	"QuizLadyShowQuizQuestion": [&"_page", "QuizLadyShowQuizQuestion"], "QuizLadyGetPlayerAnswer": [&"_page", "ShowEasyChatScreen"],
	"QuizLadySetCustomQuestion": [&"_write_question"], "IsQuizAnswerCorrect": [&"_is_right"], "BufferQuizCorrectAnswer": [&"_tell_answer"],
	"BufferQuizPrizeName": [&"_tell_prize"], "BufferQuizPrizeItem": [&"_prize"], "SetQuizLadyState_Complete": [&"_enter", State.COMPLETED],
	"SetQuizLadyState_GivePrize": [&"_enter", State.PRIZE], "ClearQuizLadyPlayerAnswer": [&"_forget_reply"], "Script_QuizLadyOpenBagMenu": [&"_page", "Script_QuizLadyOpenBagMenu"],
	"QuizLadyPickNewQuestion": [&"_ask_another"], "ClearQuizLadyQuestionAndAnswer": [&"_forget_question"], "QuizLadyTakePrizeForCustomQuiz": [&"_take_prize"],
	"QuizLadyRecordCustomQuizData": [&"_sign"], "QuizLadySetWaitingForChallenger": [&"_wait"],
	"HasPlayerGivenContestLadyPokeblock": [&"_has_block"], "ShouldContestLadyShowGoOnAir": [&"_is_full"], "Script_BufferContestLadyCategoryAndMonName": [&"_tell_friend"],
	"OpenPokeblockCaseForContestLady": [&"_page", "OpenPokeblockCaseForContestLady"], "SetContestLadyGivenPokeblock": [&"_thank"],
	"GetContestLadyMonSpecies": [&"_friend"], "GetContestLadyCategory": [&"_category"],
}
const ENOUGH: int = 5 # `LILYCOVE_LADY_GIFT_THRESHOLD`.
const VAR_LOOK: int = 0x4010 # `VAR_OBJ_GFX_ID_0`, and the next for her Pokémon.
const VAR_ITEM: int = 0x800E
const CATEGORIES: int = 5
const QUESTIONS: int = 16
const QUESTION_WORDS: int = 9
const FAVORS: int = 6


func rows() -> Dictionary:
	return ROWS if engine == &"emerald" else {}


func lady() -> Dictionary: # `lilycoveLady`, which `InitLilycoveLady` fills for a new game and this port the first time anyone asks.
	if events.lilycove_lady.is_empty():
		match (events.trainer_id & 0xFFFF) % 6 / 2:
			Lady.QUIZ:
				events.lilycove_lady = {"id": Lady.QUIZ, "state": State.READY, "reply": Gen3EasyChat.NO_WORD, "waiting": 0}
				_pick_question()
			Lady.FAVOR: _new_favor(State.READY)
			_: events.lilycove_lady = {"id": Lady.CONTEST, "category": events.random.next() % CATEGORIES, "good": 0, "other": 0, "given": 0}
	return events.lilycove_lady


func _halves(name: String) -> PackedInt32Array:
	var bytes: PackedByteArray = data.gen3_assets(&"field").bytes(name)
	var out := PackedInt32Array()
	for at: int in range(0, bytes.size(), 2):
		out.append(bytes.decode_u16(at))
	return out


func _item_name(item: int) -> String:
	return String(data.item(item).get("name", ""))


func _page(name: String) -> void:
	screen(name)


func _id() -> void:
	result(int(lady()["id"]))


func _dress() -> void:
	var looks: PackedInt32Array = _halves("lady_looks") # Her five friends', then the three ladies'.
	var contest: bool = int(lady()["id"]) == Lady.CONTEST
	events.var_set(VAR_LOOK, looks[CATEGORIES + int(lady()["id"])])
	if contest:
		events.var_set(VAR_LOOK + 1, looks[int(lady()["category"])])
	result(int(contest))


func _state() -> int:
	return int(lady()["state"])


func _enter(state: State) -> void:
	lady()["state"] = state


func _new_favor(state: State) -> void: # `InitLilycoveFavorLady`.
	var favor: int = events.random.next() % FAVORS
	var wanted: PackedInt32Array = _wanted(favor)
	events.lilycove_lady = {"id": Lady.FAVOR, "state": state, "favor": favor, "best": wanted[events.random.next() % wanted.size()], "given": 0, "liked": 0, "item": 0, "player": ""}


func _wanted(favor: int) -> PackedInt32Array: # The lists lie one after another, each up to its 0.
	var all: PackedInt32Array = _halves("lady_wishes")
	var from: int = 0
	for index: int in favor:
		from = all.find(0, from) + 1
	return all.slice(from, all.find(0, from))


func _tell_request() -> void:
	services.strings[0] = Gen3FieldAssets.texts(data, "lady_requests")[int(lady()["favor"])]


func _had_gift() -> int:
	services.strings[2] = String(lady()["player"])
	return int(not String(lady()["player"]).is_empty())


func _tell_gift() -> void:
	services.strings[1] = _item_name(int(lady()["item"]))


func _liked() -> int:
	return int(lady()["liked"])


func _take_gift() -> int:
	var item: int = events.var_get(VAR_ITEM)
	var liked: bool = item in _wanted(int(lady()["favor"]))
	lady().merge({"state": State.COMPLETED, "item": item, "player": events.player_name, "liked": int(liked)}, true)
	services.strings[1] = _item_name(item)
	if liked:
		lady()["given"] = ENOUGH if item == int(lady()["best"]) else int(lady()["given"]) + 1
	return int(liked)


func _is_pleased() -> int:
	return int(int(lady()["given"]) >= ENOUGH)


func _reward() -> int:
	var prize: int = _halves("lady_rewards")[int(lady()["favor"])]
	services.strings[1] = _item_name(prize)
	_enter(State.PRIZE)
	return prize


func _part() -> void:
	_new_favor(State.COMPLETED)


func _pick_question(number: int = events.random.next() % QUESTIONS) -> void:
	events.lilycove_lady.merge({"number": number, "question": Array(_halves("lady_questions").slice(number * QUESTION_WORDS, (number + 1) * QUESTION_WORDS)),
		"answer": _halves("lady_answers")[number], "prize": _halves("lady_prizes")[number], "player": "", "player_id": 0}, true)


func _author() -> int: # A question about words the player can't pick yet makes way for the next.
	var chat := Gen3EasyChat.new(data, events)
	if not chat.offered(int(lady()["answer"])):
		var number: int = int(lady()["number"])
		for step: int in range(1, QUESTIONS + 1):
			if chat.offered(_halves("lady_answers")[(number + step) % QUESTIONS]):
				_pick_question((number + step) % QUESTIONS)
				break
	if _is_her_own() != 0:
		return Author.LADY
	return Author.PLAYER if String(lady()["player"]) == events.player_name and int(lady()["player_id"]) == events.trainer_id else Author.OTHER


func _is_her_own() -> int: # `BufferQuizAuthorNameAndCheckIfLady`.
	services.strings[0] = author_name()
	return int(String(lady()["player"]).is_empty())


func author_name() -> String:
	var name: String = String(lady()["player"])
	return Gen3FieldAssets.texts(data, "lady_name")[0] if name.is_empty() else name


func _is_waiting() -> int:
	return int(lady()["waiting"])


func _write_question() -> void:
	events.var_set(Gen3ScriptHost.VAR_0X8004, Gen3EasyChatScreen.Kind.QUIZ_SET_QUESTION)
	screen("ShowEasyChatScreen")


func _is_right() -> int:
	var chat := Gen3EasyChat.new(data, events)
	services.strings[0] = chat.text(int(lady()["answer"]))
	services.strings[1] = chat.text(int(lady()["reply"]))
	return int(services.strings[0] == services.strings[1])


func _tell_answer() -> void:
	services.strings[2] = Gen3EasyChat.new(data, events).text(int(lady()["answer"]))


func _tell_prize() -> void:
	services.strings[0] = _item_name(int(lady()["prize"]))


func _prize() -> void:
	events.var_set(Gen3ScriptHost.VAR_0X8005, int(lady()["prize"]))


func _forget_reply() -> void:
	lady()["reply"] = Gen3EasyChat.NO_WORD


func _ask_another() -> void:
	lady()
	_pick_question()


func _forget_question() -> void:
	lady()["question"] = Gen3EasyChatScreen.blank(QUESTION_WORDS)
	lady()["answer"] = Gen3EasyChat.NO_WORD


func _take_prize() -> void:
	events.bag.remove(events.var_get(VAR_ITEM), 1)


func _sign() -> void:
	lady().merge({"prize": events.var_get(VAR_ITEM), "player": events.player_name, "player_id": events.trainer_id}, true)


func _wait() -> void:
	lady()["waiting"] = 1


func _has_block() -> int:
	return int(lady()["given"])


func _is_full() -> int:
	return int(maxi(int(lady()["good"]), int(lady()["other"])) >= ENOUGH)


func _tell_friend() -> void:
	var names: Array[String] = Gen3FieldAssets.texts(data, "lady_friends") # Their names, then the conditions'.
	services.strings[0] = names[int(lady()["category"])]
	services.strings[1] = names[CATEGORIES + int(lady()["category"])]


func take_block(block: Array) -> bool: # `GivePokeblockToContestLady`: whether it has her friend's flavor.
	var good: bool = int(block[Gen3Pokeblocks.FIRST_FLAVOR + int(lady()["category"])]) != 0
	lady()["good" if good else "other"] = int(lady()["good" if good else "other"]) + 1
	return good


func _thank() -> void:
	lady()["given"] = 1


func _friend() -> void:
	events.var_set(Gen3ScriptHost.VAR_0X8005, _halves("lady_species")[_category()])


func _category() -> int:
	return int(lady()["category"])
