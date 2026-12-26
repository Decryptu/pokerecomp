extends GutTest

const FRONT_BALL := Vector2i(128, 110) ## Where Elm's three Poké Balls are on the lower screen, from far off.
const LEFT_BALL := Vector2i(75, 35)
const RIGHT_BALL := Vector2i(181, 35)


func _way(movement: Gen4StarterMovement) -> Array[int]: ## The first number of every step until it stops.
	var out: Array[int] = []
	while movement.running:
		movement.step()
		out.append(movement.now[0])
	return out


func test_a_movement_shows_both_its_ends_and_cuts_towards_zero() -> void:
	var movement := Gen4StarterMovement.new()
	movement.start(PackedInt32Array([0, -100]), PackedInt32Array([-10, 100]), 6)
	assert_eq(_way(movement), [0, -1, -3, -5, -6, -8, -10] as Array[int])
	assert_eq(movement.now[1], 100, "every number arrives on the same step")
	movement.step()
	assert_eq(movement.now[0], -10, "it stays where it stopped")


func test_a_movement_can_begin_a_step_on() -> void:
	var movement := Gen4StarterMovement.new()
	movement.start(PackedInt32Array([0]), PackedInt32Array([80]), 8, 1)
	assert_eq(_way(movement), [10, 20, 30, 40, 50, 60, 70, 80] as Array[int])


func test_a_movement_goes_back_faster_and_past_its_start() -> void: ## The step past it is never drawn: the disc is hidden first.
	var movement := Gen4StarterMovement.new()
	movement.start(PackedInt32Array([0]), PackedInt32Array([60]), 6)
	_way(movement)
	movement.back(2)
	assert_eq(_way(movement), [40, 20, 0, -20] as Array[int])


func test_a_poke_ball_rocks_twice_big_and_twice_small_until_it_is_near() -> void:
	assert_eq(Gen4StarterMachine.rocked(39, 160, false), 40)
	assert_eq(Gen4StarterMachine.rocked(159, 160, false), 0)
	assert_eq(Gen4StarterMachine.rocked(39, 160, true), 80, "the big rocks are cut short")
	assert_eq(Gen4StarterMachine.rocked(60, 160, true), 61, "but not once they are past their middle")
	assert_eq(Gen4StarterMachine.rocked(159, 160, true), 80)


func test_the_pen_finds_the_poke_ball_under_it() -> void:
	var camera: Gen4MapViewCamera = autofree(Gen4MapViewCamera.new())
	camera.distance = 100.0
	camera.angles = Vector3(posmod(Gen4StarterMachine.FAR[0], 0x10000), 0, 0) * Gen4MapViewCamera.TURN
	camera.jump(Vector3(0, Gen4StarterMachine.EYE_LEVEL, 14))
	var balls: Array[int] = []
	for pen: Vector2i in [FRONT_BALL, RIGHT_BALL, LEFT_BALL, Vector2i(5, 185)]:
		balls.append(Gen4StarterMachine.touched_ball(pen, camera.transform, Gen4StarterMachine.FAR[1], 1, Gen4StarterMachine.TOUCHED))
	assert_eq(balls, [1, 2, 0, -1] as Array[int], "the second is in front, the next one to its right")


func _told(pad: Gen4Pad, seen: Gen4StarterMachine.Choice, ball: int = -1) -> Gen4StarterMachine.Told:
	return Gen4StarterMachine.meant(pad, seen, 0, ball)


func _press(button: int) -> Gen4Pad:
	return Gen4Pad.new().step([button] as Array[int], [button] as Array[int])


func test_the_buttons_look_ask_and_choose() -> void:
	var a: Gen4Pad = _press(PokeButton.A)
	assert_eq(_told(a, Gen4StarterMachine.Choice.NONE), Gen4StarterMachine.Told.INSPECT)
	assert_eq(_told(a, Gen4StarterMachine.Choice.INSPECT), Gen4StarterMachine.Told.CONFIRM)
	assert_eq(_told(a, Gen4StarterMachine.Choice.CONFIRM), Gen4StarterMachine.Told.CHOOSE)
	assert_eq(_told(_press(PokeButton.B), Gen4StarterMachine.Choice.INSPECT), Gen4StarterMachine.Told.NONE)
	assert_eq(_told(_press(PokeButton.B), Gen4StarterMachine.Choice.CONFIRM), Gen4StarterMachine.Told.BACK)
	assert_eq(_told(_press(PokeButton.LEFT), Gen4StarterMachine.Choice.NONE), Gen4StarterMachine.Told.CLOCKWISE)
	assert_eq(_told(_press(PokeButton.RIGHT), Gen4StarterMachine.Choice.INSPECT), Gen4StarterMachine.Told.COUNTER)
	assert_eq(_told(_press(PokeButton.RIGHT), Gen4StarterMachine.Choice.CONFIRM), Gen4StarterMachine.Told.NONE, "nothing turns while a Poké Ball is near")


func test_the_pen_turns_the_shorter_way_and_backs_out_beside_a_poke_ball() -> void:
	var pad: Gen4Pad = Gen4Pad.new().step([] as Array[int], [] as Array[int], FRONT_BALL)
	assert_eq(_told(pad, Gen4StarterMachine.Choice.NONE, 0), Gen4StarterMachine.Told.INSPECT)
	assert_eq(_told(pad, Gen4StarterMachine.Choice.INSPECT, 0), Gen4StarterMachine.Told.CONFIRM)
	assert_eq(_told(pad, Gen4StarterMachine.Choice.NONE, 1), Gen4StarterMachine.Told.CLOCKWISE)
	assert_eq(_told(pad, Gen4StarterMachine.Choice.INSPECT, 2), Gen4StarterMachine.Told.COUNTER)
	assert_eq(_told(pad, Gen4StarterMachine.Choice.INSPECT), Gen4StarterMachine.Told.NONE)
	assert_eq(_told(pad, Gen4StarterMachine.Choice.CONFIRM, 0), Gen4StarterMachine.Told.CHOOSE)
	assert_eq(_told(pad, Gen4StarterMachine.Choice.CONFIRM), Gen4StarterMachine.Told.BACK)
	pad.step([] as Array[int], [] as Array[int], FRONT_BALL)
	assert_eq(_told(pad, Gen4StarterMachine.Choice.CONFIRM, 0), Gen4StarterMachine.Told.NONE, "a pen held down says nothing more")
