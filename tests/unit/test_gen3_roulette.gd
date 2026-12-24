extends GutTest

const NONE: Array[int] = []
const PRESS_A: Array[int] = [PokeButton.A]
const PRESS_B: Array[int] = [PokeButton.B]
const UP: int = 0
const DOWN: int = 1
const LEFT: int = 2
const RIGHT: int = 3
const WAGERS: Array = [1, 3, 1, 6]


class Asked extends Gen3Game: # It keeps the pages it was asked for, each of which ends when told.
	var asked: Array = []
	var shown: Gen3Screen


	func open(screen: StringName, _options: Dictionary = {}) -> Gen3Screen:
		asked.append(screen)
		shown = Gen3Screen.new()
		return shown


static func _square(slot: int) -> int:
	return (slot % 3 + 1) * 5 + slot % 4 + 1


static func _covered(selection: int) -> Array: # The squares under a bet.
	return range(12).map(_square).filter(func(square: int) -> bool:
		return square == selection or (selection % 5 == 0 and square / 5 == selection / 5) or (selection < 5 and square % 5 == selection))


func _tables() -> Dictionary:
	var squares: PackedByteArray = Gen3MenuFixture._blank(20 * Gen3RouletteBoard.SELECTION_BYTES)
	for selection: int in range(1, 20):
		var at: int = selection * Gen3RouletteBoard.SELECTION_BYTES
		var under: int = 1 << selection
		for square: int in _covered(selection):
			under |= 1 << square
		squares[at + 3] = 14 + selection % 5 * 3
		squares[at + 4] = 7 + selection / 5 * 3
		squares.encode_u32(at + 8, 1 << selection)
		squares.encode_u32(at + 12, under)
	var slots: PackedByteArray = Gen3MenuFixture._blank(12 * Gen3RouletteBoard.SLOT_BYTES)
	for slot: int in 12:
		squares[_square(slot) * Gen3RouletteBoard.SELECTION_BYTES] = slot
		slots[slot * Gen3RouletteBoard.SLOT_BYTES + 2] = _square(slot)
		slots.encode_u32(slot * Gen3RouletteBoard.SLOT_BYTES + 4, 1 << _square(slot))
	var table := PackedByteArray([0, 30, 15, 1, 0, 0, 0, 0]) # The second table's pace: a slot passes in thirty frames.
	for value: int in [70, 50, 2, 0, 0, 50, 45, 0, 8, 240]:
		table.append_array(Gen3MenuFixture._halves([value]))
	table.resize(Gen3RouletteBoard.TABLE_BYTES)
	table.encode_float(28, -1.0)
	var sines: Array = range(180).map(func(degrees: int) -> int: return roundi(sin(deg_to_rad(degrees)) * 4096))
	return {"squares": squares, "slots": slots, "tables": table + table, "wagers": PackedByteArray(WAGERS), "sines": Gen3MenuFixture._halves(sines)}


func _assets() -> Gen3Assets: # Blank art under made-up tables.
	var all: Dictionary = {}
	for name: String in Gen3RouletteAssets.TABLE:
		var size: int = int(Gen3RouletteAssets.TABLE[name][0])
		all[name] = Gen3MenuFixture._blank(size if size > 0 else 0x4000)
	for name: String in Gen3RouletteAssets.TEXTS:
		all[name] = Gen3Text.encode("TEXT")
	all.merge(_tables(), true)
	return Gen3Assets.from_runs(all)


func _board(choice: int = 0) -> Gen3RouletteBoard:
	return Gen3RouletteBoard.new(_assets(), choice)


func _page(game: StringName, page: StringName, coins: int, choice: int = 0, seed_value: int = 1) -> Gen3CornerGame:
	var data := Gen3MenuFixture.cartridge(game)
	data.sections[&"roulette"] = _assets()
	var events: Gen3EventData = Gen3MenuFixture.events_for(data)
	events.bag.coins = coins
	events.random.value = seed_value
	events.var_set(Gen3ScriptHost.VAR_0X8004, choice)
	return Gen3GamePages.make(page, data, events, {"hour": 12})


