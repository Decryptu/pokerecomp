extends Gen4FieldTest
## Snow Throw, Goal Roll and Block Smash with invented numbers, what draws them, and the faster pen of the stick.

const ONE: int = Gen4Fixed.ONE
const UP: Vector2i = Gen4Pad.NO_TOUCH
const TWELVE: int = Gen4Athletics.TEAM * 4
const NEVER: int = 100000
const THROWS: Array[int] = [10, 10, 1, 1] ## A throw's rest and its force are tenths.
const ROLLS: Array[int] = [0, 0, 100, 20, 60, 90] ## The first ten rows are not read.
const SMASHES: Array[int] = [40, 40, 1]


static func _rows(of: Array[int]) -> PackedByteArray: ## The same for every star.
	var out: Array = []
	for number: int in of:
		for star: int in Gen4AthleticsArena.STARS:
			out.append(number)
	return bytes_of(out, 4)


# --- Snow Throw ----------------------------------------------------------------------------------------------------------

func _snow() -> Gen4SnowThrow: ## With rivals that do nothing.
	var game := Gen4SnowThrow.new(Gen3Random.new())
	for index: int in TWELVE:
		game.add([2, 2, 2, 2] as Array[int], _rows(THROWS))
	game._due = -NEVER
	return game


static func _pen_at(place: Vector2) -> Vector2i: ## Where the touch screen shows a place of the field.
	var best := Vector2i.ZERO
	var least: float = INF
	for x: int in range(0, Gen4Surface.SIZE.x, 2):
		for y: int in range(0, Gen4Surface.SIZE.y, 2):
			var far: float = (Vector2(Gen4SnowThrow.field(Vector2i(x, y))) / ONE).distance_to(place)
			if far < least:
				least = far
				best = Vector2i(x, y)
	return best


func test_a_ball_of_snow_grows_by_taps_and_flies_by_a_stroke_upwards() -> void:
	var game: Gen4SnowThrow = _snow()
	var ball: Gen4SnowThrow.Snow = game.balls[1]
	var own: Vector2i = _pen_at(Gen4SnowThrow.PLACES[1])
	for tap: int in Gen4SnowThrow.GROWN + 1:
		game.step(own)
		game.step(UP)
		assert_eq([ball.state, ball.grown], [Gen4SnowThrow.Ball.HELD, mini(tap + 1, Gen4SnowThrow.GROWN)])
	assert_eq(ball.size, Gen4SnowThrow.FORCES.size() - 1)
	game.step(own)
	game.step(_pen_at(Vector2(Gen4SnowThrow.PLACES[1]) - Vector2(0, 9)))
	game.step(UP)
	assert_eq(ball.state, Gen4SnowThrow.Ball.FLIES)
	assert_lt(ball.pace.y, 0)
	for step: int in Gen4SnowThrow.SIDE:
		game.step(UP)
	assert_eq(ball.state, Gen4SnowThrow.Ball.NONE)


func test_who_is_hit_loses_strength_and_whoever_threw_has_a_point() -> void:
	var game: Gen4SnowThrow = _snow()
	var foe: int = Gen4Athletics.TEAM
	for from: int in [0, foe + 1]:
		var ball: Gen4SnowThrow.Snow = game.balls[from]
		ball.state = Gen4SnowThrow.Ball.FLIES
		ball.at = Gen4SnowThrow.PLACES[foe] * ONE - Vector2i(ONE if from == 0 else 40 * ONE, 0)
		ball.pace = Vector2i(ONE, 0)
	game.step(UP)
	assert_eq([game.points(0), game.points(1), game.balls[0].state], [1, 0, Gen4SnowThrow.Ball.BREAKS])
	assert_eq(game.mons[foe].stamina, Gen4SnowThrow.STAMINA - Gen4SnowThrow.COSTS - THROWS[3])
	assert_eq(game.mons[foe].dazed, 0, "Not more than it takes.")
	game.balls[2].state = Gen4SnowThrow.Ball.FLIES
	game.balls[2].at = Gen4SnowThrow.PLACES[foe] * ONE
	game.step(UP)
	assert_gt(game.mons[foe].dazed, 0)
	assert_eq(game.events, [foe] as Array[int])


