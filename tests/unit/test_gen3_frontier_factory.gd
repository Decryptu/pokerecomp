extends Gen3FrontierTest

const FACTORY: String = "CallBattleFactoryFunction"
const TENT: String = "CallSlateportTentFunction"
const GENERATE_FOES: int = 12
const GENERATE_RENTALS: int = 13


func _factory() -> Gen3FrontierFactory:
	return tower as Gen3FrontierFactory


func _open(level: int = 0, special: String = FACTORY) -> void:
	events.party.assign([Gen3MenuFixture.mon("OWN", {"level": 40})])
	_enter(0, level, Gen3Frontier.Site.FACTORY, special)


func _rent_first_three(asked: int = 6, special: String = FACTORY) -> Array:
	_call(special, asked)
	var laid_out: Array = _requested("field_special").back()["mons"]
	_factory().rent(laid_out, [2, 0, 4])
	return laid_out


func _rows(from: int, count: int) -> Array:
	return state["rentals"].slice(from, from + count).map(func(rental: Array) -> int: return rental[0])


func test_six_pokemon_are_laid_out_from_the_challenges_range() -> void:
	_open()
	for row: Array in [[0, 0], [7, 10], [21, 30]]:
		state["streaks_won"]["4_0_0"] = row[0]
		_call(FACTORY, GENERATE_RENTALS)
		var drawn: Array = _rows(0, 6)
		assert_eq([drawn.size(), drawn.filter(func(mon: int) -> bool: return mon < row[1] or mon > row[1] + 9)], [6, []])
		assert_eq(drawn.filter(func(mon: int) -> bool: return drawn.count(mon) > 1), [])


func test_past_rentals_bring_some_of_the_next_range() -> void:
	_open()
	for row: Array in [[14, 0], [15, 1], [29, 3], [43, 5]]:
		state["rents"]["4_0_0"] = row[0]
		_call(FACTORY, GENERATE_RENTALS)
		assert_eq(_rows(0, 6).map(func(mon: int) -> bool: return mon >= 10), range(6).map(func(place: int) -> bool: return place < row[1]))


func test_the_player_battles_with_the_three_chosen_in_their_order() -> void:
	_open()
	_call(FACTORY, GENERATE_RENTALS)
	var laid_out: Array = _rent_first_three()
	assert_eq(events.party, [laid_out[2], laid_out[0], laid_out[4]])
	assert_eq(_rows(0, 3).map(func(row: int) -> int: return row + 1), events.party.map(func(mon: Dictionary) -> int: return mon["species"]))
	assert_eq(events.party.map(func(mon: Dictionary) -> Array: return [mon["level"], mon["friendship"], mon["rental"]]), [[50, 0, true], [50, 0, true], [50, 0, true]])


func test_an_opponent_never_brings_what_was_laid_out() -> void:
	_open()
	state["streaks_won"]["4_0_0"] = 7
	for time: int in 10:
		_call(FACTORY, GENERATE_RENTALS)
		state["rentals"] = state["rentals"].slice(0, 6)
		_call(FACTORY, GENERATE_FOES)
		var drawn: Array = events.rented["drawn"]
		assert_eq([drawn.size(), drawn.filter(func(row: int) -> bool: return row in _rows(0, 6))], [3, []])


func test_a_swap_takes_a_beaten_pokemon_and_counts_once() -> void:
	_open()
	_call(FACTORY, GENERATE_RENTALS)
	_rent_first_three()
	_call(FACTORY, GENERATE_FOES)
	var foes: Array = tower.opponent()["party"]
	foes[1]["item"] = 0
	_call(FACTORY, 9)
	assert_eq([_rows(3, 3), foes[1]["item"] != 0], [events.rented["drawn"], true])
	_factory().swap(0, 1)
	assert_eq([events.party[0]["species"], events.party[0]["friendship"], _rows(0, 1)], [foes[1]["species"], 0, _rows(4, 1)])
	assert_false(is_same(events.party[0], foes[1]))
	_call(FACTORY, 2, 3, 1)
	assert_eq(_call(FACTORY, 1, 3), 0)
	_call(FACTORY, 8)
	_call(FACTORY, 2, 3, 1)
	_call(FACTORY, 2, 3, 2)
	assert_eq(_call(FACTORY, 1, 3), 1)


