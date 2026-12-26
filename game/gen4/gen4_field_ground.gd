class_name Gen4FieldGround
extends RefCounted
## The ground of the map being walked (`overlay005/land_data.c`, `terrain_collision_manager.c`,
## `dynamic_terrain_height.c`): the four blocks around the tracked point, their squares and heights.
## Positions are the cartridge's 20.12 numbers, 16 units a tile, from the matrix's corner.

const TILE: int = 0x10000
const SIDE: int = Gen4Matrix.BLOCK
const NO_HEIGHT: int = Gen4Heights.NONE
const STEP_LIMIT: int = 20 * 0x1000 ## A rise that stops whoever walks.
const KEPT: int = 9
const BLOCKED: int = 1
const TOO_STEEP: int = 2

var matrix: Gen4Matrix
var tiles: Gen4FieldTiles
var plates: Dictionary[int, PackedInt32Array] = {} ## Moving ground: number to `[x, z, width, length, height]`, in tiles and 20.12.
var on_plate: bool = false ## The last [method height] came from [member plates].
var indoors: bool = false ## HeartGold keeps the props of rooms apart.
var puzzle: Gen4FieldPuzzle ## What moves on this map, null for most.
var bottom: int = 0 ## How high a walk finds the ground where nothing says it.
var everywhere: bool = false ## Every block counts as loaded, as in the maps whose ground is drawn otherwise.
var _files: Gen4Files
var _blocks: Dictionary[int, Array] = {} ## Matrix cell to `[Gen4Land, Gen4Heights]`.
var _corner := Vector2i.ZERO ## The first of the four loaded blocks.


func _init(files: Gen4Files, layout: Gen4Matrix, behaviours: Gen4FieldTiles) -> void:
	_files = files
	matrix = layout
	tiles = behaviours


func track(x: int, z: int) -> void: ## The square the loaded blocks are chosen around.
	_corner = Vector2i((x - SIDE / 2) >> 5, (z - SIDE / 2) >> 5)


func loaded(x: int, z: int) -> bool:
	var block := Vector2i(x >> 5, z >> 5)
	var near: Vector2i = block - _corner
	return matrix.land(block.x, block.y) >= 0 and (everywhere or near.x >= 0 and near.y >= 0 and near.x < 2 and near.y < 2)


func drawn() -> Gen4Matrix: ## The land that is shown around whoever the camera follows.
	return matrix


func land(block_x: int, block_z: int) -> Gen4Land: ## Null where the matrix is empty.
	var held: Array = _block(block_x, block_z)
	return null if held.is_empty() else held[0]


func _block(block_x: int, block_z: int) -> Array:
	var member: int = matrix.land(block_x, block_z)
	if member < 0:
		return []
	var cell: int = matrix.cell(block_x, block_z)
	if not _blocks.has(cell):
		if _blocks.size() >= KEPT:
			_blocks.erase(_blocks.keys()[0])
		var parsed: Gen4Land = Gen4Land.parse(_files.member(&"land_data", member))
		_blocks[cell] = [parsed, Gen4Heights.parse(parsed.plates)]
	return _blocks[cell]


func behaviour(x: int, z: int) -> int: ## `TerrainCollisionManager_GetTileBehavior`
	return land(x >> 5, z >> 5).behaviour(x & 31, z & 31) if loaded(x, z) else Gen4FieldTiles.NONE


func blocked(x: int, z: int) -> bool: ## `TerrainCollisionManager_CheckCollision`
	return loaded(x, z) and land(x >> 5, z >> 5).blocked(x & 31, z & 31)


func step_sound(x: int, z: int) -> int: ## HeartGold's number for what the square sounds like.
	return land(x >> 5, z >> 5).attributes[(z & 31) * SIDE + (x & 31)] >> 8 & 0x7F if loaded(x, z) else 0


## The ground under a point reached from the height [param y], or [constant NO_HEIGHT].
func height(y: int, x: int, z: int) -> int:
	on_plate = false
	var tile := Vector2i(x >> 16, z >> 16)
	var ground: int = NO_HEIGHT
	if loaded(tile.x, tile.y):
		var plates_here: Gen4Heights = _block(tile.x >> 5, tile.y >> 5)[1]
		ground = plates_here.height((x & 0x1FFFFF) - 0x100000, (z & 0x1FFFFF) - 0x100000, y)
	var moving: int = plate_height(tile.x, tile.y)
	if moving == NO_HEIGHT or ground != NO_HEIGHT and (moving <= ground or absi(ground - y) <= absi(moving - y)):
		return ground
	on_plate = true
	return moving


func plate_height(x: int, z: int) -> int:
	for plate: PackedInt32Array in plates.values():
		if x >= plate[0] and z >= plate[1] and x < plate[0] + plate[2] and z < plate[1] + plate[3]:
			return plate[4]
	return NO_HEIGHT


func set_plate(number: int, area: Rect2i, at: int) -> void:
	plates[number] = PackedInt32Array([area.position.x, area.position.y, area.size.x, area.size.y, at])


## What stops a walk from the height [param y] onto a square: [constant BLOCKED], and [constant TOO_STEEP]
## with it where the ground is what does.
func collision(y: int, x: int, z: int, for_player: bool = false) -> int:
	var there: int = height(y, centre(x), centre(z))
	if absi((bottom if there == NO_HEIGHT else there) - y) >= STEP_LIMIT:
		return BLOCKED | TOO_STEEP
	if for_player and puzzle != null: # `TerrainCollisionManager_WillPlayerCollide`
		var told: int = puzzle.stops(x, z, y)
		if told != Gen4FieldPuzzle.UNSAID:
			return BLOCKED if told == Gen4FieldPuzzle.SHUT else 0
	return BLOCKED if blocked(x, z) or on_plate and behaviour(x, z) == Gen4FieldTiles.PLATE_WALL else 0


static func centre(tile: int) -> int:
	return tile * TILE + TILE / 2


## The first loaded prop of one of [param models] inside [param area], as `{model, block, index, at}`.
func prop(models: PackedInt32Array, area: Rect2i) -> Dictionary: ## `FieldSystem_FindCollidingLoadedMapPropByModelIDs`
	for row: Dictionary in props_in(area):
		if models.has(int(row.model)):
			return row
	return {}


func props_in(area: Rect2i) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var bounds := Rect2(Vector2(area.position) * 16.0, Vector2(area.size) * 16.0)
	for corner: int in 4:
		var block := Vector2i(_corner.x + corner % 2, _corner.y + corner / 2)
		var here: Gen4Land = land(block.x, block.y)
		if here == null:
			continue
		for index: int in here.props.size():
			var row: Dictionary = here.props[index]
			var at := Vector2(row.position.x + block.x * 512.0 + 256.0, row.position.z + block.y * 512.0 + 256.0)
			if at.x >= bounds.position.x and at.y >= bounds.position.y and at.x <= bounds.end.x and at.y <= bounds.end.y:
				out.append({"model": int(row.model), "block": block, "index": index, "at": Vector3(at.x, row.position.y, at.y)})
	return out
