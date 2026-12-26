extends Gen4FieldTest
## Relay Run and Pennant Capture, on invented courses and with invented numbers, and the arithmetic they share.

const ONE: int = Gen4Fixed.ONE
const UP: Vector2i = Gen4Pad.NO_TOUCH
const RELAY: Array[int] = [5, 100, 20, 20, 10, 8, 4, 2] ## The same for every star: a flick counts half.
const PENNANT: Array[int] = [5, 20, 20, 10, 8]
const BLOCK := Vector2i(256, 256)
const NEVER: int = 100000


static func _numbers(of: Array[int]) -> PackedByteArray:
	var out: Array = []
	for number: int in of:
		for star: int in Gen4AthleticsArena.STARS:
			out.append(number)
	return bytes_of(out, 4)


func _relay(obstacles: Array[Vector3i] = []) -> Gen4RelayRun: ## With rivals that stay where they are.
	var game := Gen4RelayRun.new(Gen3Random.new(), PackedByteArray(), _numbers(RELAY))
	game.obstacles = obstacles
	for index: int in Gen4AthleticsArena.TEAMS * Gen4AthleticsArena.TEAM:
		game.add(index / Gen4AthleticsArena.TEAM, [2, 2, 2, 2] as Array[int], Vector2i(-8, -4), 8)
	game._due = NEVER
	return game


func _pennants() -> Gen4PennantCapture:
	var course := PackedByteArray()
	course.resize(Gen4PennantCapture.PARASOLS * 2)
	course.append_array([BLOCK.x / 8, BLOCK.y / 8])
	course.resize((Gen4PennantCapture.PARASOLS + Gen4PennantCapture.PLACES) * 2)
	for place: int in Gen4PennantCapture.PLACES:
		course.append_array([20 + place % 5 * 5, 20 + place / 5 * 6])
	var game := Gen4PennantCapture.new(Gen3Random.new(), course, _numbers(PENNANT))
	for index: int in Gen4AthleticsArena.TEAMS * Gen4AthleticsArena.TEAM:
		game.add(index / Gen4AthleticsArena.TEAM, [2, 2, 2, 2] as Array[int], Vector2i(-8, 0), 8)
	game._due = NEVER
	return game


static func _all_of(game: Gen4AthleticsArena, what: int, team: int = 0) -> Array:
	return game.events.filter(func(row: Array) -> bool: return row[0] == what and row[1] == team)


static func _place(one: Gen4AthleticsArena.Racer, at: Vector2i, pace: Vector2i = Vector2i.ZERO) -> void:
	one.at = at * ONE
	one.pace = pace * ONE


# --- Arithmetic and walls ----------------------------------------------------------------------------------------------

func test_numbers_with_twelve_bits_after_the_point() -> void:
	assert_eq([Gen4Fixed.times(3 * ONE, ONE / 2), Gen4Fixed.ratio(ONE, 2 * ONE), Gen4Fixed.ratio(ONE, 0)], [3 * ONE / 2, ONE / 2, 0])
	assert_eq([Gen4Fixed.length(Vector2i(3, 4) * ONE), Gen4Fixed.root(9 * ONE)], [5 * ONE, 3 * ONE])
	assert_eq([Gen4Fixed.unit(Vector2i(0, -5) * ONE), Gen4Fixed.unit(Vector2i.ZERO)], [Vector2i(0, -ONE), Vector2i.ZERO])
	assert_eq(Gen4Fixed.limited(Vector2i(9, 0) * ONE, 4 * ONE), Vector2i(4, 0) * ONE)
	assert_eq(Gen4Fixed.limited(Vector2i(3, 0) * ONE, 4 * ONE), Vector2i(3, 0) * ONE)
	assert_eq(Gen4Fixed.wrapped(0x80000000), -0x80000000)


func test_where_two_lines_cross() -> void:
	assert_eq(Gen4Fixed.crossing(Vector2i(0, 4), Vector2i(10, 4), Vector2i(5, 0), Vector2i(5, 9)), [Vector2i(5, 4)])
	assert_eq(Gen4Fixed.crossing(Vector2i(0, 4), Vector2i(10, 4), Vector2i(15, 0), Vector2i(15, 9)), [])


