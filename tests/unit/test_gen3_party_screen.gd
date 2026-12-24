extends GutTest

const GAMES: Array[StringName] = [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]


func _open(game: StringName, party: Array, options: Dictionary = {}) -> Gen3PartyScreen:
	var data := Gen3MenuFixture.cartridge(game)
	var screen := Gen3PartyScreen.new(data, Gen3MenuFixture.events_for(data, party), options)
	Gen3MenuFixture.settle(screen)
	return screen


func _press(screen: Gen3Screen, buttons: Array, after: int = 40) -> void:
	for button: int in buttons:
		Gen3MenuFixture.step(screen, button, after)


func _names(screen: Gen3PartyScreen) -> Array:
	return screen.events.party.map(func(mon: Dictionary) -> String: return mon["nickname"])


func test_the_cursor_goes_round_the_slots_and_cancel_and_remembers_the_right_one() -> void:
	for game: StringName in GAMES:
		var screen: Gen3PartyScreen = _open(game, [Gen3MenuFixture.mon("A"), Gen3MenuFixture.mon("B"), Gen3MenuFixture.mon("C")])
		_press(screen, [PokeButton.UP])
		assert_eq(screen.view.chosen, Gen3PartyView.CANCEL)
		_press(screen, [PokeButton.UP])
		assert_eq(screen.view.chosen, 2)
		_press(screen, [PokeButton.LEFT])
		assert_eq(screen.view.chosen, 0)
		_press(screen, [PokeButton.RIGHT])
		assert_eq(screen.view.chosen, 2, "RIGHT goes back to the slot LEFT came from.")
		_press(screen, [PokeButton.B])
		assert_eq(screen.result, {"action": "cancel"})


func test_switch_trades_the_two_rows_in_place() -> void:
	var screen: Gen3PartyScreen = _open(RomRegistry.EMERALD, [Gen3MenuFixture.mon("A"), Gen3MenuFixture.mon("B"), Gen3MenuFixture.mon("C")])
	_press(screen, [PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.UP, PokeButton.UP], 4)
	assert_eq(screen.view.source, 0)
	_press(screen, [PokeButton.A], 60)
	assert_eq(_names(screen), ["C", "B", "A"])
	assert_eq(screen.view.slides, {})


func test_an_egg_offers_no_item_and_a_lone_pokemon_no_switch() -> void:
	var screen: Gen3PartyScreen = _open(RomRegistry.EMERALD, [Gen3MenuFixture.mon("A", {"egg": true}), Gen3MenuFixture.mon("B", {"moves": [57, 33]})])
	assert_eq(screen._action_rows(screen.mon_at(0)), ["summary", "switch", "cancel"])
	assert_eq(screen._action_rows(screen.mon_at(1)), ["summary", 57, "switch", "item", "cancel"])
	screen = _open(RomRegistry.RUBY, [Gen3MenuFixture.mon("B", {"moves": [57], "item": 121})])
	assert_eq(screen._action_rows(screen.mon_at(0)), [57, "summary", "mail", "cancel"], "Ruby lists the field moves first.")


func test_a_field_move_wants_its_badge_and_then_its_place() -> void:
	var allowed: Array = ["cant_surf"]
	var screen: Gen3PartyScreen = _open(RomRegistry.EMERALD, [Gen3MenuFixture.mon("A", {"moves": [57]})], {"field_move": func(_index: int, _move: int) -> String: return allowed[0]})
	_press(screen, [PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.A])
	assert_false(screen.finished)
	screen.events.flag_set(0x867 + 4)
	screen.begin()
	_press(screen, [PokeButton.A, PokeButton.DOWN, PokeButton.A])
	assert_false(screen.finished, "The host refused the place.")
	_press(screen, [PokeButton.A])
	allowed[0] = ""
	_press(screen, [PokeButton.A, PokeButton.DOWN, PokeButton.A])
	assert_eq(screen.result, {"action": "field_move", "party": 0, "move": 57})


