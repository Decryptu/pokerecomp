extends GutTest

## The movements of Generation 5's battles and the numbers of their graphics.


func test_a_straight_drift_arrives_exactly() -> void:
	var drift := Gen5Drift.new(Gen5Drift.Way.STEP, Vector3i.ZERO, Vector3i(0x1000, -0x2000, 0), 7, 0, 0)
	var at := Vector3i.ZERO
	for tick: int in 20:
		at = drift.tick(at)
		if drift.done:
			break
	assert_true(drift.done)
	assert_eq(at, Vector3i(0x1000, -0x2000, 0))


func test_a_swing_comes_back() -> void:
	var drift := Gen5Drift.new(Gen5Drift.Way.SWING, Vector3i.ZERO, Vector3i(0x800, 0, 0), 4, 0, 1)
	var at := Vector3i.ZERO
	var farthest: int = 0
	for tick: int in 60:
		at = drift.tick(at)
		farthest = maxi(farthest, at.x)
		if drift.done:
			break
	assert_true(drift.done)
	assert_eq(farthest, 0x800)
	assert_eq(at, Vector3i.ZERO)


func test_graphics_are_numbered_by_pair() -> void:
	assert_eq(Gen5Arena.member(true, 356), 356)
	assert_eq(Gen5Arena.member(false, 356), 89, "the message window's frame")
	assert_eq(Gen5Arena.member(false, 383), 125)
	assert_eq(Gen5Arena.member(false, 426), 121)
	assert_eq(Gen5Arena.member(false, 483), 213)
