class_name Gen5Forest
extends RefCounted
## The Entree Forest (`symbol_map.c`, `symbol_save.c`): the Pokémon that came to it and the clearings it has grown to. They came
## from the Dream World, so that it stays empty but for a journey that brings some along: `state.extra.entree` is
## `{mons: {slot: [species, form, sex, move, way of moving]}, depth: 0 to 6, clearing: 0 or 1, area: where the player is}`.

enum Kind { KEPT_LARGE, KEPT, FREE_LARGE, FREE }

const NONE: int = -1
const DEEPEST: int = 1 ## Of the clearings, numbered from 1: the Deepest Clearing, straight ahead of all others,
const FIRST: int = 5 ## and the one the player comes to.
const WIDTH: int = 3
const ENDS: Array[int] = [10, 20, 50, 470] ## Of the slots of each [enum Kind].
const ACROSS: Dictionary[Kind, Kind] = {
	Kind.KEPT_LARGE: Kind.FREE_LARGE, Kind.KEPT: Kind.FREE, Kind.FREE_LARGE: Kind.KEPT_LARGE, Kind.FREE: Kind.KEPT,
}
const SMALL_AREA: int = 10 ## Slots of each clearing of the row before the deepest one,
const AREA: int = 20 ## and of all others.
const GROWS: int = 60 ## Slots that make it a row deeper, from the third on.
const MOST_DEPTH: int = 6
const EDGES: Array[Array] = [[1, 7, 2, 4], [1, 8, 3, 6]] ## Maps of the left and the right column: no way on, one back, one ahead, both.

var record: Dictionary


func _init(state: Gen4State) -> void:
	record = state.extra.get_or_add("entree", {"mons": {}, "depth": 0, "clearing": 0, "area": FIRST})


func map() -> Array[int]: ## Three to a row, 0 where nothing grows.
	var out: Array[int] = [0, DEEPEST, 0]
	if int(record.clearing) > 0:
		out.append_array([3, 2, 4])
	for row: int in range(int(record.depth) + 2, 0, -1):
		out.append_array([row * 3 + 3, row * 3 + 2, row * 3 + 4])
	return out


func area() -> int:
	return int(record.area)


func beside(way: Gen4Object.Way) -> int: ## The clearing on that side.
	var step: Vector2i = Gen4Object.STEPS[way]
	return map()[map().find(area()) + step.x + step.y * WIDTH]


func looks(number: int) -> int: ## Which of the nine maps a clearing has, by the ways that leave it.
	var at: int = map().find(number)
	var column: int = at % WIDTH
	if number == FIRST:
		return 0
	if number == DEEPEST or at < 0:
		return 1
	if column == 1:
		return 5
	var ways: int = int(map()[at - WIDTH] != 0) + 2 * int(at + WIDTH < map().size())
	return EDGES[column / 2][ways]


func slots() -> Array[int]: ## Of the clearing where the player is, in the order of the places.
	var out: Array[int] = []
	if area() == DEEPEST:
		out.assign(range(AREA))
	elif area() < FIRST:
		var from: int = ENDS[Kind.KEPT] + (area() - DEEPEST - 1) * SMALL_AREA
		out.assign(range(from, from + SMALL_AREA))
	else:
		var from: int = ENDS[Kind.FREE_LARGE] + (area() - FIRST) * AREA
		out.assign(range(from, from + AREA))
	return out


func mon(slot: int) -> Array: ## Empty for nobody.
	return record.mons.get(str(slot), [])


func remove(slot: int) -> void: ## Those after it move up.
	var last: int = ENDS[_kind(slot)] - 1
	for at: int in range(slot, last):
		_put(at, mon(at + 1))
	_put(last, [])


func move_across(slot: int) -> bool: ## Into the Deepest Clearing or out of it, if there is room.
	var kind: Kind = ACROSS[_kind(slot)]
	var free: int = _free(kind)
	if free == NONE:
		return false
	_put(free, mon(slot))
	if kind == Kind.FREE:
		grow(free)
	remove(slot)
	return true


func add(species: int, form: int, sex: int, move: int, way: int, large: bool) -> void: ## The first who came gives way.
	var kind: Kind = Kind.FREE_LARGE if large else Kind.FREE
	if _free(kind) == NONE:
		remove(ENDS[kind - 1])
	var slot: int = _free(kind)
	_put(slot, [species, form, sex, move, way])
	if large:
		record.clearing = 1
	else:
		grow(slot)


func grow(slot: int) -> void:
	var rows: int = (slot - ENDS[Kind.FREE_LARGE]) / GROWS - 1
	if rows >= 1:
		record.depth = mini(rows, MOST_DEPTH)


func _free(kind: Kind) -> int:
	for slot: int in range(ENDS[kind - 1] if kind > 0 else 0, ENDS[kind]):
		if mon(slot).is_empty():
			return slot
	return NONE


func _put(slot: int, who: Array) -> void:
	if who.is_empty():
		record.mons.erase(str(slot))
	else:
		record.mons[str(slot)] = who


static func _kind(slot: int) -> Kind:
	return ENDS.find_custom(func(end: int) -> bool: return slot < end) as Kind
