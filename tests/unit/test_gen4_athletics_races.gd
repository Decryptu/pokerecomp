extends Gen4FieldTest
## The races of the Pokéathlon, on invented courses and with invented numbers.

const RISE: Array = [2, 6, 10, 12, 14, 0, 0, 0, 0]
const FALL: Array = [14, 12, 10, 6, 0, 0, 0, 0, 0]
const HURDLE: int = 60 ## The cell of the only one, in the first lane.


func _hurdles(cells: Array = [HURDLE], jump: int = 2) -> Gen4HurdleDash: ## Every star is a step of 5 up, 8 over and 5 down, at 4 pixels a step after 10 of them.
	var course := PackedByteArray()
	course.resize(Gen4HurdleDash.LANES * Gen4HurdleDash.CELLS)
	for cell: int in cells:
		course[cell] = 1
	var heights := PackedByteArray()
	for row: int in 10:
		heights.append_array(PackedByteArray(RISE if row < 5 else FALL))
	var numbers: Array = []
	for value: int in [5, 8, 30, 40]:
		for star: int in 5:
			numbers.append(value)
	var game := Gen4HurdleDash.new(Gen3Random.new(), course, heights, bytes_of(numbers, 4))
	for index: int in Gen4HurdleDash.LANES * 4:
		game.add(2, 2, jump, 1, 1)
	return game


func _run_to(game: Gen4HurdleDash, gap: int, lane: int = 0) -> void: ## Until a hurdle is so many rows before the runner, or less.
	for step: int in 400:
		if game.runners[lane].hurdles.any(func(hurdle: Gen4HurdleDash.Hurdle) -> bool: return hurdle.stands and Gen4HurdleDash.ROW - hurdle.row <= gap):
			return
		game.step()


func _told(game: Gen4HurdleDash, what: Gen4HurdleDash.Did) -> Array:
	return game.events.filter(func(row: Array) -> bool: return row[0] == what and row[1] == 0)


func test_a_hurdle_nobody_jumps_over_costs_time() -> void:
	var game: Gen4HurdleDash = _hurdles()
	_run_to(game, 8)
	for step: int in 4:
		game.step()
	var one: Gen4HurdleDash.Runner = game.runners[0]
	assert_eq(one.state, Gen4HurdleDash.State.FALLEN)
	assert_lt(one.far, game.runners[1].far)
	for step: int in Gen4HurdleDash.FALLS_FOR + 2:
		game.step()
	assert_eq(one.state, Gen4HurdleDash.State.RUNNING)
	assert_gt(one.pace.x, Gen4HurdleDash.SLOW)


func test_a_jump_just_before_a_hurdle_makes_one_faster() -> void:
	for gap: int in [20, 40]:
		var game: Gen4HurdleDash = _hurdles()
		_run_to(game, gap)
		game.step(0)
		assert_eq(_told(game, Gen4HurdleDash.Did.JUMPED).size(), 1)
		assert_eq(_told(game, Gen4HurdleDash.Did.DASHED).size(), int(gap == 20))
		for step: int in 20:
			game.step()
			assert_eq(_told(game, Gen4HurdleDash.Did.FELL), [])
		assert_eq(game.runners[0].pace.x, 5.0 if gap == 20 else 4.0)


func test_one_can_jump_on_from_a_hurdle() -> void:
	var game: Gen4HurdleDash = _hurdles([HURDLE])
	_run_to(game, 72)
	game.step(0)
	var one: Gen4HurdleDash.Runner = game.runners[0]
	while one.part != Gen4HurdleDash.Part.DOWN or one.steps < 1:
		game.step()
	game.step(0)
	var on: Array = _told(game, Gen4HurdleDash.Did.JUMPED_ON)
	for step: int in 4:
		game.step()
		on.append_array(_told(game, Gen4HurdleDash.Did.JUMPED_ON))
	assert_eq(on.size(), 1)
	assert_eq([one.state, one.dashes], [Gen4HurdleDash.State.JUMPING, 1])


func test_without_a_star_for_jumps_one_digs() -> void:
	var game: Gen4HurdleDash = _hurdles([HURDLE], 0)
	_run_to(game, 20)
	game.step(0)
	assert_eq([_told(game, Gen4HurdleDash.Did.DUG).size(), _told(game, Gen4HurdleDash.Did.DASHED).size()], [1, 0], "Which makes nobody faster.")
	assert_lt(game.runners[0].size, 1.01)
	for step: int in 20:
		game.step()
	assert_eq([game.runners[0].state, game.runners[0].hurdles[0].stands], [Gen4HurdleDash.State.RUNNING, true])


func test_the_first_to_arrive_leads_and_the_rest_are_guessed() -> void:
	var game: Gen4HurdleDash = _hurdles()
	while not game.arrived():
		game.step()
	assert_eq(game.clock, game.elapsed)
	assert_lt(game.ranks()[1], game.ranks()[0], "Whose lane has the hurdle.")
	assert_eq(game.score(0) % 3, 0, "Tenths of a second.")
	assert_between(game.runners[0].arrived * 3 - game.score(0), -200, 200)
	var shown: int = game.clock
	game.runners[3].arrived = -1
	game.runners[3].far = Gen4HurdleDash.LENGTH - 41
	assert_eq(game.time(3), game.elapsed + 11)
	for step: int in 140:
		game.step()
	assert_eq([game.stopped(), game.clock], [true, shown])


func test_dust_rises_by_the_dashes_and_seldom_from_one_who_fell() -> void:
	var game: Gen4HurdleDash = _hurdles([])
	var one: Gen4HurdleDash.Runner = game.runners[0]
	for row: Array in [[Gen4HurdleDash.State.RUNNING, 0, 8], [Gen4HurdleDash.State.RUNNING, 4, 4], [Gen4HurdleDash.State.FALLEN, 0, 24]]:
		var steps: int = 0
		one.dust = 0
		while steps == 0 or _told(game, Gen4HurdleDash.Did.DUSTED).is_empty():
			one.state = row[0]
			one.steps = 0
			one.dashes = row[1]
			game.step()
			steps += 1
		assert_eq(steps, row[2])


func test_an_opponent_that_has_arrived_meets_the_next_lanes_hurdles() -> void:
	for beyond: int in [0, 5]:
		var game: Gen4HurdleDash = _hurdles([Gen4HurdleDash.CELLS + 5] if beyond > 0 else [])
		var one: Gen4HurdleDash.Runner = game.runners[Gen4HurdleDash.LANES]
		one.luck = Vector2i(0, 100)
		one.far = Gen4HurdleDash.LENGTH - 4
		one.pace.x = 4.0
		for step: int in 20:
			game.step()
		assert_eq(one.arrived, 1)
		assert_eq(one.state, Gen4HurdleDash.State.FALLEN if beyond > 0 else Gen4HurdleDash.State.RUNNING)
