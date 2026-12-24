extends Gen3FrontierTest

const PALACE: String = "CallBattlePalaceFunction"
const ARENA: String = "CallBattleArenaFunction"
const TENT: String = "CallVerdanturfTentFunction"


func test_each_hall_fights_by_its_own_rules() -> void:
	events.party.assign([Gen3MenuFixture.mon("A", {"level": 72})])
	for row: Array in [[Gen3Frontier.Site.PALACE, PALACE, Gen3BattleState.Type.PALACE], [Gen3Frontier.Site.ARENA, ARENA, Gen3BattleState.Type.ARENA]]:
		_enter(0, 0, row[0], row[1])
		_call("CallBattleTowerFunc", 3)
		assert_eq([tower.opponent()["flags"], tower.opponent()["party"].size()], [row[2], 3])
	_enter(1, 0, Gen3Frontier.Site.PALACE, PALACE)
	_call("CallBattleTowerFunc", 3)
	assert_true(tower.opponent()["double"])


func test_the_palace_counts_its_own_streak() -> void:
	_enter(0, 0, Gen3Frontier.Site.PALACE, PALACE)
	_call(PALACE, 6)
	_call(PALACE, 6)
	assert_eq([_call(PALACE, 1, 1), state["streaks_best"]["2_0_0"]], [2, 2])
	assert_true(_call(PALACE, 3) < 3)
	for row: Array in [[50, 3], [98, 3], [99, 4]]:
		state["streaks_won"]["2_0_0"] = row[0]
		assert_eq(_call(PALACE, 3), row[1])


func test_a_long_streak_wins_a_better_prize_once() -> void:
	_enter(0, 0, Gen3Frontier.Site.PALACE, PALACE)
	for row: Array in [[41, [63, 64]], [42, [180, 181]]]:
		state["streaks_won"]["2_0_0"] = row[0]
		_call(PALACE, 8)
		var prize: int = _call(PALACE, 1, 0)
		assert_true(prize in row[1])
		assert_eq([_call(PALACE, 9), int(events.bag.has(prize, 1)), _call(PALACE, 1, 0)], [1, 1, 0])


func test_a_prize_waits_until_the_bag_has_room() -> void:
	var pocket: Array = events.bag._pockets[events.bag.pocket_of(200) - 1]
	for slot: int in pocket.size():
		pocket[slot] = Vector2i(200, Gen3Bag.STACK)
	_call(TENT, 2, 0, 200)
	assert_eq([_call(TENT, 7), _call(TENT, 1)], [0, 200])
	pocket[0] = Vector2i.ZERO
	assert_eq([_call(TENT, 7), _call(TENT, 1)], [1, 0])


func test_a_tent_has_thirty_trainers_of_its_own_and_no_streak() -> void:
	events.party.assign([Gen3MenuFixture.mon("A", {"level": 12})])
	_enter(0, Gen3Frontier.TENT_LEVEL, Gen3Frontier.Site.PALACE, TENT)
	assert_eq(state["streaks_won"].size(), 0)
	var met: Array = []
	for battle: int in 3:
		_call("CallBattleTowerFunc", 3)
		assert_between(tower.battle.opponent_a, 0, 29)
		assert_false(tower.battle.opponent_a in met)
		met.append(tower.battle.opponent_a)
		var foe: Dictionary = tower.opponent()
		assert_eq([foe["flags"], foe["party"].size()], [Gen3BattleState.Type.PALACE, 3])
		assert_true(foe["party"].all(func(mon: Dictionary) -> bool: return mon["level"] == 30 and mon["ivs"] == [0, 0, 0, 0, 0, 0]))
		state["battle"] = battle + 1
	events.party[0]["level"] = 41
	assert_eq(tower.opponent()["party"][0]["level"], 41)
	_call(TENT, 6)
	assert_eq(_call(TENT, 1), 8)
