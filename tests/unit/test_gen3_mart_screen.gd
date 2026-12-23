extends GutTest

const GAMES: Array[StringName] = [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]
const HOENN: Array[StringName] = [RomRegistry.RUBY, RomRegistry.EMERALD]
const PRICE: int = 200 # Of everything the fixture sells.
const DOLL: int = 1
const LAMP: int = 2

var events: Gen3EventData


func _open(game: StringName, money: int, options: Dictionary = {}) -> Gen3MartScreen:
	var data := Gen3MenuFixture.cartridge(game)
	data.sections[&"field"] = Gen3Assets.from_runs({"decorations": _decorations()})
	events = Gen3MenuFixture.events_for(data)
	events.bag.money = money
	var asked: Dictionary = {"items": [Gen3MenuFixture.POTION, Gen3MenuFixture.BALL]}
	asked.merge(options, true)
	var screen := Gen3MartScreen.new(data, events, asked)
	Gen3MenuFixture.settle(screen)
	return screen


func _decorations() -> PackedByteArray: # Two of the first category, at 500 and 700.
	var out := PackedByteArray()
	out.resize(Gen3FieldAssets.DECOR_COUNT * Gen3FieldAssets.DECOR_BYTES)
	out.encode_u16(DOLL * Gen3FieldAssets.DECOR_BYTES + 20, 500)
	out.encode_u16(LAMP * Gen3FieldAssets.DECOR_BYTES + 20, 700)
	return out


func _press(screen: Gen3Screen, buttons: Array, after: int = 40) -> void:
	for button: int in buttons:
		Gen3MenuFixture.step(screen, button, after)


func _owned(item: int) -> int:
	var count: int = 0
	while events.bag.has(item, count + 1):
		count += 1
	return count


func test_buying_pays_for_the_number_picked_and_returns_to_the_goods() -> void:
	for game: StringName in GAMES:
		var screen: Gen3MartScreen = _open(game, 5000)
		_press(screen, [PokeButton.A, PokeButton.A, PokeButton.RIGHT, PokeButton.UP, PokeButton.A, PokeButton.A])
		assert_eq(_owned(Gen3MenuFixture.POTION), 12, String(game))
		assert_eq(events.bag.money, 5000 - 12 * PRICE)
		assert_eq(events.stats[Gen3MartScreen.STAT_SHOPPED], 1)
		_press(screen, [PokeButton.A, PokeButton.B])
		assert_false(screen.buying)
		assert_false(screen.finished)
		_press(screen, [PokeButton.B])
		assert_true(screen.finished)
		assert_eq(screen.result, {})


func test_the_number_stops_at_what_the_money_buys_and_b_declines() -> void:
	for game: StringName in GAMES:
		var screen: Gen3MartScreen = _open(game, 5 * PRICE + 10)
		_press(screen, [PokeButton.A, PokeButton.A, PokeButton.DOWN, PokeButton.B])
		assert_eq(events.bag.money, 5 * PRICE + 10)
		_press(screen, [PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.A])
		assert_eq(_owned(Gen3MenuFixture.POTION), 5, String(game))
		assert_eq(events.bag.money, 10)


func test_nothing_is_sold_without_the_money_or_the_room() -> void:
	for game: StringName in GAMES:
		var screen: Gen3MartScreen = _open(game, PRICE - 1)
		_press(screen, [PokeButton.A, PokeButton.A, PokeButton.A, PokeButton.A])
		assert_eq(_owned(Gen3MenuFixture.POTION), 0)
		screen = _open(game, 5000)
		var other: int = Gen3MenuFixture.POTION + 1
		while events.bag.add(other, 1):
			other += 1
		_press(screen, [PokeButton.A, PokeButton.A, PokeButton.A, PokeButton.A, PokeButton.A])
		assert_eq(_owned(Gen3MenuFixture.POTION), 0)
		assert_eq(events.bag.money, 5000)


func test_ten_balls_bring_a_premier_ball_in_hoenn() -> void:
	for game: StringName in GAMES:
		for wanted: Array in [[PokeButton.RIGHT, PokeButton.DOWN], [PokeButton.UP, PokeButton.UP]]:
			var screen: Gen3MartScreen = _open(game, 5000)
			_press(screen, [PokeButton.A, PokeButton.DOWN, PokeButton.A] + wanted + [PokeButton.A, PokeButton.A, PokeButton.A])
			var balls: int = _owned(Gen3MenuFixture.BALL)
			assert_eq(balls, 10 if PokeButton.RIGHT in wanted else 3)
			assert_eq(_owned(Gen3MartScreen.PREMIER_BALL), int(balls >= 10 and game in HOENN), String(game))


func test_a_sale_halves_the_prices() -> void:
	var screen: Gen3MartScreen = _open(RomRegistry.EMERALD, 1000, {"sale": true})
	_press(screen, [PokeButton.A, PokeButton.A, PokeButton.A, PokeButton.A])
	assert_eq(events.bag.money, 1000 - PRICE / 2)


func test_furniture_goes_to_the_pc_until_its_category_is_full() -> void:
	for game: StringName in HOENN:
		for mode: String in ["pokemartdecoration", "pokemartdecoration2"]:
			var screen: Gen3MartScreen = _open(game, 5000, {"mode": mode, "items": [DOLL, LAMP]})
			_press(screen, [PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.A])
			assert_eq(events.decorations, [LAMP] as Array[int])
			assert_eq(events.bag.money, 4300)
			while events.decorations.size() < Gen3FieldAssets.DECOR_LIMITS[0]:
				events.decorations.append(DOLL)
			_press(screen, [PokeButton.A, PokeButton.A, PokeButton.A, PokeButton.A])
			assert_eq(events.decorations.size(), Gen3FieldAssets.DECOR_LIMITS[0])
			assert_eq(events.bag.money, 4300)


func test_a_decoration_shop_buys_nothing_back() -> void:
	var screen: Gen3MartScreen = _open(RomRegistry.EMERALD, 5000, {"mode": "pokemartdecoration", "items": [DOLL]})
	_press(screen, [PokeButton.DOWN, PokeButton.A])
	assert_true(screen.finished)


func test_sell_opens_the_bag_and_comes_back() -> void:
	for game: StringName in GAMES:
		var screen: Gen3MartScreen = _open(game, 0)
		events.bag.add(Gen3MenuFixture.POTION, 1)
		_press(screen, [PokeButton.DOWN, PokeButton.A])
		_press(screen, [PokeButton.A, PokeButton.A] if game != RomRegistry.RUBY else [PokeButton.A, PokeButton.A, PokeButton.A])
		assert_eq(events.bag.money, PRICE / 2, String(game))
		assert_eq(_owned(Gen3MenuFixture.POTION), 0)
		_press(screen, [PokeButton.B, PokeButton.B])
		assert_false(screen.finished)
		_press(screen, [PokeButton.B])
		assert_true(screen.finished)
