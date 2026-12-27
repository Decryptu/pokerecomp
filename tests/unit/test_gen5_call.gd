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
