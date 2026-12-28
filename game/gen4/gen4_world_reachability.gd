class_name Gen4WorldReachability
extends Gen2WorldReachability
## The same graph over Generation 4's maps, `(0, header number)`, whose squares are their matrix's. The regions of
## every land block are its nodes, whatever the moves: a move only opens the ways into the regions that ask for it.

const SIDE: int = Gen4Matrix.BLOCK
const TESTED: Array[int] = [
	Gen4FieldMoves.Id.SURF, Gen4FieldMoves.Id.WATERFALL, Gen4FieldMoves.Id.WHIRLPOOL, Gen4FieldMoves.Id.ROCK_CLIMB, Gen4WorldGround.BIKE, Gen4FieldMoves.Id.CUT,
	Gen4FieldMoves.Id.ROCK_SMASH, Gen4FieldMoves.Id.STRENGTH,
]

var _ground: Gen4WorldGround
var _maps: Dictionary[int, Dictionary] = {} ## Header number to `{header, events}`.
var _whole: Dictionary = {} ## The graph before any move is asked for.
var _first_portal: int = 0 ## The node of the story's first gate; the others follow.
var _asked: Dictionary[int, PackedInt32Array] = {} ## Node to the nodes past it that ask for a move, and their bit, by turns.


func graph(moves: Dictionary) -> Dictionary:
	var key: int = _moves_key(moves)
	if _graphs.has(key):
		return _graphs[key]
	if _whole.is_empty():
		_build_whole()
	var built: Dictionary = _whole.duplicate()
	var edges: Array = (_whole["edges"] as Array).duplicate()
	for node: int in _asked:
		var out: PackedInt32Array = (edges[node] as PackedInt32Array).duplicate() # Else the graph of no move grows with it.
		var beyond: PackedInt32Array = _asked[node]
		for index: int in range(0, beyond.size(), 2):
			if key & beyond[index + 1] != 0:
				out.append(beyond[index])
		edges[node] = out
	built["edges"] = edges
	if not _graphs.is_empty(): # What was worked out of the nodes holds under any moves.
		built.merge(_graphs.values()[0])
	_graphs[key] = built
	return built


func _build_whole() -> void:
	_read_maps()
	var built: Dictionary = {
		"labels": {}, "edges": [], "gates": [], "into_gate": {}, "map_of": [], "count": 0, "places": {}, "portal_gate": {}, "needs": PackedByteArray(),
	}
	_label_all(built, {}, _gate_cells())
	_add_portals(built)
	_add_links(built)
	_link_all(built)
	_ask(built)
	_whole = built


func _read_maps() -> void:
	var files: Gen4Files = _data.gen4_files()
	for number: int in _data.map_count():
		var header: Dictionary = _data.world_map_header(0, number)
		if not header.is_empty():
			_maps[number] = {"header": header}
	_ground = _new_ground(files)
	for number: int in _maps:
		_maps[number]["events"] = _ground.events(files, number)


func _new_ground(files: Gen4Files) -> Gen4WorldGround:
	return Gen4WorldGround.new(files, Gen4Layout.family(_data.id), _maps)


