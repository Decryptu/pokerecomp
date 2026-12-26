extends Gen4FieldTest
## The Pokéathlon as it is run, with invented athletes: what a course adds up, and the rules of its events.

const JUMP: int = 4
const NOBODY := Vector2i(-1, -1)
const NUMBERS: int = 35 ## Of Disc Catch: five for each of its rows.


class Letters: ## One letter of three rows, each in its own colour.
	extends Gen4Font

	func width(_character: String) -> int:
		return 4

	func glyph(_character: String, _ink: int = INK, _shadow: int = SHADOW, _paper: int = PAPER) -> Array:
		var image := Image.create_from_data(4, 3, false, Image.FORMAT_R8, PackedByteArray([1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3]))
		return [image, Gen4Window.mask(image)]


func _stadium() -> Cartridge: ## A hundred opponents, whose three are the species after their number.
	var out := Cartridge.new()
	out.id = RomRegistry.HEARTGOLD
	out.members = {
		Gen4AthleticsRun.OPPONENTS: range(100).map(func(number: int) -> PackedByteArray: return bytes_of([number + 1, number + 2, number + 3, number % 5])),
		&"table/athlete_pictures": [bytes_of(range(100))], &"table/performance_members": [bytes_of(range(600).map(func(_species: int) -> int: return 0))],
		&"table/performance_natures": [PackedByteArray()], Gen4Performance.ARCHIVE: [PackedByteArray([2, 2, 2, 2, 2, 0, 0, 0, 0, 0, 4, 0, 4, 0, 4, 0, 4, 0, 4])],
	}
	return out


func _run_of(advanced: bool = false, state: Gen4State = Gen4State.new(RomRegistry.HEARTGOLD)) -> Gen4AthleticsRun:
	var mons: Array[Dictionary] = []
	for species: int in [25, 59, 4]:
		mons.append({"species": species, "form": 0, "personality": 0x1234, "trainer_id": 1, "nickname": ""})
	return Gen4AthleticsRun.new(state, _stadium(), JUMP, advanced, mons, 1)


func test_three_opponents_of_the_course_are_drawn() -> void:
	for advanced: bool in [false, true]:
		var first: Array = _run_of(advanced).teams.slice(1).map(func(team: Dictionary) -> int: return int(team["mons"][0]["species"]) - 1)
		assert_eq(first.size(), 3)
		for number: int in first:
			assert_between(number, 20 + 50 * int(advanced), 24 + 50 * int(advanced))
			assert_eq(first.count(number), 1)


func test_each_event_has_its_points() -> void:
	var asked: Array = [[0, 3990], [1, 20], [4, 0], [4, 8], [4, 24], [5, 51], [6, 12288], [7, 41], [1, 90]]
	assert_eq(asked.map(func(row: Array) -> int: return Gen4AthleticsRun.points_for(row[0], row[1])), [86, 60, 30, 76, 108, 14, 120, 61, 200])
	var run_of: Gen4AthleticsRun = _run_of()
	run_of.finish(Gen4AthleticsRun.GOAL_ROLL, [3, 5, 3, 0] as Array[int])
	assert_eq(run_of.results[0]["points"], [85, 125, 85, 60], "By the place, and five for each goal.")
	run_of.finish(Gen4Athletics.HURDLES, [900, 1200, 900, 700] as Array[int])
	assert_eq(run_of.event_places(1), [1, 3, 1, 0], "The least time is the best.")
	assert_eq(Gen4AthleticsRun.ranking(run_of.event_places(1)), [3, 0, 2, 1])


func test_the_closing_prizes() -> void:
	var run_of: Gen4AthleticsRun = _run_of()
	assert_eq(run_of.challenge(0), 75 - 15 * 3)
	run_of.did(0, 1, Gen4AthleticsRun.Did.FELL)
	run_of.did(2, 0, Gen4AthleticsRun.Did.SCORED, 7)
	run_of.did(3, 2, Gen4AthleticsRun.Did.SCORED, 7)
	assert_eq(run_of.flawless().size(), 11)
	assert_false(Vector2i(0, 1) in run_of.flawless())
	assert_eq(run_of.foremost(Gen4AthleticsRun.Did.SCORED), [Vector2i(2, 0), Vector2i(3, 2)] as Array[Vector2i])
	assert_eq(run_of.effort(), Gen4AthleticsRun.NO_EFFORT)
	run_of.did(1, 1, Gen4AthleticsRun.Did.TACKLED)
	assert_eq(Gen4AthleticsRun.EFFORTS[run_of.effort()], Gen4AthleticsRun.Did.TACKLED)
	run_of.prize(0, 10)
	run_of.prize(1, 10)
	assert_eq([run_of.bonuses, run_of.tied()], [1, true])
	run_of.decide()
	assert_eq(run_of.place(), 0 if run_of.winner == 0 else 1)


