class_name Gen4WorldGround
extends RefCounted
## The ground of every Generation 4 map at once, for the world catalog and its reachability: which squares of a
## matrix a player can stand on, with what, and the regions its blocks fall into. Whatever is read is kept, and is
## only read once [method _init] is done, so that worker threads can share it.

const SIDE: int = Gen4Matrix.BLOCK
const SQUARES: int = SIDE * SIDE
const BIKE: int = 0x10000 | 450 ## A bike opens ground as a field move does: past every move's number.
const WALL: int = 0xFF
const APART: int = 0x80 ## A square joined to others only after a look at its height, its sides and its needs.
const NEEDS: Array[int] = [ ## By a square's kind; the first is ordinary ground.
	0, Gen4FieldMoves.Id.SURF, Gen4FieldMoves.Id.WATERFALL, Gen4FieldMoves.Id.WHIRLPOOL, Gen4FieldMoves.Id.ROCK_CLIMB, BIKE, Gen4FieldMoves.Id.CUT,
	Gen4FieldMoves.Id.ROCK_SMASH, Gen4FieldMoves.Id.STRENGTH,
]
const PLAIN: int = 0
const WATER: int = 1
const FALL: int = 2
const CLIFF: int = 4
const RIDDEN: int = 5
const COUNTER: int = 0x80
const LEAPS: Array[int] = [1, 3] ## Where a bike lands off a ramp, slow and fast.

var _family: StringName
var _maps: Dictionary[int, Dictionary]
var _tiles: Gen4FieldTiles
var _matrices: Dictionary[int, Gen4Matrix] = {}
var _blocks: Dictionary[int, PackedInt32Array] = {} ## Map to `block x, block z, land` of each of its blocks.
var _lands: Dictionary[int, Array] = {} ## `land_data` member to `[behaviours, kinds, heights, layers]`.


func _init(files: Gen4Files, family: StringName, maps: Dictionary[int, Dictionary]) -> void:
	_family = family
	_maps = maps
	_begin(files)
	for number: int in maps:
		_place(files, number, int(maps[number]["header"]["matrix"]))
	var numbers: Array[int] = _lands.keys()
	share_out(func(index: int) -> void: _lands[numbers[index]].append_array(_survey(files, numbers[index])), numbers.size())


## Runs [param task] for each index on the worker threads, the first alone: `OPCODE_OPERATOR` publishes an operator's
## signature before its function on its first run, so threads that meet a fresh `match` together can call null.
static func share_out(task: Callable, count: int) -> void:
	if count == 0:
		return
	task.call(0)
	if count > 1:
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(index: int) -> void: task.call(index + 1), count - 1, -1, true))


func _begin(files: Gen4Files) -> void:
	_tiles = Gen4FieldTiles.new(_family, files.member(&"table/tile_flags"))


func _matrix(files: Gen4Files, _number: int, member: int) -> Gen4Matrix:
	return Gen4Matrix.parse(files.member(&"map_matrix", member))


func events(files: Gen4Files, number: int) -> Gen4Events: ## What stands on a map, and the scripts it starts by itself.
	var header: Dictionary = _maps[number]["header"]
	return Gen4Events.parse(files.member(&"zone_event", header["events"]), files.member(&"scr_seq", header["init_scripts"]))


func _place(files: Gen4Files, number: int, member: int) -> void:
	if not _matrices.has(member):
		_matrices[member] = _matrix(files, number, member)
	var matrix: Gen4Matrix = _matrices[member]
	var blocks := PackedInt32Array()
	for at: int in matrix.lands.size():
		if matrix.lands[at] != Gen4Matrix.NO_LAND and (matrix.headers.is_empty() or matrix.headers[at] == number):
			blocks.append_array([at % matrix.width, at / matrix.width, matrix.lands[at]])
			_lands[matrix.lands[at]] = []
	_blocks[number] = blocks


