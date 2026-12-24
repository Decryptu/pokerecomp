extends GutTest

const GAMES: Array[StringName] = [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]
const FOUR: Dictionary = {"moves": [33, 45, 15, 98], "pp": [1, 2, 3, 4], "pp_ups": [0, 0, 0, 0]}


func _open(game: StringName, party: Array, options: Dictionary = {}) -> Gen3SummaryScreen:
	var data := Gen3MenuFixture.cartridge(game)
	var screen := Gen3SummaryScreen.new(data, Gen3MenuFixture.events_for(data, party), options)
	Gen3MenuFixture.settle(screen)
	return screen


func _press(screen: Gen3Screen, buttons: Array) -> void:
	for button: int in buttons:
		Gen3MenuFixture.step(screen, button, 20)


func test_the_pages_stop_at_each_end_and_the_last_one_differs() -> void:
	for game: StringName in GAMES:
		var screen: Gen3SummaryScreen = _open(game, [Gen3MenuFixture.mon("A", FOUR)])
		_press(screen, [PokeButton.LEFT])
		assert_eq(screen.page, Gen3SummaryScreen.INFO)
		_press(screen, [PokeButton.RIGHT, PokeButton.RIGHT, PokeButton.RIGHT])
		assert_eq(screen.page, Gen3SummaryScreen.MOVES if game == RomRegistry.FIRERED else Gen3SummaryScreen.LAST, String(game))
		_press(screen, [PokeButton.B])
		assert_eq(screen.result, {"index": 0, "slot": -1})


func test_an_egg_shows_one_page_and_the_others_pass_over_it() -> void:
	var party: Array = [Gen3MenuFixture.mon("A"), Gen3MenuFixture.mon("E", {"egg": true}), Gen3MenuFixture.mon("B")]
	for game: StringName in GAMES:
		var screen: Gen3SummaryScreen = _open(game, party)
		_press(screen, [PokeButton.DOWN, PokeButton.RIGHT])
		assert_eq([screen.index, screen.page], [1, Gen3SummaryScreen.INFO])
		_press(screen, [PokeButton.UP, PokeButton.RIGHT, PokeButton.DOWN])
		assert_eq([screen.index, screen.page], [2, Gen3SummaryScreen.SKILLS], "Only the first page takes an Egg.")
		_press(screen, [PokeButton.DOWN])
		assert_eq(screen.index, 2, "The party does not wrap.")
		_press(screen, [PokeButton.B])
		assert_eq(screen.result["index"], 2)


func test_two_moves_change_places_with_their_pp() -> void:
	for game: StringName in GAMES:
		var screen: Gen3SummaryScreen = _open(game, [Gen3MenuFixture.mon("A", FOUR.duplicate(true))])
		_press(screen, [PokeButton.RIGHT, PokeButton.RIGHT, PokeButton.A, PokeButton.A, PokeButton.UP, PokeButton.A])
		var row: Dictionary = screen.events.party[0]
		assert_eq([row["moves"], row["pp"]], [[98, 45, 15, 33], [4, 2, 3, 1]], "UP from the first slot wraps to the last move, not to CANCEL.")
		assert_eq(screen.slot, 3)
		_press(screen, [PokeButton.DOWN])
		assert_eq(screen.slot, Gen3Mon.MOVES)
		_press(screen, [PokeButton.A])
		assert_false(screen.choosing)
		assert_false(screen.finished)


func test_moves_stay_put_in_battle() -> void:
	for game: StringName in GAMES:
		var screen: Gen3SummaryScreen = _open(game, [Gen3MenuFixture.mon("A", FOUR.duplicate(true))], {"locked": true})
		_press(screen, [PokeButton.RIGHT, PokeButton.RIGHT, PokeButton.A, PokeButton.A, PokeButton.DOWN, PokeButton.A])
		assert_eq(screen.events.party[0]["moves"], FOUR["moves"])


func test_a_box_pokemon_is_shown_whole_and_its_own_row_is_reordered() -> void:
	var row: Dictionary = Gen3MenuFixture.mon("A", FOUR.duplicate(true))
	for key: String in ["hp", "stats", "status"]:
		row.erase(key)
	var screen: Gen3SummaryScreen = _open(RomRegistry.EMERALD, [], {"box": true, "party": [{}, row], "index": 1})
	assert_gt(int(screen.mon["hp"]), 0)
	_press(screen, [PokeButton.UP])
	assert_eq(screen.index, 1, "An empty place is no Pokémon.")
	_press(screen, [PokeButton.RIGHT, PokeButton.RIGHT, PokeButton.A, PokeButton.A, PokeButton.DOWN, PokeButton.A])
	assert_eq(row["moves"], [45, 33, 15, 98])
	assert_false(row.has("hp"))


