extends Gen4FieldTest
## Circle Push and Ring Drop, with invented circles and numbers.

const ONE: int = Gen4Fixed.ONE
const UP: Vector2i = Gen4Pad.NO_TOUCH
const FAR := Vector2i(200, 150)
const PUSH: Array[int] = [30, 100, 20] ## The same for every star: 3 pixels of force, 2 of pace.
const DROP: Array[int] = [20, 50, 100, 20, 0, 60, 60] ## A dash that pushes with 6 pixels and hurts by 10, a jump that does both with 6.


static func _numbers(of: Array[int]) -> PackedByteArray:
	var out: Array = []
	for number: int in of:
		for star: int in Gen4AthleticsArena.STARS:
			out.append(number)
	return bytes_of(out, 4)


# --- Circle Push -----------------------------------------------------------------------------------------------------------

func _stage(rings: Array[Vector3i] = []) -> Gen4CirclePush: ## Each circle's kind and middle; nobody is near another, and the rivals do nothing.
	var table := PackedByteArray()
	table.resize(Gen4CirclePush.ORDER.size() * Gen4CirclePush.CIRCLES * Gen4CirclePush.ROW)
	for index: int in rings.size():
		var at: int = (Gen4CirclePush.ORDER[0] * Gen4CirclePush.CIRCLES + index) * Gen4CirclePush.ROW
		table.encode_u32(at, rings[index].x + 1)
		table.encode_u16(at + 4, rings[index].y)
		table.encode_u16(at + 6, rings[index].z)
	var game := Gen4CirclePush.new(Gen3Random.new(), table)
	for index: int in Gen4CirclePush.TEAM * Gen4CirclePush.TEAMS:
		game.add(Gen4CirclePush.PLACES[index], Vector3i(2, 2, 2), _numbers(PUSH), 0, 0, 8)
	return game


static func _put(one: Gen4CirclePush.Player, at: Vector2i) -> void:
	one.at = at * ONE
	one.stay()


static func _still(game: Gen4CirclePush) -> void:
	game._thinks = 0


func test_who_the_pen_takes_walks_to_it() -> void:
	var game: Gen4CirclePush = _stage()
	game.step(Vector2i(92, 44))
	game.step(Vector2i(120, 40))
	assert_eq([game.mons[2].target, game.mons[2].at], [Vector2i(120, 40) * ONE, Vector2i(90, 40) * ONE])
	assert_eq([game.mons[0].at, game.mons[2].faces], [Vector2i(40, 40) * ONE, Gen4Athlete.facing(Vector2i.RIGHT)])
	game.step(UP)
	game.step(Vector2i(220, 170))
	assert_eq(game.mons[2].target, Vector2i(120, 40) * ONE, "Nobody of the player's is near enough for that one.")


func test_a_push_goes_on_to_those_behind() -> void:
	var game: Gen4CirclePush = _stage()
	for index: int in 3:
		_put(game.mons[[0, 3, 4][index]], Vector2i(100 + index * 14, 100))
	game._meet()
	game.mons[0].target = Vector2i(200, 100) * ONE
	_still(game)
	game.step(UP)
	assert_eq([0, 3, 4].map(func(index: int) -> int: return game.mons[index].at.x / ONE), [103, 117, 131])
	assert_eq(game.mons[0].strength, PUSH[1] - 1)


func test_who_has_no_strength_left_is_dazed() -> void:
	var game: Gen4CirclePush = _stage()
	_put(game.mons[0], Vector2i(100, 100))
	_put(game.mons[3], Vector2i(114, 100))
	game._meet()
	game.mons[0].target = FAR * ONE
	game.mons[0].strength = 1
	game.step(UP)
	assert_eq([game.mons[0].dazed, game.mons[0].target], [Gen4CirclePush.DAZED_FOR, game.mons[0].at])


