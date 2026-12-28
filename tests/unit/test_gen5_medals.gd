extends GutTest
## What the Medal Rally and the Medal Box know of a medal.

const DAY: Array = [2026, 12, 28]


func test_a_medal_shines_until_it_has_been_looked_at() -> void:
	var state := Gen5State.new(&"black2")
	Gen5Medals.discover(state, 4)
	assert_eq(Gen5Medals.shown(state, 4), Gen5Medals.Status.UNKNOWN, "heard of only")
	Gen5Medals.set_status(state, 4, Gen5Medals.Status.HINTED, DAY)
	assert_true(Gen5Medals.is_new(state, 4))
	Gen5Medals.look_at(state, 4)
	assert_false(Gen5Medals.is_new(state, 4))
	Gen5Medals.give(state, 4)
	assert_eq(Gen5Medals.shown(state, 4), Gen5Medals.Status.HINTED, "Mr. Medal still has it")
	Gen5Medals.set_status(state, 4, Gen5Medals.Status.OBTAINED, DAY)
	assert_eq(Gen5Medals.shown(state, 4), Gen5Medals.Status.OBTAINED)
	assert_true(Gen5Medals.is_new(state, 4))


func test_a_medal_earned_unheard_of_stays_a_secret() -> void:
	var state := Gen5State.new(&"black2")
	Gen5Medals.give(state, 9)
	assert_eq(Gen5Medals.status(state, 9), Gen5Medals.Status.EARNED)
	assert_eq(Gen5Medals.shown(state, 9), Gen5Medals.Status.UNKNOWN)
	assert_eq(Gen5Medals.favorite(state), Gen5Medals.NO_MEDAL)