## A label is `{base, count, gates, blocks: Vector2i to the regions of a block, with the first node of them}`.
func _label_all(built: Dictionary, _moves: Dictionary, closed: Dictionary) -> void:
	var tasks: Array[Dictionary] = []
	for number: int in _maps:
		tasks.append_array(_blocks_to_read(number, closed.get(map_key(0, number), {})))
	var first_of: Dictionary[int, Dictionary] = {} # A land with nothing standing on it is read once.
	var read: Array[Dictionary] = tasks.filter(func(task: Dictionary) -> bool:
		return not (task["shut"] as Array).is_empty() or not (task["asked"] as Dictionary).is_empty() or is_same(first_of.get_or_add(task["land"], task), task))
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(index: int) -> void:
		var task: Dictionary = read[index]
		task["regions"] = _ground.regions(task["land"], task["shut"], task["asked"]), read.size(), -1, true))
	for task: Dictionary in tasks:
		if not task.has("regions"):
			task["regions"] = first_of[task["land"]]["regions"]
	for number: int in _maps:
		var key: int = map_key(0, number)
		built["labels"][key] = {"base": 0, "count": 0, "gates": closed.get(key, {}), "blocks": {}, "map": number}
	var all_needs := PackedByteArray()
	for task: Dictionary in tasks:
		var label: Dictionary = built["labels"][map_key(0, task["map"])]
		var needs: PackedByteArray = task["regions"]["needs"]
		if label["count"] == 0:
			label["base"] = built["count"]
		(label["blocks"] as Dictionary)[task["block"]] = (task["regions"] as Dictionary).merged({"first": built["count"]})
		label["count"] += needs.size()
		all_needs.append_array(needs)
		for _region: int in needs.size():
			(built["edges"] as Array).append(PackedInt32Array())
			(built["map_of"] as Array).append(map_key(0, task["map"]))
		built["count"] += needs.size()
	built["needs"] = all_needs
	_first_portal = built["count"]


func _blocks_to_read(number: int, gates: Dictionary) -> Array[Dictionary]:
	var by_block: Dictionary = {}
	var out: Array[Dictionary] = []
	var blocks: PackedInt32Array = _ground.blocks_of(number)
	for at: int in range(0, blocks.size(), 3):
		var block := Vector2i(blocks[at], blocks[at + 1])
		by_block[block] = {"map": number, "block": block, "land": blocks[at + 2], "shut": [], "asked": {}}
		out.append(by_block[block])
	var shut: Array = gates.keys().map(func(key: int) -> Array: return [key >> 16, key & 0xFFFF])
	if _story != null:
		shut += _story.walls.get("0:%d" % number, [])
		for obstacle: Array in _story.obstacles.get("0:%d" % number, []):
			var task: Dictionary = by_block.get(Vector2i(int(obstacle[0]) >> 5, int(obstacle[1]) >> 5), {})
			if not task.is_empty():
				task["asked"][_square(int(obstacle[0]), int(obstacle[1]))] = int(obstacle[2])
	for cell: Array in shut:
		var task: Dictionary = by_block.get(Vector2i(int(cell[0]) >> 5, int(cell[1]) >> 5), {})
		if not task.is_empty():
			(task["shut"] as Array).append(_square(int(cell[0]), int(cell[1])))
	return out


static func _square(x: int, z: int) -> int:
	return (z & 31) * SIDE + (x & 31)


## `[height, kind, node]` for each height a square is crossed at; empty for one nobody stands on.
static func _levels(label: Dictionary, cell: Vector2i) -> Array:
	var block: Dictionary = (label["blocks"] as Dictionary).get(Vector2i(cell.x >> 5, cell.y >> 5), {})
	var at: int = _square(cell.x, cell.y)
	if block.is_empty() or block["of"][at] < 0:
		return []
	var first: int = block["first"]
	if not (block["layers"] as Dictionary).has(at):
		return [[block["heights"][at], block["needs"][block["of"][at]], first + block["of"][at]]]
	return (block["layers"][at] as Array).map(func(level: Array) -> Array: return [level[0], level[1], first + level[2]])


static func _standing(label: Dictionary, cell: Vector2i) -> PackedInt32Array:
	var out := PackedInt32Array()
	for level: Array in _levels(label, cell):
		if not out.has(level[2]):
			out.append(level[2])
	return out


func _nodes_at(label: Dictionary, cell: Vector2i, gate_cells: bool) -> PackedInt32Array:
	var out: PackedInt32Array = _standing(label, cell)
	if out.is_empty() and (gate_cells or (label["gates"] as Dictionary).has(_cell_key(cell.x, cell.y))):
		for step: Vector2i in STEPS:
			out.append_array(_beside(label, cell + step, gate_cells))
	for step: Vector2i in STEPS if gate_cells else []: # Someone behind a counter is spoken to across it.
		if _ground.behaviour(label["map"], cell + step) == Gen4WorldGround.COUNTER:
			out.append_array(_beside(label, cell + step * 2, true))
	return out


