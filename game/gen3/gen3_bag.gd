class_name Gen3Bag
extends RefCounted

## `item.c`'s bag and PC, with `money.c`'s and `coins.c`'s totals. FireRed and LeafGreen keep one 999 stack per item;
## Ruby, Sapphire and Emerald split stacks at 99 (berries 999) and refuse a second TM or berry slot once one exists.

const HOENN_POCKETS: Array[StringName] = [&"items", &"balls", &"machines", &"berries", &"key"] # `POCKET_*` from 1.
const KANTO_POCKETS: Array[StringName] = [&"items", &"key", &"balls", &"machines", &"berries"]
const POCKET_SLOTS: Dictionary = { # `gBagPockets`, in the same order.
	RomRegistry.RUBY: [20, 16, 64, 46, 20], RomRegistry.SAPPHIRE: [20, 16, 64, 46, 20],
	RomRegistry.FIRERED: [42, 30, 13, 58, 43], RomRegistry.LEAFGREEN: [42, 30, 13, 58, 43],
	RomRegistry.EMERALD: [30, 16, 64, 46, 30],
}
const PC_SLOTS: Dictionary = {
	RomRegistry.RUBY: 50, RomRegistry.SAPPHIRE: 50,
	RomRegistry.FIRERED: 30, RomRegistry.LEAFGREEN: 30, RomRegistry.EMERALD: 50,
}
const STACK: int = 99
const LARGE_STACK: int = 999
const MAX_MONEY: int = 999999
const MAX_COINS: int = 9999
const POKE_BALL: int = 4
const FIRST_BERRY: int = 133
const LAST_BERRY: int = 175
const TM01: int = 289
const HM08: int = 346
const TM_CASE: int = 364
const BERRY_POUCH: int = 365
const GOT_BERRY_POUCH_FLAG: int = 0x847

var money: int = 0
var coins: int = 0
var places: Dictionary = {} # `gBagPosition`: the open `pocket` and each list's scroll and row, by the page that shows it.
var _data: GameData
var _events_ref: WeakRef
var _events: Gen3EventData:
	get: return _events_ref.get_ref()
var _frlg: bool = false
var _pockets: Array = []
var _pc: Array = []


func _init(data: GameData, events: Gen3EventData) -> void:
	_data = data
	_events_ref = weakref(events)
	_frlg = events.game in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN]
	for size: int in POCKET_SLOTS[events.game]:
		_pockets.append(_empty(size))
	_pc = _empty(PC_SLOTS[events.game])


static func _empty(size: int) -> Array:
	var slots: Array = []
	slots.resize(size)
	slots.fill(Vector2i.ZERO)
	return slots


func to_row() -> Dictionary: # Every stack as `[item, count]`, in the pockets' own order.
	var pairs: Callable = func(slots: Array) -> Array: return slots.map(func(stack: Vector2i) -> Array: return [stack.x, stack.y])
	return {"money": money, "coins": coins, "pockets": _pockets.map(pairs), "pc": pairs.call(_pc)}


func from_row(row: Dictionary) -> void:
	money = clampi(int(row.get("money", 0)), 0, MAX_MONEY)
	coins = clampi(int(row.get("coins", 0)), 0, MAX_COINS)
	var saved: Array = row.get("pockets", [])
	for pocket: int in mini(saved.size(), _pockets.size()):
		_fill(_pockets[pocket], saved[pocket])
	_fill(_pc, row.get("pc", []))


static func _fill(slots: Array, saved: Array) -> void:
	for at: int in slots.size():
		slots[at] = Vector2i(int(saved[at][0]), int(saved[at][1])) if at < saved.size() else Vector2i.ZERO


static func pockets(game: StringName) -> Array[StringName]:
	return KANTO_POCKETS if game in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN] else HOENN_POCKETS


static func kind_of_pocket(game: StringName, number: int) -> StringName: # The kind `POCKET_*` [param number] is in [param game], or empty.
	return pockets(game)[number - 1] if number > 0 else &""


func contents(kind: StringName) -> Array[Vector2i]: # A pocket's items and counts, tidied as opening the bag leaves them: machines and berries by number, the rest with their gaps closed.
	if kind == Gen3PyramidBag.POCKET:
		return Gen3PyramidBag.contents(_events)
	var at: int = pockets(_events.game).find(kind)
	var filled: Array[Vector2i] = []
	filled.assign((_pockets[at] as Array).filter(func(slot: Vector2i) -> bool: return slot.y > 0))
	if kind in [&"machines", &"berries"]:
		filled.sort()
	_keep(at, filled)
	return filled


