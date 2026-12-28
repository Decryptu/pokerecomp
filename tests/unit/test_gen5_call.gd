extends GutTest

## Where someone is seen to be on the Xtransceiver.


func test_a_place_is_seen_by_the_battles_fought_there() -> void:
	assert_eq(Gen5CallPlace.picture(9), 0)
	assert_eq(Gen5CallPlace.picture(17), 0)
	assert_eq(Gen5CallPlace.picture(4), 1)
	assert_eq(Gen5CallPlace.picture(10), 6)
	for grass: int in [0, 1, 6, 18]:
		assert_eq(Gen5CallPlace.picture(grass), Gen5CallPlace.GRASS)


func test_the_sky_there_falls_too() -> void:
	assert_eq(Gen5CallPlace.sky(Gen5ZoneWeather.THUNDERSTORM), 0)
	assert_eq(Gen5CallPlace.sky(Gen5ZoneWeather.SANDSTORM), 1)
	assert_eq(Gen5CallPlace.sky(Gen5ZoneWeather.BLIZZARD), 2)
	assert_eq(Gen5CallPlace.sky(-1), Gen5CallScreen.CLEAR_SKY)


func test_types_are_told_by_pairs_in_order() -> void:
	assert_eq(Gen5CallAdvice.types(0, 0), 0)
	assert_eq(Gen5CallAdvice.types(0, 16), 16)
	assert_eq(Gen5CallAdvice.types(1, 1), 17)
	assert_eq(Gen5CallAdvice.types(15, 4), Gen5CallAdvice.types(4, 15))
	assert_eq(Gen5CallAdvice.types(16, 16), 152)


func test_friendship_has_a_message_for_none_and_one_for_all_of_it() -> void:
	assert_eq([0, 1, 49, 50, 99, 100, 149, 150, 199, 200, 254, 255].map(Gen5CallAdvice.friendship), [31, 32, 32, 33, 33, 34, 34, 35, 35, 36, 36, 37])


func test_effort_names_the_stats_that_are_full() -> void:
	assert_eq(Gen5CallAdvice.about_full([0, 10, 0, 0, 0, 0]), 0)
	assert_eq(Gen5CallAdvice.about_full([0, 252, 0, 0, 0, 0]), Gen5CallAdvice.Effort.ONE_SO_FAR)
	assert_eq(Gen5CallAdvice.about_full([0, 252, 0, 255, 0, 0]), Gen5CallAdvice.Effort.TWO_SO_FAR)
	assert_eq(Gen5CallAdvice.about_full([6, 252, 0, 252, 0, 0]), Gen5CallAdvice.Effort.TWO_FULL)
	assert_eq(Gen5CallAdvice.full_stats([6, 252, 0, 252, 0, 0]), [44, 46] as Array[int])
	assert_eq(Gen5CallAdvice.effort([6, 252, 0, 252, 0, 0]), Gen5CallAdvice.Effort.FINISHED)
