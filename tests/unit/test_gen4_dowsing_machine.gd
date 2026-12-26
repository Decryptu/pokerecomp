extends GutTest
## What the Dowsing Machine makes of hidden items about the player, with numbers worked out by hand.


func test_the_nearest_item_counts() -> void:
	var near := Vector2i(3, -2)
	assert_eq(Gen4DowsingRules.nearest([Vector2i(-17, 4), near, Vector2i(2, 3)] as Array[Vector2i]), near, "the first of two as near")
	assert_eq(Gen4DowsingRules.nearest([Vector2i(18, 0), Vector2i(0, -18)] as Array[Vector2i]), null, "none within 17 tiles")


func test_how_far_it_is() -> void:
	var here := Gen4DowsingRules.Distance
	for row: Array in [[null, here.NONE], [Vector2i(8, -8), here.HERE], [Vector2i(9, 0), here.NEAR], [Vector2i(0, 13), here.FARTHER], [Vector2i(-17, 17), here.FARTHER]]:
		assert_eq(Gen4DowsingRules.distance_of(row[0]), row[1], str(row[0]))


func test_angles_go_round_the_screen_from_the_right() -> void:
	for row: Array in [[Vector2i(5, 0), 0], [Vector2i(5, 5), 45], [Vector2i(0, 9), 90], [Vector2i(-4, 0), 180], [Vector2i(0, -2), 270], [Vector2i(3, -3), 315]]:
		assert_eq(Gen4DowsingRules.angle(row[0]), row[1], str(row[0]))


func test_the_marks_spread_with_nothing_found_and_gather_on_an_item() -> void:
	var centre: Vector2i = Gen4DowsingRules.CENTRE
	assert_eq(Gen4DowsingRules.aims(Gen4DowsingRules.Distance.NONE, centre + Vector2i(0, 30), null), [90, 390, 210, 306] as Array[int])
	var item := Vector2i(4, 0)
	var on_it: Array[int] = Gen4DowsingRules.aims(Gen4DowsingRules.Distance.HERE, centre, item)
	assert_eq(on_it[0], 0, "straight at it")
	for aim: int in on_it:
		assert_true(mini(aim, 360 - aim) <= 30, "%d is about it" % aim)


func test_a_mark_goes_the_short_way() -> void:
	assert_eq(Gen4DowsingRules.short_way(350, 10), Vector2i(350, 370))
	assert_eq(Gen4DowsingRules.short_way(10, 350), Vector2i(370, 350))
	assert_eq(Gen4DowsingRules.between(Gen4DowsingRules.Distance.NEAR, 350, 370), 360)


func test_squares_are_brighter_towards_the_item() -> void:
	var here := Gen4DowsingRules.Distance.HERE
	var item := Vector2i(2, 1)
	assert_eq(Gen4DowsingRules.light(here, item, Vector2i(9, 8)), 159, "its own square")
	assert_eq(Gen4DowsingRules.light(here, item, Vector2i(9, 6)), 139, "two off")
	assert_eq(Gen4DowsingRules.light(here, item, Vector2i(0, 0)), 49, "never fainter than this")
	assert_eq(Gen4DowsingRules.square(Gen4DowsingRules.CENTRE), Vector2i(7, 7), "the player is in the middle")
