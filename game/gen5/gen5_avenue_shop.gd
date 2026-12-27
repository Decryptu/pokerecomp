class_name Gen5AvenueShop
extends RefCounted
## What a shop of [Gen5Avenue] has today and the words of its page (`scrcmd_resort_shop.c`). Each of its goods can be had once a day.
## The page buys items itself; choosing a service ends it, and the script goes on to serve the player.

enum Kind { ITEM = 0, MYSTERY = 11 }
enum Say {
	POOR = 0, ASK_ITEM = 4, ASK_SERVICE = 6, SOLD = 8, FULL_BAG = 10, LATER = 15, NONE_LEFT = 17, DONE_TODAY = 21,
	OPENING = 61, INSIDE = 63, NO_ROOM = 65,
}

const Table = Gen5Avenue.Table
const BANK: int = 610
const FIRST_GOODS: int = 9 ## Column of the table of shops.
const DAY_DRAW: int = 5
const FULL_RANK: int = 40 ## No more off from there.
const PROMOTION_RATE: float = 1.75
const SPENT: int = 22 ## Of [Gen5Counts].
const BOUGHT: int = 21
const POCKET: int = 1 ## Of the words of a sentence about the bag.

var goods: Array[Dictionary] = [] ## `{id, kind, item, count, price, name, help}`, as [method Gen5Avenue.cell] has them.
var _avenue: Gen5Avenue
var _keeper: Dictionary
var _state: Gen5State


func _init(avenue: Gen5Avenue, keeper: Dictionary) -> void:
	_avenue = avenue
	_keeper = keeper
	_state = avenue.field.state
	for column: int in range(FIRST_GOODS, Gen5Avenue.COLUMNS[Table.SHOPS]):
		var row: int = avenue.store(keeper, column)
		if row < avenue.rows(Table.GOODS) and (avenue.cell(Table.GOODS, row, 0) == 0 or avenue.has(Gen5Avenue.Unlock.NURSERY)):
			goods.append(_offer(row, column - FIRST_GOODS))


static func row_of(avenue: Gen5Avenue, keeper: Dictionary, id: int) -> int: ## Of the goods that a shop has in that place.
	return avenue.store(keeper, FIRST_GOODS + id)


static func drawn(avenue: Gen5Avenue, keeper: Dictionary, id: int) -> int: ## Which prize those goods bring today, see [method Gen5Avenue.prize].
	var row: int = avenue.cell(Table.GOODS, row_of(avenue, keeper, id), 6)
	return avenue.prize(row, Gen5Avenue.draw(int(keeper.seed), id + DAY_DRAW, avenue.cell(Table.PRIZES, row, 0)))


static func worth(avenue: Gen5Avenue, keeper: Dictionary, id: int, won: int) -> int:
	return avenue.cell(Table.PRIZES, avenue.cell(Table.GOODS, row_of(avenue, keeper, id), 6), won * 2 + 3)


func _offer(row: int, id: int) -> Dictionary:
	var of := func(column: int) -> int: return _avenue.cell(Table.GOODS, row, column)
	var item: int = of.call(6)
	var own: bool = of.call(1) != 0
	return {"id": id, "kind": of.call(5), "item": item, "count": of.call(7), "price": _price(of.call(4) * 10),
		"name": _avenue.text(of.call(2)) if own else _item_text(&"item_names", item),
		"help": _avenue.text(of.call(3)) if own else _item_text(&"item_descriptions", item)}


func _item_text(bank: StringName, item: int) -> String:
	return Gen5Records.texts(_avenue.field.data.id, _avenue.field.files, bank)[item]


func _price(full: int) -> int: ## The better known the avenue, the cheaper; more so in the week of its feast.
	var rank: int = int(_avenue.record.rank)
	var off: int = full * (rank - 1 if rank < FULL_RANK else FULL_RANK) / 100
	return rounded(full - int(off * (PROMOTION_RATE if int(_avenue.record.promotion) >= 0 else 1.0)))


static func rounded(price: int) -> int:
	return (price + 5) / 10 * 10


func _say(what: Say, words: Dictionary = {}) -> String:
	return Gen4Text.filled(_avenue.field.line(BANK, what + int(int(_keeper.gender) != 0)), words)


func _words(offer: Dictionary) -> Dictionary:
	return {0: offer.name, 1: str(int(offer.count)), 2: str(offer.price)}


func sold_out(at: int) -> bool:
	return int(_keeper.store.sold) >> goods[at].id & 1 == 1


func refusal(at: int) -> String: ## Why it cannot be had now, or nothing.
	var offer: Dictionary = goods[at]
	if sold_out(at):
		return _say(Say.NONE_LEFT if offer.kind == Kind.ITEM else Say.DONE_TODAY)
	if offer.kind == Kind.ITEM and not Gen4Bag.can_add(_avenue.field.data, _state, offer.item, offer.count):
		return _say(Say.FULL_BAG)
	return _say(Say.POOR) if _state.money < offer.price else ""


func question(at: int) -> String:
	return _say(Say.ASK_ITEM if goods[at].kind == Kind.ITEM else Say.ASK_SERVICE, _words(goods[at]))


func ends(at: int) -> bool: ## Choosing it is the page's answer.
	return goods[at].kind not in [Kind.ITEM, Kind.MYSTERY]


func buy(at: int) -> Array[String]: ## What is said about it; for a service nothing is paid yet.
	var offer: Dictionary = goods[at]
	if ends(at):
		return [_say(Say.LATER)]
	pay(_state, _keeper, offer.price, offer.id)
	if offer.kind == Kind.ITEM:
		Gen4Bag.add(_avenue.field.data, _state, offer.item, offer.count)
		return [_say(Say.SOLD, {0: offer.name, POCKET: _pocket(offer.item)})]
	var inside: int = worth(_avenue, _keeper, offer.id, drawn(_avenue, _keeper, offer.id))
	var words: Dictionary = {0: _item_text(&"item_names", inside), POCKET: _pocket(inside), 2: offer.name}
	var out: Array[String] = [_say(Say.OPENING, _words(offer))]
	if Gen4Bag.can_add(_avenue.field.data, _state, inside, 1):
		Gen4Bag.add(_avenue.field.data, _state, inside, 1)
		out.append(_say(Say.INSIDE, words))
	else:
		out.append(_say(Say.NO_ROOM, words))
	return out


func _pocket(item: int) -> String:
	var pocket: int = Gen4Bag.pocket_of(_avenue.field.data, item)
	return Gen5Records.texts(_avenue.field.data.id, _avenue.field.files, &"pocket_names")[pocket]


static func pay(state: Gen4State, keeper: Dictionary, price: int, id: int) -> void:
	state.money = maxi(0, state.money - price)
	Gen5Counts.add(Gen5Layout.SECOND, state, SPENT, price)
	Gen5Counts.add(Gen5Layout.SECOND, state, BOUGHT)
	mark(keeper, id)


static func mark(keeper: Dictionary, id: int) -> void: ## Not again today.
	keeper.store["sold"] = int(keeper.store.sold) | 1 << id
