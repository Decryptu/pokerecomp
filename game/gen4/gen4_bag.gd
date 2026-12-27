class_name Gen4Bag
extends RefCounted

## `bag.c` over [member Gen4State.bag]: eight pockets by number, each a list of `[item, count]` in
## the player's own order.

enum Pocket { ITEMS, MEDICINE, BALLS, MACHINES, BERRIES, MAIL, BATTLE, KEY_ITEMS }
const SIZES: Array[int] = [165, 40, 15, 100, 64, 12, 30, 50]
const HEARTGOLD_SIZES: Dictionary = {Pocket.BALLS: 24, Pocket.MACHINES: 101}
const SORTED: Array[int] = [Pocket.MACHINES, Pocket.BERRIES]
const MOST: int = 999
const MOST_MACHINES: int = 99
const UNOVA_SIZES: Array[int] = [310, 48, 109, 64, 83] ## Generation 5's: items, medicine, machines, berries and key items.
const UNOVA_MACHINES: int = 2
const MAIL_TYPE: int = 5 ## Of Generation 5's items, which has no pocket for it.


static func pocket_of(data: GameData, item: int) -> int:
	return int(data.item(item).get("pocket", Pocket.ITEMS))


static func is_mail(data: GameData, item: int) -> bool:
	if data.generation == RomRegistry.GEN5:
		return int(data.item(item).get("type", 0)) == MAIL_TYPE
	return item != 0 and pocket_of(data, item) == Pocket.MAIL


static func size_of(data: GameData, pocket: int) -> int:
	if data.generation == RomRegistry.GEN5:
		return UNOVA_SIZES[pocket]
	return HEARTGOLD_SIZES.get(pocket, SIZES[pocket]) if Gen4Layout.family(data.id) == &"heartgold" else SIZES[pocket]


static func contents(state: Gen4State, pocket: int) -> Array: ## The pocket itself, to read or to reorder.
	return state.bag[pocket]


static func count(data: GameData, state: Gen4State, item: int) -> int:
	var slot: int = _slot(contents(state, pocket_of(data, item)), item)
	return int(contents(state, pocket_of(data, item))[slot][1]) if slot >= 0 else 0


static func _slot(pocket: Array, item: int) -> int:
	for index: int in pocket.size():
		if int(pocket[index][0]) == item:
			return index
	return -1


static func most_of(data: GameData, pocket: int) -> int: ## Of one item.
	if data.generation == RomRegistry.GEN5:
		return 1 if pocket == UNOVA_MACHINES else MOST
	return MOST_MACHINES if pocket == Pocket.MACHINES else MOST


static func can_add(data: GameData, state: Gen4State, item: int, amount: int = 1) -> bool:
	var pocket: int = pocket_of(data, item)
	var most: int = most_of(data, pocket)
	return count(data, state, item) + amount <= most and (_slot(contents(state, pocket), item) >= 0 or contents(state, pocket).size() < size_of(data, pocket))


static func add(data: GameData, state: Gen4State, item: int, amount: int = 1) -> bool: ## False, and nothing added, without room for all.
	if item <= 0 or not can_add(data, state, item, amount):
		return false
	var number: int = pocket_of(data, item)
	var pocket: Array = contents(state, number)
	var slot: int = _slot(pocket, item)
	if slot >= 0:
		pocket[slot][1] = int(pocket[slot][1]) + amount
	else:
		pocket.append([item, amount])
	if number in SORTED and data.generation != RomRegistry.GEN5:
		pocket.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	return true


static func remove(data: GameData, state: Gen4State, item: int, amount: int = 1) -> bool: ## False, and nothing taken, when there are fewer.
	var pocket: Array = contents(state, pocket_of(data, item))
	var slot: int = _slot(pocket, item)
	if slot < 0 or int(pocket[slot][1]) < amount:
		return false
	pocket[slot][1] = int(pocket[slot][1]) - amount
	if int(pocket[slot][1]) == 0:
		pocket.remove_at(slot)
	return true