func move_slot(kind: StringName, from: int, to: int, trade: bool = false) -> void: # `MoveItemSlotInList` puts a stack before row [param to]; Ruby's bag trades the two.
	_keep_pocket(kind, _moved(contents(kind), from, to, trade))


static func _moved(filled: Array[Vector2i], from: int, to: int, trade: bool) -> Array[Vector2i]:
	if trade:
		var moved: Vector2i = filled[from]
		filled[from] = filled[to]
		filled[to] = moved
	else:
		filled.insert(to - 1 if to > from else to, filled.pop_at(from))
	return filled


func take(kind: StringName, at: int, count: int) -> void: # Items out of the stack the bag's cursor is on, which forgets a registered item with its last one.
	var filled: Array[Vector2i] = contents(kind)
	var item: int = filled[at].x
	filled[at].y -= count
	_keep_pocket(kind, filled)
	contents(kind)
	if _events.registered_item == item and not has(item, 1):
		_events.registered_item = 0


func _keep_pocket(kind: StringName, filled: Array[Vector2i]) -> void:
	if kind == Gen3PyramidBag.POCKET:
		Gen3PyramidBag.keep(_events, filled)
	else:
		_keep(pockets(_events.game).find(kind), filled)


func _keep(at: int, filled: Array[Vector2i]) -> void:
	_pockets[at] = _padded(filled, (_pockets[at] as Array).size())


static func _padded(filled: Array[Vector2i], size: int) -> Array:
	var slots: Array = _empty(size)
	for index: int in filled.size():
		slots[index] = filled[index]
	return slots


static func number_of_pocket(game: StringName, pocket: Variant) -> int: # An item row's `pocket`, which a mod's own item has by name.
	return pockets(game).find(pocket) + 1 if pocket is StringName else int(pocket)


func pocket_of(item: int) -> int: # `GetPocketByItemId`: 0 for an item outside every pocket, else `POCKET_*`.
	return number_of_pocket(_events.game, _data.item(item).get("pocket", 0))


func counts() -> Dictionary: # Every item in the bag and how many of it.
	var out: Dictionary = {}
	for slots: Array in _pockets:
		for stack: Vector2i in slots:
			if stack.x != 0:
				out[stack.x] = int(out.get(stack.x, 0)) + stack.y
	return out


func has(item: int, count: int) -> bool:
	var pocket: int = pocket_of(item)
	if pocket == 0:
		return false
	if Gen3PyramidBag.in_use(_events):
		return Gen3PyramidBag.has(_events, item, count)
	for slot: Vector2i in _pockets[pocket - 1]:
		if slot.x != item:
			continue
		if slot.y >= count:
			return true
		if _frlg:
			return false
		count -= slot.y
		if count == 0:
			return true
	return false


func has_space(item: int, count: int) -> bool:
	var pocket: int = pocket_of(item)
	if pocket == 0:
		return false
	if Gen3PyramidBag.in_use(_events):
		return Gen3PyramidBag.has_space(_events, item, count)
	return not (_one_stack_plan(pocket - 1, item, count) if _frlg else _split_plan(pocket - 1, item, count)).is_empty()


func add(item: int, count: int) -> bool:
	var pocket: int = pocket_of(item)
	if pocket == 0:
		return false
	if Gen3PyramidBag.in_use(_events):
		return Gen3PyramidBag.add(_events, item, count)
	if _frlg and not has(item, 1) and not _take_container(pocket - 1, item):
		return false
	var slots: Array = _one_stack_plan(pocket - 1, item, count) if _frlg else _split_plan(pocket - 1, item, count)
	if slots.is_empty():
		return false
	_pockets[pocket - 1] = slots
	return true


func _split_plan(pocket: int, item: int, count: int) -> Array: # `AddBagItem` on a copy of the pocket, so a refused overflow changes nothing.
	var slots: Array = _pockets[pocket].duplicate()
	var kind: StringName = pockets(_events.game)[pocket]
	var capacity: int = LARGE_STACK if kind == &"berries" else STACK
	var single: bool = kind in [&"machines", &"berries"]
	for index: int in slots.size():
		var slot: Vector2i = slots[index]
		if slot.x != item:
			continue
		if slot.y + count <= capacity:
			slots[index] = Vector2i(item, slot.y + count)
			return slots
		if single:
			return []
		count -= capacity - slot.y
		slots[index] = Vector2i(item, capacity)
		if count == 0:
			return slots
	if count == 0:
		return slots
	for index: int in slots.size():
		if slots[index] != Vector2i.ZERO:
			continue
		if count > capacity and single and _events.game == RomRegistry.EMERALD:
			return []
		slots[index] = Vector2i(item, mini(count, capacity))
		count -= mini(count, capacity)
		if count == 0:
			return slots
	return []