func test_a_course_leaves_its_records_and_points() -> void:
	var state := Gen4State.new(RomRegistry.HEARTGOLD)
	var run_of: Gen4AthleticsRun = _run_of(false, state)
	run_of.finish(5, [350, 70, 35, 0] as Array[int])
	run_of.finish(4, [0, 10, 20, 5] as Array[int])
	run_of.did(0, 0, Gen4AthleticsRun.Did.JUMPED, 12)
	run_of.award(0, 130)
	run_of.award(1, 130)
	run_of.winner = 1
	var book := Gen4Athletics.new(state)
	assert_eq(run_of.keep(book), {"points": 130, "earned": 130, "place": 1}, "A tie that was drawn for another.")
	assert_eq([book.total(JUMP), book.medals(25), state.extra["athlete_points"]], [0, 0, 130])
	assert_eq([book.times(5), book.times(4), book.rows(5)[0]["score"], book.firsts(5), book.won(5), book.won(4)], [1, 1, 350, 100, 1, 0])
	assert_eq([Gen4Athletics.Counter.JOINED, Gen4Athletics.Counter.JUMPS, Gen4Athletics.Counter.EVENT_LASTS].map(book.counter), [1, 12, 1])


func test_a_course_that_was_won_gives_medals_and_a_statue() -> void:
	var state := Gen4State.new(RomRegistry.HEARTGOLD)
	var run_of: Gen4AthleticsRun = _run_of(false, state)
	run_of.finish(5, [350, 70, 35, 0] as Array[int])
	run_of.award(0, 130)
	run_of.winner = 0
	var book := Gen4Athletics.new(state)
	assert_true(run_of.is_record(book))
	assert_eq(run_of.keep(book)["place"], 0)
	assert_eq([book.total(JUMP), book.medals(59), book.medals(1), book.kept()["statues"].size()], [130, 1 << JUMP, 0, 3])
	assert_eq(book.course(JUMP)["scores"], [100, 0, 0], "Nothing for the events it went without.")
	assert_false(run_of.is_record(book), "Its own record is not beaten again.")


func test_the_dome_is_beaten_once_every_record_of_its_own_is() -> void:
	var state := Gen4State.new(RomRegistry.HEARTGOLD)
	var book := Gen4Athletics.new(state)
	for event: int in Gen4Athletics.EVENTS:
		book.own()["solo"][event]["rows"] = [{"score": Gen4Athletics.HOUSE_MARKS[event] + (-1 if event == Gen4Athletics.HURDLES else 1), "mons": []}]
	book.own()["solo"][5]["rows"] = []
	for score: int in [Gen4Athletics.HOUSE_MARKS[5], Gen4Athletics.HOUSE_MARKS[5] + 1]:
		assert_false(state.flag(Gen4Athletics.GOALS[2]), "Not by a score that is only as good.")
		var run_of: Gen4AthleticsRun = _run_of(false, state)
		run_of.finish(5, [score, 0, 0, 0] as Array[int])
		run_of.keep(book)
	assert_true(state.flag(Gen4Athletics.GOALS[2]))
	assert_false(book.has_trophy(5), "Its trophy asks for more.")


func test_a_course_has_its_three_events() -> void:
	assert_eq(_run_of().events, [5, 4, 0] as Array[int])
	for course: Array in Gen4Athletics.EVENTS_OF:
		assert_eq([course.size(), course.all(func(event: int) -> bool: return event < Gen4AthleticsCoursePage.pages.size())], [3, true])


func test_the_script_learns_what_a_course_came_to() -> void:
	for given_up: bool in [false, true]:
		var on: Gen4Field = field(cartridge(RomRegistry.HEARTGOLD, [[["pokeathlon", 0, 1, JUMP, 0x4000, 0x4001, 0x4002, 0x4003], ["end"]]]))
		on.scripts.start(1)
		var rows: Array[Dictionary] = run(on, [{} if given_up else {"points": 321, "earned": 300, "place": 2}])
		var asked: Dictionary = rows.filter(func(row: Dictionary) -> bool: return row.kind == "screen")[0]
		assert_eq([asked["course"], asked["advanced"]], [JUMP, true])
		assert_eq(range(4).map(func(index: int) -> int: return on.state.variable(0x4000 + index)), [1, 0, 0, 0] if given_up else [0, 321, 300, 2])
		on.close()