func test_balls_of_snow_that_meet_are_both_lost() -> void:
	var game: Gen4SnowThrow = _snow()
	for from: int in [0, 5, 7]:
		game.balls[from].state = Gen4SnowThrow.Ball.FLIES
		game.balls[from].at = Vector2i(30 + from, 32) * ONE if from < 7 else Vector2i(50, 32) * ONE
	game.balls[5].at = Vector2i(32, 32) * ONE
	game.step(UP)
	assert_eq([0, 5, 7].map(func(from: int) -> int: return game.balls[from].state), [Gen4SnowThrow.Ball.BREAKS, Gen4SnowThrow.Ball.BREAKS, Gen4SnowThrow.Ball.FLIES])


func test_the_best_throw_straight() -> void:
	var game: Gen4SnowThrow = _snow()
	assert_eq(game._astray(Vector2i(0, -ONE), 0), Vector2i(0, -ONE))


# --- Goal Roll -----------------------------------------------------------------------------------------------------------

func _goals() -> Gen4GoalRoll: ## With rivals that stay where they are.
	var speeds := PackedByteArray()
	speeds.resize(Gen4GoalRoll.ROLLS * Gen4AthleticsArena.STARS * 2)
	speeds.fill(8)
	var numbers := PackedByteArray()
	numbers.resize(Gen4GoalRoll.Number.STRENGTH * 4)
	numbers.append_array(_rows([ROLLS[2], ROLLS[3], ROLLS[4], ROLLS[5]] as Array[int]))
	var game := Gen4GoalRoll.new(Gen3Random.new(), speeds)
	for index: int in TWELVE:
		game.add(Gen4GoalRoll.PLACES[index], Vector4i(2, 2, 2, 2), numbers, 0, 8)
	game._waits = {}
	for index: int in range(Gen4GoalRoll.TEAM, TWELVE):
		game._waits[index] = NEVER
	return game


func test_a_short_stroke_is_a_dash_and_a_long_one_a_walk() -> void:
	for held: int in [2, Gen4GoalRoll.QUICK + 4]:
		var game: Gen4GoalRoll = _goals()
		var one: Gen4GoalRoll.Player = game.mons[0]
		game.step(Gen4GoalRoll.PLACES[0])
		for step: int in held:
			game.step(Gen4GoalRoll.PLACES[0] + Vector2i(0, 60))
		game.step(UP)
		var dashes: bool = held < Gen4GoalRoll.QUICK
		assert_eq(one.state, Gen4GoalRoll.State.DASHES if dashes else Gen4GoalRoll.State.STANDS)
		assert_eq(game.events.has(Vector2i(0, Gen4AthleticsRun.Did.DASHED)), dashes)


func test_a_dash_makes_a_ball_hard_and_a_hard_ball_knocks_one_over() -> void:
	var game: Gen4GoalRoll = _goals()
	var one: Gen4GoalRoll.Player = game.mons[0]
	var ball: Gen4GoalRoll.Roll = game.balls[0]
	ball.at = one.at + Vector2i(18, 0) * ONE
	one.state = Gen4GoalRoll.State.DASHES
	one.target = one.at + Vector2i(40, 0) * ONE
	game.step(UP)
	assert_eq([ball.state, ball.by, ball.power], [Gen4GoalRoll.Ball.HARD, 0, ROLLS[5]])
	assert_eq([one.state, one.push], [Gen4GoalRoll.State.STANDS, Gen4GoalRoll.Push.KICKED])
	assert_gt(ball.pace.x, 0)
	var other: Gen4GoalRoll.Player = game.mons[Gen4GoalRoll.TEAM]
	other.strength = ROLLS[5]
	game._be_hurt(Gen4GoalRoll.TEAM, ball, Vector2i(ONE, 0))
	assert_eq([other.state, other.strength, other.push], [Gen4GoalRoll.State.DOWN, 0, Gen4GoalRoll.Push.HURT])
	assert_has(game.events, Vector2i(Gen4GoalRoll.TEAM, Gen4AthleticsRun.Did.FAILED))


