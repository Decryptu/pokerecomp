class_name Gen4Object
extends RefCounted
## One person or thing of the map, the player included (`map_object.c`, `map_object_move.c`): where it is, what it
## is doing, and what a renderer needs to show it. Lengths are 20.12 numbers, 16 units a tile.

enum Way { NORTH, SOUTH, WEST, EAST }

## What a renderer animates by, `unk_A0`: standing, then a step in 32, 16, 8, 4 and 2 frames, the bike's three
## uneven gaits, running, and the long jump of a ramp.
enum Pace { STILL, SLOWER, SLOW, NORMAL, FAST, FASTER, GEAR_THREE, GEAR_FOUR, GEAR_MIDDLE, RUN, LEAP }

const NO_WAY: int = -1
const STEPS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]
const PLAYER: int = 0xFF
const CAMERA: int = 0xF1
const FOLLOWER: int = 0xF2
const MATE: int = 0xFD ## HeartGold's Pokémon behind the player.
const UNIT: int = 0x1000
const ELSEWHERE: int = 0xFFFF ## The script of an event that stands for a neighbour map's object.

const OUT_OF_RANGE: int = 1 ## The bits of [method collision].
const WALL: int = 2
const STEEP: int = 4
const SOMEONE: int = 8

var id: int = 0
var map: int = 0
var gfx: int = 0
var movement: int = 0 ## Its movement type.
var trainer: int = 0 ## Its trainer type.
var flag: int = 0
var script_id: int = 0
var data := PackedInt32Array([0, 0, 0])
var range_x: int = -1
var range_z: int = -1
var first_way: int = Way.SOUTH
var first := Vector3i.ZERO ## Tiles, the height counted in halves.
var before := Vector3i.ZERO ## The square being left.
var tile := Vector3i.ZERO
var facing: int = Way.SOUTH
var moving: int = Way.SOUTH

var position := Vector3i.ZERO
var jump := Vector3i.ZERO ## Above the shadow.
var nudge := Vector3i.ZERO ## Moves the picture alone.
var tilt: float = 0.0 ## Degrees its picture is turned by, to the right: in the Distortion World.
var sink: int = 0 ## Into mud or snow, below 0.
var pace: int = Pace.STILL
var frame: int = 0 ## Steps spent at [member pace].

var walking: bool = false ## Between two squares of its own movement type.
var held: bool = false ## An action was given to it from outside.
var done: bool = false ## The action it was given is over.
var paused: bool = false
var hidden: bool = false
var way_locked: bool = false
var frozen: bool = false ## Its animation stands still.
var solid: bool = true
var persistent: bool = false ## Outlives its map.
var on_plates: bool = false ## Rides moving ground.
var flies: bool = false ## Its height is not taken from the ground.
var dry_feet: bool = false ## Does not sink into the ground.
var on_bridge: bool = false
var no_shadow: bool = false
var gilt: bool = false ## A statue in gold.
var disguise: int = -1 ## Under snow, sand, a rock or grass, from 0, until a trainer springs out.
var lost: bool = false ## Its ground is not loaded, so it waits.
var no_ground: bool = false
var starts: bool = false ## A step, or a jump, has just begun, or ended.
var leaps: bool = false
var ends: bool = false
var lands: bool = false
var under: int = Gen4FieldTiles.NONE ## The square's behaviour, and the last one's.
var under_before: int = Gen4FieldTiles.NONE

var action: int = Gen4ObjectAction.NONE
var action_step: int = 0
var work := PackedInt32Array([0, 0, 0, 0, 0, 0])
var mind := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0]) ## What its movement type remembers.
var watch := PackedInt32Array([0, 0, 0, 0, 0, 0, 0]) ## What a trainer that turns on the spot remembers.


static func from_event(row: Dictionary, header: int) -> Gen4Object:
	var out := Gen4Object.new()
	out.read_event(row, header)
	return out