func test_a_new_move_takes_the_chosen_slot_but_never_a_hidden_machines() -> void:
	for game: StringName in GAMES:
		var screen: Gen3SummaryScreen = _open(game, [Gen3MenuFixture.mon("A", FOUR)], {"forget_move": 85})
		assert_eq(screen.move_at(Gen3Mon.MOVES), 85)
		_press(screen, [PokeButton.DOWN, PokeButton.DOWN, PokeButton.A])
		assert_true(screen.refused, "CUT is a hidden machine's.")
		assert_false(screen.finished)
		_press(screen, [PokeButton.UP, PokeButton.A])
		assert_eq(screen.result, {"index": 0, "slot": 1})
		for buttons: Array in [[PokeButton.B], [PokeButton.UP, PokeButton.A]]:
			screen = _open(game, [Gen3MenuFixture.mon("A", FOUR)], {"forget_move": 85})
			_press(screen, buttons)
			assert_eq(screen.result["slot"], -1, "Keeping the four says so.")


func test_the_move_deleter_takes_any_move_and_hands_back_its_slot() -> void:
	for game: StringName in GAMES:
		var screen: Gen3SummaryScreen = _open(game, [Gen3MenuFixture.mon("A", FOUR)], {"mode": "select_move"})
		_press(screen, [PokeButton.DOWN, PokeButton.DOWN, PokeButton.A])
		assert_eq(screen.result, {"action": "move", "index": 2}, "Even a hidden machine's.")
		screen = _open(game, [Gen3MenuFixture.mon("A", FOUR)], {"mode": "select_move"})
		_press(screen, [PokeButton.UP, PokeButton.A])
		assert_eq(screen.result, {"action": "cancel"})


func test_the_memo_knows_its_own_trainer() -> void:
	var data := Gen3MenuFixture.cartridge(RomRegistry.EMERALD)
	var events: Gen3EventData = Gen3MenuFixture.events_for(data)
	events.player_name = "MAY"
	events.trainer_id = 0x20001
	var screen := Gen3SummaryScreen.new(data, events, {"party": [Gen3MenuFixture.mon("A")]})
	var told := func(more: Dictionary) -> String:
		return screen.facts.memo(Gen3MenuFixture.mon("A", {"ot_name": "MAY", "ot_id": 1, "met_game": "emerald"}.merged(more, true)), screen.words)
	assert_eq(told.call({}), "MET", "Only the low half of the number is compared.")
	assert_eq(told.call({"met_level": 0}), "HATCHED")
	assert_eq(told.call({"met_location": 255}), "SOMEWHERE")
	assert_eq(told.call({"ot_gender": 1}), "PROBABLY")
	assert_eq(told.call({"ot_id": 2, "met_location": 255}), "FATEFUL")
	assert_eq(told.call({"ot_id": 2, "met_location": 254}), "TRADE")


func test_the_bars_and_pp_shades_round_as_the_cartridges_do() -> void:
	assert_eq(Gen3SummaryKanto.bar(48, 48, 6, 6), [8, 8, 8, 8, 8, 8])
	assert_eq(Gen3SummaryKanto.bar(24, 48, 6, 6), [8, 8, 6, 0, 0, 0], "A full cell of HP is only six wide until the last.")
	assert_eq(Gen3SummaryKanto.bar(0, 48, 6, 6), [0, 0, 0, 0, 0, 0])
	assert_eq([20, 10, 5, 0].map(func(pp: int) -> int: return Gen3SummaryFacts.emerald_pp(pp, 20)), [3, 0, 1, 2])
	assert_eq([20, 10, 5, 0].map(func(pp: int) -> int: return Gen3SummaryFacts.kanto_pp(pp, 20)), [0, 1, 2, 3])


func test_the_shoulders_turn_the_pages_when_the_options_say_so() -> void:
	for game: StringName in GAMES:
		var screen: Gen3SummaryScreen = _open(game, [Gen3MenuFixture.mon("A", FOUR)])
		screen.events.options["button_mode"] = Gen3EventData.ButtonMode.LR
		_press(screen, [PokeButton.R])
		assert_eq(screen.page, Gen3SummaryScreen.SKILLS, String(game))
		_press(screen, [PokeButton.L])
		assert_eq(screen.page, Gen3SummaryScreen.INFO)
