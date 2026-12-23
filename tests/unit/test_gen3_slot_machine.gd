extends GutTest

const NONE: Array[int] = []
const SEVEN: int = 0
const ROCKET: int = 1
const CHERRY: int = 4
const SHELL: int = 6
const KANTO_PAY: Array = [0, 2, 6, 8, 15, 100, 300]
const HOENN_PAY: Array = [2, 4, 0, 6, 12, 3, 90, 300, 300]
const NEVER: int = 0
const ALWAYS: int = 0x4000


class Asked extends Gen3Game: # It keeps the page it was asked for, and opens one that ends when told.
	var page_asked: Array = []
	var shown := Gen3Screen.new()


	func open(screen: StringName, options: Dictionary = {}) -> Gen3Screen:
		page_asked = [screen, options]
		return shown


func _halves(values: Array) -> PackedByteArray:
	return Gen3MenuFixture._halves(values)


func _strips(rows: Array) -> PackedByteArray: # Three reels, each repeating its row.
	var out := PackedByteArray()
	for row: Array in rows:
		for at: int in 21:
			out.append(row[at % row.size()])
	return out


func _assets(runs: Dictionary) -> Gen3Assets: # Blank art and tables under [param runs].
	var all: Dictionary = {}
	for name: String in Gen3SlotMachineAssets.TABLE:
		var size: int = int(Gen3SlotMachineAssets.TABLE[name][0])
		all[name] = Gen3MenuFixture._blank(size if size > 0 else 0x4000)
	for name: String in Gen3SlotMachineAssets.TEXTS:
		all[name] = Gen3Text.encode("TEXT")
	all["kanto_payouts"] = _halves(KANTO_PAY)
	all["payouts"] = _halves(HOENN_PAY)
	all["bias_symbols"] = PackedByteArray([6, 4, 3, 2, 0, 5, 0, 0])
	all.merge(runs, true)
	return Gen3Assets.from_runs(all)


func _chances(win: int) -> PackedByteArray: # A Kanto machine that always draws [param win].
	var row: Array = range(7).map(func(at: int) -> int: return ALWAYS if at == win else NEVER)
	var out := PackedByteArray()
	for machine: int in 6:
		out.append_array(_halves(row))
	return out


func _random(from: int = 1) -> Gen3Random:
	var out := Gen3Random.new()
	out.value = from
	return out


func _kanto(rows: Array, win: int, from: int = 1) -> Gen3KantoReels:
	return Gen3KantoReels.new(_assets({"kanto_strips": _strips(rows), "kanto_chances": _chances(win)}), 0, _random(from))


func _turn_kanto(reels: Gen3KantoReels, after: int) -> int:
	reels.start()
	for reel: int in 3:
		for frame: int in after:
			reels.step()
		reels.stop(reel)
		while reels.spinning[reel]:
			reels.step()
	return reels.score()


func _hoenn(rows: Array, from: int = 1) -> Gen3HoennReels:
	return Gen3HoennReels.new(_assets({"strips": _strips(rows)}), 0, _random(from))


func _turn_hoenn(reels: Gen3HoennReels, after: int) -> void:
	reels.start()
	reels.hold_bias()
	for reel: int in 3:
		for frame: int in after:
			reels.step()
		reels.stop(reel)
		while reels.moving(reel):
			reels.step()
	reels.check()


func _screen(game: StringName, runs: Dictionary, coins: int) -> Gen3CornerGame:
	var data := Gen3MenuFixture.cartridge(game)
	data.sections[&"slot_machine"] = _assets(runs)
	var events: Gen3EventData = Gen3MenuFixture.events_for(data)
	events.bag.coins = coins
	var out: Gen3CornerGame = Gen3GamePages.make(&"slot_machine", data, events, {"machine": 0})
	Gen3MenuFixture.settle(out)
	return out


func _play(screen: Gen3CornerGame) -> void: # Three coins, three stops, and the payout to its end.
	Gen3MenuFixture.step(screen, PokeButton.R, 60)
	for reel: int in 3:
		Gen3MenuFixture.step(screen, PokeButton.A, 60)
	Gen3MenuFixture.settle(screen, 900)