func _survey(files: Gen4Files, member: int) -> Array: ## A land's row of [member _lands].
	var land: Gen4Land = Gen4Land.parse(files.member(&"land_data", member))
	var heights: Array = Gen4Heights.parse(land.plates).squares(SIDE, Gen4FieldGround.STEP_LIMIT)
	var behaviours := PackedByteArray()
	var kinds := PackedByteArray()
	behaviours.resize(SQUARES)
	kinds.resize(SQUARES)
	kinds.fill(WALL)
	var known: Dictionary[int, int] = {}
	for at: int in land.attributes.size():
		var attribute: int = land.attributes[at]
		behaviours[at] = attribute & 0xFF
		if not known.has(attribute):
			known[attribute] = _kind(attribute & 0xFF, attribute & Gen4Land.COLLISION != 0)
		kinds[at] = known[attribute]
	for at: int in heights[1]:
		if kinds[at] != WALL:
			kinds[at] |= APART
	return [behaviours, kinds, heights[0], heights[1]]


func _kind(tile: int, blocked: bool) -> int:
	match tile:
		Gen4FieldTiles.WATERFALL: return FALL | APART
		Gen4FieldTiles.WHIRLPOOL: return NEEDS.find(Gen4FieldMoves.Id.WHIRLPOOL) | APART
		Gen4FieldTiles.ROCK_CLIMB_NORTH_SOUTH, Gen4FieldTiles.ROCK_CLIMB_EAST_WEST: return CLIFF | APART
		Gen4FieldTiles.RAMP_EAST, Gen4FieldTiles.RAMP_WEST: return RIDDEN | APART
	if blocked:
		return WALL
	if Gen4FieldTiles.bike_slope(tile):
		return RIDDEN
	if Gen4FieldTiles.WALLS.any(func(side: Array) -> bool: return side.has(tile)):
		return PLAIN | APART
	return WATER if _tiles.surfable(tile) and not _tiles.bridge_over_water(tile) else PLAIN


func blocks_of(map: int) -> PackedInt32Array:
	return _blocks.get(map, PackedInt32Array())


func matrix_of(map: int) -> int:
	return int(_maps[map]["header"]["matrix"])


func shares_matrix(map: int) -> bool: ## With maps one walks to and from over its borders.
	return not (_matrices[matrix_of(map)] as Gen4Matrix).headers.is_empty()


## The behaviour of a map's square, or [constant Gen4FieldTiles.NONE] off its land.
func behaviour(map: int, cell: Vector2i) -> int:
	var land: Array = _land_at(map, cell)
	return land[0][(cell.y & 31) * SIDE + (cell.x & 31)] if not land.is_empty() else Gen4FieldTiles.NONE


func bare(map: int, cell: Vector2i) -> bool: ## Whether the ground itself leaves a square open.
	var land: Array = _land_at(map, cell)
	return not land.is_empty() and land[1][(cell.y & 31) * SIDE + (cell.x & 31)] != WALL


func leads_out(map: int, cell: Vector2i) -> bool: ## Whether a warp on such a square is taken.
	var tile: int = behaviour(map, cell)
	return tile in [Gen4FieldTiles.DOOR, Gen4FieldTiles.ESCALATOR, Gen4FieldTiles.ESCALATOR_FLIP, Gen4FieldTiles.WARP_PANEL] or Gen4FieldTiles.warp_side(tile) >= 0 \
			or _family == &"heartgold" and tile >= Gen4FieldTiles.LADDER_NORTH and tile <= Gen4FieldTiles.LADDER_DOWN


func _land_at(map: int, cell: Vector2i) -> Array:
	var matrix: Gen4Matrix = _matrices[matrix_of(map)]
	return _lands.get(matrix.land(cell.x >> 5, cell.y >> 5), [])


## A block's regions, [param shut] being squares nothing may cross and [param asked] squares to the move that clears
## them: `{of: each square's region or -1, layers: squares to height and region by turns, heights, needs: a kind by
## region, ways: regions side by side by turns, leaps: squares, their way and their length by turns}`.
func regions(land: int, shut: Array, asked: Dictionary) -> Dictionary:
	var ground: Array = _lands[land]
	var kinds: PackedByteArray = (ground[1] as PackedByteArray).duplicate() # Maps share their lands, and threads this.
	for at: int in asked:
		kinds[at] = NEEDS.find(asked[at]) | APART
	for at: int in shut:
		kinds[at] = WALL
	var drawn := Gen4WorldRegions.new(ground[0], kinds, ground[2], ground[3], _family == &"platinum")
	return drawn.read()