func test_a_name_of_the_results_is_only_higher() -> void:
	var window: Gen4Window = autofree(Gen4Window.new(Vector2i(2, 1)))
	assert_eq(window.put_glyph(Letters.new(), "a", Vector2i.ZERO, true), 4)
	assert_eq(range(5).map(func(y: int) -> int: return window.pixels.get_data()[y * 16]), [1, 2, 3, 3, window.pixels.get_data()[15]])
	assert_eq(window.pixels.get_data()[4], window.pixels.get_data()[15], "No wider than others.")


# --- Lamp Jump -----------------------------------------------------------------------------------------------------

func _band(lamps: Array = []) -> Gen4LampJump: ## Three of middling stars at 64, 128 and 192.
	var out := Gen4LampJump.new(Gen3Random.new(), bytes_of(lamps))
	var numbers: PackedByteArray = bytes_of([12, 12, 12, 12, 12, 30, 30, 30, 30, 30, 12, 12, 12, 12, 12], 4)
	for x: int in [64, 128, 192]:
		out.add(x, numbers, Vector3i(2, 2, 2), 8, 8)
	return out


func _highest(game: Gen4LampJump, index: int, steps: int = 90) -> int:
	var out: int = 0
	for step: int in steps:
		game.step()
		out = maxi(out, game.mons[index]["height"])
	return out


func test_a_deeper_pull_jumps_higher() -> void:
	var heights: Array = []
	for pull: int in [20, 60, 112, 180, -30]:
		var game: Gen4LampJump = _band()
		game.pull(1, Vector2i(0, pull))
		heights.append(_highest(game, 1))
	assert_lt(heights[0], heights[1])
	assert_lt(heights[1], heights[2])
	assert_eq(heights[2], heights[3], "It goes down no farther.")
	assert_eq(heights[4], 0, "Nobody is thrown by a pull up.")


func test_a_pull_aside_jumps_to_the_other_side() -> void:
	var game: Gen4LampJump = _band()
	game.pull(1, Vector2i(-40, 100))
	_highest(game, 1, 40)
	assert_gt(game.place(1).x, 128)


func test_lamps_of_one_jump_count_ever_more() -> void:
	var game: Gen4LampJump = _band([16, 31, 16, 29, 16, 27])
	game._relight = 1000
	game.lit.fill(true)
	game.pull(1, Vector2i(0, 112))
	_highest(game, 1)
	assert_eq(game.points(), 1 + 2 + 3)
	assert_eq(game.lit, [false, false, false] as Array[bool])


func test_two_that_meet_are_dazed_and_pushed_apart() -> void:
	var game: Gen4LampJump = _band()
	game.mons[1]["x"] = 74 * Gen4LampJump.PIXEL
	game.step()
	assert_gt(int(game.mons[0]["daze"]), 0)
	assert_gt(int(game.mons[1]["daze"]), 0)
	assert_eq(game.events.filter(func(row: Array) -> bool: return row[0] == Gen4LampJump.Did.DAZED).size(), 1)
	assert_gt(game.place(1).x - game.place(0).x, 16)
	game = _band()
	game.mons[0].merge({"x": 76 * Gen4LampJump.PIXEL, "pulled": true, "flying": true, "height": 5 * Gen4LampJump.HIGH_PIXEL}, true)
	game.mons[1]["x"] = 76 * Gen4LampJump.PIXEL
	game._meet(0, 1)
	assert_eq([game.place(0).x, game.place(1).x], [60, 92], "One in the air as well, unless both are.")


# --- Disc Catch ----------------------------------------------------------------------------------------------------

func _stage() -> Gen4DiscCatch: ## The player's three alone, and no disc for a while.
	var out := Gen4DiscCatch.new(Gen3Random.new())
	var numbers: PackedByteArray = bytes_of(range(NUMBERS).map(func(index: int) -> int: return [7, 5, 40, 40, 0, 0, 0][index / 5]), 4)
	for y: int in [40, 88, 136]:
		out.add(Vector2i(60, y), Vector2i(8, 8), 8, false, numbers, Vector3i(2, 2, 2))
	out._pause = 100000
	return out


