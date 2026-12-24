extends GutTest

const GAMES: Array[StringName] = [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]
const STOCK: Array = [[Gen3MenuFixture.POTION, 5], [Gen3MenuFixture.REPEL, 3], [Gen3MenuFixture.ESCAPE_ROPE, 1]]

var events: Gen3EventData


func _open(game: StringName, options: Dictionary = {}, stock: Array = STOCK, party: Array = []) -> Gen3BagScreen:
	var data := Gen3MenuFixture.cartridge(game)
	events = Gen3MenuFixture.events_for(data, party)
	for item: Array in stock:
		events.bag.add(item[0], item[1])
	return _reopen(options)


func _reopen(options: Dictionary = {}) -> Gen3BagScreen:
	var screen := Gen3BagScreen.new(Gen3MenuFixture.cartridge(events.game), events, options)
	Gen3MenuFixture.settle(screen)
	return screen


func _press(screen: Gen3Screen, buttons: Array, after: int = 40) -> void:
	for button: int in buttons:
		Gen3MenuFixture.step(screen, button, after)


func test_b_and_the_last_row_both_leave() -> void:
	for game: StringName in GAMES:
		var screen: Gen3BagScreen = _open(game)
		_press(screen, [PokeButton.B])
		assert_eq(screen.result, {"action": "cancel"})
		var closed: WeakRef = weakref(screen)
		screen = _reopen()
		assert_null(closed.get_ref(), "Nothing keeps a bag that was closed.")
		_press(screen, [PokeButton.DOWN, PokeButton.DOWN, PokeButton.DOWN, PokeButton.A])
		assert_eq(screen.result, {"action": "cancel"})


func test_the_bag_reopens_on_the_pocket_and_row_it_was_left_on() -> void:
	for game: StringName in GAMES:
		var screen: Gen3BagScreen = _open(game, {}, STOCK + [[Gen3MenuFixture.BALL, 2]])
		_press(screen, [PokeButton.DOWN, PokeButton.RIGHT])
		var pocket: StringName = screen.view.pocket
		assert_ne(pocket, &"items")
		_press(screen, [PokeButton.B])
		screen = _reopen()
		assert_eq(screen.view.pocket, pocket)
		_press(screen, [PokeButton.LEFT])
		assert_eq(screen.view.pocket, &"items")
		assert_eq(screen.item(), Gen3MenuFixture.REPEL)


func test_select_moves_a_stack_and_ruby_trades_the_two() -> void:
	for game: StringName in GAMES:
		var screen: Gen3BagScreen = _open(game)
		_press(screen, [PokeButton.SELECT, PokeButton.DOWN, PokeButton.DOWN, PokeButton.A])
		var order: Array = events.bag.contents(&"items").map(func(slot: Vector2i) -> int: return slot.x)
		if game == RomRegistry.RUBY:
			assert_eq(order, [Gen3MenuFixture.ESCAPE_ROPE, Gen3MenuFixture.REPEL, Gen3MenuFixture.POTION])
		else:
			assert_eq(order, [Gen3MenuFixture.REPEL, Gen3MenuFixture.POTION, Gen3MenuFixture.ESCAPE_ROPE])


func test_tossing_asks_how_many_and_whether_it_is_sure() -> void:
	var screen: Gen3BagScreen = _open(RomRegistry.EMERALD)
	_press(screen, [PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.UP, PokeButton.A])
	assert_true(events.bag.has(Gen3MenuFixture.POTION, 5), "Nothing goes before YES.")
	_press(screen, [PokeButton.A, PokeButton.A])
	assert_eq(events.bag.contents(&"items")[0], Vector2i(Gen3MenuFixture.POTION, 3))
	assert_false(screen.finished)


func test_a_repel_works_from_the_bag_and_will_not_stack() -> void:
	for game: StringName in GAMES:
		var screen: Gen3BagScreen = _open(game, {"text_speed": 2})
		var steps: int = Gen3FieldInput.FLAGS[Gen3FieldInput.ENGINES[game]]["repel"]
		_press(screen, [PokeButton.DOWN, PokeButton.A, PokeButton.A, PokeButton.A], 80)
		assert_eq(events.var_get(steps), 100)
		assert_eq(events.bag.contents(&"items")[1], Vector2i(Gen3MenuFixture.REPEL, 2))
		_press(screen, [PokeButton.A, PokeButton.A, PokeButton.A], 80)
		assert_eq(events.bag.contents(&"items")[1], Vector2i(Gen3MenuFixture.REPEL, 2))


