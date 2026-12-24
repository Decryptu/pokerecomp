extends GutTest

const Board = preload("res://game/gen3/gen3_contest_board.gd")
const GAMES: Array[StringName] = [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.EMERALD]
const FULL: int = 88
const LIMIT: int = 4000

var random: Gen3Random


func before_each() -> void:
	random = Gen3Random.new()


func _contest(data: Gen3ContestFixture, points: Array) -> Gen3Contest: # A row a seat: both rounds' points and the place.
	var out: Gen3Contest = data.contest(random, 2, 1)
	for index: int in points.size():
		var seat: Gen3Contestant = out.seats[index]
		seat.first_points = points[index][0]
		seat.second_points = points[index][1]
		seat.points = seat.first_points + seat.second_points
		seat.place = points[index][2]
	return out


func _lengths(points: Array) -> Array:
	return Board.lengths(_contest(Gen3ContestFixture.hall(), points))


func test_points_are_counted_in_stars_and_hearts() -> void:
	assert_eq([0, 1, 63, 64, 630, 2000].map(Board.stars), [0, 1, 1, 2, 10, 10])
	assert_eq([0, 1, 80, 81, 2000, -1, -81].map(Board.hearts), [0, 1, 1, 2, 10, -1, -2])


func test_the_best_total_fills_its_bar_and_no_other_does() -> void:
	assert_eq(_lengths([[200, 200, 0], [100, 100, 2], [200, 200, 1], [50, -50, 3]]), [Vector2i(44, 44), Vector2i(22, 22), Vector2i(44, 43), Vector2i(11, 11)])


func test_the_least_bad_is_the_measure_when_all_are_under_nothing() -> void:
	assert_eq(_lengths([[0, -100, 1], [0, -50, 0], [0, -200, 2], [0, -400, 3]])[1], Vector2i(0, 11))


func test_the_page_counts_names_the_winner_and_waits_for_a() -> void:
	for game: StringName in GAMES:
		var data: Gen3ContestFixture = Gen3ContestFixture.hall(game)
		var events: Gen3EventData = Gen3MenuFixture.events_for(data)
		var page := Gen3ContestResults.new(data, events, {"contest": _contest(data, [[100, 80, 1], [90, -160, 3], [60, 100, 2], [300, 240, 0]])})
		Gen3MenuFixture.settle(page, LIMIT)
		assert_false(page.finished, game)
		assert_eq(page.board._bars, [30, -11, 27, FULL] as Array[int], game)
		assert_eq(page.board.placed, 4, game)
		Gen3MenuFixture.step(page, PokeButton.A)
		assert_true(page.finished, game)
		assert_eq([events.stats.get(Gen3ContestResults.STAT_ENTERED, 0), events.stats.get(Gen3ContestResults.STAT_WON, 0)], [1, 1], game)
		assert_eq(events.dex_seen.size(), 4, game)
		assert_eq(events.television["contest"], {"place": 0, "category": 2, "rank": 1, "species": 1, "nickname": "A"}, game)


func test_losing_counts_as_entering_alone() -> void:
	var data: Gen3ContestFixture = Gen3ContestFixture.hall()
	var events: Gen3EventData = Gen3MenuFixture.events_for(data)
	var page := Gen3ContestResults.new(data, events, {"contest": _contest(data, [[100, 80, 0], [90, 0, 3], [60, 100, 2], [70, 100, 1]])})
	assert_eq([events.stats.get(Gen3ContestResults.STAT_ENTERED, 0), events.stats.get(Gen3ContestResults.STAT_WON, 0)], [1, 0])
	page.finish()
