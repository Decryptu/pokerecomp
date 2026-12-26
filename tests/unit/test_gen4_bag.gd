extends GutTest

const POKE_BALL: int = 4
const PREMIER_BALL: int = 12
const POTION: int = 17
const REPEL: int = 79
const HONEY: int = 94
const CHERI: int = 149
const PECHA: int = 151
const TM01: int = 328
const TM02: int = 329
const HM01: int = 420
const BICYCLE: int = 450
const OLD_ROD: int = 445
const RED_APRICORN: int = 485
const LURE_BALL: int = 494
const DATA_CARD: int = 505
const Pocket := Gen4Bag.Pocket


class Shelf:
	extends GameData

	const ROWS: Dictionary = {
		POKE_BALL: {"pocket": Pocket.BALLS, "price": 200}, PREMIER_BALL: {"pocket": Pocket.BALLS, "price": 200}, LURE_BALL: {"pocket": Pocket.BALLS, "price": 300},
		POTION: {"pocket": Pocket.MEDICINE, "price": 301, "type": 1}, REPEL: {"price": 350, "type": 19, "hold_effect_parameter": 100}, HONEY: {"price": 100, "type": 14},
		CHERI: {"pocket": Pocket.BERRIES, "price": 20, "type": 8}, PECHA: {"pocket": Pocket.BERRIES, "price": 20, "type": 8},
		TM01: {"pocket": Pocket.MACHINES, "price": 3000, "type": 6}, TM02: {"pocket": Pocket.MACHINES, "price": 3000, "type": 6},
		HM01: {"pocket": Pocket.MACHINES, "importance": 1, "type": 6},
		BICYCLE: {"pocket": Pocket.KEY_ITEMS, "importance": 1, "type": 4, "registrability": 1}, OLD_ROD: {"pocket": Pocket.KEY_ITEMS, "importance": 1, "type": 16, "registrability": 1},
	}

	func _init(game: StringName = &"platinum") -> void:
		id = game

	func item(number: int) -> Dictionary:
		return {"name": "ITEM%d" % number, "pocket": Pocket.ITEMS}.merged(ROWS.get(number, {}), true)

	func tmhm_move(number: int) -> int:
		return number if number >= 1 and number <= 100 else 0

	func gen4_text(_bank: int) -> PackedStringArray:
		var out := PackedStringArray()
		for entry: int in 600:
			out.append("LINE%d" % entry)
		return out


var _state: Gen4State
var _data: Shelf


func before_each() -> void:
	_start(&"platinum")


func _start(game: StringName) -> void:
	_data = Shelf.new(game)
	_state = Gen4State.new(game)


func _pressed(button: int) -> Gen4Pad:
	return Gen4Pad.new().step([button] as Array[int], [button] as Array[int])


func _sorts(pocket: int) -> Array:
	return Gen4Bag.contents(_state, pocket).map(func(row: Array) -> int: return row[0])


func test_a_pocket_keeps_so_many_of_a_kind() -> void:
	assert_true(Gen4Bag.add(_data, _state, POTION, 999))
	assert_false(Gen4Bag.add(_data, _state, POTION))
	assert_true(Gen4Bag.add(_data, _state, TM01, 99))
	assert_false(Gen4Bag.can_add(_data, _state, TM01), "a machine stops at 99")
	assert_eq([Gen4Bag.count(_data, _state, POTION), Gen4Bag.count(_data, _state, TM01)], [999, 99])


func test_a_full_pocket_takes_only_what_it_has() -> void:
	for item: int in Gen4Bag.size_of(_data, Pocket.ITEMS):
		assert_true(Gen4Bag.add(_data, _state, 1000 + item))
	assert_false(Gen4Bag.can_add(_data, _state, REPEL))
	assert_true(Gen4Bag.can_add(_data, _state, 1000))
	assert_eq([Gen4Bag.size_of(_data, Pocket.BALLS), Gen4Bag.size_of(Shelf.new(&"heartgold"), Pocket.BALLS)], [15, 24])


func test_machines_and_berries_sort_themselves() -> void:
	for item: int in [HM01, TM02, TM01, PECHA, CHERI, POTION, 30]:
		Gen4Bag.add(_data, _state, item)
	assert_eq(_sorts(Pocket.MACHINES), [TM01, TM02, HM01])
	assert_eq(_sorts(Pocket.BERRIES), [CHERI, PECHA])
	Gen4Bag.add(_data, _state, REPEL)
	assert_eq(_sorts(Pocket.ITEMS), [30, REPEL], "the others stay as they came")


