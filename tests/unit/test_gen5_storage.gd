extends Gen4BattleTest

const KYUREM: int = 646
const Says := Gen4Storage.Says


class Attic:
	extends Cartridge

	func gen4_text(_bank: int) -> PackedStringArray:
		var out := PackedStringArray()
		out.resize(80)
		return out


var _data: Attic
var _state: Gen5State


func before_each() -> void:
	_data = Attic.new()
	_data.id = &"black"
	_data.members = {&"growtbl": [_growth()]}
	_state = Gen5State.new(&"black")
	_state.party.assign([fighter(), fighter({"egg": true})])


func _open(battle: bool = false) -> Gen5Storage:
	return Gen5Storage.new(_data, _state, battle)


func test_more_boxes_open_once_each_has_somebody() -> void:
	assert_eq(_open().total(), 8)
	for box: int in 7:
		_state.boxes[box][3] = fighter()
	assert_eq(_open().total(), 8)
	_state.boxes[7][29] = fighter()
	assert_eq(_open().total(), 16)


func test_the_battle_box_has_no_eggs_and_may_be_emptied() -> void:
	var storage: Gen5Storage = _open(true)
	_state.boxes[0][0] = fighter()
	_state.boxes[0][1] = fighter({"egg": true})
	var first := Vector2i(Gen4Storage.PARTY, 0)
	assert_eq(storage.refuses_move(Vector2i(0, 1), first), Says.EGG_STAYS)
	assert_eq(storage.refuses_move(Vector2i(0, 0), first), Says.NOTHING)
	storage.move(Vector2i(0, 0), first)
	assert_eq([(_state.extra["battle_box"] as Array).size(), _state.party.size()], [1, 2])
	assert_eq(storage.refuses_move(first, Vector2i(0, 0)), Says.NOTHING, "nobody else has to stay")
	assert_eq(_open().refuses_move(first, Vector2i(0, 0)), Says.LAST, "an Egg does not count in the party")


func test_eggs_and_a_fused_kyurem_are_not_released() -> void:
	var storage: Gen5Storage = _open()
	_state.boxes[0][0] = fighter({"species": KYUREM, "form": 1})
	assert_eq(storage.refuses_release(Vector2i(Gen4Storage.PARTY, 1)), Says.EGG_STAYS)
	assert_eq(storage.refuses_release(Vector2i(0, 0)), Says.CANNOT_HOLD)


func test_the_sequels_have_one_message_more() -> void:
	var first: Gen5Storage = _open()
	assert_eq([first.line(28), first.line(29), first.line(45)], [28, 29, 45])
	_data.id = &"white2"
	var second: Gen5Storage = _open()
	assert_eq([second.line(28), second.line(29), second.line(45)], [28, 30, 46])
	assert_eq(second.line(second.refusal(Says.CANNOT_HOLD)), 29)


func test_a_rectangle_of_pokemon_moves_as_one() -> void:
	_data.id = &"white2"
	var storage: Gen5Storage = _open()
	for slot: int in [0, 1, 7]:
		_state.boxes[0][slot] = fighter({"friendship": 10 + slot})
	var from: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 7)]
	var cells: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]
	assert_eq(storage.spread(Vector2i(0, 5), cells), [], "it sticks out")
	assert_true(storage.fits(from, storage.spread(Vector2i(0, 1), cells), Vector2i(0, 1)), "over its own places")
	storage.move_many(from, storage.spread(Vector2i(0, 1), cells))
	assert_eq([1, 2, 8].map(func(slot: int) -> int: return _state.boxes[0][slot]["friendship"]), [10, 11, 17])
	var members: Array[Vector2i] = [Vector2i(Gen4Storage.PARTY, 0), Vector2i(Gen4Storage.PARTY, 1)]
	assert_eq(storage.refuses_many(members, storage.free_places(1, 2)), Says.LAST)
	var home := Vector2i(Gen4Storage.PARTY, 2)
	var free: Array[Vector2i] = storage.spread(home, cells)
	assert_true(storage.fits([Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 8)], free, home))
	storage.move_many([Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 8)], free)
	assert_eq(_state.party.map(func(row: Dictionary) -> int: return row["friendship"]).slice(2), [10, 11, 17], "in the party they close up")
	storage.move_many(members, storage.free_places(1, 2))
	assert_eq([_state.party.size(), storage.count(1), storage.count(0)], [3, 2, 0])


func test_the_search_greys_whoever_it_does_not_want() -> void:
	var search := Gen5BoxSearch.new()
	var marked: Dictionary = fighter({"nature": 3, "markings": 0b101, "item": 0})
	search.wanted = PackedInt32Array([1, 4, 1, 0, Gen5BoxSearch.Held.WITHOUT, 0b100])
	search.active = true
	assert_true(search.fits(_data, marked))
	assert_false(search.fits(_data, marked.merged({"item": 5}, true)))
	assert_false(search.fits(_data, marked.merged({"markings": 0b011}, true)), "every marking asked for")
	assert_false(search.fits(_data, marked.merged({"egg": true}, true)), "nobody knows what is in an Egg")
	search.active = false
	assert_true(search.fits(_data, marked.merged({"egg": true}, true)))
