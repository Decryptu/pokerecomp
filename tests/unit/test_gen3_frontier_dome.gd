extends Gen3FrontierTest

const DOME: String = "CallBattleDomeFunction"
const WON: int = 1
const LOST: int = 2
const RETIRED: int = 9


func _dome() -> Gen3FrontierDome:
	return tower as Gen3FrontierDome


func _open(streak: int = 0, stats: int = 60) -> void:
	events.party.assign(["ONE", "TWO", "THREE"].map(func(name: String) -> Dictionary: return Gen3MenuFixture.mon(name, {"stats": [stats, stats, stats, stats, stats, stats]})))
	_enter(0, 0, Gen3Frontier.Site.DOME, DOME)
	state["chosen"] = [0, 1, 2]
	state["streaks_won"]["1_0_0"] = streak
	state["battle"] = 0
	_call(DOME, 22)


func _entrants() -> Array:
	return state["dome"]["trainers"]


func _seed_of(id: int) -> int:
	return _entrants().find_custom(func(entrant: Dictionary) -> bool: return entrant["id"] == id)


func _play(how: int = WON) -> void:
	_call(DOME, 9)
	_call(DOME, 12, how)
	state["battle"] += int(how == WON)


func _gone_by_round() -> Array:
	return range(4).map(func(at: int) -> int: return _entrants().filter(func(entrant: Dictionary) -> bool: return entrant["out"] and entrant["at"] == at).size())


func test_sixteen_different_trainers_enter_with_three_different_pokemon() -> void:
	_open()
	var ids: Dictionary = {}
	for entrant: Dictionary in _entrants():
		ids[entrant["id"]] = true
		if entrant["id"] != Gen3FrontierDome.PLAYER:
			assert_eq([entrant["mons"].size(), entrant["mons"].map(func(row: int) -> int: return row % 4).reduce(func(sum: int, at: int) -> int: return sum | 1 << at, 0) in [7, 11, 13, 14]], [3, true])
	assert_eq([ids.size(), ids.has(Gen3FrontierDome.PLAYER)], [16, true])


func test_the_strongest_party_is_seeded_first_and_the_weakest_last() -> void:
	_open(0, 900)
	assert_eq(_seed_of(Gen3FrontierDome.PLAYER), 0)
	_open(0, 1)
	assert_eq(_seed_of(Gen3FrontierDome.PLAYER), 15)


func test_each_round_halves_the_field() -> void:
	_open()
	for at: int in 4:
		assert_eq(_gone_by_round(), [8, 4, 2, 1].map(func(count: int) -> int: return count if [8, 4, 2, 1].find(count) < at else 0))
		_play()
	assert_eq([_gone_by_round(), _entrants()[_seed_of(Gen3FrontierDome.PLAYER)]["out"]], [[8, 4, 2, 1], false])
	_call(DOME, 20)
	assert_eq(tower.services.strings[0], events.player_name)


func test_a_match_leaves_one_of_its_two() -> void:
	_open()
	for at: int in 4:
		_play()
		for rank: int in 16:
			assert_eq(Gen3FrontierDome.block(rank, at).filter(func(other: int) -> bool: return not _entrants()[other]["out"] or _entrants()[other]["at"] > at).size(), 1)


func test_without_the_player_the_tourney_is_played_to_its_end() -> void:
	for how: int in [LOST, RETIRED]:
		_open()
		_play()
		_play(how)
		var own: Dictionary = _entrants()[_seed_of(Gen3FrontierDome.PLAYER)]
		assert_eq([_gone_by_round(), own["at"], own["forfeited"]], [[8, 4, 2, 1], 1, how == RETIRED])


func test_the_last_move_is_kept_for_the_match_card() -> void:
	_open()
	events.battle_results = {"last_move": 57, "foe_move": 89}
	_call(DOME, 9)
	var foe: int = tower.battle.opponent_a
	_call(DOME, 12, WON)
	assert_eq(_entrants()[_seed_of(foe)]["move"], 57)
	state["battle"] = 1
	_play(LOST)
	assert_eq(_entrants()[_seed_of(Gen3FrontierDome.PLAYER)]["move"], 89)