func test_an_item_is_put_before_the_one_pointed_at() -> void:
	var pocket: Array = [1, 2, 3, 4]
	Gen4BagRules.move_item(pocket, 0, 3)
	assert_eq(pocket, [2, 3, 1, 4])
	Gen4BagRules.move_item(pocket, 3, 0)
	assert_eq(pocket, [4, 2, 3, 1])


func test_a_mart_pays_half_and_never_for_what_must_be_kept() -> void:
	assert_eq([Gen4BagRules.price(_data, POTION), Gen4BagRules.price(_data, HM01), Gen4BagRules.price(_data, BICYCLE)], [150, 0, 0])
	Gen4Bag.add(_data, _state, POTION, 5)
	_state.money = 100
	Gen4BagRules.sell(_data, _state, POTION, 3)
	assert_eq([_state.money, Gen4Bag.count(_data, _state, POTION)], [550, 2])
	Gen4BagRules.sell(_data, _state, POTION, 3)
	assert_eq(_state.money, 550, "there are not that many")
	_state.money = Gen4State.MAX_MONEY - 1
	Gen4BagRules.sell(_data, _state, POTION, 2)
	assert_eq([_state.money, _sorts(Pocket.MEDICINE)], [Gen4State.MAX_MONEY, []])


func test_an_amount_goes_round_by_one_and_stops_by_ten() -> void:
	assert_eq([_changed(PokeButton.UP, 5, 5), _changed(PokeButton.DOWN, 1, 5), _changed(PokeButton.UP, 4, 5)], [1, 5, 5])
	assert_eq([_changed(PokeButton.RIGHT, 5, 12), _changed(PokeButton.LEFT, 5, 12), _changed(PokeButton.A, 5, 12)], [12, 1, 5])
	assert_eq([Gen4BagRules.add(5, 12, 10), Gen4BagRules.add(12, 12, 10), Gen4BagRules.add(1, 12, -1)], [12, 1, 12], "the pen's arrows go round too")


func _changed(button: int, amount: int, most: int) -> int:
	return Gen4BagRules.change(_pressed(button), amount, most)


func test_sinnoh_registers_one_item_and_johto_two() -> void:
	assert_true(Gen4BagRules.register(_data, _state, BICYCLE))
	assert_true(Gen4BagRules.register(_data, _state, OLD_ROD))
	assert_eq(_state.registered[0], OLD_ROD)
	_start(&"heartgold")
	for item: int in [BICYCLE, OLD_ROD]:
		assert_true(Gen4BagRules.register(_data, _state, item))
	assert_false(Gen4BagRules.register(_data, _state, 500), "both are taken")
	Gen4BagRules.deselect(_state, BICYCLE)
	assert_eq(Array(_state.registered), [OLD_ROD, 0], "the second moves up")


func test_the_menu_offers_what_the_item_allows() -> void:
	assert_eq(Gen4BagRules.actions(_data, _state, POTION, Gen4BagRules.Mode.FIELD), [&"use", &"give", &"trash", &"cancel"])
	assert_eq(Gen4BagRules.actions(_data, _state, TM01, Gen4BagRules.Mode.FIELD), [&"use", &"give", &"cancel"])
	assert_eq(Gen4BagRules.actions(_data, _state, BICYCLE, Gen4BagRules.Mode.FIELD, {"place": {"cycling": true}}), [&"walk", &"register", &"cancel"])
	assert_eq(Gen4BagRules.actions(_data, _state, CHERI, Gen4BagRules.Mode.FIELD, {"place": {"patch": [&"empty"]}}), [&"tag", &"plant", &"give", &"trash", &"cancel"])
	_start(&"heartgold")
	assert_eq(Gen4BagRules.buttons(_data, _state, POTION, Gen4BagRules.Mode.FIELD), [&"use", &"trash", &"give", &"move"])
	assert_eq(Gen4BagRules.buttons(_data, _state, LURE_BALL, Gen4BagRules.Mode.FIELD)[2], &"", "no Pokémon holds an Apricorn Ball")


func test_a_repel_lasts_in_the_bag_and_refuses_a_second() -> void:
	assert_true(Gen4BagRules.use_here(_data, _state, REPEL)["spent"])
	assert_eq(_state.extra["field"]["repel"], 100)
	assert_false(Gen4BagRules.use_here(_data, _state, REPEL)["spent"])
	assert_eq(Gen4BagRules.use_here(_data, _state, POTION), {})