func test_who_is_off_the_stage_waits_for_the_next_round() -> void:
	var game: Gen4CirclePush = _stage()
	_put(game.mons[0], Vector2i(8, 60))
	game.step(UP)
	assert_eq(game.mons[0].state, Gen4CirclePush.State.OUT)
	assert_eq(game.events, [Vector2i(0, Gen4AthleticsRun.Did.FELL), Vector2i(0, Gen4AthleticsRun.Did.FAILED)] as Array[Vector2i])
	game._bring_back()
	game.step(UP)
	assert_eq([game.mons[0].state, game.mons[0].at], [Gen4CirclePush.State.IN, Gen4CirclePush.PLACES[0] * ONE])


func test_circles_give_points_as_the_time_is_over() -> void:
	var game: Gen4CirclePush = _stage([Vector3i(3, 40, 40), Vector3i(0, 210, 150)])
	game.part = Gen4CirclePush.PARTS - 1
	game._tick = Gen4CirclePush.TICKS[0]
	game.step(UP)
	assert_true(game.is_over and game.ended)
	var told: Array[Vector2i] = []
	for step: int in 60:
		game.step(UP)
		if game.told.x >= 0:
			told.append(game.told)
	assert_eq(told[0], Vector2i(0, 3), "Circle by circle.")
	assert_eq([game.scores[0], game.scores[1], game.mons[0].points], [Gen4CirclePush.POINTS[3], 0, Gen4CirclePush.POINTS[3]])
	assert_eq(game.scores[3], told.slice(1).filter(func(row: Vector2i) -> bool: return row.x / 3 == 3).size())


func test_six_rounds_and_never_the_same_circles_twice() -> void:
	var game: Gen4CirclePush = _stage()
	var rounds: Array[int] = []
	var steps: int = 0
	while not game.done() and steps < 9000:
		var before: int = game.round
		game.step(UP)
		steps += 1
		if game.round != before:
			rounds.append(game.round)
	assert_eq(rounds, [1, 2, 3, 4, 5, 6] as Array[int])
	for level: int in range(1, Gen4CirclePush.GROUPS.size()):
		var group: Vector2i = Gen4CirclePush.GROUPS[level]
		for number: int in range(group.x, group.x + group.y):
			game.arrangement = number
			var next: int = game._roll(level)
			assert_between(next, group.x, group.x + group.y - 1)
			assert_ne(next, number)


# --- Ring Drop --------------------------------------------------------------------------------------------------------------

func _ring() -> Gen4RingDrop: ## With rivals that do nothing.
	var game := Gen4RingDrop.new(Gen3Random.new())
	for index: int in Gen4RingDrop.TEAMS * Gen4RingDrop.TEAM:
		game.add(index / Gen4RingDrop.TEAM, Vector4i(2, 2, 2, 2), _numbers(DROP), 8, 0, 8)
	for rival: Gen4RingDrop.Rival in game._rivals:
		rival.wait = 100000
	return game


static func _set_down(one: Gen4RingDrop.Player, foot: Vector2i) -> void:
	one.at = (foot - Vector2i(0, one.mon().feet)) * ONE
	one.stay()


static func _has(game: Gen4RingDrop, team: int, what: Gen4AthleticsRun.Did) -> bool:
	return game.events.any(func(row: Vector3i) -> bool: return row.x == team and row.z == what)


func test_the_sides_of_the_ring_are_slanted() -> void:
	var one: Gen4RingDrop.Player = _ring().teams[0]
	var off := func(foot: Vector2i) -> bool:
		_set_down(one, foot)
		return Gen4RingDrop.is_off(one)
	assert_eq([Vector2i(50, 66), Vector2i(34, 158), Vector2i(128, 63), Vector2i(128, 161), Vector2i(38, 80), Vector2i(218, 80), Vector2i(222, 158)].map(off),
		[false, false, true, true, true, true, false])


