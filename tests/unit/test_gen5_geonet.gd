extends GutTest
## GeoNet's record and its marks, without a cartridge.


func test_the_first_pair_lists_its_countries_in_words() -> void:
	assert_eq(Gen5Geonet._countries(PackedByteArray([1, 0, 0, 0, 227, 0, 0, 0])), PackedByteArray([1, 227]))
	assert_eq(Gen5Geonet._countries(PackedByteArray([1, 2, 227])), PackedByteArray([1, 2, 227]))


func test_a_day_ages_those_met() -> void:
	var state := Gen4State.new()
	state.extra["unity"] = {"seen": [[9, 3, Gen4Geonet.Met.TODAY], [72, 0, Gen4Geonet.Met.SELF]]}
	Gen5Geonet.new_day(state)
	assert_eq(state.extra["unity"]["seen"], [[9, 3, Gen4Geonet.Met.BEFORE], [72, 0, Gen4Geonet.Met.SELF]])