func read_event(row: Dictionary, header: int) -> void:
	id = row.id
	map = header
	gfx = row.gfx
	movement = row.movement
	trainer = row.trainer
	flag = row.flag
	script_id = row.script
	data = PackedInt32Array(Array(row.data))
	range_x = row.range_x
	range_z = row.range_z
	first_way = row.facing
	first = Vector3i(row.x, int(row.y) >> 15, row.z)
	put(first, row.facing)
	position.y = row.y
	no_ground = true
	lost = true


func put(square: Vector3i, way: int) -> void: ## `MapObject_SetPosDirFromCoords`
	tile = square
	before = square
	position = Vector3i(Gen4FieldGround.centre(square.x), square.y * 0x8000, Gen4FieldGround.centre(square.z))
	facing = way
	settle()


func settle() -> void:
	starts = true
	walking = false
	ends = false
	drop_action()


func drop_action() -> void: ## `sub_020656DC`
	held = false
	done = true
	action = Gen4ObjectAction.NONE
	action_step = 0


func face(way: int) -> void:
	if not way_locked:
		facing = way


func turn(way: int) -> void:
	face(way)
	moving = way


func set_pace(value: int) -> void:
	if pace != value:
		frame = 0
	pace = value


func step_towards(way: int) -> void: ## The square changes at once: the picture follows.
	before = tile
	tile += Vector3i(STEPS[way].x, 0, STEPS[way].y)


func advance(ground: Gen4FieldGround, way: int, distance: int) -> void: ## A frame's part of a step.
	position += Vector3i(STEPS[way].x, 0, STEPS[way].y) * distance
	find_ground(ground)


func stay() -> void: ## `MapObject_UpdateCoords`
	before = tile


func ahead(way: int) -> Vector3i:
	return tile + Vector3i(STEPS[way].x, 0, STEPS[way].y)


func ready() -> bool: ## `LocalMapObj_IsAnimationSet`: it can be told what to do.
	return not walking and (not held or done)


func finished() -> bool: ## `LocalMapObj_CheckAnimationFinished`
	return not held or done


func order(value: int) -> void: ## `LocalMapObj_SetAnimationCode`
	intend(value)
	held = true


func intend(value: int) -> void: ## The same from its own movement type.
	action = value
	action_step = 0
	done = false


## `sub_020656AC`: gives it back to its movement type once the order is carried out.
func release() -> bool:
	if not held:
		return true
	if not done:
		return false
	held = false
	done = false
	return true


func find_ground(ground: Gen4FieldGround) -> bool: ## `MapObject_RecalculateObjectHeight`
	if flies:
		no_ground = false
		return false
	var found: int = ground.height(position.y, position.x, position.z)
	no_ground = found == Gen4FieldGround.NO_HEIGHT or ground.on_plate and not on_plates
	if no_ground:
		return false
	position.y = found
	before.y = tile.y
	tile.y = found >> 15
	return true


func level() -> int: ## `sub_020630DC`: how high it stands, in halves.
	return position.y >> 15


func feel(ground: Gen4FieldGround) -> bool: ## `MapObject_SetTileBehaviors`
	under_before = ground.behaviour(before.x, before.z)
	under = ground.behaviour(tile.x, tile.z)
	lost = under == Gen4FieldTiles.NONE and not flies
	return not lost


func on_water(ground: Gen4FieldGround, square: int) -> bool:
	return not on_bridge if ground.tiles.bridge_over_water(square) else ground.tiles.surfable(square)


func on_sand(square: int) -> bool:
	return not on_bridge if Gen4FieldTiles.bridge_over_sand(square) else Gen4FieldTiles.sand(square)


func on_snow(square: int) -> bool:
	return not on_bridge if Gen4FieldTiles.bridge_over_snow(square) else Gen4FieldTiles.snow(square)


func at_home() -> bool: ## On the square of its event.
	return tile.x == first.x and tile.z == first.z


