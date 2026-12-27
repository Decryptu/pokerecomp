class_name Gen5FieldGround
extends Gen4FieldGround
## The ground of the zone being walked. A place may have several layers, one above the other: of what lies there, the
## nearest to the height one asks from counts. Heights are the cartridge's 20.12 numbers, 16 units a tile.

const TYPE_ROW: int = 72
const EXACT: int = 0xFFF000 ## No layer further away than this is found.

var side: int = SIDE ## Squares of a block.
var rails: Gen5Rails = null ## Those of the zone, for whoever walks on them.
var slabs: Array[Dictionary] = [] ## `{on, area, height, square}`: ground that a mechanism puts there (`HeightEx`), in tiles and 20.12.
var _types: PackedByteArray
var _terrain: Gen5Terrain


func _init(archives: Gen4Files, layout: Gen4Matrix) -> void:
	super(archives, layout, null)
	everywhere = true
	if archives != null:
		_types = Gen5Tables.of(archives, &"map_types")
		_terrain = Gen5Terrain.new(archives)


func enter(layout: Gen4Matrix, type: int) -> void: ## `FieldG3DMapper_Setup`, for a zone of that map type.
	matrix = layout
	side = _types.decode_u32(type * TYPE_ROW) >> 16
	_blocks.clear()
	slabs.clear()


func forget(block_x: int, block_z: int) -> void: ## Its land has been changed.
	_blocks.erase(matrix.cell(block_x, block_z))


func loaded(x: int, z: int) -> bool:
	return matrix == null or matrix.land(floori(float(x) / side), floori(float(z) / side)) >= 0


func _block(block_x: int, block_z: int) -> Array:
	var member: int = matrix.land(block_x, block_z)
	if member < 0:
		return []
	var cell: int = matrix.cell(block_x, block_z)
	if not _blocks.has(cell):
		if _blocks.size() >= KEPT:
			_blocks.erase(_blocks.keys()[0])
		_blocks[cell] = [Gen5Land.parse(_files.member(&"land_data", member))]
	return _blocks[cell]


func feel(at: Vector3i) -> Vector2i: ## `FieldG3DMapper_GetTerrain`: the height and the square there, [constant NO_HEIGHT] for no ground.
	if matrix == null:
		return Vector2i(at.y, 0)
	var best := Vector2i(NO_HEIGHT, Gen5FieldTiles.NOWHERE)
	var nearest: int = EXACT
	for layer: Vector2i in layers(at.x, at.z):
		var away: int = absi(layer.x - at.y)
		if best.x == NO_HEIGHT or away < nearest and Gen5FieldTiles.kind(layer.y) != Gen5FieldTiles.NONE:
			best = layer
			nearest = away if Gen5FieldTiles.kind(layer.y) != Gen5FieldTiles.NONE else EXACT
	return best


func layers(x: int, z: int) -> Array[Vector2i]: ## Every ground at a place, whatever its height.
	var out: Array[Vector2i] = []
	var span: int = side * TILE
	var held: Array = _block(x / span, z / span) if x >= 0 and z >= 0 else []
	if not held.is_empty():
		var here: Gen5Land = held[0]
		for ground: PackedByteArray in here.grounds:
			out.append(_terrain.sample(ground, here.own_planes, x % span, z % span, side))
	for slab: Dictionary in slabs:
		if slab.on and (slab.area as Rect2i).has_point(Vector2i(x >> 16, z >> 16)):
			out.append(Vector2i(slab.height, slab.square))
	return out


func square(tile: Vector3i) -> int: ## What a square is, seen from its height in whole tiles.
	return feel(Vector3i(centre(tile.x), tile.y * TILE, centre(tile.z))).y


func behaviour(x: int, z: int) -> int:
	return feel(Vector3i(centre(x), 0, centre(z))).y


func blocked(x: int, z: int) -> bool:
	return Gen5FieldTiles.shut(behaviour(x, z))


func height(y: int, x: int, z: int) -> int:
	return feel(Vector3i(x, y, z)).x


## Whether the ground keeps somebody [param size] squares large at [param from], in 20.12, from a step that way
## (`ActorRouteCollCheckCore`), as the bits of [method Gen4Object.collision].
func stops(from: Vector3i, way: int, size: Vector2i = Vector2i.ONE) -> int:
	var step: Vector2i = Gen4Object.STEPS[way] * TILE
	var to := Vector3i(centre(from.x >> 16) + step.x, from.y, centre(from.z >> 16) + step.y)
	var there: Vector2i = feel(to)
	var bits: int = 0
	for row: int in size.y:
		for column: int in size.x:
			if Gen5FieldTiles.shut(feel(to + Vector3i(column, 0, -row) * TILE).y if row + column > 0 else there.y):
				bits = Gen4Object.WALL
	if Gen5FieldTiles.walled(feel(from).y, there.y, way):
		bits |= Gen4Object.WALL
	return bits | Gen4Object.STEEP if there.x == NO_HEIGHT or absi(from.y - there.x) >= STEP_LIMIT else bits


func walkable(from: Vector3i, way: int) -> bool: ## The same between squares, heights in whole tiles.
	return stops(Vector3i(centre(from.x), from.y * TILE, centre(from.z)), way) == 0