func _one_stack_plan(pocket: int, item: int, count: int) -> Array:
	var slots: Array = _pockets[pocket].duplicate()
	for index: int in slots.size():
		var slot: Vector2i = slots[index]
		if slot.x == item:
			if slot.y + count > LARGE_STACK:
				return []
			slots[index] = Vector2i(item, slot.y + count)
			return slots
	var free: int = slots.find(Vector2i.ZERO)
	if free < 0:
		return []
	slots[free] = Vector2i(item, count)
	return slots


func _take_container(pocket: int, item: int) -> bool: # FireRed's first TM or berry brings its case or pouch, even when the item itself then finds no slot.
	var kind: StringName = KANTO_POCKETS[pocket]
	if kind == &"machines" and not _grant_key_item(TM_CASE):
		return false
	if kind == &"berries":
		if not _grant_key_item(BERRY_POUCH):
			return false
		_events.flag_set(GOT_BERRY_POUCH_FLAG)
	if item == BERRY_POUCH:
		_events.flag_set(GOT_BERRY_POUCH_FLAG)
	return true


func _grant_key_item(item: int) -> bool:
	if has(item, 1):
		return true
	var keys: Array = _pockets[KANTO_POCKETS.find(&"key")]
	var free: int = keys.find(Vector2i.ZERO)
	if free < 0:
		return false
	keys[free] = Vector2i(item, 1)
	return true


func remove(item: int, count: int) -> bool:
	var pocket: int = pocket_of(item)
	if pocket == 0 or item == 0:
		return false
	if Gen3PyramidBag.in_use(_events):
		var place: Vector2i = (places.get(Gen3PyramidBag.PAGE, {}) as Dictionary).get(Gen3PyramidBag.POCKET, Vector2i.ZERO)
		return Gen3PyramidBag.remove(_events, item, count, place.x + place.y)
	var slots: Array = _pockets[pocket - 1]
	var total: int = 0
	for slot: Vector2i in slots:
		if slot.x == item:
			if _frlg:
				total = slot.y
				break
			total += slot.y
	if total < count or total == 0:
		return false
	for index: int in slots.size():
		var slot: Vector2i = slots[index]
		if slot.x != item:
			continue
		var taken: int = mini(slot.y, count)
		count -= taken
		slots[index] = Vector2i.ZERO if taken == slot.y else Vector2i(item, slot.y - taken)
		if count == 0:
			return true
	return true


func pc_has(item: int, count: int) -> bool:
	for slot: Vector2i in _pc:
		if slot.x == item and slot.y >= count:
			return true
	return false


func pc_add(item: int, count: int) -> bool:
	var slots: Array = _pc.duplicate()
	for index: int in slots.size():
		var slot: Vector2i = slots[index]
		if slot.x != item:
			continue
		if _frlg and slot.y + count > LARGE_STACK:
			return false
		var moved: int = mini(count, LARGE_STACK - slot.y)
		slots[index] = Vector2i(item, slot.y + moved)
		count -= moved
		if count == 0:
			_pc = slots
			return true
	var free: int = slots.find(Vector2i.ZERO)
	if free < 0:
		return false
	slots[free] = Vector2i(item, count)
	_pc = slots
	return true


func pc_contents() -> Array[Vector2i]: # `CompactPCItems`.
	var filled: Array[Vector2i] = []
	filled.assign(_pc.filter(func(slot: Vector2i) -> bool: return slot.y > 0))
	_pc = _padded(filled, _pc.size())
	return filled


func pc_move(from: int, to: int, trade: bool = false) -> void: # [method move_slot] for the PC's list.
	_pc = _padded(_moved(pc_contents(), from, to, trade), _pc.size())


func pc_take(at: int, count: int) -> void: # Items out of the stack at row [param at] of [method pc_contents].
	var filled: Array[Vector2i] = pc_contents()
	filled[at].y -= count
	_pc = _padded(filled, _pc.size())
	pc_contents()


func add_money(amount: int) -> void:
	money = mini(money + amount, MAX_MONEY)


func remove_money(amount: int) -> void:
	money = maxi(money - amount, 0)


func add_coins(amount: int) -> bool: # Refuses only when already at the cap, as `AddCoins` does; a partial top-up saturates.
	if coins >= MAX_COINS:
		return false
	coins = mini(coins + amount, MAX_COINS)
	return true


func remove_coins(amount: int) -> bool:
	if coins < amount:
		return false
	coins -= amount
	return true
