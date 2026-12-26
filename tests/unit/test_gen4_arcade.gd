extends Gen4BattleTest

const Event = Gen4FrontierArcade.Event


class Arcade:
	extends Gen4FrontierArcade

	func _named(_foe: Dictionary, _ai: int = AI) -> Dictionary: # Whose class only a cartridge names.
		return {}


func _arcade(state: Gen4State) -> Gen4FrontierArcade:
	var data: Cartridge = cartridge()
	var board := PackedByteArray() # Ratings, seven rows by battle, speeds, shares by rating and events by round.
	board.resize(188)
	for tier: int in 4:
		board[tier] = [21, 16, 10, 5][tier]
	board[52] = 100 # The best rating is always the trainer's bad luck, any other always the battle's,
	for tier: int in range(1, 5):
		board[52 + tier * 4 + 2] = 100
	board[156 + Event.BURN] = 1 # and each round has one event of its own.
	board[156 + Event.FOG] = 2
	board[156 + Event.POINT] = 0xFF
	board[4 + Gen4FrontierArcade.RARE.find(Event.POINT)] = 1 << 6
	var prizes := PackedByteArray()
	prizes.resize(370)
	for place: int in 89: # Every prize is the number of its place.
		prizes.encode_u16(place * 2, place)
	data.members.merge({&"table/arcade_board": [board], &"table/arcade_prizes": [prizes]}, true)
	return Arcade.new(data, state)


func _entered(streak: int = 0) -> Gen4FrontierArcade:
	var arcade: Gen4FrontierArcade = _arcade(Gen4State.new())
	arcade.start(Gen4FrontierArcade.Mode.SINGLE, [])
	arcade.run.merge({"streak": streak, "round": streak / 7, "speed": 3, "random": 0, "trainers": range(14)}, true)
	var three := func() -> Array: return range(3).map(func(_slot: int) -> Dictionary: return Gen4Mon.create(cartridge(), 1, 50, Gen3Random.new()))
	arcade.run["party"] = three.call()
	arcade.foes = [{"party": three.call()}]
	return arcade


func test_the_board_offers_what_the_round_the_battle_and_the_rating_allow() -> void:
	var arcade: Gen4FrontierArcade = _entered()
	arcade.rating = 21
	assert_eq(arcade.board(), Array(range(16).map(func(_square: int) -> int: return Event.BURN), TYPE_INT, &"", null))
	arcade.rating = 20
	assert_does_not_have(arcade.board(), Event.POINT, "not before the round's last battle")
	arcade.run["streak"] = 6
	assert_eq(arcade.board()[0], Event.POINT, "nothing befalls the battle, so the next kind steps in")
	arcade.run.merge({"streak": 7, "round": 1}, true)
	assert_eq(arcade.board()[0], Event.FOG)


func test_a_battle_leaves_nothing_but_what_the_party_holds() -> void:
	var arcade: Gen4FrontierArcade = _entered(21)
	var before: Array = arcade.run["party"].map(func(one: Dictionary) -> Array: return one["stats"].duplicate())
	for event: Event in [Event.OWN + Event.LEVEL, Event.OWN + Event.ITEM, Event.OWN + Event.LOWER_HP]:
		arcade.open_board()
		arcade.event = event
		arcade.number = 1
		arcade.apply()
		if event == Event.OWN + Event.LEVEL:
			assert_eq(arcade.run["party"][0]["level"], 53)
		arcade.setup({})["player"][0]["hp"] = 0
		arcade.settle({"turns": 2})
		assert_eq(arcade.rating, 8 + 4 + 10)
	for slot: int in 3:
		var one: Dictionary = arcade.run["party"][slot]
		assert_eq([one["level"], one["hp"], one["stats"], one["item"]], [50, before[slot][0], before[slot], 57], "the second of the next rounds' items")


func test_parties_that_change_sides_come_back() -> void:
	var arcade: Gen4FrontierArcade = _entered()
	arcade.open_board()
	arcade.event = Event.SWAP
	arcade.foes[0]["party"][0]["species"] = 2
	var battle: Dictionary = arcade.setup({})
	assert_eq([battle["player"][0]["species"], battle["enemy"][0]["species"]], [2, 1])
	battle["enemy"][1]["item"] = LEFTOVERS
	arcade.settle({"turns": 9})
	assert_eq([arcade.run["party"][0]["species"], arcade.run["party"][1]["item"], arcade.rating], [1, LEFTOVERS, 14])


func test_sleep_takes_the_first_who_can_fall_asleep() -> void:
	var arcade: Gen4FrontierArcade = _entered()
	arcade.event = Event.OWN + Event.SLEEP as Event
	arcade.number = 1
	arcade.run["party"][1]["ability"] = Gen4BattleIds.ABILITY_INSOMNIA
	arcade.apply()
	assert_eq(arcade.run["party"].map(func(one: Dictionary) -> bool: return int(one["status"]) != 0), [false, false, true])
	assert_false(arcade.safe)
	for one: Dictionary in arcade.run["party"]:
		one.merge({"ability": Gen4BattleIds.ABILITY_VITAL_SPIRIT, "status": 0}, true)
	arcade.apply()
	assert_true(arcade.safe)


func test_the_cursor_leaps_for_one_battle_and_keeps_its_speed() -> void:
	var arcade: Gen4FrontierArcade = _entered()
	for event: Event in [Event.RANDOM, Event.FASTER, Event.FASTER, Event.SLOWER]:
		arcade.event = event
		arcade.apply()
	assert_true(arcade.open_board())
	assert_false(arcade.open_board())
	assert_eq(arcade.run["speed"], 4)
