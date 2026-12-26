class_name Gen4FieldPuzzleDistortionWalk
extends RefCounted
## The player on the Distortion World's slabs, some of which are walls and a ceiling (`player_move.c`'s Distortion
## functions). It is [member Gen4FieldPlayer.guide] while they stand on one, and the ordinary rules are left alone.

const Kind := Gen4FieldPuzzleDistortionFloor.Kind
const Way := Gen4Object.Way

## Where a step north, south, west and east leads, in whole tiles, by [enum Gen4FieldPuzzleDistortionFloor.Kind].
const STEPS: Array[Array] = [
	[Vector3i(0, 0, -1), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), Vector3i(1, 0, 0)],
	[Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)],
	[Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, -1), Vector3i(0, 0, 1)],
	[Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(-1, 0, 0), Vector3i(1, 0, 0)],
]
const FACES: Array[Array] = [ ## The picture that shows them going that way there: its card is turned.
	[Way.NORTH, Way.SOUTH, Way.WEST, Way.EAST], [Way.WEST, Way.EAST, Way.SOUTH, Way.NORTH], [Way.EAST, Way.WEST, Way.NORTH, Way.SOUTH],
	[Way.SOUTH, Way.NORTH, Way.EAST, Way.WEST],
]
const LOOKS: Array[Array] = [ ## The same for whoever is about to leap from there.
	[Way.NORTH, Way.SOUTH, Way.WEST, Way.EAST], [Way.WEST, Way.EAST, Way.NORTH, Way.SOUTH], [Way.EAST, Way.WEST, Way.NORTH, Way.SOUTH],
	[Way.SOUTH, Way.NORTH, Way.EAST, Way.WEST],
]
const WALKS: Array[int] = [Gen4ObjectAction.WALK, 105, 109, 113]
const RUNS: Array[int] = [Gen4ObjectAction.RUN, 121, 125, 129]
const HOPS: Array[int] = [Gen4ObjectAction.JUMP, 133, 137, 141] ## Onto the water and off it.
const TILTS: Array[int] = [0, 90, 270, 180, 0] ## How far the card is turned there, in degrees.
const PUFFS: Array[int] = [0, 2, 1, 3, 0] ## Which way the dust flies.
const SHUT: int = 0x8000
const SIDE: int = 32

var slab: int = 0 ## Of the floor's, as many as it has for none.
var floor: Gen4FieldPuzzleDistortionFloor
var _field: Gen4Field
var _squares := PackedByteArray()
var _turns: Dictionary[Gen4Object, Vector3] = {} ## Degrees a frame, frames left, and where it ends.


func _init(field: Gen4Field) -> void:
	_field = field


func kind() -> int: ## Of the slab the player is on, `NONE` on the ground.
	return floor.slabs[slab].kind if floor != null and slab >= 0 and slab < floor.slabs.size() else Kind.NONE


func stand_on(index: int) -> void: ## `PrepareNewCurrentFloatingPlatform`
	slab = clampi(index, 0, floor.slabs.size())
	var there: int = kind()
	_squares = _field.files.member(&"tw_arc_attr", floor.slabs[slab].squares) if there != Kind.NONE else PackedByteArray()
	_field.player.guide = self if there != Kind.NONE else null


func enter(on: Gen4FieldPuzzleDistortionFloor, index: int) -> void: ## A game that goes on, or a map just come to; below 0 to look for the slab.
	floor = on
	stand_on(index if index >= 0 else floor.slab_at(square()))
	var body: Gen4Object = _field.player.body
	body.flies = kind() != Kind.NONE
	body.tilt = TILTS[kind()]
	if kind() != Kind.NONE:
		body.moving = FACES[kind()].find(body.facing)


func enter_floor(on: Gen4FieldPuzzleDistortionFloor) -> void: ## Carried from one to the next: on none of its slabs.
	floor = on
	stand_on(floor.slabs.size())


