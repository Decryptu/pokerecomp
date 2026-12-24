extends GutTest

const GAMES: Array[StringName] = [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]
const HOENN: Array[StringName] = [RomRegistry.RUBY, RomRegistry.EMERALD]
const POTION: int = Gen3MenuFixture.POTION
const REPEL: int = Gen3MenuFixture.REPEL
const KEY: int = Gen3MenuFixture.KEY
const A: int = PokeButton.A
const B: int = PokeButton.B
const UP: int = PokeButton.UP
const DOWN: int = PokeButton.DOWN
const SELECT: int = PokeButton.SELECT

var data: Gen3MenuFixture
var events: Gen3EventData


func _open(game: StringName, stored: Array = [[POTION, 5], [REPEL, 1], [KEY, 1]], party: Array = [], options: Dictionary = {}) -> Gen3PlayerPcScreen:
	data = Gen3MenuFixture.cartridge(game)
	events = Gen3MenuFixture.events_for(data, party)
	for row: Array in stored:
		events.bag.pc_add(row[0], row[1])
	for name: String in ["ANN", "BOB"]:
		events.mailbox.append(Gen3Mailbox.letter(121, name, 7))
	var screen := Gen3PlayerPcScreen.new(data, events, options)
	Gen3MenuFixture.settle(screen, 60)
	return screen


func _press(screen: Gen3Screen, buttons: Array) -> void:
	for button: int in buttons:
		Gen3MenuFixture.step(screen, button, 80)


func _numbers() -> Array:
	return events.bag.pc_contents().map(func(slot: Vector2i) -> int: return slot.x)


func test_b_turns_the_pc_off() -> void:
	for game: StringName in GAMES:
		var screen: Gen3PlayerPcScreen = _open(game)
		_press(screen, [B])
		assert_eq(screen.result, {"action": "close"})


func test_withdrawing_moves_the_number_picked_into_the_bag() -> void:
	for game: StringName in GAMES:
		var screen: Gen3PlayerPcScreen = _open(game)
		var menu: Array = [A] if game == RomRegistry.FIRERED else []
		_press(screen, [A, A, A] + menu + [UP, A, A])
		assert_eq(events.bag.contents(&"items"), [Vector2i(POTION, 2)] as Array[Vector2i])
		assert_eq(events.bag.pc_contents()[0], Vector2i(POTION, 3))
		_press(screen, [DOWN, A] + menu + [A])
		assert_eq(_numbers(), [POTION, KEY], "One item goes without asking how many.")


func test_a_full_bag_leaves_the_items_in_the_pc() -> void:
	var screen: Gen3PlayerPcScreen = _open(RomRegistry.EMERALD)
	for number: int in range(20, 20 + events.bag.contents(&"items").size() + 200):
		if number != POTION and data._pocket(number) == 1:
			events.bag.add(number, 1)
	_press(screen, [A, A, A, A, A])
	assert_false(events.bag.has(POTION, 1))
	assert_eq(events.bag.pc_contents()[0], Vector2i(POTION, 5))


func test_tossing_asks_first_and_keeps_important_items() -> void:
	for game: StringName in HOENN:
		var screen: Gen3PlayerPcScreen = _open(game)
		_press(screen, [A, DOWN, DOWN, A, A, A])
		assert_eq(events.bag.pc_contents()[0].y, 5)
		_press(screen, [A, A])
		assert_eq(events.bag.pc_contents()[0].y, 4)
		_press(screen, [DOWN, DOWN, A, A, A])
		assert_eq(_numbers(), [POTION, REPEL, KEY])


func test_select_moves_a_stack_and_ruby_trades_the_two() -> void:
	for game: StringName in GAMES:
		var screen: Gen3PlayerPcScreen = _open(game)
		_press(screen, [A, A, SELECT, DOWN, DOWN, A])
		assert_eq(_numbers(), [KEY, REPEL, POTION] if game == RomRegistry.RUBY else [REPEL, POTION, KEY])


func test_kanto_gives_a_stored_item_to_a_pokemon() -> void:
	var screen: Gen3PlayerPcScreen = _open(RomRegistry.FIRERED, [[POTION, 1]], [Gen3MenuFixture.mon("ONE")])
	_press(screen, [A, A, A, DOWN, A, A, A])
	assert_eq(events.party[0]["item"], POTION)
	assert_eq(_numbers(), [])


func test_a_letter_goes_back_to_the_bag_without_its_text() -> void:
	for game: StringName in GAMES:
		var screen: Gen3PlayerPcScreen = _open(game)
		_press(screen, [DOWN, A, DOWN, A, DOWN, A])
		assert_eq(events.mailbox.size(), 2, "Nothing goes before YES.")
		_press(screen, [A])
		assert_eq(events.mailbox.map(func(row: Dictionary) -> String: return row["name"]), ["ANN"])
		assert_true(events.bag.has(121, 1))


func test_a_letter_goes_to_a_pokemon_with_empty_hands() -> void:
	for game: StringName in GAMES:
		var party: Array = [Gen3MenuFixture.mon("ONE", {"item": POTION}), Gen3MenuFixture.mon("TWO")]
		var screen: Gen3PlayerPcScreen = _open(game, [], party)
		_press(screen, [DOWN, A, A, DOWN, DOWN, A, A])
		assert_eq(events.mailbox.size(), 2)
		_press(screen, [A, DOWN, DOWN, A, DOWN, A])
		assert_eq(events.mailbox.size(), 1)
		assert_eq(events.party[1]["mail"]["name"], "ANN")


func test_the_host_shows_the_letter() -> void:
	var asked: Array = []
	var opener: Callable = func(name: StringName, options: Dictionary) -> Gen3Screen:
		asked.append([name, options["letter"]["name"]])
		return null
	var screen: Gen3PlayerPcScreen = _open(RomRegistry.EMERALD, [], [], {"open_screen": opener})
	_press(screen, [DOWN, A, A, A])
	assert_eq(asked, [[&"mail", "ANN"]])


func test_a_letter_taken_from_a_pokemon_keeps_its_words() -> void:
	_open(RomRegistry.EMERALD)
	var mon: Dictionary = Gen3MenuFixture.mon("ONE")
	Gen3Mailbox.give(mon, Gen3Mailbox.letter(125, "CAL", 9, 0, [5, 6]))
	assert_true(Gen3Mailbox.send(events, mon))
	assert_eq(mon["item"], 0)
	assert_eq(events.mailbox[2]["words"].slice(0, 3), [5, 6, Gen3Mailbox.NO_WORD])
	while events.mailbox.size() < Gen3Mailbox.SLOTS:
		events.mailbox.append(Gen3Mailbox.letter(121, "X", 1))
	mon["item"] = 121
	assert_false(Gen3Mailbox.send(events, mon))
	assert_eq(mon["item"], 121)
