class_name Gen5FieldRails
extends RefCounted
## The rails of the zone where people are: where these begin and end, who stands on them, and the slides down their
## edges (`map_no_grid_mapper.c`, `map_control_hybrid.c`, `gimmick_rail_slip_down.c`).

const JOINTS: Array[int] = [0x28, 0xA3] ## Squares from which one steps between the ground and a rail.
const EDGES: Array[int] = [0xA0, 0xA1]
const NONE: int = 0xFFFF
const ZONE_BITS: int = 0x7FF
const REACH := Vector3(0.0, 4.0, 0.0)
const BOTTOM: float = -10.0
const SLOPE: float = 0x127B / 4096.0
const SPEED: float = 8.0
const DUST_EVERY: int = 2
const SOUND_SLIDE: StringName = &"SEQ_SE_FLD_92"

var here: Gen5Rails = null ## Null in most zones.
var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field


## The number that a table of zones, eleven bits each below its own five, gives to a zone, or -1.
static func number_of(files: Gen4Files, table: StringName, zone: int) -> int:
	var rows: PackedByteArray = files.member(table)
	for at: int in range(0, rows.size() - 1, 2):
		if rows.decode_u16(at) & ZONE_BITS == zone:
			return rows.decode_u16(at) >> 11
	return -1


static func of_zone(files: Gen4Files, zone: int) -> Gen5Rails:
	var header: PackedByteArray = _header(files, zone)
	if header.is_empty() or header.decode_u16(0) == NONE:
		return null
	var number: int = header.decode_u16(0)
	return Gen5Rails.parse(files.member(&"rail_data", number), files.member(&"rail_data", number + files.count(&"rail_data") / 2))


static func _header(files: Gen4Files, zone: int) -> PackedByteArray:
	var number: int = number_of(files, &"table/zone_rails", zone)
	return files.member(&"rail_headers", number) if number >= 0 else PackedByteArray()


static func lands_on(files: Gen4Files, zone: int) -> bool: ## Whether one arrives in a zone on a rail, by air or by water.
	var zones: PackedByteArray = Gen5Tables.of(files, &"rail_landings")
	return range(0, zones.size(), 2).any(func(at: int) -> bool: return zones.decode_u16(at) == zone)


func enter_zone() -> void:
	here = of_zone(_field.files, _field.zone)
	_field.ground.rails = here
	_field.player.body.rails = here


func camera_areas() -> PackedByteArray: ## Of the zone, whether it has rails or not.
	var number: int = number_of(_field.files, &"table/zone_camera_areas", _field.zone)
	if number >= 0:
		return _field.files.member(&"camera_areas", number)
	var header: PackedByteArray = _header(_field.files, _field.zone)
	if header.is_empty() or header.decode_u16(2) == NONE:
		return PackedByteArray()
	return _field.files.member(&"scene_areas", header.decode_u16(2))


func ahead(who: Gen5Actor, way: int) -> Vector3i:
	return here.next(who.place, Gen5Rails.WAYS[way]) if here != null else who.place


func at(place: Vector3i) -> Gen5Actor: ## Whoever stands there, the player left out.
	for who: Gen5Actor in _field.crowd.list:
		if who != _field.player.body and who.near_on_rail(here, place):
			return who
	return null


func stops(who: Gen5Actor, way: int) -> bool:
	return who.collision(_field.ground, _field.crowd.list, way) & ~Gen4Object.OUT_OF_RANGE != 0


func set_open(line: int, on: bool) -> void:
	if on:
		here.closed.erase(line)
	else:
		here.closed[line] = true


func counted(who: Gen5Actor) -> Vector3i: ## As scripts count: from the left edge.
	return Vector3i(who.place.x, who.place.y, here.from_edge(who.place)) if who.rail and here != null else who.place


func from_counted(zone: int, line: int, along: int, aside: int) -> Vector3i:
	var there: Gen5Rails = here if zone == _field.zone else of_zone(_field.files, zone)
	return there.by_edge(line, along, aside) if there != null else Vector3i(line, along, aside)


## From a joint, the player walks on over the ground, or over a rail, where the other one ends.
func change_over(way: int) -> void:
	var body: Gen5Actor = _field.player.body
	if here == null or way < 0 or not body.ready() or Gen5FieldTiles.kind(body.under) not in JOINTS or not Gen5FieldTiles.shut(_field.player.square_ahead(way)):
		return
	change(way)


func change(way: int) -> void: ## The same wherever they stand (`FieldMapControlHybrid_ReplacePlayer`).
	var body: Gen5Actor = _field.player.body
	if body.rail:
		_step_off(body, way)
		return
	var foot: Vector3 = Vector3(body.position) / Gen5Rails.FX
	var place: Vector3i = here.met(foot - REACH, foot + REACH)
	if place.x >= 0 and here.next(place, Gen5Rails.WAYS[way]) != place:
		body.set_rail(place)
		_field.player.forget_ground()


func _step_off(body: Gen5Actor, way: int) -> void:
	var step: Vector2i = Gen4Object.STEPS[way] * Gen4FieldGround.TILE
	if Gen5FieldTiles.shut(_field.ground.feel(body.position + Vector3i(step.x, 0, step.y)).y):
		return
	body.rail = false
	body.stand_at(body.position, true)
	_field.player.forget_ground()
	_field.camera.set_setup(_field.header.camera)


func slip_down(way: int) -> bool: ## `CheckRailSlipdownEvent`: over the edge that the player leans against.
	var body: Gen5Actor = _field.player.body
	if way != Gen4Object.Way.SOUTH or here == null or Gen5FieldTiles.kind(body.under) not in EDGES or not stops(body, way):
		return false
	_field.run_task(_slip)
	return true


func _slip() -> void:
	var body: Gen5Actor = _field.player.body
	var was: Array[Vector3] = [_field.camera.eye, _field.camera.aim]
	_field.player.stop()
	slide_down(body, body.facing)
	if body.glide != null:
		_field.camera.slide_with(was, body.glide.length())
	while body.glide != null:
		await _field.ticked
	_field.put({"kind": "stop_sound", "id": SOUND_SLIDE})
	_field.player.forget_move()
	_field.camera.areas.on = true


func slide_down(who: Gen5Actor, way: int) -> void: ## Down to the rail below, where there is one.
	if here == null or not who.rail:
		return
	var out: Vector3 = here.facing(who.spot, way)
	out = Vector3(out.x, 0.0, out.z).normalized()
	var from: Vector3 = here.position(who.spot) + out * Gen5Rails.STEP
	var deep: float = from.y - BOTTOM
	var landing: Vector3i = _landing(here.met(from, from + out * deep * SLOPE + Vector3.DOWN * deep))
	if landing.x < 0:
		return
	who.set_rail(landing)
	var to: Vector3i = who.position
	who.position = Vector3i(from * Gen5Rails.FX)
	who.glide = Gen5ActorGlide.along(who, to, ceili(from.distance_to(Vector3(to) / Gen5Rails.FX) / SPEED))
	who.glide.dust_every = DUST_EVERY
	_field.sound(SOUND_SLIDE)


func _landing(place: Vector3i) -> Vector3i: ## The first free step from a little to the right.
	if place.x < 0:
		return place
	var wide: int = here.rows_wide(place)
	for aside: int in range(mini(place.z + 2, wide) - 1, -wide - 1, -1):
		var there := Vector3i(place.x, place.y, aside)
		if not Gen5FieldTiles.has(here.square(there), Gen5FieldTiles.Flag.WALL):
			return there
	return Vector3i(-1, 0, 0)