func test_a_kanto_machine_slips_to_the_win_it_drew() -> void:
	var strip: Array = [SEVEN, 2, 5, ROCKET, 3]
	var reels: Gen3KantoReels = _kanto([strip, strip, strip], Gen3KantoReels.Win.SEVEN)
	reels.bet = 3
	assert_eq(_turn_kanto(reels, 7), Gen3KantoReels.Win.SEVEN)
	assert_true(reels.payout >= 300)


func test_a_kanto_machine_that_drew_nothing_pays_nothing() -> void:
	var rows: Array = [[SEVEN, 2, 5, ROCKET, 3, 6, CHERRY], [2, SEVEN, 6, 3, ROCKET, 5, CHERRY], [3, 5, ROCKET, 2, 6, SEVEN, CHERRY]]
	for from: int in 40:
		var reels: Gen3KantoReels = _kanto(rows, Gen3KantoReels.Win.NONE, from)
		reels.bet = 3
		assert_eq([_turn_kanto(reels, from + 1), reels.payout], [Gen3KantoReels.Win.NONE, 0])


func test_kanto_pays_every_line_the_bet_lit_and_names_the_best() -> void:
	for row: Array in [[1, Gen3KantoReels.Win.CHERRY, 2], [2, Gen3KantoReels.Win.ROCKET, 102], [3, Gen3KantoReels.Win.ROCKET, 102]]:
		var reels: Gen3KantoReels = _kanto([[2, ROCKET, CHERRY, SHELL], [2, ROCKET, SHELL, 3], [3, ROCKET, SEVEN, 2]], Gen3KantoReels.Win.NONE)
		reels.bet = row[0]
		assert_eq([reels.score(), reels.payout], row.slice(1))


func test_hoenn_pays_a_cherry_by_its_row_and_not_on_a_diagonal() -> void:
	const H := Gen3HoennReels.Symbol
	for row: Array in [[[H.LOTAD, H.LOTAD, H.CHERRY, H.LOTAD], 1, 2], [[H.LOTAD, H.CHERRY, H.LOTAD, H.LOTAD], 1, 0], [[H.LOTAD, H.CHERRY, H.LOTAD, H.LOTAD], 3, 4]]:
		var reels: Gen3HoennReels = _hoenn([row[0], [H.AZURILL], [H.POWER]])
		reels.bet = row[1]
		reels.check()
		assert_eq(reels.payout, row[2])


func test_hoenn_tells_mixed_sevens_from_straight_ones() -> void:
	const H := Gen3HoennReels.Symbol
	const M := Gen3HoennReels.Match
	for row: Array in [[H.RED, H.RED, H.BLUE, M.MIXED, 90], [H.BLUE, H.BLUE, H.BLUE, M.BLUE, 300], [H.RED, H.BLUE, H.RED, -1, 0]]:
		var reels: Gen3HoennReels = _hoenn([[row[0]], [row[1]], [row[2]]])
		reels.bet = 1
		reels.spins_left = 3
		reels.lucky = false
		reels.check()
		assert_eq([reels.payout, reels.has([row[3]]) if row[3] >= 0 else reels.matches != 0], [row[4], row[3] >= 0])
		assert_eq(reels.spins_left, 0 if row[3] == M.BLUE else 2, "Straight sevens end Reel Time.")
		assert_eq(reels.lucky, row[3] == M.BLUE)


func test_a_hoenn_machine_that_drew_nothing_pays_nothing() -> void:
	const H := Gen3HoennReels.Symbol
	var rows: Array = [[H.RED, H.AZURILL, H.LOTAD, H.BLUE, H.POWER, H.REPLAY, H.CHERRY], [H.AZURILL, H.BLUE, H.REPLAY, H.LOTAD, H.RED, H.POWER, H.CHERRY], [H.POWER, H.REPLAY, H.RED, H.AZURILL, H.LOTAD, H.BLUE, H.CHERRY]]
	for from: int in 60:
		var reels: Gen3HoennReels = _hoenn(rows, from)
		reels.bet = from % 3 + 1
		_turn_hoenn(reels, from + 1)
		assert_eq([reels.matches, reels.payout, reels.losses], [0, 0, reels.bet])


