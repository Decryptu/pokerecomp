extends GutTest

const HOENN: Array[StringName] = [RomRegistry.RUBY, RomRegistry.EMERALD]
const RED: Array[int] = [1, 20, 0, 0, 0, 0, 25]
const BLUE: Array[int] = [2, 0, 14, 0, 0, 0, 120]
const GOLD: Array[int] = [14, 5, 60, 0, 0, 3, 18]
const LONELY: int = 1 # Likes spicy, dislikes sour.
const BASHFUL: int = 18 # Likes and dislikes nothing.
const FLAVOR_STATS: Array[int] = [1, 4, 3, 5, 2] # Of spicy, dry, sweet, bitter and sour, as natures name them.
const WAIT: Array[int] = [64, 64, 16, 0, 4, 0, -8, 0, 0, 1] # A jig of one row: a quarter turn a frame for four frames, then eight pixels to the left.
const FED: int = 60 # Frames until that jig, the throw and the jump are over.


func _cartridge(game: StringName) -> Gen3MenuFixture:
	var data := Gen3MenuFixture.cartridge(game)
	var tastes := PackedByteArray()
	for nature: int in Gen3Mon.NATURES:
		for stat: int in FLAVOR_STATS:
			tastes.append(Gen3Mon.nature_effect(nature, stat) & 0xFF)
	var runs: Dictionary = {"tastes": tastes, "case_tiles": _blank(0x400), "case_map": _blank(0x800), "case_palette": _blank(0xC0), "device_tiles": _blank(0x800), "device_palette": _blank(0x20),
		"feed_moves": Gen3MenuFixture._halves(WAIT), "feed_natures": _blank(Gen3Mon.NATURES * 2), "feed_palette": _blank(0x60), "feed_turn_0": Gen3MenuFixture._halves([-256, 256, 0, 0, Gen3AffineAnim.END, 0, 0, 0]), "block_tiles": _blank(0x20)}
	runs["case_throw"] = runs["feed_turn_0"]
	for name: String in ["ate", "ate_happily", "ate_disdainfully", "was_enhanced", "nothing_changed", "wont_eat"]:
		runs["text_%s" % name] = Gen3Text.encode(name)
	for color: int in Gen3PokeblockAssets.COLORS:
		runs["name_%d" % color] = Gen3Text.encode("BLOCK %d" % (color + 1))
		runs["block_palette_%d" % (color + 1)] = _blank(0x20)
	data.sections[&"condition"] = Gen3Assets.from_runs({"lengths": _blank(0x100), "text_palette": _blank(0x20)})
	data.sections[&"pokenav"] = Gen3Assets.from_runs({"list_palette": _blank(0x20)})
	data.sections[&"pokeblock"] = Gen3Assets.from_runs(runs)
	return data