func _beside(label: Dictionary, cell: Vector2i, gate_cells: bool) -> PackedInt32Array: ## Where someone left counts as ground, if [param gate_cells].
	var gate: int = int((label["gates"] as Dictionary).get(_cell_key(cell.x, cell.y), -1)) if gate_cells else -1
	return _standing(label, cell) if gate < 0 else PackedInt32Array([_first_portal + gate])


func _exit_nodes(built: Dictionary, label: Dictionary, cell: Vector2i) -> PackedInt32Array:
	var gate: int = int((label["gates"] as Dictionary).get(_cell_key(cell.x, cell.y), -1))
	return _standing(label, cell) if gate < 0 else PackedInt32Array([int(built["gates"][gate]["portal"])])


func _land(built: Dictionary, place: Array, _strict: bool) -> PackedInt32Array:
	return place_nodes(built, place) if (built["labels"] as Dictionary).has(map_key(int(place[0]), int(place[1]))) else PackedInt32Array()


func _link_all(built: Dictionary) -> void:
	var owners: Dictionary = {} # `[matrix, block]` to its map's label, where the matrix tells its maps apart.
	for key: int in built["labels"]:
		var label: Dictionary = built["labels"][key]
		for block: Vector2i in label["blocks"]:
			owners[Vector3i(_ground.matrix_of(label["map"]), block.x, block.y)] = label
	for key: int in built["labels"]:
		var label: Dictionary = built["labels"][key]
		var warps: Array[Dictionary] = (_maps[label["map"]]["events"] as Gen4Events).warps
		for warp: Dictionary in warps:
			_link_warp(built, label, warp)
		for block: Vector2i in label["blocks"]:
			_link_block(built, label["blocks"][block])
			for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				var beside: Dictionary = label if label["blocks"].has(block + step) else owners.get(Vector3i(_ground.matrix_of(label["map"]), block.x + step.x, block.y + step.y), {})
				if not beside.is_empty():
					_link_border(built, label, beside, block, step)
		_link_leaps(built, label, owners)


static func _link_block(built: Dictionary, block: Dictionary) -> void:
	var ways: PackedInt32Array = block["ways"]
	for index: int in range(0, ways.size(), 2):
		_tie(built, block["first"] + ways[index], block["first"] + ways[index + 1])


static func _tie(built: Dictionary, one: int, other: int) -> void: ## Both ways.
	_join(built, PackedInt32Array([one]), PackedInt32Array([other]))
	_join(built, PackedInt32Array([other]), PackedInt32Array([one]))


func _link_border(built: Dictionary, label: Dictionary, beside: Dictionary, block: Vector2i, step: Vector2i) -> void:
	var way: int = Gen4Object.STEPS.find(step)
	var here: Dictionary = label["blocks"][block]
	var next: Dictionary = beside["blocks"][block + step]
	var tied: Dictionary = {}
	for index: int in SIDE:
		var at: int = index * SIDE + SIDE - 1 if step.x > 0 else (SIDE - 1) * SIDE + index
		var to: int = index * SIDE if step.x > 0 else index
		var cell: Vector2i = block * SIDE + Vector2i(at & 31, at >> 5)
		if label != beside:
			_link_gates(built, label, beside, cell, step)
		var pair: int = (here["of"][at] + 1) << 32 | (next["of"][to] + 1)
		if here["of"][at] < 0 or next["of"][to] < 0 or tied.has(pair) and not here["layers"].has(at) and not next["layers"].has(to) \
				or Gen4FieldTiles.walls(_ground.behaviour(label["map"], cell), way) or Gen4FieldTiles.walls(_ground.behaviour(beside["map"], cell + step), way ^ 1):
			continue
		var there: Array = _levels(beside, cell + step)
		for one: Array in _levels(label, cell):
			var other: Array = Gen4WorldRegions.nearest(there, one)
			if not other.is_empty():
				tied[pair] = true
				_tie(built, one[2], other[2])


