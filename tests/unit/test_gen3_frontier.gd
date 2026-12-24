extends Gen3FrontierTest


func test_each_mode_and_level_keeps_its_own_streak_and_best() -> void:
	for row: Array in [[0, 0, 3], [1, 0, 2], [0, 1, 1]]:
		_enter(row[0], row[1])
		for win: int in int(row[2]):
			_call("CallFrontierUtilFunc", 17)
		_call("CallFrontierUtilFunc", 8)
	assert_eq(state["streaks_best"], {"0_0_0": 3, "0_1_0": 2, "0_0_1": 1})
	assert_eq(events.stats[Gen3Frontier.STAT_SINGLES], 1)
	_enter(0, 0)
	assert_eq([_call("CallBattleTowerFunc", 1, 1), state["streaks_best"]["0_0_0"]], [0, 3], "A streak nothing keeps alive starts again.")
	_call("CallFrontierUtilFunc", 17)
	_call("CallBattleTowerFunc", 2, 2, 1)
	_enter(0, 0)
	assert_eq(_call("CallBattleTowerFunc", 1, 1), 1)


func test_a_challenge_pays_by_its_streak_and_the_purse_has_a_bottom() -> void:
	_enter(0)
	state["streaks_won"]["0_0_0"] = 21
	_call("CallFrontierUtilFunc", 11)
	assert_eq([state["points"], state["card_points"], tower.services.strings[0]], [3, 3, "3"])
	tower.battle.opponent_a = Gen3Frontier.BRAIN
	_call("CallFrontierUtilFunc", 11)
	assert_eq(state["points"], 16, "Ten more for a Brain.")
	_call("TakeFrontierBattlePoints", 20)
	assert_eq([state["points"], state["card_points"]], [0, 16])


func test_the_brain_comes_for_silver_then_gold_then_every_so_often() -> void:
	_enter(0)
	var met := func(streak: int) -> int:
		state["streaks_won"]["0_0_0"] = streak
		return _call("CallFrontierUtilFunc", 9)
	assert_eq([met.call(33), met.call(34), met.call(69)], [0, 1, 0])
	_call("CallFrontierUtilFunc", 13)
	assert_eq([met.call(34), met.call(69)], [0, 2])
	_call("CallFrontierUtilFunc", 13)
	assert_eq([met.call(34), met.call(69), met.call(70), met.call(104)], [3, 4, 0, 4])
	_enter(1)
	state["streaks_won"]["0_1_0"] = 34
	assert_eq(_call("CallFrontierUtilFunc", 9), 0, "Only singles have one.")


func test_the_brain_brings_the_team_of_the_symbol_at_stake() -> void:
	_enter(0)
	_call("CallFrontierUtilFunc", 22)
	for gold: int in 2:
		var foe: Dictionary = tower.opponent()
		assert_eq([foe["name"], foe["win"]], ["ANABEL", "WORDS%d" % (gold * 14)])
		assert_eq(foe["party"].map(func(mon: Dictionary) -> int: return int(mon["species"])), [300 + gold * 3, 301 + gold * 3, 302 + gold * 3])
		assert_true(foe["party"].all(func(mon: Dictionary) -> bool: return mon["level"] == 50 and not Gen3Mon.is_shiny(mon)))
		_call("CallFrontierUtilFunc", 13)


func test_nobody_is_met_twice_and_the_last_battle_is_harder() -> void:
	_enter(0)
	var met: Array = []
	for battle: int in Gen3Frontier.BATTLES:
		_call("CallBattleTowerFunc", 3)
		assert_between(tower.battle.opponent_a, 0 if battle < 6 else 100, 99 if battle < 6 else 139)
		assert_false(tower.battle.opponent_a in met)
		met.append(tower.battle.opponent_a)
		var kind: int = tower.battle.opponent_a % CLASSES
		assert_eq(events.var_get(Gen3Facility.VAR_PERSON), 20 + kind if kind < 5 else 25 + kind)
		assert_eq(_call("CallBattleTowerFunc", 4), battle + 1)


