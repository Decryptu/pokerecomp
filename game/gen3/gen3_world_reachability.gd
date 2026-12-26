class_name Gen3WorldReachability
extends Gen2WorldReachability # The same graph over Generation 3's cells, where elevations, currents, bikes and dives decide a step as much as walls and ledges.

const MACH_BIKE: int = 0x10000 | 259 # A bike opens ground as a field move does: past every move's number.
const ACRO_BIKE: int = 0x10000 | 272
const TESTED: Array[int] = [Gen3FieldActions.SURF, Gen3FieldActions.CUT, Gen3FieldActions.STRENGTH, Gen3FieldActions.ROCK_SMASH, Gen3FieldActions.WATERFALL, Gen3FieldActions.DIVE, MACH_BIKE, ACRO_BIKE]
const WALL: int = 255
const SPECIAL: int = 254
const WATER: int = 16 # Added to a plain water cell's elevation.
const LAYERED: int = 15 # The elevation of a bridge: whoever steps on it keeps their own.
const LAND: int = 3 # Where one can get on and off the water.
const AFLOAT: int = 1
const COUNTER: int = 0x80
const WATERFALL: int = 0x13
const MUDDY_SLOPE: int = 0xD0
const CRACKED_FLOOR: int = 0xD2
const PUSHED: Array[int] = [Gen3PlayerAvatar.Forced.WALK, Gen3PlayerAvatar.Forced.CURRENT, Gen3PlayerAvatar.Forced.SLIDE, Gen3PlayerAvatar.Forced.MUDDY_SLOPE]
const NORTH: int = Gen3ObjectEvents.Direction.NORTH

var _engine: StringName
var _lands: Dictionary = {} # Map key to its cells, once for each layout its scripts can give it: `{map, width, height, behaviors, heights, walls, mask, dives}`.
var _headers: Dictionary = {}
var _behaviors: Dictionary = {}
var _swims := PackedByteArray()
var _forced := PackedByteArray() # The direction each behavior carries the player off in.
var _needs: Dictionary = {} # The move or bike a behavior asks for.
var _shut: Array[Dictionary] = [{}, {}, {}, {}, {}] # Behaviors no one leaves that way, by direction.
var _exits: Dictionary = {}


func _prepare() -> void:
	_engine = Gen3FieldInput.ENGINES[_data.id]
	var frlg: bool = _engine == &"firered"
	_swims.resize(256)
	_forced.resize(256)
	for behavior: int in 256:
		_swims[behavior] = int(_data.world_surfable(behavior))
		if _swims[behavior] != 0:
			_needs[behavior] = Gen3FieldActions.SURF
	var forced: Dictionary = Gen3PlayerAvatar.FRLG_FORCED if frlg else Gen3PlayerAvatar.HOENN_FORCED
	for behavior: int in forced:
		if forced[behavior][0] in PUSHED:
			_forced[behavior] = forced[behavior][1]
	if not frlg:
		_needs[CRACKED_FLOOR] = MACH_BIKE
		for behavior: int in Gen3PlayerAvatar.RAIL_COLLISIONS:
			_needs[behavior] = ACRO_BIKE
	for side: int in Gen3ObjectEvents.BLOCKED_SIDES:
		for behavior: int in Gen3ObjectEvents.BLOCKED_SIDES[side] + ([] if frlg else Gen3ObjectEvents.HOENN_BLOCKED_SIDES[side]):
			_shut[side][behavior] = true
	var tables: Array = [Gen3FieldInput.FRLG_WARPS] if frlg else [Gen3FieldInput.HOENN_WARPS, Gen3FieldInput.EMERALD_WARPS]
	var leaving: Array = tables.map(func(table: Dictionary) -> Array: return table.keys()) + [Gen3FieldInput.DOORS[_engine]]
	leaving += Gen3PlayerAvatar.FRLG_STAIR_WARPS.values() + Gen3FieldInput.FRLG_ARROW_WARPS if frlg else Gen3FieldInput.HOENN_ARROW_WARPS
	for list: Array in leaving:
		for behavior: int in list:
			_exits[behavior] = true
	for header: Dictionary in _data.world_map_headers():
		_headers[map_key(int(header["group"]), int(header["number"]))] = header