func leave() -> void:
	_turns.clear()
	_field.player.guide = null
	_field.player.body.flies = false
	_field.player.body.tilt = 0.0


func square() -> Vector3i: ## The player's, in whole tiles.
	var tile: Vector3i = _field.player.body.tile
	return Vector3i(tile.x, tile.y / 2, tile.z)


func next(way: int) -> Vector3i:
	return square() + (STEPS[kind()][way] as Vector3i)


func ahead(way: int) -> Vector3i: ## The same as objects count: heights in halves.
	var to: Vector3i = next(way)
	return Vector3i(to.x, to.y * 2, to.z)


func heading() -> int: ## `PlayerAvatar_GetDistortionDir`
	return _field.player.body.facing if kind() == Kind.FLOOR else _field.player.body.moving


func face(way: int) -> int: ## Which picture shows them turned that way.
	return FACES[kind()][way]


func tile_ahead(way: int) -> int:
	return tile_at(next(way))


func tile_at(at: Vector3i) -> int:
	var found: int = _attributes(at)
	return Gen4FieldTiles.NONE if found < 0 else found & 0xFF


func _attributes(at: Vector3i) -> int: ## `GetCurrentFloatingPlatformTileAttributes`: below 0 outside the slab.
	if kind() == Kind.NONE or not Gen4FieldPuzzleDistortionFloor.holds(floor.slabs[slab], at):
		return -1
	var here: Dictionary = floor.slabs[slab]
	var from: Vector3i = at - (here.from as Vector3i)
	var column: int = from.x
	match int(here.kind):
		Kind.WEST:
			column = here.size.y - from.y
		Kind.EAST:
			column = from.y
		Kind.CEILING:
			column = here.size.x - from.x
	var place: int = (from.z * int(here.across) + column) * 2
	return _squares.decode_u16(place) if place + 1 < _squares.size() else -1


func collision(way: int) -> int: ## `PlayerAvatar_CheckDistortionCollision`, in [Gen4FieldPlayer]'s bits.
	var to: Vector3i = next(way)
	var found: int = _attributes(to)
	var bits: int = Gen4FieldPlayer.BLOCKED if found < 0 or found & SHUT != 0 else 0
	var body: Gen4Object = _field.player.body
	if body.meets(_field.crowd.list, Vector3i(to.x, to.y * 2, to.z)):
		bits |= Gen4FieldPlayer.SOMEONE
	var tile: int = tile_at(to)
	if _field.ground.tiles.surfable(tile):
		bits |= Gen4FieldPlayer.WATER
	if kind() == Kind.FLOOR and tile == Gen4FieldTiles.DOUBLE_JUMPS[way]:
		bits |= Gen4FieldPlayer.JUMP_TWICE
	return bits


func may_go(way: int) -> bool: ## What [method Gen4FieldPlayer.can_start] asks of somebody who walks against a wall.
	var stopped: int = collision(way)
	if stopped & ~Gen4FieldPlayer.JUMP_TWICE != 0 and kind() == Kind.FLOOR:
		var here: int = slab
		if _cross(way):
			stopped = collision(way)
			stand_on(here)
	return stopped == 0 or stopped == Gen4FieldPlayer.WATER and _swims()


func _swims() -> bool:
	return _field.player.ride == Gen4FieldPlayer.Ride.SURF


func _cross(way: int) -> bool: ## Onto the slab of the same kind beside this one.
	var to: Vector3i = next(way)
	var beside: int = floor.slab_at(to, kind())
	if _attributes(to) >= 0 or beside == floor.slabs.size():
		return false
	stand_on(beside)
	return true