func test_a_draw_goes_to_the_better_seed() -> void:
	for row: Array in [[900, 1], [1, 2]]:
		_open(0, row[0])
		_call(DOME, 9)
		assert_eq(_call(DOME, 19), row[1])


func test_the_ace_waits_for_the_final_on_the_other_side() -> void:
	for stats: int in [1, 900]:
		_open(4, stats)
		var ace: int = _seed_of(Gen3FrontierDome.BRAIN)
		assert_true(ace in [0, 1])
		assert_eq(Gen3FrontierDome.rival(_entrants(), _seed_of(Gen3FrontierDome.PLAYER), 2) == ace, false)
		for at: int in 3:
			_play()
		_call(DOME, 9)
		assert_eq(tower.battle.opponent_a, Gen3FrontierDome.BRAIN)
	_open(3)
	assert_eq(_seed_of(Gen3FrontierDome.BRAIN), -1)


func test_two_of_the_three_fight_and_the_three_stay_chosen() -> void:
	_open()
	events.chosen_party.assign([2, 0, 1])
	_call("CallFrontierUtilFunc", 2, Gen3Frontier.DATA_CHOSEN)
	events.saved_party = events.party.duplicate(true)
	events.chosen_party.assign([1, 0])
	_call(DOME, 2, 8)
	_call(DOME, 18)
	assert_eq(events.party.map(func(mon: Dictionary) -> String: return mon["nickname"]), ["TWO", "ONE"])
	assert_eq([Array(state["chosen"]), Array(state["dome_two"])], [[2, 0, 1], [1, 0]])


func test_the_opponent_brings_two_that_answer_the_party() -> void:
	_open()
	var data := AnsweringCartridge.new()
	data.id = RomRegistry.EMERALD
	tower.data = data
	_call(DOME, 9)
	var rank: int = _seed_of(tower.battle.opponent_a)
	_entrants()[rank]["mons"] = [0, 1, 3]
	var best: Array = tower.opponent()["party"].map(func(mon: Dictionary) -> int: return mon["species"])
	best.sort()
	assert_eq(best, [2, 4])


func test_old_results_are_drawn_once_and_after_a_challenge_cut_short() -> void:
	_enter(0, 0, Gen3Frontier.Site.DOME, DOME)
	state["status"] = Gen3Frontier.Status.NONE
	_call(DOME, 21)
	var drawn: Array = _entrants().map(func(entrant: Dictionary) -> int: return entrant["id"])
	assert_eq([drawn.size(), _gone_by_round(), Gen3FrontierDome.PLAYER in drawn], [16, [8, 4, 2, 1], false])
	_call(DOME, 21)
	assert_eq(_entrants().map(func(entrant: Dictionary) -> int: return entrant["id"]), drawn)
	state["status"] = Gen3Frontier.Status.SAVING
	_call(DOME, 21)
	assert_ne(_entrants().map(func(entrant: Dictionary) -> int: return entrant["id"]), drawn)


func test_a_team_is_described_by_its_training() -> void:
	for row: Array in [[[0, 252, 0, 252, 0, 0], 6], [[0, 0, 0, 0, 0, 252], 20], [[252, 252, 0, 0, 0, 0], 0], [[84, 84, 84, 84, 84, 84], 42], [[100, 100, 100, 100, 100, 0], 41]]:
		var mons: Array = range(3).map(func(_place: int) -> Dictionary: return {"evs": row[0], "nature": 0})
		assert_eq(Gen3FrontierDome.training(mons), row[1], str(row[0]))


class AnsweringCartridge extends FrontierCartridge: # The party is of type 2; the moves of odd rows are of type 1, which harms it most.
	func species(number: int) -> Dictionary:
		return super(number).merged({"types": [2, 2]}, true)

	func move(number: int) -> Dictionary:
		return super(number).merged({"type": 1 if number == 33 else 0}, true)
