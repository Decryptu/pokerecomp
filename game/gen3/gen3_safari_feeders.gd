class_name Gen3SafariFeeders
extends RefCounted # `safari_zone.c`'s `sPokeblockFeeders`: the blocks that lie in the Safari Zone's feeders, which no save keeps.

const COUNT: int = 10
const STEPS: int = 100
const REACH: int = 5

var rows: Array[Dictionary] = [] # `map` (its number in the group), `cell`, `steps` left and `block`; empty for a free entry.


func _init() -> void:
	clear()


func clear() -> void:
	rows.clear()
	for index: int in COUNT:
		rows.append({})


func step() -> void: # `DecrementFeederStepCounters`.
	for index: int in COUNT:
		if not rows[index].is_empty():
			rows[index]["steps"] -= 1
			if rows[index]["steps"] == 0:
				rows[index] = {}


func activate(map: int, cell: Vector2i, block: Array) -> void: # `SafariZoneActivatePokeblockFeeder`; an eleventh block is lost.
	var free: int = rows.find({})
	if free >= 0:
		rows[free] = {"map": map, "cell": cell, "steps": STEPS, "block": block.duplicate()}


func in_front(map: int, cell: Vector2i) -> int: # `GetPokeblockFeederInFront`, -1 for an empty feeder at [param cell].
	for index: int in COUNT:
		if not rows[index].is_empty() and rows[index]["map"] == map and rows[index]["cell"] == cell:
			return index
	return -1


func within_reach(map: int, cell: Vector2i) -> int: # `GetPokeblockFeederWithinRange`, which measures each feeder from what the last one left of [param cell].
	var left: Vector2i = cell
	for index: int in COUNT:
		if not rows[index].is_empty() and rows[index]["map"] == map:
			left = (left - (rows[index]["cell"] as Vector2i)).abs()
			if left.x + left.y <= REACH:
				return index
	return -1


func block(index: int) -> Array:
	return rows[index]["block"]
