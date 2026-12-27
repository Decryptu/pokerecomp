extends GutTest

## The encounter transitions of Unova: which look is which effect, in either pair of games.


func test_the_looks_of_the_wild_are_the_same_in_every_game() -> void:
	for look: int in Gen5Transition.FIRST_SCENE:
		var first: Vector2i = Gen5Transition.row_of(&"black", look)
		var second: Vector2i = Gen5Transition.row_of(&"black2", look)
		assert_eq(first.x, second.x, "look %d" % look)
	assert_eq(Gen5Transition.row_of(&"black", 0), Vector2i(Gen5Transition.Kind.MODEL, 7))
	assert_eq(Gen5Transition.row_of(&"black", Gen5Transition.CAVE), Vector2i(Gen5Transition.Kind.CUT_IN, 24))
	assert_eq(Gen5Transition.row_of(&"black2", Gen5Transition.CAVE), Vector2i(Gen5Transition.Kind.CUT_IN, 25))


func test_a_scene_counts_from_the_first_and_the_sequels_swap_two() -> void:
	assert_eq(Gen5Transition.row_of(&"black", 10), Vector2i(Gen5Transition.Kind.CUT_IN, 0))
	assert_eq(Gen5Transition.row_of(&"black", 24), Vector2i(Gen5Transition.Kind.CUT_IN, 14))
	assert_eq(Gen5Transition.row_of(&"black2", 24), Vector2i(Gen5Transition.Kind.CUT_IN, 15))
	assert_eq(Gen5Transition.row_of(&"black2", 25), Vector2i(Gen5Transition.Kind.CUT_IN, 14))


func test_the_last_looks_follow_each_games_scenes() -> void:
	for family: StringName in Gen5Transition.LAST_SCENE:
		var last: int = Gen5Transition.LAST_SCENE[family]
		assert_eq(Gen5Transition.row_of(family, last + 1), Vector2i(Gen5Transition.Kind.MODEL, 1))
		assert_eq(Gen5Transition.row_of(family, last + 2), Vector2i(Gen5Transition.Kind.CUT_IN, last - 9))
		assert_eq(Gen5Transition.row_of(family, last + 4), Vector2i(Gen5Transition.Kind.CUT_IN, last - 7))
		assert_eq(Gen5Transition.row_of(family, last + 6).x, int(Gen5Transition.Kind.DARK_RIPPLE))