func test_a_wall_stops_one_at_its_edge_its_corner_and_from_inside() -> void:
	var box := Rect2i(100, 100, 32, 32)
	var met := func(from: Vector2i, to: Vector2i) -> Array: return Gen4AthleticsArena._meet(from * ONE, to * ONE, 8, box)
	assert_eq(met.call(Vector2i(116, 80), Vector2i(116, 95)), [Gen4AthleticsArena.Met.EDGE, Vector2i(116, 92) * ONE])
	assert_eq(met.call(Vector2i(150, 116), Vector2i(136, 116)), [Gen4AthleticsArena.Met.EDGE + 1, Vector2i(140, 116) * ONE])
	assert_eq(met.call(Vector2i(90, 90), Vector2i(95, 95))[0], Gen4AthleticsArena.Met.CORNER)
	assert_eq(met.call(Vector2i(116, 106), Vector2i(116, 105)), [Gen4AthleticsArena.Met.INSIDE, Vector2i(116, 92) * ONE])
	assert_eq(met.call(Vector2i(60, 60), Vector2i(70, 70)), [Gen4AthleticsArena.Met.NOTHING])


# --- Relay Run -----------------------------------------------------------------------------------------------------------

func _flick(game: Gen4AthleticsArena, from: Vector2i, by: Vector2i, held: int = 1) -> void:
	for step: int in held:
		game.call(&"step", from)
	game.call(&"step", from + by)
	game.call(&"step", UP)


func test_a_flick_makes_one_run_until_it_stands_again() -> void:
	var game: Gen4RelayRun = _relay()
	var one: Gen4RelayRun.Runner = game.runners[0]
	_flick(game, Vector2i(80, 60), Vector2i(40, 0))
	assert_eq(_all_of(game, Gen4RelayRun.Did.DASHED).size(), 1)
	assert_eq(one.at, Vector2i(8, Gen4RelayRun.FIRST_LANE) * ONE, "As fast as it can.")
	for step: int in 30:
		game.step(UP)
	assert_eq([one.pace, one.gait], [Vector2i.ZERO, Gen4RelayRun.Gait.STANDS])
	var there: Vector2i = one.at
	_flick(game, Vector2i(80, 60), Vector2i(40, 0), Gen4AthleticsArena.FLICK + 1)
	assert_eq(one.at, there, "Nor is a pen held too long a flick.")


func test_who_is_spent_rests_and_the_next_takes_over() -> void:
	var game: Gen4RelayRun = _relay()
	var one: Gen4RelayRun.Runner = game.runners[0]
	one.one().stamina = 0.5
	one.pace = Vector2i(4, 0) * ONE
	one.gait = Gen4RelayRun.Gait.RUNS
	game.step(UP)
	assert_eq([_all_of(game, Gen4RelayRun.Did.SPENT).size(), one.one().state], [1, Gen4RelayRun.State.SPENT])
	for step: int in RELAY[Gen4RelayRun.Number.REST]:
		game.step(UP)
	assert_eq([one.one().state, one.one().stamina], [Gen4RelayRun.State.TIRED, Gen4RelayRun.REST_LEVEL])
	game.step(Gen4RelayRun.SWITCH.get_center())
	assert_eq([_all_of(game, Gen4RelayRun.Did.SWITCHED).size(), game.pressed], [1, 2])
	for step: int in Gen4RelayRun.AWAY[0] + Gen4RelayRun.RETURNS:
		assert_gt(one.swapping, 0)
		game.step(UP)
	assert_eq([one.swapping, one.mon, one.breathless], [0, 1, false])


func test_laps_count_over_the_line_only() -> void:
	var game: Gen4RelayRun = _relay()
	var one: Gen4RelayRun.Runner = game.runners[0]
	_place(one, Vector2i(1023, 67), Vector2i(4, 0))
	game.step(UP)
	assert_eq([one.laps, one.far(), _all_of(game, Gen4RelayRun.Did.ARRIVED).size()], [1, 1027, 1])
	_place(one, Vector2i(1, 67), Vector2i(-4, 0))
	game.step(UP)
	assert_eq([one.laps, one.behind], [0, false])
	_place(one, Vector2i(1, 67), Vector2i(-4, 0))
	game.step(UP)
	_place(one, Vector2i(1023, 67), Vector2i(4, 0))
	game.step(UP)
	assert_eq([one.laps, one.behind], [0, false], "It has only come back to where it began.")


func test_rough_ground_slows_and_a_wall_turns_one_back() -> void:
	var game: Gen4RelayRun = _relay([Vector3i(200, 67, Gen4RelayRun.ROUGH), Vector3i(400, 67, 2)] as Array[Vector3i])
	var one: Gen4RelayRun.Runner = game.runners[0]
	_place(one, Vector2i(200, 67), Vector2i(8, 0))
	game.step(UP)
	assert_between(one.pace.x, ONE, RELAY[Gen4RelayRun.Number.MOST_ROUGH] * ONE)
	_place(one, Vector2i(374, 67), Vector2i(8, 0))
	game.step(UP)
	assert_eq(one.at.x / ONE, 376, "Its radius from the wall.")
	assert_lt(one.pace.x, 0)