func test_a_trainer_fights_with_their_own_pokemon_at_the_level_chosen() -> void:
	events.party.assign([Gen3MenuFixture.mon("A", {"level": 72})])
	for row: Array in [[0, 0, 3, 50], [1, 1, 4, 72]]:
		_enter(row[0], row[1])
		_call("CallBattleTowerFunc", 3)
		var foe: Dictionary = tower.opponent()
		var first: int = tower.battle.opponent_a % SETS * 4 + 1
		var team: Array = foe["party"]
		assert_eq([team.size(), foe["double"]], [row[2], row[0] == 1])
		for mon: Dictionary in team:
			assert_between(int(mon["species"]), first, first + 3)
			assert_eq([mon["level"], int(mon["personality"]) % Gen3Mon.NATURES, mon["evs"]], [row[3], 3, [255, 255, 0, 0, 0, 0]])
			assert_eq(mon["friendship"], 0 if Gen3Facility.FRUSTRATION in mon["moves"] else 255)
			assert_eq(team.filter(func(other: Dictionary) -> bool: return other["species"] == mon["species"] or other["item"] == mon["item"]).size(), 1)


func test_a_partner_is_one_of_six_classes_and_never_an_opponent() -> void:
	tower.avatar.objects.templates.assign(range(7).map(func(_place: int) -> Dictionary: return {"graphics_id": 0}))
	events.party.assign([Gen3MenuFixture.mon("A"), Gen3MenuFixture.mon("B", {"species": 2})])
	_enter(2)
	_call("CallBattleTowerFunc", 10)
	var trainers: Array = state["trainers"]
	var classes: Array = trainers.slice(0, 6).map(func(number: int) -> int: return number % CLASSES)
	assert_true(classes.all(func(kind: int) -> bool: return classes.count(kind) == 1))
	assert_ne(tower.avatar.objects.templates[6]["graphics_id"], 0)
	var partner: int = trainers[2]
	var brought: Array = trainers.slice(12, 14)
	events.var_set(Gen3ScriptHost.VAR_LAST_TALKED, 4)
	_call("CallBattleTowerFunc", 11, 1)
	assert_eq([tower.services.strings[0], tower.services.strings[1]], ["MOVE%d" % (Gen3Facility.FRUSTRATION if brought[0] % 2 == 0 else 33), "MON%d" % (brought[0] + 1)])
	assert_eq(_requested("message").back()["text"], "PARTNER%d" % (partner % CLASSES * 5 + 1))
	_call("CallBattleTowerFunc", 11, 3)
	assert_eq(trainers.slice(17, 20), [partner] + brought)
	assert_false(partner in trainers.slice(0, 14))
	_call("CallBattleTowerFunc", 3)
	var foe: Dictionary = tower.opponent()
	assert_eq([foe["party"].size(), foe["second"]["party"].size()], [2, 2])
	assert_eq(foe["partner"]["party"].map(func(mon: Dictionary) -> int: return int(mon["species"]) - 1), brought)


func test_enough_must_be_able_to_enter_together() -> void:
	_enter(0)
	events.party.assign([1, 2, 3, 4].map(func(species: int) -> Dictionary: return Gen3MenuFixture.mon("P%d" % species, {"species": species, "level": 50, "item": species})))
	var ask := func(level: int) -> int:
		events.var_set(Gen3ScriptServices.VAR_RESULT, level)
		events.var_set(0x8004, 15)
		tower.run("CallFrontierUtilFunc")
		return events.var_get(0x8004)
	assert_eq(ask.call(0), 0)
	events.party[0]["level"] = 60
	events.party[1]["item"] = 3
	assert_eq([ask.call(0), ask.call(1), state["level_mode"]], [1, 0, 1])
	events.party[3]["species"] = 150
	assert_eq(ask.call(1), 1)


