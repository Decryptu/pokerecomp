class_name Gen3Feebas
extends RefCounted # `wild_encounter.c`'s `CheckFeebas`: six of Route 119's fishing spots, drawn from the number Dewford's trend holds.

const SLOT: Dictionary = {"species": Gen3DexArea.FEEBAS, "min_level": 20, "max_level": 25}
const SPOTS: int = 6
const COUNTED: int = 447 # `NUM_FISHING_SPOTS`.
const OUT_OF_REACH: int = 3 # The first of them, at the top of the map, are never drawn.
const SECTIONS: Array = [[0, 45, 0], [46, 91, 131], [92, 139, 298]] # The rows of each third of the map, and the spots before it.


static func bites(data: GameData, events: Gen3EventData, grid: Gen3MapGrid, cell: Vector2i) -> bool: # [param cell] is the water fished in, margin included.
	if events.random.next() % 100 > 49:
		return false
	return spot_of(data, grid, cell - Vector2i.ONE * Gen3MapGrid.MAP_OFFSET) in spots(int(Gen3DewfordTrend.new(data, events).rows[0].get("rand", 0)))


static func spots(trend: int) -> Array[int]:
	var out: Array[int] = []
	var rng: int = trend
	while out.size() < SPOTS:
		rng = (rng * 1103515245 + 12345) & 0xFFFFFFFF
		var drawn: int = (rng >> 16) % COUNTED
		if drawn == 0:
			drawn = COUNTED
		if drawn > OUT_OF_REACH:
			out.append(drawn)
	return out


static func spot_of(data: GameData, grid: Gen3MapGrid, cell: Vector2i) -> int: # `GetFeebasFishingSpotId`: the spots are numbered from left to right and top to bottom.
	var section: Array = SECTIONS[0]
	for row: Array in SECTIONS:
		if cell.y >= int(row[0]) and cell.y <= int(row[1]):
			section = row
	var spot: int = section[2]
	for y: int in range(int(section[0]), int(section[1]) + 1):
		for x: int in grid.layout_width:
			var behavior: int = grid.behavior_at(x + Gen3MapGrid.MAP_OFFSET, y + Gen3MapGrid.MAP_OFFSET) & 0xFF
			if behavior == Gen3FieldInput.WATERFALL_BEHAVIOR or not data.world_surfable(behavior):
				continue
			spot += 1
			if cell == Vector2i(x, y):
				return spot
	return spot + 1
