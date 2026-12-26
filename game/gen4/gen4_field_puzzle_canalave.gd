class_name Gen4FieldPuzzleCanalave
extends Gen4FieldPuzzle
## The Canalave Gym (`gym_features.c`): four floors in the dark and 24 platforms, each of which carries whoever steps on it
## to its other end.

const ROW: int = 16 ## Bytes of a platform: its model, three bytes an end, a floor for each, whether it starts at the other.
const COUNT: int = 24
const ALONG_Z: int = 294 ## Models; all others go up and down.
const ALONG_X: int = 295
const FLOORS: Array[int] = [300, 301, 302] ## Over the ground.
const STOREY: int = 10 ## Squares between two floors.
const SPEED: float = 8.0 ## Up or down, in units.
const PLATFORM: int = 10 ## Tags: the floors, then the platforms.
const CLIP := Vector2(100, 1700)
const FOG: int = 0x76A0
const SLOPE: int = 1 ## `GX_FOGSLOPE_0x0200`

var _paths: PackedByteArray
var _walls: PackedByteArray
var _places: Array[Vector3i] = [] ## Of each platform, in squares.
var _levels: Array[int] = [] ## The floor it is shown with.


func begin(_how: int) -> void:
	var paths: PackedByteArray = Gen4Tables.of(field.data.gen4_files(), &"canalave_paths")
	var there: int = 0
	for index: int in COUNT:
		there |= mini(paths.decode_u16(index * ROW + 12), 1) << index
	kept["there"] = there


func enter() -> void:
	_paths = Gen4Tables.of(field.data.gen4_files(), &"canalave_paths")
	_walls = Gen4Tables.of(field.data.gen4_files(), &"canalave_walls")
	for floor_above: int in FLOORS.size():
		field.props.add(floor_above, FLOORS[floor_above], Vector3(256, (floor_above + 1) * STOREY * 16, 256))
	for index: int in COUNT:
		var other: bool = _is_there(index)
		_places.append(_end(index, other))
		_levels.append(_level(index, other))
		field.props.add(PLATFORM + index, _paths.decode_u32(index * ROW), _spot(_places[index]))
	_show(field.player.body.position.y / float(Gen4Object.UNIT))
	var table := PackedByteArray()
	for density: int in 32:
		table.append(density * 2)
	field.put({"kind": "fog", "colour": Color.BLACK, "slope": SLOPE, "offset": FOG, "table": table, "people": true, "clip": CLIP})


func _is_there(index: int) -> bool:
	return int(kept["there"]) >> index & 1 != 0


func _end(index: int, other: bool) -> Vector3i:
	var row: int = index * ROW + (7 if other else 4)
	return Vector3i(_paths[row], _paths[row + 1], _paths[row + 2])


func _level(index: int, other: bool) -> int:
	return _paths[index * ROW + (11 if other else 10)]


static func _spot(square: Vector3i) -> Vector3:
	return Vector3(square.x * 16 + 8, square.y * 16, square.z * 16 + 8)


func _show(height: float) -> void: ## `CanalaveGym_UpdateVisibleProps`: what is over the player's head is hidden.
	for floor_above: int in FLOORS.size():
		var shown: bool = height >= (floor_above * STOREY + 1) * 16
		field.props.show(floor_above, shown)
		for index: int in COUNT:
			if _levels[index] == floor_above + 1:
				field.props.show(PLATFORM + index, shown)


func stops(x: int, z: int, height: int) -> int:
	return SHUT if _walls[(height >> 16) / STOREY * 1024 + z * 32 + x] != 0 else FREE


func on_step() -> bool: ## `CanalaveGym_CheckIfPlayerOnPlatform`
	var at: Vector3i = field.player.body.position
	var index: int = _places.find(Vector3i(at.x >> 16, at.y >> 16, at.z >> 16))
	if index < 0:
		return false
	var other: bool = not _is_there(index)
	kept["there"] = int(kept["there"]) ^ 1 << index
	var from: Vector3i = _places[index]
	_places[index] = _end(index, other)
	var model: int = _paths.decode_u32(index * ROW)
	if model == ALONG_X or model == ALONG_Z:
		field.run_task(_slide.bind(index, Gen4Object.way_between(from, _places[index])))
	else:
		if not other:
			_levels[index] = _level(index, false)
		field.run_task(_climb.bind(index, other))
	return true


func _climb(index: int, other: bool) -> void:
	var top: float = _places[index].y * 16
	var moved: Callable = func(height: float) -> void:
		if height == top:
			_levels[index] = _level(index, other)
		_show(height)
	await raise_player(PLATFORM + index, top, SPEED, RIDE, Callable(), moved)


func _slide(index: int, way: int) -> void: ## `FieldTask_CanalaveGym_MovePlatformEastWest`: the player runs on the spot, and it comes along.
	var body: Gen4Object = field.player.body
	while not body.ready():
		await field.ticked
	body.order(Gen4ObjectAction.PAUSE)
	field.sound(RIDE)
	await field.ticked
	var goal: Vector3 = _spot(_places[index])
	var axis: int = Vector3.AXIS_X if way >= Gen4Object.Way.WEST else Vector3.AXIS_Z
	var ahead: int = 1 if way == Gen4Object.Way.EAST or way == Gen4Object.Way.SOUTH else -1
	var at: Vector3 = field.props.place_of(PLATFORM + index)
	while true:
		at[axis] = body.position[axis] / float(Gen4Object.UNIT)
		if (at[axis] - goal[axis]) * ahead >= 0:
			break
		if body.ready():
			body.order(Gen4ObjectAction.WALK_FASTER + way)
		field.props.move(PLATFORM + index, at)
		await field.ticked
	field.props.move(PLATFORM + index, goal)
	field.put({"kind": "stop_sound", "id": RIDE})
	await field.ticked
	while not body.ready():
		await field.ticked
	body.order(Gen4ObjectAction.RESUME)
	await field.ticked
	while not body.finished():
		await field.ticked
	body.release()
	field.sound(ARRIVAL)
	await field.ticked