func test_a_paused_challenge_brings_the_same_pokemon_back() -> void:
	_open()
	_call(FACTORY, GENERATE_RENTALS)
	_rent_first_three()
	var before: Array = events.party.duplicate(true)
	events.party.assign([Gen3MenuFixture.mon("OWN")])
	events.rented = {}
	_call(FACTORY, 10, 1)
	for key: String in ["species", "personality", "ivs", "stats", "item", "moves", "ability_num"]:
		assert_eq(events.party.map(func(mon: Dictionary) -> Variant: return mon[key]), before.map(func(mon: Dictionary) -> Variant: return mon[key]), key)


func test_items_lost_in_battle_come_back() -> void:
	_open()
	_call(FACTORY, GENERATE_RENTALS)
	_rent_first_three()
	var items: Array = events.party.map(func(mon: Dictionary) -> int: return mon["item"])
	events.party[1]["item"] = 0
	_call(FACTORY, 16)
	assert_eq(events.party.map(func(mon: Dictionary) -> int: return mon["item"]), items)


func test_a_tie_has_no_most_common_type() -> void:
	_open()
	var types: Dictionary = {1: [10, 10], 2: [11, 11], 3: [11, 2], 4: [2, 10]}
	var data := TypedCartridge.new()
	data.id = RomRegistry.EMERALD
	data.kinds = types
	tower.data = data
	for row: Array in [[[0, 1, 2], 11], [[0, 1, 3], 10], [[1, 2, 3], 18]]:
		events.rented["drawn"] = row[0]
		assert_eq(_call(FACTORY, 14), row[1])


func test_a_team_shows_its_style_by_its_moves() -> void:
	_open()
	var mons: PackedByteArray = tower._assets.bytes("mons").duplicate()
	for row: Array in [[[201, 201, 201], 1], [[206, 206, 0], 0], [[206, 206, 206], 2], [[201, 203, 203], 5], [[203, 203, 204, 204, 202, 202], 8]]:
		var moves: Array = row[0]
		for at: int in 12:
			mons.encode_u16((at / 4) * Gen3BattleTowerAssets.MON_BYTES + 2 + at % 4 * 2, moves[at] if at < moves.size() else 0)
		tower._assets = Gen3Assets.from_runs({"mons": mons, "style_moves": tower._assets.bytes("style_moves")})
		events.rented["drawn"] = [0, 1, 2]
		assert_eq(_call(FACTORY, 15), row[1])


func test_opponents_think_harder_with_each_challenge() -> void:
	_open()
	_call(FACTORY, GENERATE_RENTALS)
	for row: Array in [[0, 0], [14, 1], [27, 1], [28, 7]]:
		state["streaks_won"]["4_0_0"] = row[0]
		_call(FACTORY, GENERATE_FOES)
		assert_eq(tower.opponent()["ai_flags"], row[1])


func test_the_tent_lends_weaker_pokemon_of_its_own() -> void:
	_open(Gen3Frontier.TENT_LEVEL, TENT)
	_call(TENT, 9)
	assert_eq([_rows(0, 6).filter(func(row: int) -> bool: return row >= 70), events.party.size()], [[], 1])
	_rent_first_three(6, TENT)
	assert_eq(events.party.map(func(mon: Dictionary) -> Array: return [mon["level"], mon["ivs"][0]]), [[30, 0], [30, 0], [30, 0]])


class TypedCartridge extends FrontierCartridge:
	var kinds: Dictionary

	func species(number: int) -> Dictionary:
		return super(number).merged({"types": kinds.get(number, [0, 0])}, true)


func test_a_record_streak_keeps_the_swaps_it_took() -> void:
	_open()
	for row: Array in [[3, 5, 5], [2, 9, 5], [4, 1, 1]]:
		state["streaks_won"]["4_0_0"] = row[0]
		state["rents"]["4_0_0"] = row[1]
		_factory()._raise_records()
		assert_eq(state["rents_best"]["4_0_0"], row[2], str(row))