func test_medicine_heals_and_is_spent_but_never_wasted() -> void:
	for game: StringName in GAMES:
		var screen: Gen3PartyScreen = _open(game, [Gen3MenuFixture.mon("A", {"hp": 5}), Gen3MenuFixture.mon("B")], {"mode": "use_item", "item": Gen3MenuFixture.POTION})
		screen.events.bag.add(Gen3MenuFixture.POTION, 1)
		_press(screen, [PokeButton.A], 80)
		assert_eq(screen.result, {"action": "used", "party": 0, "evolve": 0})
		assert_eq(int(screen.events.party[0]["hp"]), 25)
		assert_false(screen.events.bag.has(Gen3MenuFixture.POTION, 1))
		screen = _open(game, [Gen3MenuFixture.mon("A")], {"mode": "use_item", "item": Gen3MenuFixture.POTION})
		screen.events.bag.add(Gen3MenuFixture.POTION, 1)
		_press(screen, [PokeButton.A])
		assert_eq(screen.result, {"action": "cancel"})
		assert_true(screen.events.bag.has(Gen3MenuFixture.POTION, 1))


func test_rare_candy_raises_the_level_and_teaches_its_move() -> void:
	var screen: Gen3PartyScreen = _open(RomRegistry.FIRERED, [Gen3MenuFixture.mon("A")], {"mode": "use_item", "item": Gen3MenuFixture.RARE_CANDY})
	screen.events.bag.add(Gen3MenuFixture.RARE_CANDY, 1)
	_press(screen, [PokeButton.A, PokeButton.A, PokeButton.A, PokeButton.A, PokeButton.A], 100)
	assert_true(screen.finished)
	assert_eq(int(screen.events.party[0]["level"]), 11)
	assert_eq(screen.events.party[0]["moves"], [33, 45])


func test_a_stone_names_what_the_pokemon_becomes() -> void:
	var screen: Gen3PartyScreen = _open(RomRegistry.RUBY, [Gen3MenuFixture.mon("A", {"species": 3}), Gen3MenuFixture.mon("B")], {"mode": "use_item", "item": Gen3MenuFixture.SUN_STONE})
	assert_eq(screen.view.notes, {0: "no_use"})
	_press(screen, [PokeButton.DOWN, PokeButton.A])
	assert_eq(screen.result, {"action": "used", "party": 1, "evolve": 2})


func test_a_machine_is_spent_and_a_hidden_one_kept() -> void:
	for item: int in [Gen3MenuFixture.TM_CUT, Gen3MenuFixture.HM_SURF]:
		var screen: Gen3PartyScreen = _open(RomRegistry.EMERALD, [Gen3MenuFixture.mon("A")], {"mode": "use_item", "item": item})
		screen.events.bag.add(item, 1)
		_press(screen, [PokeButton.A, PokeButton.A], 100)
		assert_eq(screen.events.party[0]["moves"], [33, item - Gen3Bag.TM01 + 1])
		assert_eq(screen.events.bag.has(item, 1), item == Gen3MenuFixture.HM_SURF)


func test_refusing_to_forget_a_move_keeps_the_machine() -> void:
	var screen: Gen3PartyScreen = _open(RomRegistry.EMERALD, [Gen3MenuFixture.mon("A", {"moves": [33, 34, 35, 36], "pp": [1, 1, 1, 1], "pp_ups": [0, 0, 0, 0]})], {"mode": "use_item", "item": Gen3MenuFixture.TM_CUT})
	screen.events.bag.add(Gen3MenuFixture.TM_CUT, 1)
	_press(screen, [PokeButton.A], 60)
	_press(screen, [PokeButton.B], 60)
	assert_false(screen.finished, "It asks once more.")
	_press(screen, [PokeButton.A], 60)
	assert_eq(screen.result, {"action": "cancel"})
	assert_true(screen.events.bag.has(Gen3MenuFixture.TM_CUT, 1))


func test_a_fainted_pokemon_must_be_replaced_by_one_that_can_fight() -> void:
	var party: Array = [Gen3MenuFixture.mon("A", {"hp": 0}), Gen3MenuFixture.mon("B"), Gen3MenuFixture.mon("C", {"egg": true}), Gen3MenuFixture.mon("D")]
	var screen: Gen3PartyScreen = _open(RomRegistry.EMERALD, party, {"mode": "battle", "reason": "fainted", "active": [0], "blocked": {1: "NO"}})
	_press(screen, [PokeButton.B])
	assert_false(screen.finished, "There is no way out of a forced choice.")
	_press(screen, [PokeButton.A, PokeButton.A, PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.A, PokeButton.A])
	assert_false(screen.finished, "One has fainted and the other is blocked.")
	_press(screen, [PokeButton.DOWN, PokeButton.DOWN, PokeButton.A, PokeButton.A])
	assert_eq(screen.result, {"action": "chosen", "party": 3})


