extends GutTest

const GAMES: Array[StringName] = [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]


func _words(game: StringName, events: Gen3EventData = null) -> Gen3EasyChat:
	var data := Gen3MenuFixture.cartridge(game)
	return Gen3EasyChat.new(data, events if events != null else Gen3MenuFixture.events_for(data))


func _open(options: Dictionary) -> Gen3MailScreen:
	var screen := Gen3MailScreen.new(Gen3MenuFixture.cartridge(RomRegistry.EMERALD), options)
	Gen3MenuFixture.settle(screen)
	return screen


func test_a_letter_shows_its_design_until_a_or_b() -> void:
	for button: int in [PokeButton.A, PokeButton.B]:
		var screen: Gen3MailScreen = _open({"mon": {"item": 0, "mail": Gen3Mailbox.letter(124, "MAY", 1)}})
		assert_eq(screen.design, 3)
		assert_true(screen.written)
		Gen3MenuFixture.step(screen, PokeButton.UP)
		assert_false(screen.finished)
		Gen3MenuFixture.step(screen, button)
		assert_true(screen.finished)


func test_a_sheet_nobody_wrote_on_and_what_is_no_letter_stay_blank() -> void:
	var sheet: Gen3MailScreen = _open({"item": 132})
	assert_eq(sheet.design, 11)
	assert_false(sheet.written)
	var other: Gen3MailScreen = _open({"letter": Gen3Mailbox.letter(13, "MAY", 1)})
	assert_eq(other.design, 0)
	assert_false(other.written)


func test_words_print_by_number_and_unknown_ones_as_question_marks() -> void:
	for game: StringName in GAMES:
		var words: Gen3EasyChat = _words(game)
		assert_eq(words.text(Gen3EasyChat.number(2, 3)), "WORD 2 3")
		assert_eq(words.text(Gen3EasyChat.number(0, 5)), "MON5")
		assert_eq(words.text(Gen3EasyChat.number(18, 1)), "MOVE1")
		assert_eq(words.text(Gen3EasyChat.number(2, 40)), "???")
		assert_eq(words.text(Gen3EasyChat.number(0, 9)), "???")
		assert_eq(words.text(Gen3EasyChat.NO_WORD), "")


func test_a_letters_lines_part_their_words_with_spaces() -> void:
	var first: int = Gen3EasyChat.number(1, 0)
	assert_eq(Array(_words(RomRegistry.RUBY).lines([first, first, Gen3EasyChat.NO_WORD, first, first, Gen3EasyChat.NO_WORD], 2, 4)), ["WORD 1 0 WORD 1 0", "WORD 1 0", "WORD 1 0 ", ""])


func test_groups_open_with_the_story() -> void:
	for game: StringName in GAMES:
		var events: Gen3EventData = Gen3MenuFixture.events_for(Gen3MenuFixture.cartridge(game))
		var words: Gen3EasyChat = _words(game, events)
		assert_eq(words.groups().has(0), game == RomRegistry.RUBY)
		assert_eq(words.groups().back(), 16)
		events.set_seen(3)
		events.flag_set(Gen3PartySpecials.GAME_CLEAR_FLAG[words.engine])
		assert_eq(words.groups().front(), 0)
		assert_eq(words.groups().slice(17), [17, 18, 19])
		assert_eq(words.group_words(0), [3])


func test_a_letter_lists_the_first_of_the_same_words_the_player_may_use() -> void:
	var events: Gen3EventData = Gen3MenuFixture.events_for(Gen3MenuFixture.cartridge(RomRegistry.EMERALD))
	var words: Gen3EasyChat = _words(RomRegistry.EMERALD, events)
	assert_eq(words.letter_words(0), [Gen3EasyChat.number(1, 0)], "a word out of use")
	assert_eq(words.letter_words(1), [Gen3EasyChat.number(2, 3), Gen3EasyChat.number(3, 0)])
	events.flag_set(Gen3PartySpecials.GAME_CLEAR_FLAG[&"emerald"])
	assert_eq(words.letter_words(1)[0], Gen3EasyChat.number(17, 0))


func test_trendy_words_are_the_ones_the_hipster_taught() -> void:
	var events: Gen3EventData = Gen3MenuFixture.events_for(Gen3MenuFixture.cartridge(RomRegistry.RUBY))
	events.flag_set(Gen3EasyChat.TRENDY_FLAGS[&"ruby"])
	events.easy_chat["trendy"] = [2]
	assert_eq(_words(RomRegistry.RUBY, events).group_words(20), [Gen3EasyChat.number(20, 2)])