func test_a_goal_gives_a_point_and_takes_one_from_whose_goal_it_is() -> void:
	var game: Gen4GoalRoll = _goals()
	game.scores = [0, 2, 0, 0] as Array[int]
	var ball: Gen4GoalRoll.Roll = game.balls[0]
	ball.by = 0
	ball.at = Vector2i(250, 24) * ONE
	game._score(ball)
	assert_eq([ball.state, game.scores], [Gen4GoalRoll.Ball.IN_GOAL, [1, 1, 0, 0]])
	ball.state = Gen4GoalRoll.Ball.ROLLS
	ball.kind = Gen4GoalRoll.Kind.GOLDEN
	game._score(ball)
	assert_eq(game.scores, [3, 0, 0, 0])
	ball.state = Gen4GoalRoll.Ball.ROLLS
	ball.at = Vector2i(6, 24) * ONE
	game._score(ball)
	assert_eq(game.scores, [2, 0, 0, 0], "Its own.")
	ball.state = Gen4GoalRoll.Ball.ROLLS
	ball.at = Gen4GoalRoll.MIDDLE * ONE
	game._score(ball)
	assert_eq(ball.state, Gen4GoalRoll.Ball.ROLLS)


# --- Block Smash ---------------------------------------------------------------------------------------------------------

func _blocks() -> Gen4BlockSmash: ## Its pile complete.
	var game := Gen4BlockSmash.new(Gen3Random.new(), Gen3Random.new())
	for index: int in TWELVE:
		game.add(_rows(SMASHES), Vector3i(2, 2, 2))
	while game.filling:
		game.fill()
	return game


static func _smash(game: Gen4BlockSmash, off: Vector2i = Vector2i.ZERO) -> void: ## At the weak point of the block on top, or [param off] it.
	var block: Gen4BlockSmash.Block = game.blocks[game.pile - 1]
	game.step()
	game.obey(block.at + block.mark + off)
	game.step()
	game.obey(UP)


func test_a_pile_falls_block_by_block() -> void:
	var game: Gen4BlockSmash = _blocks()
	assert_eq(game.pile, Gen4BlockSmash.FULL_PILE)
	for index: int in game.pile:
		assert_eq(game.blocks[index].at, Gen4BlockSmash.PILE_AT - Vector2i(0, index * 4))


func test_the_weak_point_breaks_two_and_another_place_only_cracks() -> void:
	var game: Gen4BlockSmash = _blocks()
	_smash(game)
	assert_eq([game.teams[0].broken, game.pile, game.blow], [2, Gen4BlockSmash.FULL_PILE - 2, Gen4BlockSmash.Blow.NONE])
	assert_eq(game.teams[0].zeal, Gen4BlockSmash.STRAIN)
	game.step()
	assert_eq(game.teams[0].zeal, Gen4BlockSmash.STRAIN - 1, "It calms down every second step.")
	assert_eq(game.bits.filter(func(bit: Gen4BlockSmash.Bit) -> bool: return bit.flies).size(), 2 * Gen4BlockSmash.BITS_OF_BLOCK)
	game.blocks[game.pile - 1].mark = Gen4BlockSmash.MARKS[0]
	for step: int in Gen4BlockSmash.STRIKES_FOR:
		game.step()
	_smash(game, Vector2i(8, 8))
	assert_eq([game.teams[0].broken, game.blocks[game.pile - 1].life], [2, Gen4BlockSmash.BLOCK_LIFE - SMASHES[0]])