## A gate on a block's last square leads on into the next block, and the other way about.
func _link_gates(built: Dictionary, label: Dictionary, beside: Dictionary, cell: Vector2i, step: Vector2i) -> void:
	if not (label["gates"].has(_cell_key(cell.x, cell.y)) or beside["gates"].has(_cell_key(cell.x + step.x, cell.y + step.y))):
		return
	for one: int in _exit_nodes(built, label, cell):
		for other: int in _exit_nodes(built, beside, cell + step):
			_tie(built, one, other)


## Ledges and ramps: `[square, way, squares past it]`, 0 for a ramp, whose own square is a region to be entered.
func _link_leaps(built: Dictionary, label: Dictionary, owners: Dictionary) -> void:
	for block: Vector2i in label["blocks"]:
		var leaps: PackedInt32Array = label["blocks"][block]["leaps"]
		for index: int in range(0, leaps.size(), 3):
			var cell: Vector2i = block * SIDE + Vector2i(leaps[index] & 31, leaps[index] >> 5)
			var step: Vector2i = Gen4Object.STEPS[leaps[index + 1]]
			var before: PackedInt32Array = _standing(_owner(label, owners, cell - step), cell - step)
			if leaps[index + 2] > 0:
				_join(built, before, _standing(_owner(label, owners, cell + step * leaps[index + 2]), cell + step * leaps[index + 2]))
				continue
			var ramp: PackedInt32Array = _standing(label, cell)
			_join(built, before, ramp)
			for far: int in Gen4WorldGround.LEAPS:
				_join(built, ramp, _standing(_owner(label, owners, cell + step * far), cell + step * far))


func _owner(label: Dictionary, owners: Dictionary, cell: Vector2i) -> Dictionary: ## The label of the map a square near one of [param label]'s belongs to.
	var block := Vector2i(cell.x >> 5, cell.y >> 5)
	return label if label["blocks"].has(block) else owners.get(Vector3i(_ground.matrix_of(label["map"]), block.x, block.y), label)


func _link_warp(built: Dictionary, label: Dictionary, warp: Dictionary) -> void:
	var cell := Vector2i(int(warp["x"]), int(warp["z"]))
	var beyond: int = int(warp["map"])
	if not _maps.has(beyond) or int(warp["warp"]) == Gen4FieldPlaces.DYNAMIC or not _ground.leads_out(label["map"], cell):
		return
	var from: PackedInt32Array = _exit_nodes(built, label, cell)
	if from.is_empty(): # A door is walked against, also from where someone stood.
		for step: Vector2i in STEPS:
			from.append_array(_exit_nodes(built, label, cell + step))
	var doors: Array[Dictionary] = (_maps[beyond]["events"] as Gen4Events).warps
	var to: Array = [0, beyond]
	if int(warp["warp"]) < doors.size():
		to += [int(doors[int(warp["warp"])]["x"]), int(doors[int(warp["warp"])]["z"])]
	_join(built, from, _land(built, to, false))


func _ask(built: Dictionary) -> void: ## Sets apart the ways into regions that ask for a move.
	var needs: PackedByteArray = built["needs"]
	var edges: Array = built["edges"]
	for node: int in edges.size():
		var free := PackedInt32Array()
		var asked := PackedInt32Array()
		for target: int in edges[node]:
			if target >= needs.size() or needs[target] == Gen4WorldGround.PLAIN:
				free.append(target)
			else:
				asked.append_array([target, _moves_key({Gen4WorldGround.NEEDS[needs[target]]: true})])
		if not asked.is_empty():
			edges[node] = free
			_asked[node] = asked


func _gate_moves() -> Array[int]:
	return TESTED
