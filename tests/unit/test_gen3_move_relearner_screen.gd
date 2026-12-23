extends GutTest

const GAMES: Array[StringName] = [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]
const OFFERED: int = 45 # What the fixture's first species learns, at level 11.

var events: Gen3EventData
var mon: Dictionary


func _open(game: StringName, more: Dictionary = {}) -> Gen3MoveRelearnerScreen:
	var data := Gen3MenuFixture.cartridge(game)
	mon = Gen3MenuFixture.mon("A", {"level": 11}.merged(more, true))
	events = Gen3MenuFixture.events_for(data, [Gen3MenuFixture.mon("B"), mon])
	var screen := Gen3MoveRelearnerScreen.new(data, events, {"party": 1})
	Gen3MenuFixture.settle(screen)
	return screen


func _press(screen: Gen3Screen, buttons: Array, after: int = 90) -> void:
	for button: int in buttons:
		Gen3MenuFixture.step(screen, button, after)


func test_it_offers_moves_of_its_level_it_does_not_know() -> void:
	for game: StringName in GAMES:
		assert_eq(_open(game).view.moves, [OFFERED])
		assert_eq(_open(game, {"level": 10}).view.moves, [])
		assert_eq(_open(game, {"moves": [OFFERED], "pp": [40], "pp_ups": [0]}).view.moves, [])


func test_a_free_slot_takes_the_move() -> void:
	for game: StringName in GAMES:
		var screen: Gen3MoveRelearnerScreen = _open(game)
		_press(screen, [PokeButton.A, PokeButton.A])
		assert_eq(mon["moves"], [33, OFFERED])
		assert_false(screen.finished)
		_press(screen, [PokeButton.A])
		assert_eq(screen.result, {"learned": true}, String(game))


func test_a_full_set_forgets_the_one_picked() -> void:
	for game: StringName in GAMES:
		var screen: Gen3MoveRelearnerScreen = _open(game, {"moves": [33, 34, 35, 36], "pp": [35, 5, 5, 5], "pp_ups": [0, 3, 0, 0]})
		_press(screen, [PokeButton.A, PokeButton.A, PokeButton.A, PokeButton.DOWN, PokeButton.A])
		assert_eq(mon["moves"], [33, OFFERED, 35, 36], String(game))
		assert_eq(mon["pp"][1], 10)
		assert_eq(mon["pp_ups"][1], 0)
		Gen3MenuFixture.settle(screen, 90)
		_press(screen, [PokeButton.A])
		assert_eq(screen.result, {"learned": true})


func test_backing_out_of_the_summary_asks_to_stop_and_no_starts_over() -> void:
	for game: StringName in GAMES:
		var moves: Array = [33, 34, 35, 36]
		var screen: Gen3MoveRelearnerScreen = _open(game, {"moves": moves.duplicate(), "pp": [35, 5, 5, 5], "pp_ups": [0, 0, 0, 0]})
		_press(screen, [PokeButton.A, PokeButton.A, PokeButton.A, PokeButton.B, PokeButton.B, PokeButton.B, PokeButton.A])
		assert_true(screen.view.browsing, String(game))
		assert_eq(mon["moves"], moves)
		_press(screen, [PokeButton.B, PokeButton.A])
		assert_eq(screen.result, {"learned": false})


func test_the_last_row_and_b_give_up_only_when_sure() -> void:
	for game: StringName in GAMES:
		for way: Array in [[PokeButton.B], [PokeButton.DOWN, PokeButton.A]]:
			var screen: Gen3MoveRelearnerScreen = _open(game)
			_press(screen, way + [PokeButton.B])
			assert_false(screen.finished)
			_press(screen, [PokeButton.B, PokeButton.A])
			assert_eq(screen.result, {"learned": false})
			assert_eq(mon["moves"], [33])


func test_left_and_right_turn_to_contests_in_hoenn_only() -> void:
	for game: StringName in GAMES:
		var screen: Gen3MoveRelearnerScreen = _open(game)
		_press(screen, [PokeButton.RIGHT])
		assert_eq(screen.view.contest, game != RomRegistry.FIRERED)
		_press(screen, [PokeButton.LEFT])
		assert_false(screen.view.contest)
