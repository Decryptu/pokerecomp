class_name Gen5Actor
extends Gen4Object
## One person or thing of a zone, the player included, whose `tile.y` counts halves of a tile; on a rail in zones that have some.

const RAIL_MINDS: Dictionary[int, int] = { ## Movement types on rails, and the same ones on squares.
	69: 0, 70: 2, 71: 6, 72: 7, 73: 8, 74: 9, 75: 10, 76: 11, 77: 12, 78: 13, 79: 45, 80: 46, 81: 3, 82: 4, 83: 4, 84: 20,
}
const ELBOW: float = 8.0 ## Units that one keeps from the others on a rail.

var rail: bool = false ## [member place] says where it is.
var place := Vector3i.ZERO ## See [Gen5Rails].
var place_before := Vector3i.ZERO
var spot := Vector3i.ZERO
var rails: Gen5Rails = null
var glide: Gen5ActorGlide = null ## Whoever moves it meanwhile.
var dustless: bool = false ## Raises none where it lands.
var fleeting: bool = false ## No saved game keeps it, since its place puts it there again.
var shadeless: bool = false ## Casts no shadow, wherever it is.
var shaded: bool = false ## Stands in the shade, where another light falls on it.
var size := Vector2i.ONE ## The squares it takes, to the east and to the north.


static func from_row(row: Dictionary, zone: int) -> Gen5Actor:
	var out := Gen5Actor.new()
	out.read_event(row, zone)
	if row.get("rail", false):
		out.set_rail(Vector3i(row.line, row.front, row.side))
		out.first = out.place
		out.movement = RAIL_MINDS.get(out.movement, out.movement)
	return out


static func from_saved(row: Dictionary) -> Gen5Actor:
	var out := Gen5Actor.new()
	out.restore(row)
	var on: Array = row.get("rail", [])
	if on.size() == 3:
		out.set_rail(Vector3i(int(on[0]), int(on[1]), int(on[2])))
	return out


func grid() -> Vector3i: ## As scripts count: whole tiles upwards too.
	return Vector3i(tile.x, position.y >> 16, tile.z)


func looks(which: int) -> Vector3: ## Where a way leads from here: rails wind.
	return rails.facing(spot, which) if rail and rails != null else Vector3(STEPS[which].x, 0.0, STEPS[which].y)


func square_ahead(ground: Gen5FieldGround, way: int) -> int: ## `FieldActor_GetTileTypeInDirection`
	if rail and rails != null:
		return rails.square(rails.next(place, Gen5Rails.WAYS[way]))
	return ground.square(grid() + Vector3i(STEPS[way].x, 0, STEPS[way].y))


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
		lost = rails == null
		under_before = under
		under = Gen5FieldTiles.NOWHERE if lost else rails.square(place)
		return not lost
	var here: Vector2i = (ground as Gen5FieldGround).feel(Vector3i(Gen4FieldGround.centre(tile.x), position.y, Gen4FieldGround.centre(tile.z)))
	under_before = (ground as Gen5FieldGround).feel(Vector3i(Gen4FieldGround.centre(before.x), position.y, Gen4FieldGround.centre(before.z))).y
	under = here.y
	lost = here.x == Gen4FieldGround.NO_HEIGHT and not flies
	return not lost


func advance(ground: Gen4FieldGround, way: int, distance: int) -> void:
	if not rail or rails == null:
		super(ground, way, distance)
		return
	spot = rails.moved(spot, Gen5Rails.WAYS[way], distance / UNIT)
	position = Vector3i(rails.position(spot) * UNIT)


func step_towards(way: int) -> void:
	if not rail or rails == null:
		super(way)
		return
	place_before = place
	place = rails.next(place, Gen5Rails.WAYS[way])
	_note_tile()


func stay() -> void:
	if rail and rails != null and place != place_before:
		place = Gen5Rails.whole(spot)
		place_before = place
		spot.y = Gen5Rails.spot(Vector3i(0, roundi(spot.y / float(Gen5Rails.STEP)), 0)).y
		_note_tile()
	super()


func _note_tile() -> void:
	before = tile
	var at: Vector3i = Vector3i(rails.position(Gen5Rails.spot(place)) * UNIT)
	tile = Vector3i(at.x >> 16, at.y >> 15, at.z >> 16)


func collision(ground: Gen4FieldGround, others: Array[Gen4Object], way: int) -> int: ## `RailActor_GetHitBitsDirection`
	if not rail or rails == null:
		return super(ground, others, way)
	var to: Vector3i = rails.next(place, Gen5Rails.WAYS[way])
	if to == place or not rails.holds(place) or not rails.holds(to):
		return STEEP if id == PLAYER else STEEP | OUT_OF_RANGE
	var bits: int = OUT_OF_RANGE if id != PLAYER and (to.x != place.x or _strays(to)) else 0
	if Gen5FieldTiles.has(rails.square(to), Gen5FieldTiles.Flag.WALL):
		bits |= WALL
	for other: Gen5Actor in others:
		if other != self and other.near_on_rail(rails, to):
			return bits | SOMEONE
	return bits


func _strays(to: Vector3i) -> bool: ## `RailActor_IsOutsideWalkArea`
	return range_x >= 0 and absi(to.z - first.z) > range_x or range_z >= 0 and absi(to.y - first.y) > range_z


func at_home() -> bool:
	return place == first if rail else super()


func near_on_rail(on: Gen5Rails, at: Vector3i) -> bool: ## `FieldRailSystem_IsPositionNear`: in the way of whoever stands there.
	if not rail or not solid or on == null:
		return false
	var to: Vector3 = on.position(Gen5Rails.spot(at))
	for mine: Vector3i in [place, place_before]:
		var away: Vector3 = on.position(Gen5Rails.spot(mine)) - to
		if absf(away.y) < ELBOW and Vector2(away.x, away.z).length() < ELBOW:
			return true
	return false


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


func set_rail(at: Vector3i) -> void: ## `RailUnit_SetRailPosition`
	rail = true
	place = at
	place_before = at
	lost = true
	lie_on(rails)


func lie_on(on: Gen5Rails) -> void:
	rails = on
	if not rail or on == null or place.x >= on.lines.size():
		return
	spot = Gen5Rails.spot(Vector3i(place.x, mini(place.y, on.lines[place.x].length / Gen5Rails.STEP - 1), place.z))
	position = Vector3i(on.position(spot) * UNIT)
	_note_tile()
	before = tile


func to_dict() -> Dictionary:
	return super().merged({"rail": [place.x, place.y, place.z] if rail else []})