func test_an_item_for_the_field_goes_to_the_caller_unless_it_objects() -> void:
	var objection: Array[String] = ["dads_advice"]
	var screen: Gen3BagScreen = _open(RomRegistry.FIRERED, {"item_check": func(_item: int) -> String: return objection[0]})
	_press(screen, [PokeButton.DOWN, PokeButton.DOWN, PokeButton.A, PokeButton.A])
	assert_false(screen.finished)
	_press(screen, [PokeButton.A])
	objection[0] = ""
	_press(screen, [PokeButton.A, PokeButton.A])
	assert_eq(screen.result, {"action": "use_field", "item": Gen3MenuFixture.ESCAPE_ROPE})


func test_a_potion_opens_the_party_and_comes_back_to_the_bag() -> void:
	for game: StringName in GAMES:
		var screen: Gen3BagScreen = _open(game, {"text_speed": 2}, STOCK, [Gen3MenuFixture.mon("A", {"hp": 5})])
		_press(screen, [PokeButton.A, PokeButton.A, PokeButton.A, PokeButton.A], 90)
		assert_eq(events.party[0]["hp"], 25)
		assert_eq(screen.count(), 4)
		assert_false(screen.finished)


func test_a_key_item_registers_and_deselects() -> void:
	var screen: Gen3BagScreen = _open(RomRegistry.EMERALD, {"pocket": "key"}, [[Gen3MenuFixture.KEY, 1]])
	_press(screen, [PokeButton.A, PokeButton.RIGHT, PokeButton.A])
	assert_eq(events.registered_item, Gen3MenuFixture.KEY)
	_press(screen, [PokeButton.A, PokeButton.RIGHT, PokeButton.A])
	assert_eq(events.registered_item, 0)


func test_selling_pays_half_for_each() -> void:
	for game: StringName in GAMES:
		var screen: Gen3BagScreen = _open(game, {"mode": "sell", "text_speed": 2})
		_press(screen, [PokeButton.A, PokeButton.UP, PokeButton.A, PokeButton.A, PokeButton.A], 80)
		assert_eq(events.bag.money, 200)
		assert_eq(events.bag.contents(&"items")[0], Vector2i(Gen3MenuFixture.POTION, 3))


func test_giving_refuses_what_cannot_be_held() -> void:
	var screen: Gen3BagScreen = _open(RomRegistry.EMERALD, {"mode": "give", "pocket": "key", "text_speed": 2}, STOCK + [[Gen3MenuFixture.KEY, 1]])
	_press(screen, [PokeButton.A, PokeButton.A], 80)
	assert_false(screen.finished)
	_press(screen, [PokeButton.RIGHT, PokeButton.A])
	assert_eq(screen.result, {"action": "chosen", "item": Gen3MenuFixture.POTION, "quantity": 1})


func test_depositing_moves_a_stack_to_the_pc() -> void:
	var screen: Gen3BagScreen = _open(RomRegistry.FIRERED, {"mode": "deposit"})
	_press(screen, [PokeButton.A, PokeButton.UP, PokeButton.A])
	assert_true(events.bag.pc_has(Gen3MenuFixture.POTION, 2))
	assert_eq(events.bag.contents(&"items")[0].y, 3)


func test_battle_offers_use_only_where_there_is_one() -> void:
	var target: Dictionary = {"active": [0]}
	var screen: Gen3BagScreen = _open(RomRegistry.EMERALD, {"mode": "battle", "target": target}, STOCK, [Gen3MenuFixture.mon("A"), Gen3MenuFixture.mon("B", {"hp": 5})])
	_press(screen, [PokeButton.DOWN, PokeButton.A, PokeButton.A])
	assert_false(screen.finished, "An unusable item only has CANCEL.")
	_press(screen, [PokeButton.UP, PokeButton.A, PokeButton.A, PokeButton.DOWN, PokeButton.A], 60)
	assert_eq(screen.result, {"action": "chosen", "item": Gen3MenuFixture.POTION, "quantity": 1, "party": 1, "slot": 0})
	assert_true(events.bag.has(Gen3MenuFixture.POTION, 5), "The battle uses it up.")


