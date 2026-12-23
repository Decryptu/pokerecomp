extends GutTest

const GAMES: Array[StringName] = [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]
const LONG: int = 90
const Kind := Gen3EasyChatScreen.Kind


func _open(game: StringName, options: Dictionary) -> Gen3EasyChatScreen:
	var data := Gen3MenuFixture.cartridge(game)
	var screen := Gen3EasyChatScreen.new(data, Gen3MenuFixture.events_for(data), options)
	Gen3MenuFixture.settle(screen)
	return screen


func _press(screen: Gen3Screen, buttons: Array, after: int = LONG) -> void:
	for button: int in buttons:
		Gen3MenuFixture.step(screen, button, after)


func _word(group: int, index: int) -> int:
	return Gen3EasyChat.number(group, index)


func _confirm(screen: Gen3EasyChatScreen) -> void:
	_press(screen, [PokeButton.START, PokeButton.A] if screen.engine == &"ruby" else [PokeButton.START])


func test_a_letter_takes_words_from_the_groups_and_keeps_nine_places() -> void:
	for game: StringName in GAMES:
		var screen: Gen3EasyChatScreen = _open(game, {"kind": Kind.MAIL})
		_press(screen, [PokeButton.A])
		if game == RomRegistry.RUBY:
			_press(screen, [PokeButton.RIGHT])
		_press(screen, [PokeButton.A, PokeButton.DOWN, PokeButton.A])
		assert_eq(screen.phrase[0], _word(1, 2), game)
		_confirm(screen)
		_press(screen, [PokeButton.A])
		assert_eq(screen.result, {"words": [_word(1, 2)] + Gen3EasyChatScreen.blank(8)}, game)


func test_the_words_of_a_letter_are_listed_in_the_other_mode() -> void:
	var screen: Gen3EasyChatScreen = _open(RomRegistry.EMERALD, {"kind": Kind.MAIL})
	_press(screen, [PokeButton.A, PokeButton.SELECT])
	assert_true(screen.alphabet)
	_press(screen, [PokeButton.A])
	assert_eq(screen.list, [_word(2, 3), _word(3, 0)])
	_press(screen, [PokeButton.RIGHT, PokeButton.A])
	assert_eq(screen.phrase[0], _word(3, 0))


func test_the_buttons_lie_past_the_keyboards_edges() -> void:
	var screen: Gen3EasyChatScreen = _open(RomRegistry.FIRERED, {"kind": Kind.PROFILE, "words": [_word(1, 0), _word(1, 0)]})
	_press(screen, [PokeButton.A, PokeButton.DOWN, PokeButton.DOWN, PokeButton.RIGHT, PokeButton.RIGHT])
	assert_eq(screen.key, Vector2i(Gen3EasyChatScreen.SIDE, 1))
	_press(screen, [PokeButton.A])
	assert_eq(screen.phrase.slice(0, 2), [Gen3EasyChat.NO_WORD, _word(1, 0)])
	_press(screen, [PokeButton.LEFT])
	assert_eq(screen.key, Vector2i(1, 2))
	_press(screen, [PokeButton.DOWN, PokeButton.DOWN])
	assert_eq([screen.key.y, screen.key_scroll], [3, 1])
	_press(screen, [PokeButton.RIGHT, PokeButton.A])
	assert_false(screen.finished)
	assert_eq(screen.view.shown["pane"], Rect2i())


func test_giving_up_is_asked_about_and_starts_on_no() -> void:
	for game: StringName in GAMES:
		var screen: Gen3EasyChatScreen = _open(game, {"kind": Kind.MAIL})
		_press(screen, [PokeButton.B, PokeButton.A])
		assert_false(screen.finished)
		_press(screen, [PokeButton.B, PokeButton.UP, PokeButton.A])
		assert_true(screen.finished)
		assert_eq(screen.result, {})


func test_ruby_asks_twice_before_a_profile_is_thrown_away() -> void:
	var screen: Gen3EasyChatScreen = _open(RomRegistry.RUBY, {"kind": Kind.PROFILE})
	_press(screen, [PokeButton.B, PokeButton.UP, PokeButton.A])
	assert_false(screen.finished)
	_press(screen, [PokeButton.UP, PokeButton.A])
	assert_true(screen.finished)


func test_two_words_make_a_trend() -> void:
	var one: Array = [_word(1, 0)]
	var screen: Gen3EasyChatScreen = _open(RomRegistry.EMERALD, {"kind": Kind.TREND, "words": one})
	_press(screen, [PokeButton.START, PokeButton.A])
	assert_false(screen.finished)
	screen = _open(RomRegistry.EMERALD, {"kind": Kind.TREND, "words": one + one})
	_press(screen, [PokeButton.START, PokeButton.A])
	assert_eq(screen.result, {"words": one + one})


func test_deleting_everything_is_asked_about_too() -> void:
	var screen: Gen3EasyChatScreen = _open(RomRegistry.EMERALD, {"kind": Kind.PROFILE, "words": [_word(1, 0)]})
	_press(screen, [PokeButton.UP, PokeButton.A, PokeButton.A])
	assert_eq(screen.phrase[0], _word(1, 0))
	_press(screen, [PokeButton.A, PokeButton.UP, PokeButton.A])
	assert_eq(screen.phrase, Gen3EasyChatScreen.blank(4))


