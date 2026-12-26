extends GutTest

const Type = Gen4Poffins.Type
const SPICY: int = 0
const DRY: int = 1
const SOUR: int = 4
const LIKES_SPICY: int = 3 # A nature that dislikes dry food.
const RADIUS: int = 45


func _state() -> Gen4State:
	return Gen4State.new(RomRegistry.PLATINUM)


func _dice(value: int) -> Gen3Random:
	var out := Gen3Random.new()
	out.value = value
	return out


func _poffin(flavors: Array, smoothness: int = 20) -> Dictionary:
	return Gen4Poffins.make(flavors, smoothness, _dice(1))


func _stir(pot: Gen4PoffinPot, degrees: Callable, steps: int = 1801) -> int: # How many steps until it is done.
	var turned: float = 0.0
	for step: int in steps:
		turned += deg_to_rad(degrees.call())
		if pot.step(Gen4PoffinPot.MIDDLE + Vector2i(Vector2.from_angle(turned) * RADIUS)):
			return step
	return -1


func test_the_flavours_name_the_poffin() -> void:
	for row: Array in [
		[[12, 0, 0, 0, 0], SPICY * 5 + SPICY], [[14, 8, 0, 0, 0], SPICY * 5 + DRY], [[8, 14, 0, 0, 0], DRY * 5 + SPICY], [[0, 9, 0, 0, 9], DRY * 5 + SOUR],
		[[9, 9, 9, 0, 0], Type.RICH], [[9, 9, 9, 9, 0], Type.OVERRIPE], [[50, 0, 0, 0, 0], Type.MILD], [[0, 0, 0, 0, 0], Type.FOUL],
	]:
		assert_eq(_poffin(row[0])["type"], row[1], str(row))


func test_a_foul_one_has_three_weak_flavours() -> void:
	for start: int in 20:
		var foul: Dictionary = Gen4Poffins.make([30, 0, 0, 0, 0], 24, _dice(start), true)
		assert_eq([foul["type"], foul["smoothness"], (foul["flavors"] as Array).count(2), (foul["flavors"] as Array).count(0)], [Type.FOUL, 24, 3, 2])


func test_the_level_is_the_strongest_flavour() -> void:
	assert_eq(Gen4Poffins.level(_poffin([8, 14, 0, 0, 0])), 14)
	assert_eq(Gen4Poffins.level(_poffin([9, 11, 10, 0, 0])), 11)
	assert_eq(Gen4Poffins.level(_poffin([120, 0, 0, 0, 0])), 99)


func test_a_nature_likes_one_flavour_and_dislikes_another() -> void:
	for row: Array in [[[9, 0, 0, 0, 0], 1], [[0, 9, 0, 0, 0], -1], [[9, 9, 0, 0, 0], 0], [[0, 0, 9, 0, 0], 0], [[9, 4, 0, 0, 0], 1]]:
		assert_eq(Gen4Poffins.liking(_poffin(row[0]), LIKES_SPICY), row[1], str(row))
		assert_eq(Gen4Poffins.liking(_poffin(row[0]), 0), 0)


func test_the_case_holds_a_hundred() -> void:
	var state: Gen4State = _state()
	assert_true(Gen4Poffins.add(state, _poffin([9, 0, 0, 0, 0]), 99))
	assert_false(Gen4Poffins.add(state, _poffin([0, 9, 0, 0, 0]), 2))
	assert_eq(Gen4Poffins.of(state).size(), Gen4Poffins.MOST)
	assert_eq(Gen4Poffins.of(state)[-1]["flavors"], [0, 9, 0, 0, 0])


func test_the_cartridge_gives_them_back() -> void:
	var bytes := PackedByteArray()
	bytes.resize(32 + Gen4Poffins.MOST * Gen4SramFinery.POFFIN_SIZE)
	var kept: Array = [_poffin([12, 0, 0, 0, 0]), _poffin([9, 9, 9, 9, 0], 33), _poffin([0, 0, 0, 0, 0], 24)]
	var writer := Gen4SramBlock.new(null, bytes, true)
	Gen4SramFinery.new(writer, {"poffins": 16}).run({Gen4Poffins.KEY: kept})
	assert_eq(Array(writer.bytes.slice(16, 23)), [0, 12, 0, 0, 0, 0, 20])
	assert_eq(writer.bytes[16 + 3 * Gen4SramFinery.POFFIN_SIZE], Type.NONE)
	assert_eq(writer.bytes.slice(0, 16).count(0), 16)
	var back: Dictionary = {}
	Gen4SramFinery.new(Gen4SramBlock.new(null, writer.bytes, false), {"poffins": 16}).run(back)
	assert_eq(back[Gen4Poffins.KEY], kept)


func test_batter_left_alone_burns_and_takes_a_minute() -> void:
	var pot := Gen4PoffinPot.new()
	var warned: Array[int] = []
	var steps: int = 0
	while not pot.step(Gen4Pad.NO_TOUCH):
		steps += 1
		if pot.burning != Gen4PoffinPot.Burn.NONE:
			warned.append(pot.burning)
	assert_eq([steps, pot.steps, pot.burnt, pot.overflowed, pot.stage], [1800, 1800, 19, 0, Gen4PoffinPot.LAST])
	assert_eq(warned.slice(0, 3), [Gen4PoffinPot.Burn.SOON, Gen4PoffinPot.Burn.BURNT, Gen4PoffinPot.Burn.BURNT] as Array[int])


func test_stirring_the_right_way_is_done_sooner() -> void:
	var pot := Gen4PoffinPot.new()
	var steps: int = _stir(pot, func() -> float:
		var way: int = -1 if pot.leftwards else 1
		return way * (48.0 if pot.spin * way < 2700 else 12.0))
	assert_between(steps, 1000, 1700)
	assert_eq([pot.burnt, pot.overflowed], [0, 0])


func test_stirring_too_fast_spills_until_the_last_stage() -> void:
	var pot := Gen4PoffinPot.new()
	_stir(pot, func() -> float: return -48.0 if pot.leftwards else 48.0)
	assert_gt(pot.overflowed, 0)
	pot.stage = Gen4PoffinPot.LAST
	pot.spin = Gen4PoffinPot.FAST
	var before: int = pot.overflowed
	for step: int in 60:
		pot.spin = Gen4PoffinPot.FAST
		pot._judge()
	assert_eq(pot.overflowed, before)


func test_the_berry_and_the_faults_make_the_poffin() -> void:
	var pot := Gen4PoffinPot.new()
	pot.steps = 900 # Twice as fast as what leaves the flavours be.
	for row: Array in [
		[[20, 0, 0, 0, 0, 25], 0, 0, [38, 0, 0, 0, 0], 24], [[20, 0, 0, 0, 0, 25], 3, 5, [30, 0, 0, 0, 0], 24], [[20, 0, 10, 0, 0, 10], 0, 0, [36, 0, 16, 0, 0], 15],
	]:
		pot.burnt = row[1]
		pot.overflowed = row[2]
		var made: Dictionary = pot.poffin(row[0], _dice(1))
		assert_eq([made["flavors"], made["smoothness"]], [row[3], row[4]], str(row))
	pot.burnt = 90
	assert_eq(pot.poffin([20, 0, 0, 0, 0, 25], _dice(1))["type"], Type.FOUL)
