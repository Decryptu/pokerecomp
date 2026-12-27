class_name Gen5Actor
extends Gen4Object
## One person or thing of a zone, the player included. As Generation 4's, whose `tile.y` counts halves of a tile, with
## a place on the rails of the zones that have some.

var rail: bool = false ## [member line], [member front] and [member side] say where it is, the last two in sixteenths of a tile.
var line: int = 0
var front: int = 0
var side: int = 0
var glide: Gen5ActorGlide = null ## Whoever moves it meanwhile.
var dustless: bool = false ## Raises none where it lands.
var size := Vector2i.ONE ## The squares it takes, to the east and to the north.


static func from_row(row: Dictionary, zone: int) -> Gen5Actor:
	var out := Gen5Actor.new()
	out.read_event(row, zone)
	if row.get("rail", false):
		out.set_rail(row.line, row.front, row.side)
	return out


static func from_saved(row: Dictionary) -> Gen5Actor:
	var out := Gen5Actor.new()
	out.restore(row)
	var on: Array = row.get("rail", [])
	if on.size() == 3:
		out.set_rail(int(on[0]), int(on[1]), int(on[2]))
	return out


func grid() -> Vector3i: ## As scripts count: whole tiles upwards too.
	return Vector3i(tile.x, position.y >> 16, tile.z)


func put_on_grid(square: Vector3i, way: int) -> void:
	put(Vector3i(square.x, square.y * 2, square.z), way)
	no_ground = true


func stand_at(place: Vector3i, on_ground: bool) -> void: ## Wherever that is in 20.12, its square follows.
	position = place
	tile = Vector3i(place.x >> 16, place.y >> 15, place.z >> 16)
	before = tile
	starts = on_ground


func find_ground(ground: Gen4FieldGround) -> bool: ## `CheckRecalcActorY`
	if rail or flies:
		no_ground = false
		return false
	return super(ground)


func feel(ground: Gen4FieldGround) -> bool: ## `FieldActor_CacheTerrainInfo`
	if rail:
		lost = false
		return true
	var here: Vector2i = (ground as Gen5FieldGround).feel(Vector3i(Gen4FieldGround.centre(tile.x), position.y, Gen4FieldGround.centre(tile.z)))
	under_before = (ground as Gen5FieldGround).feel(Vector3i(Gen4FieldGround.centre(before.x), position.y, Gen4FieldGround.centre(before.z))).y
	under = here.y
	lost = here.x == Gen4FieldGround.NO_HEIGHT and not flies
	return not lost


func collision_at(ground: Gen4FieldGround, others: Array[Gen4Object], to: Vector3i, way: int) -> int: ## `ActorRouteCollCheck`
	return stopped_at(ground, others, position, to, way)


func stopped_at(ground: Gen4FieldGround, others: Array[Gen4Object], from: Vector3i, to: Vector3i, way: int) -> int: ## As if it stood there.
	var land: Gen5FieldGround = ground
	var bits: int = OUT_OF_RANGE if outside_range(to.x, to.z) else 0
	bits |= land.stops(from, way, size)
	var there: int = land.height(position.y, Gen4FieldGround.centre(to.x), Gen4FieldGround.centre(to.z))
	var top: int = position.y if there == Gen4FieldGround.NO_HEIGHT else there
	return bits | SOMEONE if meets(others, Vector3i(to.x, top >> 15, to.z)) else bits


func meets(others: Array[Gen4Object], to: Vector3i) -> bool: ## `CheckActorNewPositionOtherActorCollision`
	for other: Gen5Actor in others:
		if other != self and other.solid and not other.rail and (other.covers(other.tile, to, size) or other.covers(other.before, to, size)):
			return true
	return false


func covers(stands: Vector3i, to: Vector3i, with: Vector2i = Vector2i.ONE) -> bool: ## Where it stands reaches into that place, on the same floor.
	return (stands.y >> 1 == to.y >> 1 and to.x < stands.x + size.x and to.x + with.x > stands.x
		and to.z > stands.z - size.y and to.z - with.y < stands.z)


func finished() -> bool:
	return glide == null and super()


func set_rail(on_line: int, along: int, across: int) -> void:
	rail = true
	line = on_line
	front = along
	side = across


func to_dict() -> Dictionary:
	return super().merged({"rail": [line, front, side] if rail else []})
