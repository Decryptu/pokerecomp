extends GutTest

## Generation 5's menus, where they keep to what Generation 4's do.


class Unova:
	extends GameData

	func _init() -> void:
		id = &"black"
		generation = RomRegistry.GEN5

	func item(number: int) -> Dictionary:
		return {17: {"pocket": 1, "type": 0}, 328: {"pocket": 2, "type": 0}, 137: {"pocket": 0, "type": 5}}.get(number, {"pocket": 0, "type": 0})


func test_the_bag_holds_one_of_each_machine_and_has_no_pocket_for_mail() -> void:
	var data := Unova.new()
	var state := Gen5State.new(&"black")
	assert_true(Gen4Bag.add(data, state, 328))
	assert_false(Gen4Bag.can_add(data, state, 328), "a machine never wears out")
	assert_true(Gen4Bag.add(data, state, 17, 999))
	assert_false(Gen4Bag.add(data, state, 17))
	assert_true(Gen4Bag.is_mail(data, 137))
	assert_false(Gen4Bag.is_mail(data, 17))
	assert_eq(Gen4Bag.size_of(data, 1), 48)


func test_the_partys_texts_are_found_where_sinnohs_are() -> void:
	var bank := PackedStringArray(range(200).map(str))
	for pair: int in Gen5PartyPage.RUNS.size():
		var runs: Array[Vector3i] = []
		runs.assign(Gen5PartyPage.RUNS[pair])
		var texts: PackedStringArray = Gen4PartyPage.rearranged(bank, runs)
		var last: int = -1
		for run: Vector3i in runs:
			assert_between(run.x, last + 1, run.y)
			last = run.y
		assert_eq(texts[Gen4PartyPage.Entry.CHOOSE], "9")
		assert_eq(texts[Gen4PartyPage.Entry.SUMMARY], ["109", "119"][pair])
		assert_eq(texts[Gen4PartyItems.Entry.LEVEL_UP], ["157", "169"][pair])
		assert_eq(texts[Gen4PartyItems.Entry.FROM_MAILBOX], ["98", "108"][pair])


func test_the_cursor_comes_back_from_a_button_to_the_key_it_left() -> void:
	var keys := Gen5NamingKeys.new(null)
	keys.at = Vector2i(8, 4)
	keys.move(Vector2i.DOWN)
	assert_eq(keys.key(keys.at), Gen5NamingKeys.Cap.DELETE)
	keys.move(Vector2i.UP)
	assert_eq(keys.at, Vector2i(8, 4))
	keys.move(Vector2i.RIGHT * 5)
	assert_eq(keys.at, Vector2i(0, 4), "round the edge")
	keys.turn_to(Gen5NamingKeys.Board.QWERTY)
	keys.at = Vector2i(9, 0)
	keys.move(Vector2i.UP)
	assert_eq(keys.key(keys.at), Gen5NamingKeys.Cap.SPACE)
	keys.move(Vector2i.DOWN)
	assert_eq(keys.at, Vector2i(9, 0))
	keys.move(Vector2i.DOWN)
	assert_eq(keys.at, Vector2i(8, 1), "the row below is one key shorter")


func test_the_pen_finds_every_key_where_it_is_drawn() -> void:
	var keys := Gen5NamingKeys.new(null)
	for board: Gen5NamingKeys.Board in Gen5NamingKeys.Board.values():
		keys.turn_to(board)
		for cap: Gen5NamingKeys.Cap in [Gen5NamingKeys.Cap.DELETE, Gen5NamingKeys.Cap.OK, Gen5NamingKeys.Cap.QWERTY]:
			var place: Vector2i = keys.find(cap)
			assert_eq(keys.under(keys.area(place).get_center() * Nds2d.TILE), place)
	assert_eq(keys.under(Vector2i(2, 2)), Vector2i(-1, -1))