func lands(key: int) -> Array: # Empty for a map without a layout.
	if _headers.is_empty():
		_prepare()
	if not _headers.has(key):
		return []
	if not _lands.has(key):
		var swapped: Dictionary = _story.layouts.get("%d:%d" % [key >> 16, key & 0xFFFF], {}) if _story != null else {}
		var rows: Array = [] if bool(swapped.get("always", false)) else [_headers[key]]
		rows += (swapped.get("ids", []) as Array).map(func(id: int) -> Dictionary: return _data.world_layout_row(id))
		_lands[key] = rows.map(func(row: Dictionary) -> Dictionary: return _read_land(key, row)).filter(func(ground: Dictionary) -> bool: return not ground.is_empty())
	return _lands[key]


func _read_land(key: int, row: Dictionary) -> Dictionary:
	var layout: Dictionary = _data.world_layout(int(row.get("layout_offset", -1)))
	if layout.is_empty():
		return {}
	var known: Dictionary = _behaviors.get_or_add(Vector2i(int(row["primary_tileset_offset"]), int(row["secondary_tileset_offset"])), {})
	var blocks: PackedByteArray = layout["blocks"]["bytes"]
	var cells: int = int(row["width"]) * int(row["height"])
	var behaviors := PackedByteArray()
	var heights := PackedByteArray()
	var walls := PackedByteArray()
	for list: PackedByteArray in [behaviors, heights, walls]:
		list.resize(cells)
	var dives := PackedInt32Array()
	var mask: int = 0
	var underwater: bool = int(_headers[key]["map_type"]) == Gen3FieldInput.MAP_TYPE_UNDERWATER
	for at: int in cells:
		var block: int = blocks.decode_u16(at * 2)
		var number: int = block & 0x3FF
		if not known.has(number):
			var tileset: Dictionary = _data.world_gba_tileset(int(row["primary_tileset_offset" if number < Gen3World.primary_tile_count(_data.id) else "secondary_tileset_offset"]))
			known[number] = maxi(Gen3World.behavior(tileset, Gen3World.metatile_attributes(tileset, number)), 0) & 0xFF
		var behavior: int = known[number]
		behaviors[at] = behavior
		heights[at] = block >> 12
		walls[at] = (block >> 10) & 3
		if walls[at] == 0 and _needs.has(behavior):
			mask |= _moves_key({_needs[behavior]: true})
		if behavior in [WATERFALL, MUDDY_SLOPE]:
			mask |= _moves_key({_climbed_with(behavior): true})
		if behavior in Gen3FieldInput.HOENN_DIVEABLE or underwater and behavior not in Gen3FieldInput.HOENN_UNABLE_TO_EMERGE:
			dives.append(at)
	return {"map": key, "width": int(row["width"]), "height": int(row["height"]), "behaviors": behaviors, "heights": heights, "walls": walls, "mask": mask, "dives": dives}


static func _climbed_with(behavior: int) -> int:
	return Gen3FieldActions.WATERFALL if behavior == WATERFALL else MACH_BIKE


func bare(map: Vector2i, cell: Vector2i) -> bool: # Whether a layout itself leaves the cell open.
	return lands(map_key(map.x, map.y)).any(func(ground: Dictionary) -> bool:
		var at: int = _index_of(ground, cell)
		return at >= 0 and ground["walls"][at] == 0)


func behavior_at(map: Vector2i, cell: Vector2i) -> int:
	var found: Array = lands(map_key(map.x, map.y))
	var at: int = _index_of(found[0], cell) if not found.is_empty() else -1
	return found[0]["behaviors"][at] if at >= 0 else 0