func test_a_page_takes_the_bet_and_pays_the_win() -> void:
	var sevens: Dictionary = {"kanto_strips": _strips([[SEVEN], [SEVEN], [SEVEN]]), "kanto_chances": _chances(Gen3KantoReels.Win.SEVEN)}
	var kanto: Gen3CornerGame = _screen(RomRegistry.FIRERED, sevens, 50)
	_play(kanto)
	Gen3MenuFixture.settle(kanto, 15000)
	assert_eq(kanto.events.bag.coins, 47 + 5 * 300)
	assert_eq(kanto.events.stats[Gen3CornerGame.STAT_SLOT_JACKPOTS], 1)
	const H := Gen3HoennReels.Symbol
	var hoenn: Gen3CornerGame = _screen(RomRegistry.EMERALD, {"strips": _strips([[H.LOTAD, H.REPLAY], [H.AZURILL], [H.POWER]])}, 50)
	_play(hoenn)
	assert_eq(hoenn.events.bag.coins, 47)


func test_a_replay_spins_again_on_the_same_bet() -> void:
	const H := Gen3HoennReels.Symbol
	var always := PackedByteArray()
	always.resize(0x1E)
	always.fill(0xFF)
	var screen: Gen3HoennSlotScreen = _screen(RomRegistry.RUBY, {"strips": _strips([[H.REPLAY], [H.REPLAY], [H.REPLAY]]), "chances": always, "biases": _halves([1, 1, 1, 1, 1])}, 10)
	_play(screen)
	assert_eq([screen.reels.bet, screen.events.bag.coins], [3, 7])
	assert_true(range(3).all(screen.reels.moving), "It waits for the first button again.")


func test_quitting_gives_the_bet_back() -> void:
	for game: StringName in [RomRegistry.LEAFGREEN, RomRegistry.SAPPHIRE]:
		var screen: Gen3CornerGame = _screen(game, {}, 50)
		Gen3MenuFixture.step(screen, PokeButton.DOWN)
		assert_eq(screen.events.bag.coins, 49)
		Gen3MenuFixture.step(screen, PokeButton.B)
		Gen3MenuFixture.step(screen, PokeButton.A, 80)
		assert_true(screen.finished)
		assert_eq(screen.events.bag.coins, 50)


func test_without_coins_the_machine_sends_the_player_away() -> void:
	for game: StringName in [RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var screen: Gen3CornerGame = _screen(game, {}, 0)
		assert_false(screen.finished)
		Gen3MenuFixture.step(screen, PokeButton.A, 80)
		assert_true(screen.finished)


func test_the_script_names_the_machine_and_goes_on_after_it() -> void:
	var game := Asked.new(Gen3FieldFixture.stand(RomRegistry.EMERALD))
	game.events.var_set(Gen3ScriptServices.VAR_RESULT, 4)
	game.take({"kind": "playslotmachine", "operands": [Gen3ScriptServices.VAR_RESULT]})
	for frame: int in 60:
		game.frame(NONE, NONE)
	assert_eq(game.page_asked, [&"slot_machine", {"machine": 4}])
	assert_eq(game.page(), game.shown)
	game.shown.finish()
	for frame: int in 60:
		game.frame(NONE, NONE)
	assert_null(game.page())
	assert_eq(game.problems, [])


func test_dewfords_trend_moves_mauvilles_luck() -> void:
	var specials: Gen3MapSpecials = Gen3FieldFixture.stand(RomRegistry.EMERALD).host.map_specials
	var ids: Callable = func(now: int, rand: int) -> Array:
		specials.events.easy_chat["trends"] = [{"words": [1, 1], "now": now, "most": 60, "rising": true, "rand": rand}]
		return range(12).map(func(place: int) -> int:
			specials.events.var_set(Gen3ScriptHost.VAR_0X8004, place)
			return specials.run("GetSlotMachineId"))
	assert_eq(ids.call(0, 0), [0, 1, 2, 2, 1, 3, 3, 5, 2, 4, 4, 3])
	assert_eq(ids.call(5, 8), [1, 2, 2, 3, 1, 4, 3, 0, 2, 5, 4, 3])


func test_half_of_celadons_machines_are_the_unluckiest() -> void:
	var specials: Gen3MapSpecials = Gen3FieldFixture.stand(RomRegistry.FIRERED).host.map_specials
	var drawn: Array = range(2200).map(func(_at: int) -> int: return specials.run("GetSlotMachineId"))
	assert_between(drawn.count(0), 1000, 1200)
	assert_between(drawn.count(5), 60, 140)
