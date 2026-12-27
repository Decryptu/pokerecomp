extends GutTest
## Which teams the Hall of Fame keeps.

const DATE: Array = [26, 12, 27]


func _state() -> Gen5State:
	var out := Gen5State.new()
	out.party.assign([{"species": 495, "egg": false}, {"species": 498, "egg": true}])
	return out


func test_first_adventure_of_the_first_pair_is_kept_apart() -> void:
	var state: Gen5State = _state()
	Gen5EndingPage.crown(state, Gen5Layout.FIRST, DATE, false)
	assert_eq((state.extra["first_team"]["team"] as Array).size(), 1, "eggs stay out")
	assert_false(state.extra.has("hall_of_fame"))
	Gen5EndingPage.crown(state, Gen5Layout.FIRST, DATE, true)
	assert_eq(int(state.extra["hall_of_fame"][0]["number"]), 1, "the League is the first entry")


func test_the_sequels_first_victory_is_a_champions() -> void:
	var state: Gen5State = _state()
	Gen5EndingPage.crown(state, Gen5Layout.SECOND, DATE, false)
	assert_eq((state.extra["hall_of_fame"] as Array).size(), 1)
	assert_eq(state.extra["completed"], DATE)


func test_the_oldest_team_leaves_a_full_hall() -> void:
	var state: Gen5State = _state()
	for victory: int in Gen5EndingPage.TEAMS + 2:
		Gen5EndingPage.crown(state, Gen5Layout.SECOND, DATE, victory > 0)
	var hall: Array = state.extra["hall_of_fame"]
	assert_eq([hall.size(), int(hall[0]["number"]), int(hall[-1]["number"])], [Gen5EndingPage.TEAMS, 3, Gen5EndingPage.TEAMS + 2])