func test_a_script_reads_what_the_phrase_was() -> void:
	var data := Gen3MenuFixture.cartridge(RomRegistry.EMERALD)
	var events: Gen3EventData = Gen3MenuFixture.events_for(data)
	var phrases := Gen3EasyChatPhrases.new(data, events)
	var strings: Array[String] = ["", "", ""]
	assert_eq(phrases.phrase(Kind.PROFILE), [_word(1, 0), _word(1, 0), _word(1, 0), _word(1, 0)])
	phrases.keep(Kind.PROFILE, {}, strings)
	assert_eq(events.var_get(Gen3ScriptServices.VAR_RESULT), 0)
	phrases.keep(Kind.PROFILE, {"words": [_word(1, 2), _word(1, 0), Gen3EasyChat.NO_WORD, _word(1, 0)]}, strings)
	assert_eq(events.var_get(Gen3ScriptServices.VAR_RESULT), 1)
	assert_eq(phrases.message(Kind.PROFILE), "WORD 1 2 WORD 1 0\nWORD 1 0")
	phrases.keep(Kind.SAYING, {"words": [_word(5, 0), _word(6, 0)]}, strings)
	assert_eq(events.var_get(Gen3ScriptHost.VAR_0X8004), 2)
	phrases.keep(Kind.QUESTIONS, {"words": [_word(3, 0), _word(3, 0), _word(3, 0), _word(3, 0)]}, strings)
	assert_eq(events.var_get(Gen3ScriptHost.VAR_0X8004), Gen3EasyChatPhrases.MYSTERY_GIFT)


func test_each_game_opens_its_own_kinds() -> void:
	for spec: Array in [[RomRegistry.RUBY, Kind.SAYING, Kind.FAN], [RomRegistry.FIRERED, Gen3EasyChatScreen.KANTO_QUESTIONS, Kind.TREND], [RomRegistry.EMERALD, Kind.QUIZ_ANSWER, Kind.QUESTIONS + 1]]:
		var data := Gen3MenuFixture.cartridge(spec[0])
		var phrases := Gen3EasyChatPhrases.new(data, Gen3MenuFixture.events_for(data))
		assert_true(phrases.opens(spec[1]))
		assert_false(phrases.opens(spec[2]))


func test_a_quiz_turns_from_its_question_to_the_answer_and_back() -> void:
	var quiz: Dictionary = {"question": [_word(1, 0)] + Gen3EasyChatScreen.blank(8), "answer": _word(1, 2), "reply": Gen3EasyChat.NO_WORD}
	var screen: Gen3EasyChatScreen = _open(RomRegistry.EMERALD, {"kind": Kind.QUIZ_QUESTION, "quiz": quiz, "author": "Lady"})
	assert_eq(screen.phrase[0], _word(1, 0))
	_press(screen, [PokeButton.A])
	assert_eq([screen.kind, screen.phrase], [Kind.QUIZ_ANSWER, [Gen3EasyChat.NO_WORD]])
	_press(screen, [PokeButton.A, PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.UP, PokeButton.LEFT, PokeButton.A])
	assert_eq([screen.kind, quiz["reply"]], [Kind.QUIZ_QUESTION, Gen3EasyChat.NO_WORD], "an answer not given is forgotten")
	_press(screen, [PokeButton.A, PokeButton.A, PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.START, PokeButton.A])
	assert_true(screen.finished)
	assert_ne(quiz["reply"], Gen3EasyChat.NO_WORD)
	assert_eq(screen.result, {"words": [quiz["reply"]]})


func test_a_quiz_of_ones_own_needs_both_sides() -> void:
	var quiz: Dictionary = {"question": Gen3EasyChatScreen.blank(9), "answer": Gen3EasyChat.NO_WORD, "reply": Gen3EasyChat.NO_WORD}
	var screen: Gen3EasyChatScreen = _open(RomRegistry.EMERALD, {"kind": Kind.QUIZ_SET_QUESTION, "quiz": quiz})
	_press(screen, [PokeButton.A, PokeButton.A, PokeButton.A, PokeButton.START, PokeButton.A, PokeButton.A, PokeButton.B])
	assert_eq(screen.kind, Kind.QUIZ_SET_QUESTION)
	_press(screen, [PokeButton.UP, PokeButton.LEFT, PokeButton.A])
	assert_eq(screen.kind, Kind.QUIZ_SET_ANSWER)
	assert_ne(quiz["question"][0], Gen3EasyChat.NO_WORD, "the question is kept as the page turns")
	_press(screen, [PokeButton.A, PokeButton.A, PokeButton.A, PokeButton.START, PokeButton.A])
	assert_true(screen.finished)
	assert_ne(quiz["answer"], Gen3EasyChat.NO_WORD)


func test_the_first_new_phrase_becomes_the_trend() -> void:
	var data := Gen3MenuFixture.cartridge(RomRegistry.EMERALD)
	var events: Gen3EventData = Gen3MenuFixture.events_for(data)
	var trend := Gen3DewfordTrend.new(data, events)
	assert_false(trend.submit(trend.words(1)))
	var said: Array = [_word(1, 0), _word(1, 2)]
	assert_true(trend.submit(said))
	assert_eq(Gen3DewfordTrend.new(data, events).words(), said)
	assert_eq(trend.text(), "WORD 1 0 WORD 1 2")
	trend.submit([_word(1, 3), _word(1, 3)])
	assert_eq(trend.rows.size(), Gen3DewfordTrend.COUNT)


func test_days_wear_a_trend_out_and_bring_another_up() -> void:
	var events := Gen3EventData.new(RomRegistry.EMERALD)
	events.easy_chat["trends"] = [{"words": [1, 1], "now": 40, "most": 60, "rising": false}, {"words": [2, 2], "now": 38, "most": 60, "rising": true}, {"words": [3, 3], "now": 4, "most": 60, "rising": false}]
	Gen3DewfordTrend.pass_days(events, 1)
	var rows: Array = events.easy_chat["trends"]
	assert_eq(rows.map(func(row: Dictionary) -> Array: return [row["words"][0], row["now"], row["rising"]]), [[2, 43, true], [1, 35, false], [3, 1, true]])