func cells_of(map: Vector2i, behavior: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for ground: Dictionary in lands(map_key(map.x, map.y)):
		var at: int = (ground["behaviors"] as PackedByteArray).find(behavior)
		while at >= 0:
			out.append(Vector2i(at % int(ground["width"]), at / int(ground["width"])))
			at = (ground["behaviors"] as PackedByteArray).find(behavior, at + 1)
	return out


func carries_off(behavior: int) -> bool:
	return _forced[behavior] != 0


func leads_out(behavior: int) -> bool: # Whether a warp on such a cell is one.
	return _exits.has(behavior)


static func _index_of(ground: Dictionary, cell: Vector2i) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= int(ground["width"]) or cell.y >= int(ground["height"]):
		return -1
	return cell.y * int(ground["width"]) + cell.x


func _gate_moves() -> Array[int]:
	return TESTED


func _label_all(built: Dictionary, moves: Dictionary, closed: Dictionary) -> void:
	if _headers.is_empty():
		_prepare()
	built["moves"] = moves
	for key: int in _headers:
		var obstacles: Array = _story.obstacles.get("%d:%d" % [key >> 16, key & 0xFFFF], []) if _story != null else []
		var mask: int = 0
		for ground: Dictionary in lands(key):
			mask |= int(ground["mask"])
		for obstacle: Array in obstacles:
			mask |= _moves_key({int(obstacle[2]): true})
		var local_key: int = key << 8 | (_moves_key(moves) & mask)
		if not _locals.has(local_key):
			_locals[local_key] = _shapes(key, moves, closed.get(key, {}), obstacles)
		_number(built, key, _locals[local_key])


func _shapes(key: int, moves: Dictionary, gates: Dictionary, obstacles: Array) -> Dictionary: # A map under each of its layouts, `first` being where each one's regions start.
	var out: Dictionary = {"gates": gates, "count": 0, "versions": [], "steps": PackedInt32Array()}
	for ground: Dictionary in lands(key):
		var shape: Dictionary = _shape(ground, moves, gates, obstacles)
		for region: int in shape["steps"]:
			out["steps"].append(int(out["count"]) + region)
		out["versions"].append({"land": ground, "of": shape["of"], "layers": shape["layers"], "first": out["count"]})
		out["count"] += int(shape["count"])
	return out


func _shape(ground: Dictionary, moves: Dictionary, gates: Dictionary, obstacles: Array) -> Dictionary: # A map's regions: `of` by cell, `layers` by cell and elevation on a bridge.
	var shape: Dictionary = {"land": ground, "moves": moves, "gates": gates, "codes": _codes(ground, moves, gates, obstacles), "layers": {}, "count": 0, "ways": []}
	var of := PackedInt32Array()
	of.resize((shape["codes"] as PackedByteArray).size())
	of.fill(-1)
	shape["of"] = of
	for at: int in of.size():
		if shape["codes"][at] != WALL and ground["heights"][at] != LAYERED and shape["of"][at] < 0:
			_flood(shape, at << 4)
	var pairs: Dictionary = {}
	var next: int = 0
	while next < (shape["ways"] as Array).size():
		var way: Array = shape["ways"][next]
		next += 1
		if _region(shape, way[1]) < 0:
			_flood(shape, way[1])
		pairs[_region(shape, way[0]) << 32 | _region(shape, way[1])] = true
	var steps := PackedInt32Array()
	for pair: int in pairs:
		if pair >> 32 != pair & 0xFFFFFFFF:
			steps.append_array([pair >> 32, pair & 0xFFFFFFFF])
	shape["steps"] = steps
	return shape


func _codes(ground: Dictionary, moves: Dictionary, gates: Dictionary, obstacles: Array) -> PackedByteArray: # Each cell's elevation where only that decides a step, [constant SPECIAL] where more does.
	var out := PackedByteArray()
	var behaviors: PackedByteArray = ground["behaviors"]
	var heights: PackedByteArray = ground["heights"]
	var walls: PackedByteArray = ground["walls"]
	out.resize(behaviors.size())
	for at: int in behaviors.size():
		var behavior: int = behaviors[at]
		if walls[at] != 0 or _needs.has(behavior) and not moves.has(_needs[behavior]) or behavior in Gen3PlayerAvatar.LEDGES and behavior != 0:
			out[at] = WALL
		elif heights[at] == LAYERED or _forced[behavior] != 0 or _shut.any(func(side: Dictionary) -> bool: return side.has(behavior)):
			out[at] = SPECIAL
		else:
			out[at] = heights[at] + WATER * _swims[behavior]
	var filled: Array = obstacles.filter(func(row: Array) -> bool: return not moves.has(int(row[2])))
	filled += _story.walls.get("%d:%d" % [int(ground["map"]) >> 16, int(ground["map"]) & 0xFFFF], []) if _story != null else []
	filled += gates.keys().map(func(key: int) -> Array: return [key >> 16, key & 0xFFFF])
	for cell: Array in filled:
		var at: int = _index_of(ground, Vector2i(int(cell[0]), int(cell[1])))
		if at >= 0:
			out[at] = WALL
	return out


static func _region(shape: Dictionary, state: int) -> int: # A state is a cell and, on a bridge, the elevation it is crossed at.
	var ground: Dictionary = shape["land"]
	return int((shape["layers"] as Dictionary).get(state, -1)) if ground["heights"][state >> 4] == LAYERED else int(shape["of"][state >> 4])


static func _claim(shape: Dictionary, state: int, region: int) -> void:
	if shape["land"]["heights"][state >> 4] == LAYERED:
		shape["layers"][state] = region
	else:
		shape["of"][state >> 4] = region


func _flood(shape: Dictionary, first: int) -> void:
	var ground: Dictionary = shape["land"]
	var codes: PackedByteArray = shape["codes"]
	var width: int = ground["width"]
	var cells: int = codes.size()
	var region: int = shape["count"]
	shape["count"] = region + 1
	_claim(shape, first, region)
	var pending: Array = [first]
	while not pending.is_empty():
		var state: int = pending.pop_back()
		var at: int = state >> 4
		var here: int = codes[at]
		for direction: int in [1, 2, 3, 4]:
			var to: int = at + (width if direction == 1 else -width if direction == 2 else -1 if direction == 3 else 1)
			if to < 0 or to >= cells or direction > 2 and to / width != at / width:
				continue
			var there: int = codes[to]
			var next: int = to << 4 if here == there and here < SPECIAL else _over(shape, state, direction, there)
			var reached: int = _region(shape, next) if next >= 0 else region
			if reached == region:
				continue
			if reached < 0 and (here == there and here < SPECIAL or here < WATER and there < WATER or _step(shape, next, Gen3ObjectEvents.OPPOSITE[direction]) == state):
				_claim(shape, next, region)
				pending.append(next)
			else:
				shape["ways"].append([state, next])


func _over(shape: Dictionary, state: int, direction: int, there: int) -> int: # A step onto a cell of another kind, or -1.
	var here: int = shape["codes"][state >> 4]
	if here >= WATER or there >= WATER:
		return _step(shape, state, direction)
	return -1 if here != 0 and there != 0 else _beside(shape["land"], state >> 4, direction) << 4


func _step(shape: Dictionary, state: int, direction: int) -> int: # Where a step that way ends, or -1.
	var ground: Dictionary = shape["land"]
	var at: int = state >> 4
	var behavior: int = ground["behaviors"][at]
	var pushed: int = _forced[behavior]
	if pushed != 0 and pushed != direction and not (shape["moves"].has(_climbed_with(behavior)) and behavior in [WATERFALL, MUDDY_SLOPE]) and _walk(shape, state, pushed) >= 0:
		return -1
	return _walk(shape, state, direction)


func _walk(shape: Dictionary, state: int, direction: int) -> int:
	var ground: Dictionary = shape["land"]
	var heights: PackedByteArray = ground["heights"]
	var behaviors: PackedByteArray = ground["behaviors"]
	var at: int = state >> 4
	var to: int = _beside(ground, at, direction)
	if to < 0 or _shut[direction].has(behaviors[at]):
		return -1
	var from: int = state & 15 if heights[at] == LAYERED else heights[at]
	if behaviors[to] == Gen3PlayerAvatar.LEDGES[direction]:
		var landing: int = _beside(ground, to, direction)
		return -1 if landing < 0 or shape["codes"][landing] == WALL else landing << 4 | (from if heights[landing] == LAYERED else 0)
	if shape["codes"][to] == WALL or _shut[Gen3ObjectEvents.OPPOSITE[direction]].has(behaviors[to]):
		return -1
	if direction == NORTH and behaviors[to] in [WATERFALL, MUDDY_SLOPE] and not shape["moves"].has(_climbed_with(behaviors[to])):
		return -1
	var swimming: bool = from == AFLOAT if heights[at] == LAYERED else _swims[behaviors[at]] != 0
	if not _meets(from, swimming, heights[to], _swims[behaviors[to]] != 0):
		return -1
	return to << 4 | (from if heights[to] == LAYERED else 0)


static func _meets(from: int, swimming: bool, to: int, wet: bool) -> bool: # `IsElevationMismatchAt`, and getting on or off the water across one.
	if to == LAYERED:
		return true
	if swimming != wet:
		return (from if wet else to) in [0, LAND]
	return from == 0 or to == 0 or from == to


static func _beside(ground: Dictionary, at: int, direction: int) -> int:
	var width: int = ground["width"]
	return _index_of(ground, Vector2i(at % width, at / width) + Gen3FieldCamera.DIRECTIONS[direction])


static func _standing(label: Dictionary, cell: Vector2i) -> PackedInt32Array: # The regions of whoever stands there, one an elevation on a bridge.
	var out := PackedInt32Array()
	for version: Dictionary in label["versions"]:
		out.append_array(_standing_in(version, _index_of(version["land"], cell), int(label["base"]) + int(version["first"])))
	return out


static func _standing_in(version: Dictionary, at: int, base: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	if at >= 0 and version["of"][at] >= 0:
		out.append(base + int(version["of"][at]))
	elif at >= 0 and version["land"]["heights"][at] == LAYERED:
		for elevation: int in 16:
			if (version["layers"] as Dictionary).has(at << 4 | elevation):
				out.append(base + int(version["layers"][at << 4 | elevation]))
	return out


func _nodes_at(label: Dictionary, cell: Vector2i, gate_cells: bool) -> PackedInt32Array:
	var out: PackedInt32Array = _standing(label, cell)
	if out.is_empty() and (gate_cells or (label["gates"] as Dictionary).has(_cell_key(cell.x, cell.y))):
		for step: Vector2i in STEPS:
			out.append_array(_standing(label, cell + step))
	for step: Vector2i in STEPS if gate_cells else []: # Someone behind a counter is spoken to across it.
		if _behavior_in(label["versions"][0], cell + step) == COUNTER:
			out.append_array(_standing(label, cell + step * 2))
	return out


static func _behavior_in(version: Dictionary, cell: Vector2i) -> int: # -1 past its edges.
	var at: int = _index_of(version["land"], cell)
	return version["land"]["behaviors"][at] if at >= 0 else -1


func _exit_nodes(built: Dictionary, label: Dictionary, cell: Vector2i) -> PackedInt32Array:
	var gate: int = int((label["gates"] as Dictionary).get(_cell_key(cell.x, cell.y), -1))
	return _standing(label, cell) if gate < 0 else PackedInt32Array([int(built["gates"][gate]["portal"])])


func _link_all(built: Dictionary) -> void:
	for key: int in built["labels"]:
		var label: Dictionary = built["labels"][key]
		var header: Dictionary = _headers[key]
		if (label["versions"] as Array).is_empty():
			continue
		for warp: Dictionary in header["events"]["warps"]:
			_link_warp(built, label, warp)
		for connection: Dictionary in header["connections"]:
			_link_beyond(built, label, connection)
		var steps: PackedInt32Array = label["steps"]
		for index: int in range(0, steps.size(), 2):
			_join(built, PackedInt32Array([int(label["base"]) + steps[index]]), PackedInt32Array([int(label["base"]) + steps[index + 1]]))


func _link_warp(built: Dictionary, label: Dictionary, warp: Dictionary) -> void:
	var cell := Vector2i(int(warp["x"]), int(warp["y"]))
	var beyond: int = map_key(int(warp["group"]), int(warp["number"]))
	var gated: bool = (label["gates"] as Dictionary).has(_cell_key(cell.x, cell.y))
	if not _headers.has(beyond) or not gated and not (label["versions"] as Array).any(func(version: Dictionary) -> bool: return _exits.has(_behavior_in(version, cell))):
		return
	var from: PackedInt32Array = _exit_nodes(built, label, cell)
	if from.is_empty(): # A door is walked into from below.
		from = _exit_nodes(built, label, cell + Vector2i.DOWN)
	var doors: Array = _headers[beyond]["events"]["warps"]
	var landing: Array = [int(warp["group"]), int(warp["number"])]
	if int(warp["warp_id"]) < doors.size():
		landing += [int(doors[int(warp["warp_id"])]["x"]), int(doors[int(warp["warp_id"])]["y"])]
	_join(built, from, _land(built, landing, false))


func _link_beyond(built: Dictionary, label: Dictionary, connection: Dictionary) -> void:
	var beyond: Dictionary = (built["labels"] as Dictionary).get(map_key(int(connection["group"]), int(connection["number"])), {})
	var direction: int = int(connection["direction"])
	if beyond.is_empty() or (beyond["versions"] as Array).is_empty():
		return
	if direction > Gen3MapGrid.Connection.EAST:
		_link_dive(built, label, beyond, direction)
		return
	var here: Dictionary = label["versions"][0]["land"]
	var there: Dictionary = beyond["versions"][0]["land"]
	var along: bool = direction in [Gen3MapGrid.Connection.SOUTH, Gen3MapGrid.Connection.NORTH]
	for index: int in int(here["width"] if along else here["height"]):
		var slid: int = index - int(connection["offset"])
		var cell := Vector2i(index, 0 if direction == NORTH else int(here["height"]) - 1) if along else Vector2i(0 if direction == Gen3MapGrid.Connection.WEST else int(here["width"]) - 1, index)
		var landing := Vector2i(slid, int(there["height"]) - 1 if direction == NORTH else 0) if along else Vector2i(int(there["width"]) - 1 if direction == Gen3MapGrid.Connection.WEST else 0, slid)
		var from: int = _index_of(here, cell)
		var to: int = _index_of(there, landing)
		if to < 0 or here["heights"][from] != LAYERED and not _meets(here["heights"][from], _swims[here["behaviors"][from]] != 0, there["heights"][to], _swims[there["behaviors"][to]] != 0):
			continue
		_join(built, _exit_nodes(built, label, cell), _exit_nodes(built, beyond, landing))


func _link_dive(built: Dictionary, label: Dictionary, beyond: Dictionary, direction: int) -> void:
	if direction == Gen3FieldInput.CONNECTION_DIVE and not (built["moves"] as Dictionary).has(Gen3FieldActions.DIVE):
		return
	var pairs: Dictionary = {}
	var here: Dictionary = label["versions"][0]
	var there: Dictionary = beyond["versions"][0]
	var width: int = here["land"]["width"]
	for at: int in here["land"]["dives"]:
		var to: int = _index_of(there["land"], Vector2i(at % width, at / width))
		if to >= 0 and here["of"][at] >= 0 and there["of"][to] >= 0:
			pairs[Vector2i(int(label["base"]) + here["of"][at], int(beyond["base"]) + there["of"][to])] = true
	for pair: Vector2i in pairs:
		_join(built, PackedInt32Array([pair.x]), PackedInt32Array([pair.y]))


func _land(built: Dictionary, place: Array, _strict: bool) -> PackedInt32Array:
	return place_nodes(built, place) if (built["labels"] as Dictionary).has(map_key(int(place[0]), int(place[1]))) else PackedInt32Array()