func test_a_hall_without_rooms_lets_nobody_choose_or_save() -> void:
	for site: int in range(7):
		assert_true(Gen3Frontier.runs(site, 0))
	events.var_set(Gen3Frontier.VAR_MODE, Gen3Frontier.Mode.LINK_MULTIS)
	events.var_set(Gen3ScriptServices.VAR_RESULT, 9)
	assert_eq(_call("ChoosePartyForBattleFrontier", 0), 0)
	assert_eq([tower.shut, _requested("unsupported_special").size()], [false, 1])
	_call("CallTrainerHillFunction", 14)
	assert_eq([tower.shut, _requested("unsupported_special").size()], [true, 1])


func test_the_exchange_corner_describes_each_ware() -> void:
	var data: GameData = tower.data
	var hold: Dictionary = Gen3Frontier.beside(data, 6)
	assert_eq([hold["goods"], hold["notes"][0], hold["decor"]], [range(124, 134), "GOODS24", false])
	assert_eq([Gen3Frontier.beside(data, 4)["goods"].size(), Gen3Frontier.beside(data, 4)["decor"]], [6, true])
	assert_eq(Gen3Frontier.beside(data, 10), {"notes": range(11, 22).map(func(row: int) -> String: return "MOVE%d" % row)})
	assert_eq(Gen3Frontier.beside(data, 1), {})


func test_a_tutor_names_the_move_and_finds_its_number() -> void:
	_call("BufferBattleFrontierTutorMoveName", 4, 1)
	assert_eq(tower.services.strings[0], "MOVE214")
	events.var_set(Gen3Frontier.VAR_TUTOR, 1)
	events.var_set(Gen3Frontier.VAR_TUTOR_ROW, 4)
	tower.run("GetBattleFrontierTutorMoveIndex")
	assert_eq(events.var_get(0x8005), 229 - 214)


func test_the_lounges_breeder_judges_what_a_pokemon_was_born_with() -> void:
	events.party.assign([{"ivs": [3, 31, 0, 12, 30, 7]}])
	_call("BufferVarsForIVRater", 0)
	assert_eq([0x8005, 0x8006, 0x8007].map(events.var_get), [83, 1, 31], "Their sum, then which is best and how good.")


func test_the_lounges_girl_tells_a_pokemons_nature() -> void:
	events.party.assign([{"personality": 0}, {"personality": 25 * 4 + 13}])
	_call("ShowNatureGirlMessage", 1)
	assert_eq(tower.services.field_text, "NATURE13")


func test_the_results_board_tells_a_live_streak_from_the_last_one() -> void:
	state["streaks_won"] = {"0_1_0": 5}
	state["streaks_live"] = {"0_1_0": 1}
	var board: Dictionary = Gen3FrontierBoards.results(tower.data, events, Gen3Frontier.Site.TOWER, 1)
	var said: Array = board["lines"].map(func(line: Array) -> String: return line[0])
	assert_eq(said[0], "ROW1")
	assert_eq([said.count("ROW%d" % Gen3FrontierBoards.Text.CURRENT), said.count("ROW%d" % Gen3FrontierBoards.Text.PREVIOUS)], [1, 1])


func test_a_move_sketched_in_the_tower_is_sketch_again_after_it() -> void:
	events.saved_party.assign([Gen3MenuFixture.mon("A"), Gen3MenuFixture.mon("B", {"moves": [Gen3Frontier.SKETCH, 45], "pp": [1, 9], "item": 13})])
	events.party.assign([Gen3MenuFixture.mon("B", {"moves": [57, 45], "pp": [5, 9], "item": 0})])
	state["chosen"] = [1]
	_call("CallFrontierUtilFunc", 18)
	_call("CallFrontierUtilFunc", 21)
	assert_eq([events.saved_party[1]["moves"], events.saved_party[1]["item"], events.saved_party[0]["nickname"]], [[Gen3Frontier.SKETCH, 45], 13, "A"])
