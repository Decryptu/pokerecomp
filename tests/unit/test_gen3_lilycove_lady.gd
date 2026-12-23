extends GutTest # Item 20 + n is favor n's prize, and what it wishes for is 10 * n + 1 to 3.

const Lady := Gen3LilycoveLady.Lady
const State := Gen3LilycoveLady.State
const VAR_ITEM: int = Gen3LilycoveLady.VAR_ITEM
const KNOWN: int = 1 << 9 # A word of a group every player has, and one of the Pokémon seen.
const UNSEEN: int = 25

var field: Gen3FieldScreen
var events: Gen3EventData
var scripts: Gen3LilycoveLady


func _halves(values: Array) -> PackedByteArray:
	var out := PackedByteArray()
	for value: int in values:
		out.append_array([value & 0xFF, value >> 8])
	return out


func _texts(names: Array) -> PackedByteArray:
	var out := PackedByteArray()
	for name: String in names:
		out.append_array(Gen3Text.encode(name))
	return out


func _meet(lady: int, answers: Array = range(16).map(func(_at: int) -> int: return KNOWN)) -> void:
	field = Gen3FieldFixture.stand(RomRegistry.EMERALD)
	var wishes: Array = []
	for favor: int in 6:
		wishes.append_array([favor * 10 + 1, favor * 10 + 2, favor * 10 + 3, 0])
	(field.data as Gen3FieldFixture).sections[&"field"] = Gen3Assets.from_runs({"lady_looks": _halves(range(100, 108)), "lady_questions": _halves(range(16 * 9)),
		"lady_answers": _halves(answers), "lady_prizes": _halves(range(1, 17)), "lady_wishes": _halves(wishes), "lady_rewards": _halves(range(20, 26)),
		"lady_species": _halves(range(5)), "lady_name": _texts(["LADY"]), "lady_requests": _texts(["A", "B", "C", "D", "E", "F"]), "lady_friends": _texts(range(10).map(str))})
	events = field.host.objects.events
	events.player_name = "MAY"
	events.trainer_id = lady * 2
	scripts = field.host.lilycove_lady


func _run(special: String, item: int = 0) -> int:
	events.var_set(VAR_ITEM, item)
	return scripts.run(special)


func test_the_trainers_number_brings_the_lady_and_her_friend() -> void:
	for lady: int in 3:
		_meet(lady)
		_run("SetLilycoveLadyGfx")
		assert_eq(events.var_get(Gen3LilycoveLady.VAR_LOOK), 105 + lady)
		assert_eq(events.var_get(Gen3ScriptServices.VAR_RESULT), int(lady == Lady.CONTEST), "only the contest lady brings a Pokémon")


func test_the_best_gift_earns_the_favors_prize_at_once() -> void:
	_meet(Lady.FAVOR)
	var favor: int = scripts.lady()["favor"]
	var best: int = scripts.lady()["best"]
	assert_eq(best / 10, favor)
	assert_eq(_run("Script_DoesFavorLadyLikeItem", favor * 10 + 1 if best % 10 != 1 else favor * 10 + 2), 1)
	assert_eq(_run("IsFavorLadyThresholdMet"), 0, "one of the five others")
	assert_eq(_run("Script_DoesFavorLadyLikeItem", 99), 0)
	_run("Script_DoesFavorLadyLikeItem", best)
	assert_eq([_run("IsFavorLadyThresholdMet"), _run("FavorLadyGetPrize"), _run("GetFavorLadyState")], [1, 20 + favor, State.PRIZE])
	_run("SetFavorLadyState_Complete")
	assert_eq([_run("GetFavorLadyState"), _run("HasAnotherPlayerGivenFavorLadyItem")], [State.COMPLETED, 0])


func test_a_question_the_player_cannot_answer_makes_way_for_another() -> void:
	_meet(Lady.QUIZ, range(16).map(func(at: int) -> int: return KNOWN if at == 3 else UNSEEN))
	assert_eq(_run("GetQuizAuthor"), Gen3LilycoveLady.Author.LADY)
	assert_eq([scripts.lady()["number"], scripts.lady()["prize"], scripts.lady()["question"][0]], [3, 4, 27])
	assert_eq(_run("IsQuizAnswerCorrect"), 0)
	scripts.lady()["reply"] = KNOWN
	assert_eq(_run("IsQuizAnswerCorrect"), 1)


func test_a_quiz_of_ones_own_waits_for_a_challenger() -> void:
	_meet(Lady.QUIZ)
	events.bag.add(13, 1)
	_run("ClearQuizLadyQuestionAndAnswer")
	scripts.lady()["answer"] = KNOWN
	for special: String in ["QuizLadyTakePrizeForCustomQuiz", "QuizLadyRecordCustomQuizData", "QuizLadySetWaitingForChallenger"]:
		_run(special, 13)
	assert_false(events.bag.has(13, 1))
	assert_eq([_run("GetQuizAuthor"), _run("IsQuizLadyWaitingForChallenger")], [Gen3LilycoveLady.Author.PLAYER, 1])


func test_the_contest_lady_wants_her_friends_flavor() -> void:
	_meet(Lady.CONTEST)
	var block: Array = [1, 0, 0, 0, 0, 0, 20]
	assert_false(scripts.take_block(block))
	block[Gen3Pokeblocks.FIRST_FLAVOR + _run("GetContestLadyCategory")] = 10
	assert_true(scripts.take_block(block))
	_run("SetContestLadyGivenPokeblock")
	assert_eq([_run("HasPlayerGivenContestLadyPokeblock"), _run("ShouldContestLadyShowGoOnAir")], [1, 0])
