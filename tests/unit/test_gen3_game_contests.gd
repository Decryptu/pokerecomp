extends GutTest

const NONE: Array[int] = []

var game: Gen3Game
var events: Gen3EventData


func before_each() -> void:
	_open(RomRegistry.EMERALD)


func _open(id: StringName) -> void:
	game = Gen3Game.new(Gen3FieldFixture.stand(id))
	var hall: Gen3ContestFixture = Gen3ContestFixture.hall(id)
	for section: StringName in [&"contest", &"summary_ui", &"painting"]:
		(game.data as Gen3FieldFixture).sections[section] = hall.gen3_assets(section)
	events = game.events
	events.party.assign([Gen3MenuFixture.mon("B"), Gen3MenuFixture.mon("A", {"moves": [1, 2, 3, 4], "ribbons": {"cute": 1}})])
	events.var_set(Gen3ContestSpecials.VAR_CATEGORY, 2)
	events.var_set(Gen3ContestSpecials.VAR_RANK, 1)
	events.contest = hall.contest(events.random, 2, 1)
	for seat: int in Gen3Contest.SEATS:
		events.contest.seats[seat].place = Gen3Contest.PLAYER - seat


func _ask(kind: String, operands: Array = []) -> void:
	game.take({"kind": kind, "operands": operands})
	_wait()


func _wait(frames: int = 80) -> void:
	for frame: int in frames:
		game.frame(NONE, NONE)


func test_the_counter_shows_who_is_able_and_takes_whom_the_player_picks() -> void:
	_ask("choosecontestmon")
	var page: Gen3PartyScreen = game.page()
	assert_eq(page.view.notes, {0: "not_able", 1: "able"})
	page.finish({"action": "choose", "party": 1})
	_wait()
	assert_null(game.page())
	assert_eq([events.contest_slot, events.var_get(Gen3ScriptHost.VAR_0X8004)], [1, 1])


func test_backing_out_enters_nobody() -> void:
	_ask("choosecontestmon")
	game.page().finish({"action": "cancel"})
	_wait()
	assert_eq(events.var_get(Gen3ScriptHost.VAR_0X8004), Gen3GameSpecials.NOTHING_CHOSEN)


func test_the_appeals_and_the_results_have_their_pages() -> void:
	for row: Array in [["startcontest", Gen3ContestScreen], ["showcontestresults", Gen3ContestResults]]:
		_ask(row[0])
		assert_true(is_instance_of(game.page(), row[1]), row[0])
		game.page().finish({})
		_wait()
		assert_null(game.page())
	assert_eq(game.problems, [])


func test_a_portrait_hangs_where_its_number_says() -> void:
	for row: Array in [[RomRegistry.EMERALD, "showcontestpainting"], [RomRegistry.RUBY, "showcontestwinner"]]:
		_open(row[0])
		var winners := Gen3ContestWinners.new(game.data, events)
		events.contest.portrait = winners.sketch(events.contest)
		winners.give(events.contest)
		for shown: Array in [[0, Gen3ContestPainting.ARTIST, "A"], [1, Gen3ContestPainting.LOBBY, "OLD 0"], [8, Gen3ContestPainting.LOBBY, "OLD 7"], [11, Gen3ContestPainting.MUSEUM, "A"]]:
			_ask(row[1], [shown[0]])
			var page: Gen3ContestPainting = game.page()
			assert_eq([page.place, page.portrait["nickname"]], [shown[1], shown[2]], str(row, shown))
			page.finish({})
			_wait()