func outside_range(x: int, z: int) -> bool:
	return range_x != -1 and absi(x - first.x) > range_x or range_z != -1 and absi(z - first.z) > range_z


## What keeps it from walking one square that way (`sub_02063E18`), as the bits above.
func collision(ground: Gen4FieldGround, others: Array[Gen4Object], way: int) -> int:
	return collision_at(ground, others, ahead(way), way)


func collision_at(ground: Gen4FieldGround, others: Array[Gen4Object], to: Vector3i, way: int) -> int:
	var bits: int = OUT_OF_RANGE if outside_range(to.x, to.z) else 0
	var terrain: int = ground.collision(position.y, to.x, to.z, id == PLAYER)
	if terrain != 0:
		bits |= WALL
	if terrain & Gen4FieldGround.TOO_STEEP != 0:
		bits |= STEEP
	if walled(ground, to, way):
		bits |= WALL
	return bits | SOMEONE if meets(others, to) else bits


func walled(ground: Gen4FieldGround, to: Vector3i, way: int) -> bool: ## `sub_02064004`
	if flies:
		return false
	var next: int = ground.behaviour(to.x, to.z)
	return next == Gen4FieldTiles.NONE or Gen4FieldTiles.walls(under, way) or Gen4FieldTiles.walls(next, opposite(way))


func meets(others: Array[Gen4Object], to: Vector3i) -> bool: ## `sub_02063F00`: a square being left is still taken.
	for other: Gen4Object in others:
		if other == self or not other.solid or absi(other.tile.y - to.y) >= 2:
			continue
		if other.tile.x == to.x and other.tile.z == to.z or other.before.x == to.x and other.before.z == to.z:
			return true
	return false


static func opposite(way: int) -> int:
	return way ^ 1 if way >= 0 else way


static func way_between(from: Vector3i, to: Vector3i) -> int: ## `GetDirectionBetweenPoints`: sideways first.
	if from.x != to.x:
		return Way.WEST if from.x > to.x else Way.EAST
	return Way.NORTH if from.z > to.z else Way.SOUTH


func to_dict() -> Dictionary: ## `MapObject_Save`
	return {
		"id": id, "map": map, "gfx": gfx, "movement": movement, "trainer": trainer, "flag": flag, "script_id": script_id, "data": Array(data),
		"range_x": range_x, "range_z": range_z, "first_way": first_way, "first": [first.x, first.y, first.z], "tile": [tile.x, tile.y, tile.z],
		"facing": facing, "hidden": hidden, "solid": solid, "persistent": persistent, "way_locked": way_locked, "on_bridge": on_bridge, "flies": flies, "gilt": gilt,
		"mind": Array(mind), "watch": Array(watch), "disguise": disguise,
	}


static func from_dict(row: Dictionary) -> Gen4Object:
	var out := Gen4Object.new()
	out.restore(row)
	return out


func restore(row: Dictionary) -> void: ## What [method to_dict] gave.
	for key: String in ["id", "map", "gfx", "movement", "trainer", "flag", "script_id", "range_x", "range_z", "first_way"]:
		set(key, int(row.get(key, 0)))
	for key: String in ["hidden", "solid", "persistent", "way_locked", "on_bridge", "flies", "gilt"]:
		set(key, bool(row.get(key, false)))
	data = PackedInt32Array(Array(row.get("data", [0, 0, 0])))
	mind = PackedInt32Array(Array(row.get("mind", mind)))
	watch = PackedInt32Array(Array(row.get("watch", watch)))
	disguise = int(row.get("disguise", -1))
	first = _square(row.get("first", []))
	put(_square(row.get("tile", [])), int(row.get("facing", Way.SOUTH)))
	no_ground = true
	lost = true


static func _square(row: Array) -> Vector3i:
	return Vector3i(int(row[0]), int(row[1]), int(row[2])) if row.size() == 3 else Vector3i.ZERO
