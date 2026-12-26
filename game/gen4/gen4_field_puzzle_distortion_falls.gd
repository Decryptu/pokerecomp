class_name Gen4FieldPuzzleDistortionFalls
extends RefCounted
## What falls in the Distortion World: the boulders of Mesprit, Azelf and Uxie into the pits, and the player down the
## great waterfall and up again (`ov9_02249960.c`, `DistWorldFallingBoulder` and the cascade commands).

const Way := Gen4Object.Way
const UNIT: int = Gen4Object.UNIT
const TILE: int = Gen4FieldGround.TILE

const WATERFALLS: Dictionary[int, Array] = {577: [170, 0x02251438], 579: [128, 0x022513D8]} ## By map: the height, and the commands.
const WATERFALL_X: int = 104
const WATERFALL_Z := Vector2i(76, 79)
const FALLING: StringName = &"SEQ_SE_PL_FW463"
const BOULDER: int = 84 ## Its sprite.
const LANDING: StringName = &"SEQ_SE_DP_UG_008"

const TO_FLOOR_BELOW: int = 17 ## `DIST_WORLD_PUZZLE_FLAG_INVALID`: the pits of the upper floor.
const GOALS: Dictionary[int, Array] = {6: [15, 5], 7: [14, 7], 8: [13, 6]} ## By the pit's bit: the spirit who waited there, and its script.
const FLOOR_BELOW: int = 580
const GROUND_BELOW: int = 115
const FIRST_BOULDER: int = 128 ## Their numbers, in the order of the bits: above, below, in its pit, and who is there.
const FIRST_SETTLED: int = 144
const BELOW: int = 3
const SETTLED: int = 6
const ALL_SETTLED: int = 0x1C0

## `[steps of the first turn, of the last, bob a frame]` for the way up and the way down.
const RIDES: Array[Array] = [[4, 2, 0x200], [32, 16, 0x400]]
const TURN: float = 90.0
const BOB_TOP: int = 4 * UNIT
const LAST_UNITS: int = 16 * UNIT
const UP_LEAN: Array[int] = [20, 55, 240, 16] ## At how many tiles, the angles, the steps.
const DOWN_LEAN: Array[int] = [-20, 245, 239, 72]
const DOWN_BACK: Array[int] = [-36, 0, 0, 32]
const DOWN_TILT: float = 32.0
const DOWN_TURN: int = 32 ## Frames until they look back up the fall.
const DOWN_SWAY: int = 4 * UNIT
const DOWN_SOUTH: Array[float] = [-16.0, 6.0] ## How the mount moves with it, by the lean.
const UP_SOUTH := Vector2(17.0 / 16.0, 10.0) ## In a frame once it leans, and until where.
const AWAY: Array[Array] = [[151, 147, 115], [Gen4ObjectAction.WALK_SLOW + Way.WEST, Gen4ObjectAction.WALK_SLOWER + Way.WEST]]
const LIFT_BELOW: int = 7


class Fall extends RefCounted:
	var gone := Vector3i.ZERO
	var goal := Vector3i.ZERO
	var change := Vector3i.ZERO
	var speed := Vector3i.ZERO
	var changed: bool = false
	var bob: int = 0
	var bobs_by: int = 0 ## 0 before it bobs.
	var leans: int = 0
	var looked: int = 0
	var sway: int = 0
	var sway_left: int = 0
	var mount: Gen4FieldPuzzleDistortionMount


var _world: Gen4FieldPuzzleDistortion
var _field: Gen4Field


func _init(world: Gen4FieldPuzzleDistortion) -> void:
	_world = world
	_field = world.field


func leave() -> void:
	_world = null


func begins(at: Vector3i, way: int) -> bool: ## Whether the player goes over the edge, or pushes a boulder over one.
	var there: Array = WATERFALLS.get(_field.map, [])
	if not there.is_empty() and way == Way.EAST and at.x == WATERFALL_X and at.y == there[0] and at.z >= WATERFALL_Z.x and at.z <= WATERFALL_Z.y:
		_world.events.begin(there[1])
		return true
	return _push(way)