func test_the_stage_is_worth_more_toward_the_front() -> void:
	assert_eq([40, 88, 140, 170].map(func(y: int) -> int: return Gen4DiscCatch.part(Vector2i(128, y))), [0, 1, 2, 3])
	assert_eq(Gen4DiscCatch.part(Vector2i(10, 68)), 1, "The next part reaches up at the sides.")
	assert_eq(Gen4DiscCatch.across(0, 3), 128)
	assert_lt(Gen4DiscCatch.across(400, 0), Gen4DiscCatch.across(400, 14))


func test_a_short_touch_jumps_and_a_long_one_leads() -> void:
	var game: Gen4DiscCatch = _stage()
	game.step(60, Vector2i(60, 80), true)
	game.step(60)
	game.step(60)
	assert_eq(game.mons[1]["state"], Gen4DiscCatch.State.JUMPING)
	assert_gt(int(game.lift(1)["up"]), 0)
	game = _stage()
	game.step(60, Vector2i(60, 80), true)
	for step: int in 20:
		game.step(60, Vector2i(120, 80))
	game.step(60)
	assert_between(game.ground(1).x, 112, 128)
	assert_eq(game.mons[1]["state"], Gen4DiscCatch.State.STANDING)


func test_a_jump_still_asked_for_is_seen_again_at_once() -> void:
	var game: Gen4DiscCatch = _stage()
	var rose: Array[int] = []
	var half: int = game.mons[0]["half"]
	for step: int in half * 4:
		if step in [0, half * 2 - 3]:
			game._jump(0)
		game.step(60)
		if [Gen4DiscCatch.Did.ROSE, 0] in game.events:
			rose.append(step)
	assert_eq(rose, [0, half * 2 + 1] as Array[int])


func test_whoever_cannot_jump_is_told_once() -> void:
	var game: Gen4DiscCatch = _stage()
	game.mons[0]["jump"] = 0
	var told: Array = []
	game._jump(0)
	for step: int in Gen4DiscCatch.ASKED_FOR + 5:
		game.step(60)
		told.append_array(game.events.map(func(row: Array) -> bool: return row[2]))
	assert_eq(told.size(), Gen4DiscCatch.ASKED_FOR)
	assert_eq(told.count(true), 1)
	assert_eq(int(game.lift(0)["up"]), 0)


func test_a_disc_is_caught_by_whoever_jumps_under_it() -> void:
	for jumps: bool in [false, true]:
		var game: Gen4DiscCatch = _stage()
		game.discs[0].merge({"state": Gen4DiscCatch.Disc.COMING, "at": game.ground(2) + Vector2i(0, Gen4DiscCatch.SEA), "speed": 0}, true)
		if jumps:
			game._jump(2)
		game.step(60)
		assert_eq(game.scores[0], 3 if jumps else 0)
		assert_eq(game.events.any(func(row: Array) -> bool: return row[0] == Gen4DiscCatch.Did.CAUGHT), jumps)


func test_whoever_leaves_the_stage_comes_back_home() -> void:
	var game: Gen4DiscCatch = _stage()
	game.mons[1].merge({"at": Vector2i(4, 80) * Gen4Fixed.ONE, "target": Vector2i(4, 80) * Gen4Fixed.ONE}, true)
	game.step(60)
	assert_eq(game.events, [[Gen4DiscCatch.Did.FELL, 1, false]] as Array[Array])
	assert_false(game.active(1))
	for step: int in Gen4DiscCatch.AWAY_FOR + 1:
		game.step(60)
	assert_true(game.active(1))
	assert_eq(game.ground(1), Vector2i(60, 88))


func test_two_that_touch_push_each_other_away() -> void:
	var game: Gen4DiscCatch = _stage()
	game.mons[1].merge({"at": Vector2i(70, 32) * Gen4Fixed.ONE, "target": Vector2i(70, 32) * Gen4Fixed.ONE}, true)
	game.step(60)
	assert_lt(game.mons[0]["speed"].x, 0)
	assert_gt(game.mons[1]["speed"].x, 0)
	for step: int in 60:
		game.step(60)
	assert_eq([game.mons[0]["speed"], game.mons[1]["speed"]], [Vector2i.ZERO, Vector2i.ZERO])
	assert_gt(game.mons[1]["at"].x - game.mons[0]["at"].x, 16.0)