func test_firered_opens_its_case_and_pouch_from_the_key_items() -> void:
	var screen: Gen3BagScreen = _open(RomRegistry.FIRERED, {"pocket": "key", "text_speed": 2}, [[Gen3MenuFixture.TM_CUT, 1], [Gen3MenuFixture.BERRY, 2]])
	assert_eq(events.bag.contents(&"key").size(), 2, "The first machine and berry bring their containers.")
	_press(screen, [PokeButton.A, PokeButton.A])
	assert_eq((screen._child as Gen3BagScreen).page, &"tm_case")
	_press(screen, [PokeButton.B, PokeButton.DOWN, PokeButton.A, PokeButton.A], 60)
	assert_eq((screen._child as Gen3BagScreen).page, &"berry_pouch")


func test_pockets_hold_what_their_cartridge_gives_them() -> void:
	for game: StringName in GAMES:
		_open(game, {}, [])
		assert_true(events.bag.add(Gen3MenuFixture.BERRY, 900))
		for number: int in 40:
			assert_true(events.bag.add(Gen3MenuFixture.TM_CUT + number, 1))
		assert_eq(events.bag.contents(&"machines").size(), 40)
		assert_eq(events.bag.contents(&"berries"), [Vector2i(Gen3MenuFixture.BERRY, 900)] as Array[Vector2i])


func test_a_list_scrolls_only_once_its_cursor_is_past_the_middle() -> void:
	var list := Gen3ListMenu.new(12, 8)
	for step: int in 4:
		list.move(1)
	assert_eq([list.scroll, list.at()], [0, 4])
	for step: int in 7:
		list.move(1)
	assert_eq([list.scroll, list.at()], [4, 11])
	assert_false(list.move(1), "The last row is the end.")


func test_the_shoulders_turn_the_pockets_when_the_options_say_so() -> void:
	for mode: int in [Gen3EventData.ButtonMode.NORMAL, Gen3EventData.ButtonMode.LR]:
		var screen: Gen3BagScreen = _open(RomRegistry.EMERALD, {}, STOCK)
		events.options["button_mode"] = mode
		_press(screen, [PokeButton.R])
		assert_eq(screen.view.pocket != &"items", mode == Gen3EventData.ButtonMode.LR)
		_press(screen, [PokeButton.L])
		assert_eq(screen.view.pocket, &"items")


func test_the_battle_bag_stands_for_the_players_own_in_the_pyramid() -> void:
	_open(RomRegistry.EMERALD)
	events.hall = &"pyramid"
	Gen3PyramidBag.fill(events)
	events.bag.add(Gen3MenuFixture.POTION, 3)
	var screen: Gen3BagScreen = _reopen()
	assert_eq([screen.view.pocket, screen.view.rows.size()], [Gen3PyramidBag.POCKET, 3])
	_press(screen, [PokeButton.RIGHT])
	assert_eq(screen.view.pocket, Gen3PyramidBag.POCKET, "It has no other pocket.")
	_press(screen, [PokeButton.SELECT, PokeButton.DOWN, PokeButton.DOWN, PokeButton.DOWN, PokeButton.A])
	assert_eq(Gen3PyramidBag.slots(events).slice(0, 4), [[34, 1], [Gen3MenuFixture.POTION, 3], [21, 1], [0, 0]])
	_press(screen, [PokeButton.B])
	events.hall = &""
	assert_eq(_reopen().view.pocket, &"items")
	assert_true(events.bag.has(Gen3MenuFixture.POTION, 5), "And the player's own is untouched.")


func test_making_room_in_the_battle_bag_only_tosses() -> void:
	_open(RomRegistry.EMERALD)
	events.flag_set(Gen3PyramidBag.FLAG_STORING)
	Gen3PyramidBag.fill(events)
	var screen: Gen3BagScreen = _reopen({"mode": "toss"})
	_press(screen, [PokeButton.A, PokeButton.A, PokeButton.A, PokeButton.A])
	assert_eq(Gen3PyramidBag.contents(events), [Vector2i(34, 1)] as Array[Vector2i])
	assert_false(screen.finished)
	_press(screen, [PokeButton.B])
	assert_true(screen.finished)