func _run_to(page: Gen3RouletteScreen, step: StringName) -> void: # Through its waits, but not past a question.
	for frame: int in 5000:
		if page._step_now == step or page.finished:
			return
		var keys: Array[int] = PRESS_A if page._step_now == &"_hold" and frame % 2 == 0 else NONE
		page.frame(keys, keys)
	fail_test("It never reached %s from %s." % [step, page._step_now])


func test_a_bet_pays_more_the_fewer_squares_it_has_left() -> void:
	var board: Gen3RouletteBoard = _board()
	for slot: int in [0, 4, 9, 3, 6, 8]:
		assert_eq(board.record(slot), _square(slot))
		for selection: int in range(1, 20):
			var open: int = _covered(selection).filter(func(square: int) -> bool: return not square in board.landed).size()
			assert_eq(board.pays(selection), 12 / open if open > 0 else 0, "Selection %d" % selection)
			assert_eq(board.taken(selection), open == 0)


func test_a_bet_wins_on_the_squares_it_covers() -> void:
	var board: Gen3RouletteBoard = _board()
	for selection: int in range(1, 20):
		board.bet = selection
		assert_eq(range(12).map(_square).filter(board.wins), _covered(selection))


func test_the_cursor_wraps_in_its_own_row_and_column() -> void:
	for row: Array in [[6, UP, 1], [1, UP, 16], [16, DOWN, 1], [6, LEFT, 5], [5, LEFT, 9], [9, RIGHT, 5], [1, LEFT, 4], [4, RIGHT, 1], [5, UP, 15], [15, DOWN, 5]]:
		assert_eq(Gen3RouletteBoard.moved(row[0], row[1]), row[2], str(row))


func test_a_round_opens_on_the_first_free_square() -> void:
	var board: Gen3RouletteBoard = _board()
	assert_eq(board.first_empty(), 6)
	for square: int in [6, 7, 8, 9]:
		board.record(board.slot_of(square))
	assert_eq(board.first_empty(), 11)


func test_an_egg_brings_no_help() -> void:
	assert_eq(Gen3RouletteBoard.friends_in([{"species": 285}, {"species": 276, "egg": true}]), 1)
	assert_eq(Gen3RouletteBoard.friends_in([{"species": 285}, {"species": 276}]), 3)


func test_every_ball_ends_in_a_free_slot_even_when_it_sticks() -> void:
	var helped: Dictionary = {}
	for seed_value: int in 60:
		var board: Gen3RouletteBoard = _board(1)
		var random := Gen3Random.new()
		random.value = seed_value * 7919
		var wheel := Gen3RouletteWheel.new(board, _tables()["sines"], random)
		for ball: int in Gen3RouletteBoard.BALLS:
			wheel.aim(ball, ball)
			wheel.roll()
			var frames: int = 0
			while (wheel.state == Gen3RouletteWheel.Ball.ROLLING or (wheel.stuck and not wheel.freed)) and frames < 4000:
				wheel.spin()
				wheel.step()
				frames += 1
				if wheel.helper != null:
					helped[wheel.helper.bird] = true
			assert_lt(frames, 4000)
			wheel.settle()
			assert_false(board.taken(board.slot_square(wheel.slot)))
			board.record(wheel.slot)
	assert_eq(helped.size(), 2, "Both Shroomish and Taillow came.")


func test_a_flash_leaves_the_palette_as_it_was() -> void:
	var colors := PackedInt32Array([0x1111, 0x2222, 0x3333])
	var flash := Gen3PaletteFlash.new(colors.duplicate())
	flash.add(0, PackedByteArray([0xFF, 0x7F, 1, 0, 1, 2, 0, 0]))
	flash.add(1, PackedByteArray([0, 0x80, 2, 0, 1, 0, 0, 6]))
	flash.start(1)
	flash.step()
	assert_eq(flash.shown, PackedInt32Array([0x1111, 0x7FFF, 0x3333]))
	for frame: int in 3:
		flash.step()
	assert_eq(flash.shown, colors, "It beats back to its own colour.")
	flash.start(2)
	for frame: int in 5:
		flash.step()
	assert_ne(flash.shown[2], colors[2])
	flash.stop()
	assert_eq(flash.shown, colors)