func _push(way: int) -> bool: ## `DistWorld_WillBoulderBeAtFallLocation`: a pit does not stop it.
	var player: Gen4FieldPlayer = _field.player
	if not _field.state.flag(Gen4FieldFlags.STRENGTH) or player.guide != null or player.body.facing != way:
		return false
	var boulder: Gen4Object = _field.crowd.at(player.body.ahead(way), player.body)
	if boulder == null or boulder.gfx != BOULDER:
		return false
	var to: Vector3i = boulder.ahead(way)
	for pit: Dictionary in _world.data.pits():
		if pit.map == _field.map and pit.at == Vector2i(to.x, to.z):
			_field.run_task(_drop.bind(boulder, way, pit.flag))
			return true
	return false


func _drop(boulder: Gen4Object, way: int, goal: int) -> void: ## `DistWorldFallingBoulder_Tick`
	await _field.moves.roll(boulder, way)
	await _field.ticked
	if goal == TO_FLOOR_BELOW:
		await _to_floor_below(boulder)
	elif GOALS.has(goal) and not _world.has(&"puzzle", goal):
		await _settle(boulder, way, goal)
	else:
		await _lose(boulder, way)


func _to_floor_below(boulder: Gen4Object) -> void: ## `DistWorldFallingBoulder_TickToB6F`
	boulder.position.y -= 8 * UNIT
	while boulder.position.y > GROUND_BELOW * TILE:
		await _field.ticked
		boulder.position.y -= 8 * UNIT
	_field.sound(LANDING)
	boulder.put(Vector3i(boulder.tile.x, GROUND_BELOW * 2, boulder.tile.z), boulder.facing)
	boulder.map = FLOOR_BELOW
	var which: int = boulder.id - FIRST_BOULDER
	_world.note(&"puzzle", which + BELOW, true)
	_world.note(&"puzzle", which, false)


func _over_the_edge(boulder: Gen4Object, way: int) -> void:
	var by: Vector2i = Gen4Object.STEPS[way] * 2 * UNIT
	for left: int in 8:
		boulder.position += Vector3i(by.x, -2 * UNIT, by.y)
		await _field.ticked
	for left: int in 4:
		boulder.position.y -= 4 * UNIT
		if left < 3:
			await _field.ticked


func _settle(boulder: Gen4Object, way: int, goal: int) -> void: ## `DistWorldFallingBoulder_TickToCorrectPit`
	await _over_the_edge(boulder, way)
	var which: int = boulder.id - FIRST_BOULDER
	_world.note(&"puzzle", goal, true)
	_world.note(&"puzzle", which + BELOW, false)
	boulder.id = FIRST_SETTLED + which
	boulder.tile = boulder.ahead(way) + Vector3i(0, -4, 0)
	boulder.stay()
	_field.sound(LANDING)
	for frame: int in 32:
		await _field.ticked
		boulder.nudge.y = 0 if frame >= 7 else (UNIT if frame % 2 == 0 else -UNIT)
	_world.note(&"puzzle", GOALS[goal][0], false)
	if int(_world.kept["puzzle"]) & ALL_SETTLED == ALL_SETTLED:
		_field.state.set_flag(Gen4FieldPuzzleDistortion.PUZZLE_DONE)
	_field.run_script(GOALS[goal][1])


func _lose(boulder: Gen4Object, way: int) -> void: ## `DistWorldFallingBoulder_TickToWrongPit`: it is back on the floor above.
	await _over_the_edge(boulder, way)
	for left: int in 40:
		await _field.ticked
		boulder.position.y -= 8 * UNIT
	var which: int = boulder.id - FIRST_BOULDER
	_world.note(&"puzzle", which, true)
	_world.note(&"puzzle", which + BELOW, false)
	_field.crowd.remove(boulder)