func test_a_stroke_dashes_and_throws_out() -> void:
	var game: Gen4RingDrop = _ring()
	var me: Gen4RingDrop.Player = game.teams[0]
	var foe: Gen4RingDrop.Player = game.teams[1]
	_set_down(me, Vector2i(170, 110))
	_set_down(foe, Vector2i(200, 110))
	var from: Vector2i = me.at / ONE
	game.step(from)
	game.step(from + Vector2i(30, 0))
	game.step(UP)
	assert_eq([me.state, me.faces], [Gen4RingDrop.State.AIMS, Gen4Athlete.facing(Vector2i.RIGHT)])
	var hit: bool = false
	var out: bool = false
	for step: int in 40:
		game.step(UP)
		if _has(game, 0, Gen4AthleticsRun.Did.TACKLED) and not hit:
			hit = true
			assert_eq([me.points, foe.blow, foe.mon().strength], [1, Gen4RingDrop.Blow.DASH, foe.mon().most - DROP[1] * 2 / 10 * ONE])
		out = out or _has(game, 1, Gen4AthleticsRun.Did.FELL)
	assert_true(hit and out)
	assert_eq([me.points, foe.points, foe.state], [11, 0, Gen4RingDrop.State.FELL])
	for step: int in Gen4RingDrop.OUT_FOR:
		game.step(UP)
	assert_eq([foe.state, foe.now, foe.foot()], [Gen4RingDrop.State.RETURNS, 1, Gen4RingDrop.STARTS[1]])


func test_a_tap_jumps_and_the_landing_strikes() -> void:
	var game: Gen4RingDrop = _ring()
	var me: Gen4RingDrop.Player = game.teams[0]
	var foe: Gen4RingDrop.Player = game.teams[1]
	_set_down(me, Vector2i(120, 110))
	game.step(me.at / ONE)
	game.step(UP)
	assert_eq(me.state, Gen4RingDrop.State.CROUCHES)
	while me.state != Gen4RingDrop.State.HANGS:
		game.step(UP)
	assert_eq(me.height / ONE, Gen4RingDrop.HEIGHTS[2][-1])
	_set_down(foe, Vector2i(130, 110))
	var steps: int = 0
	while me.points == 0 and steps < 20:
		game.step(UP)
		steps += 1
	assert_eq([me.points, foe.mon().strength, foe.hit_in], [2, foe.mon().most - DROP[6] / 10 * ONE, Gen4RingDrop.State.DROPS])
	assert_eq([me.pushed, me.at], [false, Vector2i(120, 102) * ONE], "Who drops is not pushed itself.")


func test_who_falls_alone_loses_ten() -> void:
	var game: Gen4RingDrop = _ring()
	var me: Gen4RingDrop.Player = game.teams[0]
	me.points = 13
	_set_down(me, Vector2i(128, 162))
	game.step(UP)
	assert_eq([me.points, me.state], [3, Gen4RingDrop.State.FELL])
	assert_true(_has(game, 0, Gen4AthleticsRun.Did.IMPEDED))


func test_the_next_one_comes_only_near_the_door() -> void:
	var game: Gen4RingDrop = _ring()
	var me: Gen4RingDrop.Player = game.teams[0]
	var button: Vector2i = Gen4RingDrop.BUTTON.get_center()
	_set_down(me, Vector2i(128, 150))
	game.step(button)
	assert_eq([game.hint, me.changes()], [Gen4RingDrop.Hint.REFUSED, false])
	game.step(UP)
	_set_down(me, Gen4RingDrop.STARTS[0])
	me.mon().strength = 10 * ONE
	game.step(UP)
	assert_eq(game.hint, Gen4RingDrop.Hint.TIRED)
	game.step(button)
	assert_true(me.changes() and game.hint == Gen4RingDrop.Hint.CHANGES)
	for step: int in Gen4RingDrop.CHANGED:
		game.step(UP)
	assert_eq([me.now, me.state], [1, Gen4RingDrop.State.RETURNS])
	assert_gt(me.mons[0].strength, 10 * ONE, "Who waits rests.")


func test_a_minute_and_no_more() -> void:
	var game: Gen4RingDrop = _ring()
	for rival: Gen4RingDrop.Rival in game._rivals:
		rival.wait = 0
	var steps: int = 0
	while not game.done():
		game.step(UP)
		steps += 1
	assert_eq(steps, Gen4RingDrop.TIME)
	assert_true(game.teams.all(func(one: Gen4RingDrop.Player) -> bool: return one.points >= 0 and one.points <= Gen4RingDrop.MOST))