func test_the_page_takes_wagers_and_pays_wins() -> void:
	for game: StringName in [RomRegistry.RUBY, RomRegistry.EMERALD]:
		var page: Gen3RouletteScreen = _page(game, &"roulette", 100, 1)
		var coins: int = 100
		for ball: int in 13:
			_run_to(page, &"_bet")
			Gen3MenuFixture.step(page, PokeButton.UP, 1)
			page.frame(PRESS_A, PRESS_A)
			_run_to(page, &"_slide_on")
			assert_eq(page.coins, coins - 3)
			coins += (3 * page._pays if page._won else 0) - 3
			_run_to(page, &"_answer")
			assert_eq(page.coins, coins)
			assert_eq(page.board.landed.size(), (ball + 1) % Gen3RouletteBoard.BALLS)
			page.frame(PRESS_A, PRESS_A)
		_run_to(page, &"_bet")
		assert_eq(page.events.var_get(Gen3CornerGame.DAILY_USES["roulette"]), 13 if game == RomRegistry.EMERALD else 0)


func test_the_case_holds_no_more_than_it_can() -> void:
	var page: Gen3RouletteScreen = _page(RomRegistry.EMERALD, &"roulette", Gen3Bag.MAX_COINS, 1)
	for ball: int in 30:
		_run_to(page, &"_bet")
		page.frame(PRESS_A, PRESS_A)
		_run_to(page, &"_answer")
		if page._won:
			break
		page.frame(PRESS_A, PRESS_A)
	assert_true(page._won)
	assert_lte(page.coins, Gen3Bag.MAX_COINS)


func test_leaving_keeps_the_coins_and_running_out_ends_it() -> void:
	for row: Array in [[50, 0], [1, 1]]:
		var page: Gen3RouletteScreen = _page(RomRegistry.SAPPHIRE, &"roulette", row[0], 0, 3)
		_run_to(page, &"_bet")
		page.frame(PRESS_A, PRESS_A)
		_run_to(page, &"_answer")
		if not page.finished:
			page.frame(PRESS_B, PRESS_B)
		Gen3MenuFixture.settle(page, 40)
		assert_true(page.finished)
		assert_eq([page.events.bag.coins, page.events.var_get(Gen3ScriptHost.VAR_0X8004)], [page.coins, row[1]])


func test_a_table_refuses_less_than_its_wager() -> void:
	for choice: int in [0, 1, 0x81]:
		var wager: int = Gen3RouletteBoard.wager_of(_assets(), choice)
		var poor: Gen3RouletteOffer = _page(RomRegistry.EMERALD, &"roulette_offer", wager - 1, choice)
		Gen3MenuFixture.settle(poor, 90)
		assert_false(poor.finished)
		Gen3MenuFixture.step(poor, PokeButton.A)
		assert_eq([poor.finished, poor.result, poor.events.var_get(Gen3ScriptHost.VAR_0X8004)], [true, {"plays": false}, 1])
		var rich: Gen3RouletteOffer = _page(RomRegistry.EMERALD, &"roulette_offer", wager, choice)
		for press: int in 2 if choice == 0x81 else 1:
			Gen3MenuFixture.settle(rich, 10)
			Gen3MenuFixture.step(rich, PokeButton.A, 1)
		assert_eq([rich.finished, rich.result], [true, {"plays": true}])


func test_the_script_goes_on_after_the_table() -> void:
	for plays: bool in [true, false]:
		var game := Asked.new(Gen3FieldFixture.stand(RomRegistry.EMERALD))
		game.events.bag = Gen3Bag.new(game.data, game.events)
		game.data._world_scripts["text_box"] = {"fonts": [], "frame_palette": 1}
		game.data._world_tilesets["text_box"] = {"1": {"bytes": Gen3MenuFixture._blank(0x20)}}
		game.take({"kind": "field_special", "name": "PlayRoulette"})
		game.shown.finish({"plays": plays})
		for frame: int in 60:
			game.frame(NONE, NONE)
		assert_eq(game.asked, [&"roulette_offer", &"roulette"] if plays else [&"roulette_offer"])
		game.shown.finish()
		for frame: int in 60:
			game.frame(NONE, NONE)
		assert_null(game.page())
		assert_eq(game.problems, [])