## `EventCmdCascadeDown` and `EventCmdCascadeUp`; [param address] is their `CmdParamsCascadeBase`. For the first steps
## they go half as fast, while the picture turns into the fall, and at the very end it turns out of it.
func ride(address: int, down: bool) -> void:
	var body: Gen4Object = _field.player.body
	var data: Gen4FieldPuzzleDistortionData = _world.data
	var how: Array = RIDES[int(down)]
	var way: int = Way.WEST if down else Way.EAST
	var turn: float = TURN if down else -TURN
	var fall := Fall.new()
	fall.mount = Gen4FieldPuzzleDistortionMount.new(_field, int(down) as Gen4FieldPuzzleDistortionMount.Ride)
	fall.goal = data.square(address + 12) * UNIT
	fall.change = data.square(address + 18) * TILE
	fall.speed = data.vector(address + 24) / 2
	body.flies = true
	body.face(way)
	body.nudge = Vector3i.ZERO
	_world.walk.turn(body, turn, how[0])
	fall.mount.turn(false, how[0])
	_field.sound(FALLING)
	for left: int in how[0]:
		await _field.ticked
		_carry(fall, body, down)
	fall.speed *= 2
	fall.bob = UNIT
	fall.bobs_by = how[2]
	while fall.gone != fall.goal:
		await _field.ticked
		_carry(fall, body, down)
		if absi(fall.goal.y - fall.gone.y) == LAST_UNITS:
			fall.sway_left = 0
			fall.sway = 0
			_world.walk.turn(body, turn, how[1])
			fall.mount.turn(true, how[1])
	fall.mount.leave()
	_land(data.square(address + 6), way, down)
	_field.put({"kind": "stop_sound", "id": FALLING})
	await _field.ticked
	await _world.people.walk(body, AWAY[int(down)])


func _carry(fall: Fall, body: Gen4Object, down: bool) -> void: ## `CmdRunDataCascadeBase_Update` and what the camera does.
	for axis: int in 3:
		if fall.gone[axis] != fall.goal[axis]:
			fall.gone[axis] += fall.speed[axis]
			body.position[axis] += fall.speed[axis]
	if fall.bobs_by != 0:
		fall.bob += fall.bobs_by
		if fall.bob >= BOB_TOP or fall.bob <= UNIT:
			fall.bob = clampi(fall.bob, UNIT, BOB_TOP)
			fall.bobs_by = -fall.bobs_by
		body.jump.x = fall.bob + fall.sway
	if not fall.changed and fall.gone == fall.change:
		fall.changed = true
		_world.change_floor(down)
	_look(fall, body, down)
	fall.mount.step(fall.bob / float(UNIT) if absi(fall.goal.y - fall.gone.y) >= LAST_UNITS else 0.0)


func _look(fall: Fall, body: Gen4Object, down: bool) -> void: ## `UpdateCascadeDownCamera`, `UpdateCascadeUpCamera`
	var tiles: int = fall.gone.y / TILE
	if not down:
		if fall.leans == 0 and tiles == UP_LEAN[0]:
			fall.leans = 1
			_world.lean(Vector3i(UP_LEAN[1], UP_LEAN[2], 0), UP_LEAN[3])
		elif fall.leans == 1 and fall.mount.south < UP_SOUTH.y:
			fall.mount.south += UP_SOUTH.x
		return
	if fall.leans == 0 and tiles == DOWN_LEAN[0]:
		fall.leans = 1
		fall.sway_left = DOWN_LEAN[3] - 2
		_world.lean(Vector3i(DOWN_LEAN[1], DOWN_LEAN[2], 0), DOWN_LEAN[3])
		_world.walk.turn(body, -DOWN_TILT, DOWN_LEAN[3])
	elif fall.leans == 1 and tiles == DOWN_BACK[0]:
		fall.leans = 2
		fall.sway_left = DOWN_BACK[3] - 2
		body.face(Way.WEST)
		_world.lean(Vector3i.ZERO, DOWN_BACK[3])
		_world.walk.turn(body, DOWN_TILT, DOWN_BACK[3] - 1)
	if fall.leans == 1:
		fall.looked += 1
		if fall.looked == DOWN_TURN:
			body.face(Way.NORTH)
	if fall.sway_left > 0:
		fall.sway_left -= 1
		var steps: int = (DOWN_LEAN if fall.leans == 1 else DOWN_BACK)[3] - 2
		fall.sway += (-DOWN_SWAY if fall.leans == 1 else DOWN_SWAY) / steps
		fall.mount.south += DOWN_SOUTH[fall.leans - 1] / steps


func _land(by: Vector3i, way: int, down: bool) -> void:
	var body: Gen4Object = _field.player.body
	body.tile += Vector3i(by.x, by.y * 2, by.z)
	body.stay()
	body.face(way)
	body.turn(way)
	body.jump = Vector3i.ZERO
	body.nudge = Vector3i.ZERO
	_world.walk.stand_on(_world.walk.floor.slab_at(_world.walk.square()))
	body.flies = not down
	if down:
		_world.note(&"lifts", LIFT_BELOW, true)
		_world.lifts.bring(_field.map)
