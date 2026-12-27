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