func test_a_battle_shows_its_own_pokemon_first_but_answers_party_indexes() -> void:
	var party: Array = [Gen3MenuFixture.mon("A"), Gen3MenuFixture.mon("B"), Gen3MenuFixture.mon("C")]
	var screen: Gen3PartyScreen = _open(RomRegistry.FIRERED, party, {"mode": "battle", "active": [2]})
	assert_eq(screen.order, [2, 1, 0])
	_press(screen, [PokeButton.DOWN, PokeButton.DOWN, PokeButton.A, PokeButton.A])
	assert_eq(screen.result, {"action": "chosen", "party": 0})
	assert_eq(_names(screen), ["A", "B", "C"])


func test_a_partner_stands_beside_but_is_not_the_players_to_send() -> void:
	var mine: Array = [Gen3MenuFixture.mon("A"), Gen3MenuFixture.mon("B")]
	var team: Array = Gen3Battle.halves(mine, [Gen3MenuFixture.mon("X"), Gen3MenuFixture.mon("Y")])
	var screen: Gen3PartyScreen = _open(RomRegistry.EMERALD, mine, {"mode": "battle", "team": team, "active": [0, Gen3Battle.PARTNER_START], "blocked": {Gen3Battle.PARTNER_START + 1: "NOT YOURS"}})
	assert_eq(screen.view.layout, &"multi")
	assert_eq([0, 1].map(func(slot: int) -> String: return screen.mon_at(slot)["nickname"]), ["A", "X"])
	assert_eq(range(6).filter(screen.view.has_mon).size(), 4, "Empty places are passed over.")
	screen.view.chosen = screen.order.find(Gen3Battle.PARTNER_START + 1)
	_press(screen, [PokeButton.A, PokeButton.A, PokeButton.A])
	assert_false(screen.finished)
	screen.view.chosen = screen.order.find(1)
	_press(screen, [PokeButton.A, PokeButton.A])
	assert_eq(screen.result, {"action": "chosen", "party": 1})


func test_a_partner_s_team_slides_in_and_leaves_by_itself() -> void:
	var mine: Array = [Gen3MenuFixture.mon("A")]
	var screen: Gen3PartyScreen = _open(RomRegistry.EMERALD, mine, {"mode": "showcase", "team": Gen3Battle.halves(mine, [Gen3MenuFixture.mon("X")])})
	assert_false(screen.finished)
	_press(screen, [PokeButton.A, PokeButton.B], 10)
	assert_false(screen.finished, "No button hurries it.")
	Gen3MenuFixture.settle(screen, 400)
	assert_true(screen.finished)


func test_entries_keep_their_order_and_refuse_twins() -> void:
	var party: Array = [Gen3MenuFixture.mon("A"), Gen3MenuFixture.mon("B"), Gen3MenuFixture.mon("C", {"species": 2})]
	var screen: Gen3PartyScreen = _open(RomRegistry.EMERALD, party, {"mode": "choose_many", "min": 2, "max": 2})
	_press(screen, [PokeButton.DOWN, PokeButton.A, PokeButton.A, PokeButton.UP, PokeButton.A, PokeButton.A])
	assert_eq(screen.view.chosen, Gen3PartyView.CONFIRM)
	assert_eq(screen._entry_refusal(), "cant_be_same")
	_press(screen, [PokeButton.A, PokeButton.A])
	screen.view.chosen = 0
	_press(screen, [PokeButton.A, PokeButton.A])
	assert_eq(screen.entered, [1], "NO ENTRY takes it back.")
	screen.view.chosen = 2
	_press(screen, [PokeButton.A, PokeButton.A, PokeButton.A])
	assert_eq(screen.result, {"action": "chosen_many", "party": [1, 2]})


func test_a_battle_item_only_names_its_target() -> void:
	var screen: Gen3PartyScreen = _open(RomRegistry.RUBY, [Gen3MenuFixture.mon("A", {"hp": 5})], {"mode": "battle_item", "item": Gen3MenuFixture.POTION, "active": [0]})
	_press(screen, [PokeButton.A])
	assert_eq(screen.result, {"action": "chosen", "party": 0, "slot": 0})
	assert_eq(int(screen.events.party[0]["hp"]), 5)


