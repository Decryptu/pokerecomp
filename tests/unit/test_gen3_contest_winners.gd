extends GutTest

var data: Gen3ContestFixture
var events: Gen3EventData
var winners: Gen3ContestWinners


func before_each() -> void:
	data = Gen3ContestFixture.hall()
	events = Gen3MenuFixture.events_for(data)
	winners = Gen3ContestWinners.new(data, events)


func _names() -> Array:
	return range(Gen3ContestWinners.SLOTS).map(func(slot: int) -> String: return winners.at(slot).get("nickname", ""))


func _contest(place: int, category: int = 2) -> Gen3Contest: # The player's place is 0 or 1, and foe 0 has the other.
	var out: Gen3Contest = data.contest(events.random, category, 3)
	for seat: int in Gen3Contest.SEATS:
		out.seats[seat].place = [1 - place, 2, 3, place][seat]
	return out


func test_a_new_game_starts_with_the_cartridges_own_portraits() -> void:
	assert_eq(_names(), ["OLD 0", "OLD 1", "OLD 2", "OLD 3", "OLD 4", "OLD 5", "OLD 6", "OLD 7", "", "", "", "", ""])
	assert_eq([winners.at(6)["trainer"], winners.at(6)["species"], winners.at(6)["category"], winners.at(6)["rank"], winners.in_museum()], ["ONE 6", 7, 1, 2, 0])


func test_the_lobby_hangs_whoever_won_and_takes_its_oldest_down() -> void:
	winners.hang(_contest(1))
	winners.hang(_contest(0))
	assert_true(String(winners.at(1)["nickname"]).begins_with("FOE"))
	assert_eq([_names()[0]] + _names().slice(2, 8), ["A", "OLD 0", "OLD 1", "OLD 2", "OLD 3", "OLD 6", "OLD 7"])
	assert_eq([winners.at(0)["category"], winners.at(0)["rank"], winners.at(0)["trainer"]], [2, 3, "ASH"])


func test_the_museum_takes_one_of_the_players_for_each_category() -> void:
	assert_false(winners.give(_contest(1)))
	assert_eq(winners.in_museum(), 0)
	for category: int in [2, 2, 4]:
		assert_true(winners.give(_contest(0, category)))
		assert_eq(int(winners.at(Gen3ContestWinners.MUSEUM + category)["category"]) / Gen3ContestWinners.CAPTIONS, category)
	assert_eq(winners.in_museum(), 2)


func test_portraits_come_back_from_a_save() -> void:
	winners.give(_contest(0))
	var back := Gen3EventData.new(data.id)
	back.from_row(data, JSON.parse_string(JSON.stringify(events.to_row())))
	var there := Gen3ContestWinners.new(data, back)
	assert_eq([there.at(10)["nickname"], there.at(0)["nickname"], there.in_museum()], ["A", "OLD 0", 1])
