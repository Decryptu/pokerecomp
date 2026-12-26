extends GutTest

const Symbol = Gen4SlotsRules.Symbol
const WISH_AT: int = Gen4SlotsRules.At.WISH
const WISHES_AT: int = Gen4SlotsRules.At.WISHES
const PRICES_AT: int = Gen4SlotsRules.At.PRICES
const TABLE_SIZE: int = 2412


func _strips() -> PackedInt32Array: ## Seven symbols, three times a reel, each reel beginning elsewhere.
	var out := PackedInt32Array()
	for reel: int in Gen4SlotsReels.REELS:
		for place: int in Gen4SlotsReels.PLACES:
			out.append([Symbol.STONE, Symbol.PIKACHU, Symbol.REPLAY, Symbol.SEVEN, Symbol.PIKACHU, Symbol.REPLAY, Symbol.STONE][(place + reel * 2) % 7])
	for place: int in [3, 17]:
		out[place] = Symbol.CHERRY
	return out


func _reels(seed_value: int) -> Gen4SlotsReels:
	var random := Gen3Random.new()
	random.value = seed_value
	return Gen4SlotsReels.new(_strips(), random)


func _play(reels: Gen4SlotsReels, order: Array, wait: int) -> Dictionary:
	reels.spin()
	for reel: int in order:
		for _step: int in wait:
			reels.step()
		reels.stop(reel)
	for _step: int in 400:
		reels.step()
		if reels.still():
			break
	assert_true(reels.still(), "the reels stand")
	return reels.won()


func test_reels_never_pay_without_leave() -> void:
	for seed_value: int in 40:
		for order: Array in [[0, 1, 2], [2, 1, 0], [1, 0, 2]]:
			var won: Dictionary = _play(_reels(seed_value * 977), order, 3 + seed_value % 11)
			assert_eq(won["symbol"], Symbol.NONE, "seed %d, %s" % [seed_value, order])


func test_an_easy_wish_is_met_wherever_the_reels_are_stopped() -> void:
	for seed_value: int in 40:
		var reels: Gen4SlotsReels = _reels(seed_value * 613)
		reels.wish = Symbol.REPLAY
		reels.easier = true
		var won: Dictionary = _play(reels, [0, 1, 2], 2 + seed_value % 9)
		assert_ne(won["symbol"], Symbol.NONE, "seed %d" % seed_value)
		assert_false((won["lines"] as Array).is_empty())


func test_the_bonus_pays_on_the_middle_line_alone() -> void:
	var reels: Gen4SlotsReels = _reels(5)
	reels.middle_only = true
	reels.wish = Symbol.REPLAY
	reels.easier = true
	var won: Dictionary = _play(reels, [2, 0, 1], 5)
	assert_eq(won, {"symbol": Symbol.REPLAY, "lines": [0]})


func test_a_stopped_reel_stands_on_a_symbol_and_shakes() -> void:
	var reels: Gen4SlotsReels = _reels(9)
	reels.spin()
	reels.step()
	assert_ne(reels.at[1] % Gen4SlotsReels.TILE, 0)
	reels.stop(1)
	assert_false(reels.turning(1))
	assert_true(reels.turning(0))
	reels.step()
	reels.step()
	assert_eq(reels.at[1] % Gen4SlotsReels.TILE, 0)
	reels.step()
	assert_ne(reels.shake[1], 0)


func test_kinds_are_dealt_by_the_day() -> void:
	for daily: int in [0, 1, 77777]:
		var kinds: Array[int] = []
		for machine: int in 12:
			kinds.append(Gen4SlotsRules.kind_of(machine, daily))
		var sorted: Array[int] = Gen4SlotsRules.MACHINES.duplicate()
		sorted.sort()
		kinds.sort()
		assert_eq(kinds, sorted)
	assert_ne(range(12).map(Gen4SlotsRules.kind_of.bind(1)), range(12).map(Gen4SlotsRules.kind_of.bind(2)))


func test_chances_are_tried_in_turn() -> void:
	assert_eq(Gen4SlotsRules.pick([10, 20], 9), 0)
	assert_eq(Gen4SlotsRules.pick([10, 20], 10), 1)
	assert_eq(Gen4SlotsRules.pick([10, 20], 29), 1)
	assert_eq(Gen4SlotsRules.pick([10, 20], 30), -1)


func test_wishes_follow_the_table() -> void:
	var table := PackedByteArray()
	table.resize(TABLE_SIZE)
	table.encode_u32(PRICES_AT + Symbol.STONE * 4, 10)
	var rules := Gen4SlotsRules.new(table, 1, Gen3Random.new())
	assert_eq(rules.wish(), {})
	assert_eq(rules.price(Symbol.STONE, false), 10)
	table.encode_u32(WISH_AT + 4, 100)
	rules = Gen4SlotsRules.new(table, 1, Gen3Random.new())
	assert_eq(rules.wish(), {"symbol": Symbol.REPLAY, "bonus": false})
	table.encode_u16(WISHES_AT + 16 + 4, 100)
	rules = Gen4SlotsRules.new(table, 1, Gen3Random.new())
	assert_eq(rules.wish(), {"symbol": Symbol.PIKACHU, "bonus": true})


func test_a_tired_friend_stays_less() -> void:
	var table := PackedByteArray()
	table.resize(TABLE_SIZE)
	var rules := Gen4SlotsRules.new(table, 0, Gen3Random.new())
	rules.stays = 15
	rules.tire(true)
	assert_eq(rules.stays, 5)
	rules.tire(true)
	assert_eq(rules.stays, 0)
	assert_false(rules.goes_on())


func test_lamps_mix_by_hardware_steps() -> void:
	var from := PackedByteArray([0, 0, 0, 255])
	var to := PackedByteArray([255, 255, 255, 255])
	assert_eq(Gen4SlotsLights.mixed(from, to, 0), from)
	assert_eq(Gen4SlotsLights.mixed(from, to, 16), to)
	assert_eq(Gen4SlotsLights.mixed(from, to, 8)[0], 15 << 3 | 15 >> 2)
