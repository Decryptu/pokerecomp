class_name Gen4FieldLands
extends RefCounted
## What the story and the calendar make of the great map's blocks and of a map's weather (`map_matrix.c`,
## `field_system_rtc_weather.c`): Platinum's two hidden paths, and in Johto the Lake of Rage, Mahogany's tree and Mt. Silver.

const SPRING_LAND: int = 176 ## The land of blocks that a gift or the story uncovers.
const SEABREAK_LANDS: Dictionary[Vector2i, int] = {Vector2i(28, 15): 119, Vector2i(27, 16): 120, Vector2i(28, 16): 121, Vector2i(27, 17): 122}
const SPRING_BLOCKS: Array[Vector2i] = [Vector2i(23, 21), Vector2i(24, 21), Vector2i(23, 22), Vector2i(24, 22)]
const LAKE: int = 88
const LAKE_MAPS: Array[int] = [LAKE, 45] ## Route 43 too.
const LAKE_BLOCKS := Rect2i(15, 1, 3, 2)
const HIGH_WATER: int = 89 ## The first of the lake's six lands, row by row.
const LOW_WATER: int = 95
const WEDNESDAY: int = 3
const TREE := Vector2i(16, 5)
const NO_TREE_LAND: int = 86
const SUMMIT: int = 465 ## Of Mt. Silver.
const DIAMOND_DUST: int = 8
const DIAMOND_DUST_DATES: Array[Vector2i] = [Vector2i(1, 1), Vector2i(1, 31), Vector2i(2, 1), Vector2i(2, 29), Vector2i(3, 15), Vector2i(10, 10), Vector2i(12, 3), Vector2i(12, 31)]


static func lay(state: Gen4State, johto: bool, layout: Gen4Matrix) -> void: ## Matrix 0 as the game stands.
	if johto:
		_lay_johto(state, layout)
		return
	if Gen4FieldFlags.place_revealed(state, Gen4FieldFlags.SEABREAK_PATH):
		for block: Vector2i in SEABREAK_LANDS:
			_set_land(layout, block, SEABREAK_LANDS[block])
	if not Gen4FieldFlags.place_revealed(state, Gen4FieldFlags.SPRING_PATH):
		for block: Vector2i in SPRING_BLOCKS:
			_set_land(layout, block, SPRING_LAND)
			layout.altitudes[layout.cell(block.x, block.y)] = 2


static func _lay_johto(state: Gen4State, layout: Gen4Matrix) -> void:
	if Gen4FieldFlags.place_revealed(state, Gen4FieldFlags.NO_TREE):
		_set_land(layout, TREE, NO_TREE_LAND)
	var first: int = LOW_WATER if Gen4FieldFlags.place_revealed(state, Gen4FieldFlags.LOW_LAKE) else HIGH_WATER
	for index: int in LAKE_BLOCKS.get_area():
		_set_land(layout, LAKE_BLOCKS.position + Vector2i(index % LAKE_BLOCKS.size.x, index / LAKE_BLOCKS.size.x), first + index)


static func _set_land(layout: Gen4Matrix, block: Vector2i, land: int) -> void:
	var at: int = layout.cell(block.x, block.y)
	if at >= 0:
		layout.lands[at] = land


## `ShouldUseAlternateLakeOfRage`: by a warp onto Route 43 or to the lake the water is low on a Wednesday, once Team
## Rocket is gone from Mahogany. On foot it stays as it was.
static func fill_lake(state: Gen4State, map: int, weekday: int) -> void:
	var low: bool = map in LAKE_MAPS and weekday == WEDNESDAY and state.flag(Gen4FieldFlags.HIDEOUT_CLEARED)
	Gen4FieldFlags.reveal_place(state, Gen4FieldFlags.LOW_LAKE, low)


static func weather(state: Gen4State, map: int, usual: int, month: int, day: int) -> int: ## Of a map of Johto or Kanto.
	if map == LAKE and Gen4FieldFlags.place_revealed(state, Gen4FieldFlags.LOW_LAKE):
		return 0
	return DIAMOND_DUST if map == SUMMIT and Vector2i(month, day) in DIAMOND_DUST_DATES else usual