func walk(way: int, runs: bool) -> void: ## `PlayerAvatar_SetMovement_DistortionFloor` and the three beside it.
	var player: Gen4FieldPlayer = _field.player
	var here: int = kind()
	var stopped: int = collision(way)
	if here == Kind.FLOOR and stopped & ~Gen4FieldPlayer.JUMP_TWICE != 0 and _cross(way):
		stopped = collision(way)
	if stopped & Gen4FieldPlayer.JUMP_TWICE != 0 and not _swims():
		player.on_foot_step = true
		player.act(Gen4ObjectAction.JUMP_TWICE + way)
	elif stopped != 0 and not (stopped == Gen4FieldPlayer.WATER and _swims()):
		_field.sound(&"SEQ_SE_DP_WALL_HIT")
		player.body.turn(way)
		player.act(Gen4ObjectAction.SPOT_SLOW + int(FACES[here][way]))
	else:
		player.on_foot_step = here == Kind.FLOOR or _swims()
		var gait: int = (RUNS if runs else WALKS)[here]
		if _swims():
			gait = Gen4ObjectAction.WALK_FAST if here == Kind.FLOOR else WALKS[here]
		player.act(gait + way)


func hop(way: int) -> int: ## The action that takes them onto the water or off it.
	return HOPS[kind()] + way


## `JumpOnFloatingPlatform`: from the ground to a wall, from one to another, or back.
func leap(row: Dictionary) -> void:
	var body: Gen4Object = _field.player.body
	while not body.ready():
		await _field.ticked
	var look: int = LOOKS[mini(kind(), Kind.CEILING)][row.way] if kind() != Kind.NONE else int(row.way)
	body.flies = true
	body.order(Gen4ObjectAction.FACE + look)
	body.face(look)
	turn(body, row.turn, row.steps)
	await _soar(body, row)
	stand_on(row.slab)
	_field.player.speed = 0
	_field.put({"kind": "field_effect", "effect": "dust", "object": body, "x": body.tile.x, "z": body.tile.z, "from_x": body.before.x, "from_z": body.before.z,
		"way": PUFFS[clampi(row.kind, 0, Kind.NONE)]})
	_field.sound(&"SEQ_SE_PL_SUTYA2")
	await _field.ticked
	while not body.ready():
		await _field.ticked
	body.order(Gen4ObjectAction.FACE + int(row.facing))


func _soar(body: Gen4Object, row: Dictionary) -> void: ## `TickJumpOnFloatingPlatformMovementAnimation`
	var steps: int = row.steps
	var by: Vector3i = row.by
	var gone := Vector3i.ZERO
	for step: int in steps:
		if step > 0:
			await _field.ticked
		for axis: int in 3:
			var part: int = by[axis] * Gen4FieldGround.TILE / steps
			body.position[axis] += part
			gone[axis] += absi(part)
			var span: int = Gen4FieldGround.TILE / (2 if axis == Vector3i.AXIS_Y else 1)
			if gone[axis] >= span:
				gone[axis] -= span
				body.tile[axis] += signi(by[axis])
		var high: int = Gen4ObjectAction.HEIGHTS[mini((step + 1) * 16 / steps, Gen4ObjectAction.HEIGHTS.size() - 1)] * Gen4Object.UNIT
		body.jump[int(row.axis)] = 0 if step == steps - 1 else (-high if row.inverted else high)
	body.stay()
	body.ends = true
	body.face(row.facing)
	body.set_pace(Gen4Object.Pace.STILL)


func turn(who: Gen4Object, by: float, steps: int) -> void: ## `RotateMapObject`, in degrees.
	var from: float = _turns[who].z if _turns.has(who) else who.tilt
	who.tilt = from
	_turns[who] = Vector3(by / steps, steps, fposmod(from + by, 360.0))


func step() -> void: ## `TickAllMapObjectRotators`
	for who: Gen4Object in _turns.keys():
		var turning: Vector3 = _turns[who]
		turning.y -= 1.0
		who.tilt = turning.z if turning.y <= 0.0 else fposmod(who.tilt + turning.x, 360.0)
		if turning.y <= 0.0:
			_turns.erase(who)
		else:
			_turns[who] = turning