func test_what_a_use_answers() -> void:
	Gen4Bag.add(_data, _state, HONEY, 2)
	assert_eq(Gen4ItemUse.use(_data, _state, HONEY)["action"], &"honey")
	assert_eq(Gen4Bag.count(_data, _state, HONEY), 1, "it is spread at once")
	var rod: Dictionary = Gen4ItemUse.use(_data, _state, OLD_ROD, {"water": true})
	assert_eq([rod["action"], rod["rod"], rod["item"]], [&"fish", 0, OLD_ROD])
	assert_eq(Gen4ItemUse.use(_data, _state, BICYCLE, {"header": {"bike": true}})["action"], &"bicycle")
	assert_eq(Gen4ItemUse.use(_data, _state, POTION, {}, true)["action"], &"nothing", "a button uses no medicine")


func test_a_place_can_refuse_an_item() -> void:
	assert_eq(Gen4ItemUse.refusal(_data, OLD_ROD, {}), Gen4ItemUse.Refusal.NOT_NOW, "no water")
	assert_eq(Gen4ItemUse.refusal(_data, OLD_ROD, {"water": true}), Gen4ItemUse.Refusal.NONE)
	assert_eq(Gen4ItemUse.refusal(_data, BICYCLE, {"partner": true}), Gen4ItemUse.Refusal.WITH_SOMEONE)


func test_a_clerk_sells_what_can_be_paid() -> void:
	var clerk := Gen4MartGoods.new(_data, _state, "items", [POKE_BALL, POTION] as Array[int])
	_state.money = 199
	assert_eq([clerk.refusal(0), clerk.most(POKE_BALL)], [Gen4MartGoods.Refusal.TOO_POOR, 0])
	_state.money = 5000
	assert_eq([clerk.refusal(0), clerk.most(POKE_BALL)], [Gen4MartGoods.Refusal.NONE, 25])
	_state.money = Gen4State.MAX_MONEY
	assert_eq(clerk.most(POKE_BALL), 99)
	clerk.buy(1, 2)
	assert_eq([_state.money, Gen4Bag.count(_data, _state, POTION), clerk.bought], [Gen4State.MAX_MONEY - 602, 2, 2])
	assert_eq(_state.extra["records"], {35: 602})


func test_ten_poke_balls_bring_one_more() -> void:
	var clerk := Gen4MartGoods.new(_data, _state, "items", [POKE_BALL, POTION] as Array[int])
	assert_false(clerk.finish(POKE_BALL, 9))
	assert_false(clerk.finish(POTION, 10))
	assert_true(clerk.finish(POKE_BALL, 10))
	assert_eq([Gen4Bag.count(_data, _state, PREMIER_BALL), clerk.turns], [1, 3])


func test_johto_sells_poke_balls_once_catching_was_shown() -> void:
	_start(&"heartgold")
	assert_eq(Gen4MartGoods.new(_data, _state, "items", [POKE_BALL, POTION] as Array[int]).items, [POTION])
	_state.set_flag(Gen4MartGoods.POKE_BALLS_SOLD)
	assert_eq(Gen4MartGoods.new(_data, _state, "items", [POKE_BALL, POTION] as Array[int]).items, [POKE_BALL, POTION])


func test_the_dome_gives_a_prize_a_day_and_a_card_for_good() -> void:
	_start(&"heartgold")
	_state.extra["athlete_points"] = 700
	var prizes := Gen4MartGoods.new(_data, _state, "athlete", [RED_APRICORN, 200, POTION, 3000] as Array[int])
	assert_eq([prizes.items, prizes.price(RED_APRICORN), prizes.refusal(1)], [[RED_APRICORN, POTION], 200, Gen4MartGoods.Refusal.TOO_POOR])
	prizes.buy(0)
	assert_eq([_state.extra["apricorns"], _state.extra["athlete_points"]], [{0: 1}, 500])
	assert_eq(prizes.refusal(0), Gen4MartGoods.Refusal.SOLD_TODAY)
	var cards := Gen4MartGoods.new(_data, _state, "data_cards", [DATA_CARD, 500, DATA_CARD + 1, 500] as Array[int])
	cards.buy(1)
	assert_eq([_state.extra["data_cards"], cards.refusal(1), cards.refusal(0)], [[1], Gen4MartGoods.Refusal.ALREADY_OWNED, Gen4MartGoods.Refusal.TOO_POOR])


func test_the_next_use_begins_at_the_mon_of_the_last() -> void:
	var bag := Gen4BagFlow.new(_data, _state, {"slot": 3})
	autofree(bag)
	var begins: Array[int] = [bag._slot]
	for left: Array in [[{"action": &"used", "slot": 2}, true], [{"action": &"none", "slot": -1}, true], [{"action": &"given", "slot": 4}, false]]:
		bag._party_left(left[0], left[1])
		begins.append(bag._slot)
	assert_eq(begins, [3, 2, 0, 0] as Array[int], "after a use that did nothing or a gift, at the first")
