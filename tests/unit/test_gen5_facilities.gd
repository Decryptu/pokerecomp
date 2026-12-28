extends GutTest
## The rules of Unova's side places, with tables that no cartridge gave.


func _data(game: StringName, members: Dictionary = {}) -> GameData:
	var data := GameData.new()
	data.id = game
	data.generation = RomRegistry.GEN5
	data._gen4_files = Gen4Files.from_members(members)
	return data


func _shorts(numbers: Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(numbers.size() * 2)
	for index: int in numbers.size():
		out.encode_u16(index * 2, numbers[index])
	return out


func _state(game: StringName, extra: Dictionary = {}) -> Gen5State:
	var state := Gen5State.new(game)
	state.random.value = 77
	state.extra = extra
	return state


func test_the_battle_test_judges_how_five_battles_were_fought() -> void:
	assert_eq(Gen5TrialHouse.score({}), 0, "Never below nothing.")
	assert_eq(Gen5TrialHouse.score({"won": 5, "foes_fainted": 15, "health": 500, "turns": 20}), 5000 + 1200 + 500 - 200 - 500)
	assert_eq([Gen5TrialHouse.rank_of(999), Gen5TrialHouse.rank_of(3000), Gen5TrialHouse.rank_of(9999)], [0, 3, 6])
	assert_eq([1, 50, 51, 200, 201].map(func(number: int) -> int: return Gen5Hall.ivs_of(number)), [3, 6, 6, 31, 31])


func test_a_key_opens_what_it_is_for() -> void:
	var state: Gen5State = _state(RomRegistry.BLACK2)
	assert_eq(Gen5Keys.choose(state, Gen5Keys.Setting.DIFFICULTY, Gen5Keys.Difficulty.CHALLENGE, 1, 1), Gen5Keys.Refusal.LOCKED)
	Gen5Keys.win(state, Gen5Keys.final_key(RomRegistry.BLACK2))
	Gen5Keys.win(state, Gen5Keys.Kind.CITY)
	assert_eq(Gen5Keys.choose(state, Gen5Keys.Setting.DIFFICULTY, Gen5Keys.Difficulty.CHALLENGE, 1, 1), Gen5Keys.Refusal.NONE)
	assert_eq(Gen5Keys.level_difference(state, {"level_adjust": 4}), 4)
	assert_eq([Gen5Keys.won(state, Gen5Keys.Kind.CITY), Gen5Keys.usable(state, Gen5Keys.Kind.CITY)], [true, false], "It is for the other version.")
	state.extra["keys"]["usable"].append(float(Gen5Keys.Kind.CITY))
	assert_eq(Gen5Keys.choose(state, Gen5Keys.Setting.CITY, 1, 1, Gen5Keys.CITIES[1]), Gen5Keys.Refusal.THERE)
	assert_eq(Gen5Keys.choose(state, Gen5Keys.Setting.CITY, 1, 1, 1), Gen5Keys.Refusal.NONE)
	assert_eq(Gen5Keys.city(state, RomRegistry.BLACK2), Gen5Keys.City.WHITE)


func test_a_journey_of_before_opens_memories_until_another_takes_its_place() -> void:
	var before: Gen5State = _state(RomRegistry.BLACK, {"musical": {"props": [3], "total": 90, "shows": 2}})
	before.player_name = "Hilbert"
	before.badges = 1
	for flag: int in Gen5MemoryLink.HAPPENED: ## None of what a memory tells of.
		before.set_flag(flag, not Gen5MemoryLink.HAPPENED[flag])
	var link := Gen5MemoryLink.new(_state(RomRegistry.BLACK2, {}))
	assert_eq([link.is_same(Gen5MemoryLink.summary(before)), link.link(Gen5MemoryLink.summary(before)), link.opened()], [true, true, [0, 6]])
	assert_eq([link.player(Gen5MemoryLink.Part.SHOWS)["name"], link.player(Gen5MemoryLink.Part.CHAMPIONS)], ["Hilbert", {}])
	assert_false(link.link(Gen5MemoryLink.summary(before)), "Nothing new the second time.")
	before.player_name = "Ann"
	before.extra["musical"]["shows"] = 0
	assert_true(link.is_same(Gen5MemoryLink.summary(before)), "Another journey that brings nothing takes nothing away.")
	before.badges = 3
	assert_false(link.is_same(Gen5MemoryLink.summary(before)))


func test_the_tournaments_open_one_after_the_other() -> void:
	const Cup := Gen5Tournament.Cup
	var rows := PackedByteArray()
	for cup: int in range(Cup.CHAMPIONS, Cup.MIX_MASTER + 1):
		rows.append_array(PackedByteArray([0, 0, 14 + cup, 0, 0, 0, 5, 6, 7, 8]))
	var state: Gen5State = _state(RomRegistry.BLACK2)
	var cups := Gen5Tournament.new(_data(RomRegistry.BLACK2, {&"table/tournaments": [rows]}), state)
	assert_eq([Cup.DRIFTVEIL_FIRST, Cup.DRIFTVEIL, Cup.UNOVA].map(cups.is_open), [true, false, false])
	state.set_flag(Gen5ScriptProgress.HALL_OF_FAME)
	cups.cup = Cup.UNOVA
	assert_eq([cups.is_open(Cup.UNOVA), cups.would_open(Cup.KANTO), cups.points()], [true, true, 5])
	for cup: int in Gen5Tournament.ALL_LEADERS:
		assert_false(cups.is_open(Cup.WORLD))
		cups.cup = cup as Cup
		cups.record_win()
	assert_eq([cups.is_open(Cup.WORLD), cups.is_open(Cup.CHAMPIONS), cups.count_wins(Cup.NONE, 0)], [true, false, 5])
	cups.cup = Cup.WORLD
	for _win: int in Gen5Tournament.WORLD_WINS:
		cups.record_win()
	assert_true(cups.is_open(Cup.CHAMPIONS))


func test_the_subway_changes_its_trainers_with_the_streak() -> void:
	var pools: Array = []
	for pool: int in 40:
		pools.append_array([pool * 100, pool * 100 + 50])
	var state: Gen5State = _state(RomRegistry.BLACK)
	var subway := Gen5Subway.new(_data(RomRegistry.BLACK, {&"table/subway_pools": [_shorts(pools)]}), state)
	subway.start(Gen5Subway.Line.SINGLE)
	subway.board()
	subway.draw_trainers()
	assert_eq(subway.run["trainers"].size(), Gen5Subway.CARS)
	assert_true(subway.run["trainers"].slice(0, 6).all(func(number: int) -> bool: return number in range(200, 251)), str(subway.run["trainers"]))
	for _car: int in Gen5Subway.CARS:
		assert_false(subway.is_over())
		subway.advance()
	assert_true(subway.is_over())
	subway.finish(true)
	assert_eq([subway.streak(Gen5Subway.Line.SINGLE), subway.stage(Gen5Subway.Line.SINGLE)], [7, 1])
	assert_eq([Gen5Subway.first_partner(true) - Gen5Subway.first_partner(false), Gen5Subway.has_partner(Gen5Subway.Line.MULTI)], [Gen5Subway.PARTNERS, true])


func test_those_who_live_in_the_city_grow_tired_of_it() -> void:
	var people: Array = range(Gen5City.KINDS).map(func(_id: int) -> PackedByteArray: return _shorts(range(40, 64)))
	var state: Gen5State = _state(RomRegistry.BLACK)
	var city := Gen5City.new(_data(RomRegistry.BLACK, {Gen5City.ARCHIVE: people}), state)
	assert_eq(city.people().size(), Gen5City.MOST)
	var one: Dictionary = city.people()[0]
	var mood: int = one["mood"]
	city.listen(one["id"])
	city.listen(one["id"])
	assert_eq(one["mood"], mood + Gen5City.TALKED, "Once a day.")
	city.count_beaten(one["id"])
	assert_eq([city.fights(one["id"]), int(city.memory["counter"])], [false, 1])
	city.pass_days(1, 100)
	assert_eq([one["mood"], one["marks"]], [mood + Gen5City.TALKED - Gen5City.TIRED, Gen5City.Mark.ALL])
	one["mood"] = 1
	city.pass_days(1, 100)
	assert_eq([city.person(one["id"]), city.people("gone")[0]["id"]], [{}, one["id"]])


func test_the_royal_unova_sails_until_the_fourth_bell() -> void:
	var table: PackedByteArray = PackedInt32Array(range(1, 1 + (Gen5Boat.TRAINERS_AT + 2 * Gen5Boat.TRAINER_KINDS * Gen5Boat.TRAINER_ROW + Gen5Boat.ROOMS * Gen5Boat.GUEST_ROW) / 4)).to_byte_array()
	for cabin: int in Gen5Boat.ROOMS:
		table.encode_u32(Gen5Boat.SIDES_AT + cabin * 8, int(cabin >= 8))
	var dice := Gen5Random.new()
	for weekday: int in 7:
		var boat := Gen5Boat.new({}, table, dice)
		boat.set_sail(weekday, true)
		assert_eq([boat.tell(Gen5Boat.Told.TRAINERS), boat.tell(Gen5Boat.Told.BEATEN), boat.record.rooms.size()], [Gen5Boat.TRAINERS[weekday], 0, 15])
		assert_true(boat.tell(Gen5Boat.Told.STARBOARD) > 0 and boat.tell(Gen5Boat.Told.PORT) > 0)
	var boat := Gen5Boat.new({}, table, dice)
	boat.set_sail(0, false)
	var rung: int = 0
	var frames: int = 0
	while not boat.tick():
		frames += 1
		rung += int(boat.bell())
	assert_eq([rung, frames], [4, Gen5Boat.BELLS * Gen5Boat.BELL])


func test_the_entree_forest_grows_with_those_who_come() -> void:
	var forest := Gen5Forest.new(_state(RomRegistry.BLACK))
	assert_eq(forest.map(), [0, 1, 0, 9, 8, 10, 6, 5, 7])
	assert_eq([forest.looks(5), forest.looks(1), forest.looks(8), forest.beside(Gen4Object.Way.NORTH)], [0, 1, 5, 8])
	for number: int in 121:
		forest.add(1 + number, 0, 0, 1, 0, false)
	assert_eq([int(forest.record.depth), forest.map().size()], [1, 12])
	assert_eq([forest.slots()[0], forest.mon(50)[0]], [50, 1])
	forest.remove(50)
	assert_eq(forest.mon(50)[0], 2, "Those behind move up.")
	assert_true(forest.move_across(50))
	assert_eq([forest.mon(10)[0], forest.mon(50)[0]], [2, 3])


func test_a_costume_is_summed_up_by_its_strongest_kinds() -> void:
	var musical := Gen5Musical.new(Gen4Files.from_members({&"musical_item": [PackedByteArray()]}), _state(RomRegistry.BLACK))
	for row: Array in [[[3, 1, 0, 0], [4, 5, 6], 0], [[2, 2, 2, 2], [9, 8, 5], 4], [[1, 1, 1, 0], [9, 8, 7], 4], [[0, 0, 1, 5], [7, 6, 4], 3]]:
		musical.record["kinds"] = row[0]
		assert_eq([musical.summary(), musical.most(false)], [row[1], row[2]], str(row[0]))


func test_the_studios_count_a_star_up() -> void:
	var state: Gen5State = _state(RomRegistry.BLACK2, {"studio": {"lists": [[0.0], [], [], [0.0], [], [], []], "points": 40, "greeted": [0.0], "posters": [0, 0, 0, 0], "best": {}}})
	var studio := Gen5Studio.new(Gen4Files.from_members({}), state)
	assert_eq([studio.level(), studio.greet(), studio.greet(), studio.has(Gen5Studio.List.OPEN, 0)], [2, false, true, true])
	assert_eq(studio.record.shown.size(), Gen5Studio.SLOTS, "A cartridge's save brings no films.")


func test_join_avenue_draws_the_same_for_the_whole_day() -> void:
	assert_eq(Gen5Avenue.draw(1234, 5, 100), Gen5Avenue.draw(1234, 5, 100))
	assert_ne(Gen5Avenue.next_seed(1234), 1234)
	assert_eq([Gen5AvenueShop.rounded(104), Gen5AvenueShop.rounded(105)], [100, 110])
	assert_eq([Gen5ScriptAvenue.effort(0, 0, -10), Gen5ScriptAvenue.effort(5, 0, -10), Gen5ScriptAvenue.effort(250, 0, 10), Gen5ScriptAvenue.effort(100, 408, 10), Gen5ScriptAvenue.effort(100, 410, 10)],
			[-1, 0, Gen5ScriptAvenue.MOST_EFFORT.x, 102, -1])


func test_a_missions_draws_follow_from_its_seed() -> void:
	var dice: Gen5Random = Gen5FunfestPlaces.random(99, 3)
	var again: Gen5Random = Gen5FunfestPlaces.random(99, 3 + 256)
	assert_eq(Gen5FunfestPlaces._shuffled(range(20), dice), Gen5FunfestPlaces._shuffled(range(20), again))
	assert_eq(Gen5FunfestPlaces.draw(dice, 3, [0, 2] as Array[int]), 1)
	var shares: PackedByteArray = _shorts([5, 50, 6, 30, 7, 20, 0, 0, 0, 0, 0, 0])
	assert_eq([0, 49, 50, 80, 99].map(func(roll: int) -> int: return Gen5FunfestPlaces._weighted(shares, 0, roll)), [5, 5, 6, 7, 7])


func test_a_missions_log_forgets_its_oldest_entries() -> void:
	var missions := Gen5Funfest.new(null)
	missions.on = {"log": [], "read": 1, "score": 4}
	for index: int in Gen5Funfest.MOST_LOGGED + 2:
		missions._note(Gen5Funfest.Event.BEATEN, str(index), false)
	assert_eq([missions.on.log.size(), missions.on.log[0].about, missions.on.log[0].score], [Gen5Funfest.MOST_LOGGED, "2", 4])
	assert_eq(missions.on.read, 0, "What was not seen yet is still to come.")


func test_a_survey_waits_for_its_hours() -> void:
	var questions := PackedByteArray([0, 0, 0, 0, 0, 0, 0, 1, 2, 1, 2, 0, 0, 24])
	var survey := Gen5Survey.new(Gen4Files.from_members({&"table/survey_questions": [questions]}), _state(RomRegistry.BLACK))
	survey.start(1, [1, 2, 255], 1000)
	assert_eq([survey.state(1, 1000 + 3600), survey.remaining(1000 + 3600)], [Gen5Survey.State.RUNS, 23])
	assert_eq(survey.state(1, 1000 + 86400), Gen5Survey.State.WITHOUT_ANSWERS)
	survey.record()["counts"] = [4, 1, 0]
	assert_eq(survey.state(1, 1000 + 86400), Gen5Survey.State.DONE)


func test_the_best_day_is_kept_and_a_new_one_begins() -> void:
	var state: Gen5State = _state(RomRegistry.BLACK, {"records": {"26": 4, "27": 9, "83": 5, "84": 2}})
	Gen5Counts.end_day(Gen5Layout.FIRST, state)
	assert_eq(state.extra["records"], {"26": 9, "83": 5, "81": 0, "85": 0, "87": 0})
	Gen5Counts.add(Gen5Layout.FIRST, state, 123, 50)
	assert_eq(Gen5Counts.of(state, 123), 6, "Each up to a number of its own.")


func test_a_pass_power_ends_its_opposite_and_itself() -> void:
	var rows := PackedByteArray()
	for power: Array in [[Gen5PassPowers.Effect.MORE_WILD, 150], [Gen5PassPowers.Effect.FEWER_WILD, 50], [Gen5PassPowers.Effect.LUCKY, Gen5PassPowers.LUCKIEST]]:
		rows.append_array(_shorts([0, 10, 0, 0, power[1]]) + PackedByteArray([power[0], 1]))
	var powers := Gen5PassPowers.new(Gen4Files.from_members({&"pass_powers": [rows]}))
	assert_eq([powers.count(), powers.wild_rate(20), powers.shiny_rolls(1)], [3, 20, 1])
	powers.start(0)
	assert_eq(powers.wild_rate(20), 30)
	powers.start(1)
	powers.start(2)
	assert_eq([powers.wild_rate(20), powers.shiny_rolls(1), powers.luck(), powers.grotto_rolls(), powers.take_spent()], [10, 2, 3, 1, -1])
	for _step: int in Gen5PassPowers.STEPS_A_MINUTE:
		powers.step()
	assert_eq([powers.take_spent(), powers.take_spent(), powers.take_spent()], [1, 2, -1])


func test_luck_changes_whom_one_meets() -> void:
	var rows := PackedByteArray()
	rows.resize(88)
	rows[40 + 12 * 3] = 7
	var files := Gen4Files.from_members({&"table/slot_odds": [rows]})
	assert_eq(Gen5Wild.odds_of(Gen5Wild.Kind.GRASS, files, 3)[0], 7)
	assert_eq(Gen5Wild.odds_of(Gen5Wild.Kind.GRASS, Gen4Files.from_members({}), 3), Gen5Wild.ODDS[2], "Black and White have no such table.")
