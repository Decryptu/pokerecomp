class_name Gen3PyramidBag
extends RefCounted # item.c's Battle Bag, which stands for the player's own in Emerald's Battle Pyramid: ten places to a level mode.

const PAGE: StringName = &"pyramid" # [Gen3BagScreen]'s, and its only pocket.
const POCKET: StringName = &"battle"
const FLAG_STORING: int = 0x4004 # `FLAG_STORING_ITEMS_IN_PYRAMID_BAG`, while the lobby puts away what the party holds.
const PLACES: int = 10
const STACK: int = 99
const FIRST_ITEMS: Array[int] = [21, 34] # A HYPER POTION and an ETHER.


static func in_use(events: Gen3EventData) -> bool:
	return events.hall in [&"pyramid", &"pyramid_top"] or events.flag_get(FLAG_STORING)


static func slots(events: Gen3EventData) -> Array: # Ten `[item, count]`, holes included, and the save's own.
	var bags: Dictionary = events.frontier.get_or_add("bags", {})
	var level: int = int(events.frontier.get("level_mode", 0)) # A number, as [method Gen3Mon.integers] brings a saved key back.
	var out: Array = bags.get_or_add(level, [])
	while out.size() < PLACES:
		out.append([0, 0])
	return out


static func fill(events: Gen3EventData) -> void: # `InitPyramidBagItems`.
	slots(events).assign(range(PLACES).map(func(_place: int) -> Array: return [0, 0]))
	for item: int in FIRST_ITEMS:
		add(events, item, 1)


static func _stacks(events: Gen3EventData, item: int) -> Array:
	return slots(events).filter(func(slot: Array) -> bool: return int(slot[0]) == item)


static func has(events: Gen3EventData, item: int, count: int) -> bool:
	return _stacks(events, item).reduce(func(sum: int, slot: Array) -> int: return sum + int(slot[1]), 0) >= count


static func has_space(events: Gen3EventData, item: int, count: int) -> bool:
	return (_stacks(events, item) + _stacks(events, 0)).reduce(func(sum: int, slot: Array) -> int: return sum + STACK - int(slot[1]), 0) >= count


static func add(events: Gen3EventData, item: int, count: int) -> bool: # On what is there already, then in the holes.
	if not has_space(events, item, count):
		return false
	for slot: Array in _stacks(events, item) + _stacks(events, 0):
		var put: int = mini(count, STACK - int(slot[1]))
		count -= put
		if put > 0:
			slot.assign([item, int(slot[1]) + put])
	return true


static func remove(events: Gen3EventData, item: int, count: int, place: int) -> bool: # From [param place], the bag's cursor, when all of it is there.
	if not has(events, item, count):
		return false
	var from: Array = _stacks(events, item)
	var under: Array = slots(events)[place] if place in range(PLACES) else [0, 0]
	if int(under[0]) == item and int(under[1]) >= count:
		from = [under]
	for slot: Array in from:
		var taken: int = mini(count, int(slot[1]))
		count -= taken
		slot.assign([item, int(slot[1]) - taken] if taken < int(slot[1]) else [0, 0])
	return true


static func contents(events: Gen3EventData) -> Array[Vector2i]: # `TryCompactItems`: the stacks as the open bag lists them, without holes.
	var filled: Array[Vector2i] = []
	for slot: Array in slots(events):
		if int(slot[1]) > 0:
			filled.append(Vector2i(int(slot[0]), int(slot[1])))
	keep(events, filled)
	return filled


static func keep(events: Gen3EventData, filled: Array[Vector2i]) -> void:
	slots(events).assign(range(PLACES).map(func(place: int) -> Array: return [filled[place].x, filled[place].y] if place < filled.size() and filled[place].y > 0 else [0, 0]))
