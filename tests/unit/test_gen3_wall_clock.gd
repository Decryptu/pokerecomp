extends GutTest


func _open(options: Dictionary = {}) -> Gen3WallClockScreen:
	var screen := Gen3WallClockScreen.new(Gen3MenuFixture.cartridge(RomRegistry.EMERALD), options)
	Gen3MenuFixture.settle(screen, 20)
	return screen


func _hold(screen: Gen3WallClockScreen, button: int, frames: int) -> void:
	var held: Array[int] = [button]
	var none: Array[int] = []
	for at: int in frames:
		screen.frame(held, none)
	Gen3MenuFixture.settle(screen, 60)


func test_the_hand_starts_slowly_and_speeds_up_while_held() -> void:
	var screen: Gen3WallClockScreen = _open()
	_hold(screen, PokeButton.RIGHT, 6)
	assert_eq([screen.hours, screen.minutes], [10, 1])
	_hold(screen, PokeButton.RIGHT, 10 * 6 + 20 * 3 + 30 * 2 + 9)
	assert_eq([screen.hours, screen.minutes], [11, 10], "Ten minutes of six frames, twenty of three, thirty of two, then one a frame.")
	assert_eq(screen.minute_angle, 60)


func test_the_plates_swing_when_the_clock_passes_midnight() -> void:
	var screen: Gen3WallClockScreen = _open()
	_hold(screen, PokeButton.LEFT, 180 + 11 * 60)
	assert_eq([screen.hours, screen.minutes], [22, 0])
	assert_eq(screen.plates, [135, 90] as Array[int])
	_hold(screen, PokeButton.RIGHT, 180 + 2 * 60)
	assert_eq([screen.hours, screen.minutes], [1, 0])
	assert_eq(screen.plates, [90, 45] as Array[int])


func test_no_returns_to_the_hand_and_yes_gives_the_time() -> void:
	var screen: Gen3WallClockScreen = _open()
	Gen3MenuFixture.step(screen, PokeButton.A)
	Gen3MenuFixture.step(screen, PokeButton.A)
	assert_false(screen.finished, "The answer starts on NO.")
	_hold(screen, PokeButton.RIGHT, 6)
	for button: int in [PokeButton.A, PokeButton.UP, PokeButton.A]:
		Gen3MenuFixture.step(screen, button)
	assert_eq(screen.result, {"action": "set", "hours": 10, "minutes": 1})


func test_viewing_follows_the_time_until_a_button() -> void:
	var now: Dictionary = {"hours": 11, "minutes": 59}
	var screen: Gen3WallClockScreen = _open({"mode": "view", "time": func() -> Dictionary: return now})
	assert_eq(screen.minute_angle, 354)
	now.merge({"hours": 12, "minutes": 0}, true)
	Gen3MenuFixture.settle(screen, 60)
	assert_eq([screen.minute_angle, screen.hour_angle], [0, 0])
	assert_eq(screen.plates, [135, 90] as Array[int])
	Gen3MenuFixture.step(screen, PokeButton.B)
	assert_eq(screen.result, {"action": "close", "hours": 12, "minutes": 0})