func _blank(size: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(size)
	return out


func _blocks(rows: Array, game: StringName = RomRegistry.EMERALD) -> Gen3Pokeblocks:
	var data: Gen3MenuFixture = _cartridge(game)
	var events: Gen3EventData = Gen3MenuFixture.events_for(data)
	events.pokeblocks.assign(rows.duplicate(true))
	return Gen3Pokeblocks.new(data, events)


func _case(game: StringName, rows: Array, mode: String = "field") -> Gen3PokeblockCase:
	var data: Gen3MenuFixture = _cartridge(game)
	var events: Gen3EventData = Gen3MenuFixture.events_for(data)
	events.pokeblocks.assign(rows.duplicate(true))
	var screen := Gen3PokeblockCase.new(data, events, {"mode": mode})
	Gen3MenuFixture.settle(screen)
	return screen


func _press(screen: Gen3Screen, buttons: Array) -> void:
	for button: int in buttons:
		Gen3MenuFixture.step(screen, button)


func test_a_new_block_takes_the_first_free_slot_of_forty() -> void:
	var blocks: Gen3Pokeblocks = _blocks([RED, BLUE, GOLD])
	assert_true(blocks.clear(1))
	assert_false(blocks.clear(1), "An empty slot has nothing to give.")
	assert_eq([blocks.first_free(), blocks.count()], [1, 2])
	blocks.add(BLUE)
	assert_eq([blocks.at(1), blocks.first_free()], [BLUE, 3])
	for index: int in 37:
		assert_true(blocks.add(RED))
	assert_eq([blocks.first_free(), blocks.add(RED), blocks.count()], [-1, false, 40])


func test_compacting_closes_the_holes_and_keeps_the_order() -> void:
	var blocks: Gen3Pokeblocks = _blocks([RED, BLUE, RED, GOLD])
	blocks.clear(0)
	blocks.clear(2)
	blocks.compact()
	assert_eq([blocks.at(0), blocks.at(1), blocks.filled(2)], [BLUE, GOLD, false])


func test_a_level_is_the_strongest_flavor_and_the_feel_stops_at_ninety_nine() -> void:
	assert_eq([Gen3Pokeblocks.level(GOLD), Gen3Pokeblocks.feel(GOLD), Gen3Pokeblocks.feel(BLUE)], [60, 18, 99])


func test_natures_weigh_the_flavors_they_like_against_the_others() -> void:
	var blocks: Gen3Pokeblocks = _blocks([])
	assert_eq([blocks.gain(LONELY, RED), blocks.gain(LONELY, GOLD), blocks.gain(LONELY, BLUE), blocks.gain(BASHFUL, GOLD)], [20, 2, 0, 0])
	assert_eq([blocks.favorite(LONELY), blocks.title(1), blocks.favorite(BASHFUL)], [1, "BLOCK 1", 0])


func test_the_case_is_saved_with_its_holes() -> void:
	var data: Gen3MenuFixture = _cartridge(RomRegistry.RUBY)
	var events: Gen3EventData = Gen3MenuFixture.events_for(data)
	events.pokeblocks.assign([RED, Gen3Pokeblocks.NONE, GOLD].duplicate(true))
	var back := Gen3EventData.new(data.id)
	back.from_row(data, JSON.parse_string(JSON.stringify(events.to_row())))
	var blocks := Gen3Pokeblocks.new(data, back)
	assert_eq([blocks.at(0), blocks.first_free(), blocks.at(2), typeof(blocks.at(2)[1])], [RED, 1, GOLD, TYPE_INT])


func test_select_drops_a_block_before_another_in_emerald_and_trades_them_in_ruby() -> void:
	var order: Dictionary = {RomRegistry.RUBY: [GOLD, BLUE, RED], RomRegistry.EMERALD: [BLUE, RED, GOLD]}
	for game: StringName in HOENN:
		var screen: Gen3PokeblockCase = _case(game, [RED, BLUE, GOLD])
		_press(screen, [PokeButton.SELECT, PokeButton.DOWN, PokeButton.DOWN, PokeButton.A])
		assert_eq(screen.events.pokeblocks, order[game])
		assert_eq(screen.list.at(), 2 if game == RomRegistry.RUBY else 1, "Emerald's cursor follows the block.")
		_press(screen, [PokeButton.SELECT, PokeButton.UP, PokeButton.B])
		assert_eq(screen.events.pokeblocks, order[game], "B puts it back.")


func test_the_last_row_stows_the_case_and_cannot_be_moved() -> void:
	for game: StringName in HOENN:
		var screen: Gen3PokeblockCase = _case(game, [RED])
		_press(screen, [PokeButton.DOWN, PokeButton.SELECT])
		assert_eq(screen.held_slot, -1)
		_press(screen, [PokeButton.A])
		assert_eq([screen.finished, screen.result, screen.events.pokeblock_place], [true, {}, Vector2i(0, 1)])


func test_a_tossed_block_is_gone_once_its_message_is_read() -> void:
	for game: StringName in HOENN:
		var screen: Gen3PokeblockCase = _case(game, [RED, BLUE])
		_press(screen, [PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.A, PokeButton.A])
		assert_eq([screen.events.pokeblocks, screen.list.count], [[BLUE], 2])


func test_a_block_used_away_from_the_field_leaves_the_case_with_its_name() -> void:
	for game: StringName in HOENN:
		var screen: Gen3PokeblockCase = _case(game, [RED, BLUE], "feeder")
		_press(screen, [PokeButton.DOWN, PokeButton.A, PokeButton.A])
		assert_eq(screen.result, {"slot": 1, "name": "BLOCK 2", "block": BLUE, "flavors": BLUE.slice(1, 6)})
		assert_eq(Gen3Pokeblocks.new(screen.data, screen.events).count(), 1)


func _feeding(game: StringName, mons: Array, block: Array) -> Gen3PokeblockCase: # The case at the page where [param block], its only one, is given.
	var data: Gen3MenuFixture = _cartridge(game)
	var events: Gen3EventData = Gen3MenuFixture.events_for(data, mons)
	events.pokeblocks.assign([block.duplicate()])
	var screen := Gen3PokeblockCase.new(data, events, {})
	Gen3MenuFixture.settle(screen)
	_press(screen, [PokeButton.A, PokeButton.A])
	return screen


func _eater(nature: int, contest: Array = [0, 0, 0, 0, 0, 0]) -> Dictionary:
	return Gen3MenuFixture.mon("EATER", {"personality": nature, "contest": contest.duplicate()})


func test_a_condition_takes_a_flavor_and_a_tenth_for_what_the_nature_minds() -> void:
	var blocks: Gen3Pokeblocks = _blocks([])
	for row: Array in [
		[LONELY, [1, 24, 0, 0, 0, 0, 25], [26, 0, 0, 0, 0]],
		[LONELY, [1, 25, 0, 0, 0, 0, 25], [28, 0, 0, 0, 0]],
		[LONELY, [5, 0, 0, 0, 0, 26, 25], [0, 0, 0, 0, 23]],
		[LONELY, GOLD, [6, 60, 0, 0, 3]],
		[BASHFUL, GOLD, [5, 60, 0, 0, 3]],
	]:
		var mon: Dictionary = _eater(row[0])
		assert_eq(blocks.feed(mon, row[1]), row[2], str(row))
		assert_eq(mon["contest"], row[2] + [row[1][6]], str(row))


func test_conditions_and_the_sheen_stop_at_255_and_a_full_sheen_changes_nothing() -> void:
	var blocks: Gen3Pokeblocks = _blocks([])
	var mon: Dictionary = _eater(BASHFUL, [0, 250, 0, 0, 255, 240])
	assert_eq(blocks.feed(mon, GOLD), [5, 5, 0, 0, 0])
	assert_eq(mon["contest"], [5, 255, 0, 0, 255, 255])
	assert_eq(blocks.feed(mon, GOLD), [0, 0, 0, 0, 0])
	assert_eq(mon["contest"], [5, 255, 0, 0, 255, 255])


func test_a_jig_turns_and_closes_in_on_its_target_but_never_makes_the_last_move() -> void:
	assert_eq(Gen3PokeblockJig.path(WAIT, Vector2i.ZERO), [Vector2i(-2, 0), Vector2i(-12, 0), Vector2i(-14, 0), Vector2i(-8, 0)] as Array[Vector2i])
	var jig := Gen3PokeblockJig.new(Gen3MenuFixture._halves(WAIT), 0)
	var frames: int = 0
	while jig.frame():
		frames += 1
	assert_eq([frames, jig.length, jig.place], [5, 5, Vector2i(-14, 0)])


func test_a_jig_goes_on_from_where_its_last_row_ended() -> void:
	var first: Array[int] = WAIT.duplicate()
	first[Gen3PokeblockJig.LAST] = 0
	var jig := Gen3PokeblockJig.new(Gen3MenuFixture._halves(first + WAIT), 0)
	while jig.frame():
		pass
	assert_eq([jig.length, jig.place], [9, Vector2i(-22, 0)])


func test_a_fed_pokemon_gains_its_condition_and_the_case_loses_the_block() -> void:
	for game: StringName in HOENN:
		var screen: Gen3PokeblockCase = _feeding(game, [Gen3MenuFixture.mon("EGG", {"egg": true}), _eater(BASHFUL), _eater(LONELY)], RED)
		var page: Gen3PokeblockUseScreen = screen._child
		assert_eq(page.view.rows.size(), 2, "An egg eats nothing.")
		_press(screen, [PokeButton.DOWN, PokeButton.A, PokeButton.A])
		assert_true(page._child is Gen3PokeblockFeedScreen)
		Gen3MenuFixture.settle(screen, FED)
		assert_eq(screen.take_sounds().filter(func(row: Dictionary) -> bool: return row["kind"] == "cry").size(), 1)
		Gen3MenuFixture.step(screen, PokeButton.A, 120)
		assert_eq([page._child, page.view.index, screen.events.party[2]["contest"][0]], [null, 1, 0], "It looks as before until a button is pressed.")
		_press(screen, [PokeButton.A])
		assert_eq([page.changes, screen.events.party[2]["contest"]], [[22, 0, 0, 0, 0], [22, 0, 0, 0, 0, 25]])
		_press(screen, [PokeButton.A])
		assert_eq([screen._child, screen.finished, screen.blocks.count(), screen.list.count], [null, false, 0, 1])


func test_a_block_nobody_eats_stays_in_the_case() -> void:
	for game: StringName in HOENN:
		var screen: Gen3PokeblockCase = _feeding(game, [_eater(LONELY, [0, 0, 0, 0, 0, 255])], RED)
		var page: Gen3PokeblockUseScreen = screen._child
		_press(screen, [PokeButton.A, PokeButton.DOWN, PokeButton.A])
		assert_true(page.windows.is_empty(), "NO asks again whom.")
		_press(screen, [PokeButton.A, PokeButton.A])
		assert_eq([page._child, page.windows.has(&"message")], [null, true], "A full sheen refuses.")
		_press(screen, [PokeButton.B, PokeButton.UP, PokeButton.A])
		assert_eq([page.finished, screen._child, screen.blocks.count()], [true, null, 1], "CANCEL is above the first.")


func test_a_feeder_keeps_its_block_for_a_hundred_steps() -> void:
	var feeders := Gen3SafariFeeders.new()
	feeders.activate(3, Vector2i(20, 20), RED)
	assert_eq([feeders.in_front(3, Vector2i(20, 20)), feeders.in_front(3, Vector2i(20, 21)), feeders.in_front(2, Vector2i(20, 20))], [0, -1, -1])
	for step: int in 99:
		feeders.step()
	assert_eq(feeders.in_front(3, Vector2i(20, 20)), 0)
	feeders.step()
	assert_eq(feeders.in_front(3, Vector2i(20, 20)), -1)


func test_reach_is_five_cells_and_each_feeder_is_measured_from_the_last_distance() -> void:
	var feeders := Gen3SafariFeeders.new()
	feeders.activate(3, Vector2i(20, 20), RED)
	assert_eq([feeders.within_reach(3, Vector2i(23, 22)), feeders.within_reach(3, Vector2i(23, 23))], [0, -1])
	feeders.activate(3, Vector2i(40, 40), BLUE)
	assert_eq(feeders.within_reach(3, Vector2i(40, 41)), -1, "20 and 21 cells from the first are 20 and 19 from the second.")
	feeders.activate(3, Vector2i(18, 18), GOLD)
	assert_eq(feeders.within_reach(3, Vector2i(40, 41)), 2)


func test_a_feeder_draws_natures_that_like_its_block_four_times_in_five() -> void:
	var data: Gen3MenuFixture = _cartridge(RomRegistry.EMERALD)
	var events: Gen3EventData = Gen3MenuFixture.events_for(data)
	var wild := Gen3WildEncounter.new(data, events, &"emerald")
	events.flag_set(int(Gen3FieldInput.FLAGS[&"emerald"]["safari"]))
	events.feeders.activate(3, Vector2i(20, 20), RED)
	var blocks := Gen3Pokeblocks.new(data, events)
	var pleased := func(cell: Vector2i) -> int:
		return range(500).filter(func(_try: int) -> bool: return blocks.gain(wild.nature(Vector2i(26, 3), cell), RED) > 0).size()
	assert_between(pleased.call(Vector2i(21, 20)), 380, 450, "80 in 100, and 4 natures of 25 of the rest.")
	assert_between(pleased.call(Vector2i(40, 20)), 45, 120, "4 natures of 25.")
