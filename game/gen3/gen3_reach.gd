class_name Gen3Reach
extends RefCounted # Which of a map's own cells can be walked to from one of them, ledges and shores included.


static func from(grid: Gen3MapGrid, data: GameData, start: Vector2i, elevation: int, swims: bool) -> PackedByteArray: # One byte a cell of the layout, row by row.
	var size := Vector2i(grid.layout_width, grid.layout_height)
	var out := PackedByteArray()
	out.resize(size.x * size.y)
	if not Rect2i(Vector2i.ZERO, size).has_point(start):
		return out
	var water: PackedByteArray = _surfable(grid, data)
	var queue := PackedInt32Array([start.x + start.y * size.x])
	var levels := PackedByteArray([elevation])
	out[queue[0]] = 1
	var at: int = 0
	while at < queue.size():
		var index: int = queue[at]
		var level: int = levels[at]
		at += 1
		for direction: int in range(1, 5):
			var next: int = _next(grid, water, Vector2i(index % size.x, index / size.x), level, direction, swims)
			if next < 0 or out[next] != 0:
				continue
			var stood: int = grid.elevation_at(next % size.x + Gen3MapGrid.MAP_OFFSET, next / size.x + Gen3MapGrid.MAP_OFFSET)
			out[next] = 1
			queue.append(next)
			levels.append(level if stood == Gen3ObjectEvents.ELEVATION_MULTI_LEVEL else stood)
	return out


static func _surfable(grid: Gen3MapGrid, data: GameData) -> PackedByteArray: # By behavior.
	var out := PackedByteArray()
	out.resize(256)
	for behavior: int in 256:
		out[behavior] = int(data.world_surfable(behavior))
	return out


static func _next(grid: Gen3MapGrid, water: PackedByteArray, cell: Vector2i, level: int, direction: int, swims: bool) -> int: # The cell a step from [param cell] ends on, or -1.
	var way: Vector2i = Gen3FieldCamera.DIRECTIONS[direction]
	var to: Vector2i = cell + way
	if Gen3PlayerAvatar.ledge_direction(grid.behavior_at(to.x + Gen3MapGrid.MAP_OFFSET, to.y + Gen3MapGrid.MAP_OFFSET), direction) != 0:
		to += way
		level = 0
	if to.x < 0 or to.y < 0 or to.x >= grid.layout_width or to.y >= grid.layout_height:
		return -1
	var x: int = to.x + Gen3MapGrid.MAP_OFFSET
	var y: int = to.y + Gen3MapGrid.MAP_OFFSET
	if grid.collision_at(x, y) != 0:
		return -1
	var wet: bool = water[grid.behavior_at(x, y) & 0xFF] != 0
	var from_wet: bool = water[grid.behavior_at(cell.x + Gen3MapGrid.MAP_OFFSET, cell.y + Gen3MapGrid.MAP_OFFSET) & 0xFF] != 0
	if wet and not swims:
		return -1
	var stood: int = grid.elevation_at(x, y)
	if wet == from_wet and level != 0 and stood != 0 and stood != Gen3ObjectEvents.ELEVATION_MULTI_LEVEL and stood != level:
		return -1
	return to.x + to.y * grid.layout_width
