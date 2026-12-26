extends GutTest

const Mode = Gen4FrontierCastle.Mode
const Stat = Gen4FrontierCastle.Stat


class Cartridge:
	extends GameData

	func gen4_files() -> Gen4Files:
		return Gen4Files.from_members({})


func _castle(state: Gen4State) -> Gen4FrontierCastle:
	var data := Cartridge.new()
	data.id = &"platinum"
	return Gen4FrontierCastle.new(data, state)


func _mon(species: int) -> Dictionary:
	return {"species": species, "level": 50, "hp": 100, "stats": [100, 1, 1, 1, 1, 1], "status": 0, "item": 0, "moves": [1, 2], "pp": [20, 20], "pp_ups": [0, 0]}


func _entered(state: Gen4State, mode: Mode = Mode.SINGLE) -> Gen4FrontierCastle:
	var castle: Gen4FrontierCastle = _castle(state)
	castle.start(mode, [])
	castle.run["party"] = [_mon(1), _mon(4), _mon(7)]
	castle.make_ready()
	return castle


func _win_round(castle: Gen4FrontierCastle) -> void:
	for _battle: int in Gen4FrontierCastle.ROUND:
		castle.won_one()
		castle.beat_one()
	castle.finish(true)


func test_a_battle_is_paid_by_how_the_party_comes_out_of_it() -> void:
	var castle: Gen4FrontierCastle = _entered(Gen4State.new())
	castle.known[1]["shift"] = Gen4FrontierCastle.Shift.UP
	assert_eq(castle.earn(), 36, "seven for each unhurt, eight for few PP and seven for the foe that was raised")
	assert_false(castle.fainted)
	castle.make_ready()
	castle.run["party"][0]["hp"] = 0
	castle.run["party"][1].merge({"hp": 50, "status": 8, "pp": [13, 20]}, true)
	assert_eq(castle.earn(), 18, "none for the fainted, five for the poisoned at half, seven, and six for seven PP")
	assert_true(castle.fainted)
	castle.make_ready()
	assert_eq([castle.run["party"][0]["hp"], castle.run["party"][1]["hp"], castle.run["party"][1]["status"]], [1, 50, 0], "nothing else heals between battles")


func test_points_and_ranks_last_as_long_as_the_streak() -> void:
	var state := Gen4State.new()
	var castle: Gen4FrontierCastle = _entered(state)
	assert_eq(castle.at(Stat.POINTS), 10)
	assert_false(castle.rank_up(Stat.RENTALS))
	castle.receive(Mode.SINGLE, 300)
	assert_true(castle.rank_up(Stat.RENTALS))
	assert_eq([castle.at(Stat.POINTS), castle.at(Stat.SPENT), castle.rank_cost(Stat.RENTALS)], [210, 100, 150], "the next rank costs more")
	_win_round(castle)
	assert_eq([castle.points(), castle.at(Stat.LATEST), castle.at(Stat.BEST_POINTS)], [3, 7, 210])
	castle = _entered(state)
	assert_eq([castle.run["round"], castle.at(Stat.POINTS), castle.at(Stat.RENTALS)], [1, 220, 2], "ten more to begin a round with")
	castle.won_one()
	castle.finish(false)
	assert_eq([castle.at(Stat.BEST), castle.at(Stat.RENTALS)], [8, 1])
	castle = _entered(state)
	assert_eq([castle.run["streak"], castle.at(Stat.POINTS), castle.at(Stat.SPENT), castle.at(Stat.BEST)], [0, 10, 0, 8])
	assert_eq(castle.points_of(Mode.DOUBLE), 0, "the double battles have their own")


func test_the_master_waits_at_two_battles_of_a_single_streak() -> void:
	var state := Gen4State.new()
	for mode: Mode in [Mode.SINGLE, Mode.DOUBLE]:
		var castle: Gen4FrontierCastle = _entered(state, mode)
		var kinds: Array[int] = []
		for streak: int in [19, 20, 47, 48]:
			castle.run["streak"] = streak
			kinds.append(castle.next_kind())
		assert_eq(kinds, [0, 1, 0, 2] if mode == Mode.SINGLE else [0, 0, 0, 0])
		castle.run.merge({"streak": 21, "round": 3}, true)
		assert_eq(castle.points(), 20 if mode == Mode.SINGLE else 4)


func test_a_rest_is_found_again() -> void:
	var state := Gen4State.new()
	var castle: Gen4FrontierCastle = _entered(state)
	castle.won_one()
	castle.beat_one()
	castle.run["party"][2]["hp"] = 12
	castle.keep()
	castle = _castle(state)
	castle.load_round(true)
	assert_eq([castle.run["battle"], castle.run["streak"], castle.run["party"][2]["hp"], castle.run["kept"]], [1, 1, 12, false])
	state.party = [_mon(9), _mon(1), _mon(4), _mon(7)]
	castle.run.merge({"slots": [1, 2, 3], "party": [0, 5, 0].map(func(item: int) -> Dictionary: return {"hp": 40, "status": 8, "item": item, "pp": [3, 4, 0, 0]})}, true)
	castle.run.erase("streak")
	castle.load_round(true)
	assert_eq(castle.run["party"][1], _mon(4).merged({"hp": 40, "status": 8, "item": 5, "pp": [3, 4]}, true), "a cartridge's save has only what the round changed")
	assert_eq([castle.run["streak"], castle.run["round"], state.party[2]["hp"]], [1, 0, 100])


func test_items_do_not_keep_anyone_out() -> void:
	var state := Gen4State.new()
	for species: int in [25, 25, 150, 6]:
		state.party.append({"species": species, "item": 5})
	assert_true(Gen4FrontierCastle.eligible(state, 2))
	assert_false(Gen4FrontierCastle.eligible(state, 3), "two of a species and one that is banned")
	assert_eq(Gen4FrontierCastle.refusal([state.party[0], state.party[3]]), 0)
	assert_eq(Gen4FrontierCastle.refusal([state.party[0], state.party[1]]), Gen4PartyPage.Entry.IDENTICAL)