func test_the_next_one_comes_by_the_button_or_a_stroke_upwards_while_the_others_rest() -> void:
	var game: Gen4BlockSmash = _blocks()
	var one: Gen4BlockSmash.Team = game.teams[0]
	one.mons[0].strength = 10
	game.obey(Gen4BlockSmash.BUTTON.get_center())
	assert_eq([one.state, one.now, game.called], [Gen4BlockSmash.State.CHANGES, 1, 1])
	game.obey(UP)
	game.obey(Gen4BlockSmash.BUTTON.get_center())
	assert_eq([one.now, game.called], [1, -1], "Not before it is there.")
	for step: int in Gen4BlockSmash.CHANGES_FOR + Gen4BlockSmash.RESTS.x:
		game.step()
		game.obey(UP)
	assert_eq([one.state, one.mons[0].strength > 10], [Gen4BlockSmash.State.READY, true])
	game.obey(Vector2i(170, 150))
	game.obey(Vector2i(170, 150 - Gen4BlockSmash.STROKE_UP))
	game.obey(UP)
	assert_eq([one.now, game.can_change()], [2, false])


func test_blows_in_a_row_cost_strength_until_nothing_is_left() -> void:
	var game: Gen4BlockSmash = _blocks()
	var one: Gen4BlockSmash.Team = game.teams[0]
	one.mon().strength = Gen4BlockSmash.COSTS[Gen4BlockSmash.AGAIN_FROM]
	_smash(game, Vector2i(8, 8))
	assert_eq(one.state, Gen4BlockSmash.State.STRIKES)
	_smash(game, Vector2i(8, 8))
	assert_eq([one.state, one.mon().strength], [Gen4BlockSmash.State.TIRED, 0])
	for step: int in Gen4BlockSmash.BREATHES.x + 1:
		game.step()
	assert_eq([one.state, one.mon().strength], [Gen4BlockSmash.State.READY, Gen4BlockSmash.BREATHES.y])


func test_zeal_makes_every_blow_count_for_a_while() -> void:
	var game: Gen4BlockSmash = _blocks()
	var one: Gen4BlockSmash.Team = game.teams[0]
	for blow: int in ceili(Gen4BlockSmash.ZEAL / float(Gen4BlockSmash.STRAIN)):
		one.strain(true)
	assert_true(one.eager)
	_smash(game, Vector2i(8, 8))
	assert_eq(one.broken, (SMASHES[0] + Gen4BlockSmash.EAGER) / Gen4BlockSmash.BLOCK_LIFE)
	for step: int in Gen4BlockSmash.ZEAL_FOR:
		one.calm()
	assert_eq([one.eager, one.zeal, one.mon().strength], [false, 0, Gen4BlockSmash.SPENT])


# --- What draws them -----------------------------------------------------------------------------------------------------

func test_a_picture_takes_the_place_of_a_cells_characters() -> void:
	var sheet := Gen4Cells.new()
	sheet.cells = [[]]
	for x: int in [-8, 0]:
		(sheet.cells[0] as Array).append({"x": x, "y": -4, "size": Vector2i(8, 8), "tile": 1 + int(x == 0), "palette": 0, "hidden": false, "double": false, "deep": false, "flip_x": false, "flip_y": false})
	assert_eq(sheet.objects(0), [Rect2i(0, -4, 8, 8), Rect2i(-8, -4, 8, 8)], "The one behind first.")
	var wide: int = 2 * Nds2d.TILE
	sheet.pixels.resize(3 * Nds2d.TILE_PIXELS)
	var picture := PackedByteArray(range(wide * Nds2d.TILE).map(func(at: int) -> int: return at % wide + 1))
	sheet.paint(0, Image.create_from_data(wide, Nds2d.TILE, false, Image.FORMAT_R8, picture))
	assert_eq(sheet.image(0).get_data(), picture)


# --- The stick -----------------------------------------------------------------------------------------------------------

func test_the_stick_draws_a_long_stroke_faster_where_a_page_asks_for_it() -> void:
	var pen := Gen4StickPen.new()
	pen.move(Vector2(0, -1), false, Gen4StickPen.QUICK)
	assert_eq(pen.mark(), Vector2i(128, 96 - int(Gen4StickPen.QUICK)))