func test_an_item_given_over_another_puts_the_old_one_back() -> void:
	var screen: Gen3PartyScreen = _open(RomRegistry.EMERALD, [Gen3MenuFixture.mon("A", {"item": 50})], {"mode": "give_item", "item": 51})
	screen.events.bag.add(51, 1)
	_press(screen, [PokeButton.A, PokeButton.A], 60)
	assert_eq(int(screen.events.party[0]["item"]), 51)
	assert_eq([screen.events.bag.has(50, 1), screen.events.bag.has(51, 1)], [true, false])


func test_a_letter_is_written_before_it_is_held() -> void:
	for game: StringName in GAMES:
		var screen: Gen3PartyScreen = _open(game, [Gen3MenuFixture.mon("A")], {"mode": "give_item", "item": Gen3MenuFixture.LETTER})
		screen.events.bag.add(Gen3MenuFixture.LETTER, 1)
		_press(screen, [PokeButton.A], 80)
		var page: Gen3Screen = screen._child
		assert_true(page is Gen3EasyChatScreen)
		page.finish({"words": [Gen3EasyChat.number(1, 0)]})
		_press(screen, [PokeButton.UP, PokeButton.A], 80)
		var mon: Dictionary = screen.events.party[0]
		assert_eq([mon["item"], mon["mail"]["item"], mon["mail"]["words"][0]], [Gen3MenuFixture.LETTER, Gen3MenuFixture.LETTER, Gen3EasyChat.number(1, 0)])
		assert_false(screen.events.bag.has(Gen3MenuFixture.LETTER, 1))
		assert_eq(screen.result.get("action"), "used")


func test_a_letter_nobody_wrote_goes_back_with_the_item_it_replaced() -> void:
	for game: StringName in GAMES:
		var screen: Gen3PartyScreen = _open(game, [Gen3MenuFixture.mon("A", {"item": 50})], {"mode": "give_item", "item": Gen3MenuFixture.LETTER})
		screen.events.bag.add(Gen3MenuFixture.LETTER, 1)
		_press(screen, [PokeButton.A, PokeButton.A, PokeButton.UP], 80)
		(screen._child as Gen3EasyChatScreen).finish()
		_press(screen, [PokeButton.UP], 40)
		assert_eq(int(screen.events.party[0]["item"]), 50, game)
		assert_false(screen.events.party[0].has("mail"))
		assert_eq([screen.events.bag.has(50, 1), screen.events.bag.has(Gen3MenuFixture.LETTER, 1)], [false, true])
		assert_eq(screen.result.get("action"), "cancel")


func test_a_choice_can_say_who_is_able_and_bars_nobody() -> void:
	for game: StringName in GAMES:
		var able: Callable = func(mon: Dictionary) -> bool: return mon["nickname"] == "A"
		var screen: Gen3PartyScreen = _open(game, [Gen3MenuFixture.mon("A"), Gen3MenuFixture.mon("B")], {"mode": "choose", "able": able})
		assert_eq(screen.view.notes, {0: "able", 1: "not_able"}, game)
		_press(screen, [PokeButton.DOWN, PokeButton.A])
		assert_eq(screen.result.get("party"), 1, game)


func test_what_the_battle_bag_had_no_room_for_is_taken_or_thrown_away() -> void:
	var party: Array = [Gen3MenuFixture.mon("A", {"item": Gen3MenuFixture.POTION}), Gen3MenuFixture.mon("B"), Gen3MenuFixture.mon("C", {"item": Gen3MenuFixture.REPEL})]
	var screen: Gen3PartyScreen = _open(RomRegistry.EMERALD, party, {"mode": "held_items"})
	assert_eq(screen.view.notes, {0: "have", 1: "dont_have", 2: "have"})
	screen.events.flag_set(Gen3PyramidBag.FLAG_STORING)
	_press(screen, [PokeButton.A, PokeButton.A, PokeButton.A], 80)
	assert_eq([screen.events.party[0]["item"], Gen3PyramidBag.contents(screen.events)], [0, [Vector2i(Gen3MenuFixture.POTION, 1)] as Array[Vector2i]])
	_press(screen, [PokeButton.DOWN, PokeButton.A, PokeButton.A], 80)
	_press(screen, [PokeButton.DOWN, PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.A, PokeButton.A, PokeButton.A], 80)
	assert_eq([screen.events.party[2]["item"], screen.view.notes[2], Gen3PyramidBag.contents(screen.events).size()], [0, "dont_have", 1])
	_press(screen, [PokeButton.B], 80)
	assert_eq(screen.result, {"action": "cancel"})