func test_who_runs_into_another_pushes_it_on() -> void:
	var game: Gen4RelayRun = _relay()
	_place(game.runners[0], Vector2i(100, 100), Vector2i(8, 0))
	_place(game.runners[1], Vector2i(120, 100))
	game.step(UP)
	assert_eq(_all_of(game, Gen4RelayRun.Did.BUMPED).size(), 1)
	assert_eq([game.runners[0].pace, game.runners[1].pace.y], [Vector2i.ZERO, 0])
	assert_gt(game.runners[1].pace.x, 0)
	assert_gt(game.runners[0].still, game.runners[1].still)


func test_the_rivals_run_by_themselves() -> void:
	for game: Gen4AthleticsArena in [_relay(), _pennants()] as Array[Gen4AthleticsArena]:
		var from: Array = game._racers.map(func(one: Gen4AthleticsArena.Racer) -> Vector2i: return one.at)
		game._due = 0
		for step: int in 40:
			game.call(&"step", UP)
		var stayed: Array = range(Gen4AthleticsArena.TEAMS).filter(func(team: int) -> bool: return game._racers[team].at == from[team])
		assert_eq(stayed, [0], "All but the player's.")


# --- Pennant Capture -------------------------------------------------------------------------------------------------------

func test_a_pennant_brought_home_counts_and_calls_the_next() -> void:
	var game: Gen4PennantCapture = _pennants()
	var one: Gen4PennantCapture.Runner = game.runners[0]
	_place(one, game.places[4])
	game.step(UP)
	assert_eq([one.carried, _all_of(game, Gen4PennantCapture.Did.PICKED).size()], [1, 1])
	assert_eq(game.pennants, [0, 1, 2, 3, Gen4PennantCapture.SHOWN] as Array[int], "The next one comes up.")
	_place(one, Vector2i(240, 412))
	game.step(UP)
	assert_eq([one.carried, one.counting, one.way, game.total(0)], [0, true, Gen4PennantCapture.Way.DOWN, 1])
	for step: int in Gen4PennantCapture.ROUNDS * (Gen4PennantCapture.ROUND + 1):
		game.step(UP)
	assert_eq([one.score, one.left, one.mon], [1, 0, 0])
	for step: int in Gen4PennantCapture.AWAY[0] + Gen4PennantCapture.RETURNS:
		game.step(UP)
	assert_eq([one.mon, one.counting, one.way], [1, false, Gen4PennantCapture.Way.UP])


func test_nobody_carries_more_than_nine() -> void:
	var game: Gen4PennantCapture = _pennants()
	game.runners[0].carried = Gen4PennantCapture.MOST_CARRIED
	_place(game.runners[0], game.places[4])
	var told: int = 0
	for step: int in 3:
		game.step(UP)
		told += _all_of(game, Gen4PennantCapture.Did.FULL).size()
	assert_eq([game.runners[0].carried, game.pennants[4], told], [Gen4PennantCapture.MOST_CARRIED, 4, 1])


func test_running_into_ones_back_takes_two() -> void:
	for is_behind: bool in [true, false]:
		var game: Gen4PennantCapture = _pennants()
		var fast: Gen4PennantCapture.Runner = game.runners[0]
		var slow: Gen4PennantCapture.Runner = game.runners[1]
		_place(fast, Vector2i(300, 330), Vector2i(0, -8))
		_place(slow, Vector2i(300, 312), Vector2i(0, -1))
		slow.carried = 3
		slow.way = Gen4PennantCapture.Way.UP if is_behind else Gen4PennantCapture.Way.LEFT
		game.step(UP)
		assert_eq(_all_of(game, Gen4PennantCapture.Did.BUMPED).size(), 1)
		assert_eq([fast.carried, slow.carried, slow.down > 0], [2, 1, true] if is_behind else [0, 3, false])


func test_the_field_ends_everywhere_but_at_home() -> void:
	var game: Gen4PennantCapture = _pennants()
	var one: Gen4PennantCapture.Runner = game.runners[0]
	for from: Vector2i in [Vector2i(160, 390), Vector2i(240, 390)]:
		_place(one, from, Vector2i(0, 8))
		game.step(UP)
		assert_eq(one.at.y / ONE, 392 if from.x == 160 else 398)
	_place(one, BLOCK + Vector2i(0, 26), Vector2i(0, -8))
	game.step(UP)
	assert_eq(one.at / ONE, BLOCK + Vector2i(0, 24))
	assert_gt(one.pace.y, 0, "Back from a wall.")
