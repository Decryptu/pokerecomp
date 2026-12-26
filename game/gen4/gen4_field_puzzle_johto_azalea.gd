class_name Gen4FieldPuzzleJohtoAzalea
extends Gen4FieldPuzzleJohto
## Azalea Gym's Spinarak carts (`azalea.c`): `carts` holds the station each of the four stands at, `switches` a bit
## for each of the two switches, which send the carts of the second room along other rails.

const CART: int = 118
const FIRST_STATIONS: Array[int] = [0, 1, 2, 7]
const SOUTHBOUND: Array[int] = [3, 4, 5, 9, 10, 11] ## The stations a ride leaves backwards from.
const TABLE: int = 0x0225735C ## Where `table/spinarak_rails` lies, which its pointers count from.
const ROUTES: int = 0x248 ## `sSpinarakRoutes_Froms`: a pointer for each station, to a route for each [member kept]`.switches`.
const STATIONS: int = 0x278 ## `sSpinarakInitialPositions`
const SWITCHED: Array[Array] = [[116, 117], [115, 122]] ## What shows how each switch is set.
const SWITCHES: int = PROP + 4 ## The first tag of those, eight for each model.
const SPEED: float = 2.0 ## Units a frame.
const HOLD_STILL: int = 73 ## Of [Gen4ObjectAction]: the picture stops, and moves again.
const MOVE_AGAIN: int = 74
const BEFORE: int = 5 ## Frames before the cart sets off, and after it stops.
const AFTER: int = 9
const JOLTS: int = 4


func begin(_how: int) -> void:
	kept["carts"] = FIRST_STATIONS.duplicate()
	kept["switches"] = 0


func enter() -> void:
	for cart: int in FIRST_STATIONS.size():
		field.props.add(PROP + cart, CART, _cart_at(_square(STATIONS + _station_of(cart) * 4)))
	for which: int in SWITCHED.size():
		for index: int in 2:
			field.props.hold_all(field.ground, SWITCHED[which][index], _switch_tag(which, index))
		_show_switch(which)


func _station_of(cart: int) -> int:
	return int(kept.carts[cart])


func _table() -> PackedByteArray:
	return Gen4Tables.of(field.files, &"spinarak_rails")


func _square(at: int) -> Vector2i:
	return Vector2i(_table().decode_u16(at), _table().decode_u16(at + 2))


static func _cart_at(square: Vector2) -> Vector3:
	return Vector3(square.x * 16.0 + 8.0, 0.0, square.y * 16.0)


func rails(station: int) -> Dictionary: ## `{to, squares}`: where a ride from there ends, and over which squares.
	var table: PackedByteArray = _table()
	var route: int = table.decode_u32(ROUTES + station * 4) - TABLE + int(kept.switches) * 8
	var squares: Array[Vector2i] = []
	for node: int in table.decode_u16(route):
		squares.append(_square(table.decode_u32(route + 4) - TABLE + node * 4))
	if station in SOUTHBOUND:
		squares.reverse()
	return {"to": table.decode_u16(route + 2), "squares": squares}


func _switch_tag(which: int, index: int) -> int:
	return SWITCHES + (which * 2 + index) * 8


func _show_switch(which: int) -> void:
	for index: int in 2:
		for tag: int in range(_switch_tag(which, index), _switch_tag(which, index) + 8):
			field.props.play(tag, int(kept.switches) >> which & 1, &"", 0)


func flip(which: int) -> void: ## `FlipAzaleaGymSwitch`
	kept["switches"] = int(kept.switches) ^ 1 << which
	field.sound(&"SEQ_SE_DP_KI_GASYAN")
	_show_switch(which)
	await field.ticked
	while field.sounds(&"effect"):
		await field.ticked


func work(station: int = 0) -> void: ## `BeginAzaleaGymSpinarakRide`
	var cart: int = range(FIRST_STATIONS.size()).find_custom(func(which: int) -> bool: return _station_of(which) == station)
	if cart < 0:
		return
	var route: Dictionary = rails(station)
	var way: int = Gen4Object.Way.SOUTH if station in SOUTHBOUND else Gen4Object.Way.NORTH
	await companion_settles()
	await order(Gen4ObjectAction.WALK + way)
	field.player.body.order(HOLD_STILL)
	await field.wait(BEFORE)
	field.props.play(PROP + cart, 0, &"SEQ_SE_GS_ITOMARU_ROBO", 0)
	for leg: int in range(1, route.squares.size()):
		await _roll(cart, route.squares[leg - 1], route.squares[leg], way)
	kept.carts[cart] = route.to
	field.props.rest(PROP + cart)
	field.put({"kind": "stop_sound", "id": &"SEQ_SE_GS_ITOMARU_ROBO"})
	await field.ticked
	_arrive(route.squares[-1], way)
	await _jolt()
	await field.wait(AFTER)
	await order(Gen4ObjectAction.WALK + way)
	if companion() != null:
		companion().release()


func _roll(cart: int, from: Vector2i, to: Vector2i, way: int) -> void: ## Case 5 of `SysTask_DoSpinarakRide`: straight on, whatever the angle.
	var leg := Vector2(to - from)
	var step: Vector2 = leg.normalized() * SPEED / 16.0
	var frames: int = ceili(leg.length() / step.length() - 0.001)
	for frame: int in range(1, frames + 1):
		await field.ticked
		var square: Vector2 = Vector2(to) if frame == frames else Vector2(from) + step * frame
		field.props.move(PROP + cart, _cart_at(square))
		for who: Gen4Object in riders():
			who.position = Vector3i(_middle(square.x), 0, _middle(square.y + _half(who, way)))


static func _middle(tiles: float) -> int:
	return roundi((tiles + 0.5) * Gen4FieldGround.TILE)


func _half(who: Gen4Object, way: int) -> int: ## The player stands on the half that goes first, south being the further one.
	return int((who == field.player.body) == (way == Gen4Object.Way.SOUTH))


func _arrive(square: Vector2i, way: int) -> void:
	for who: Gen4Object in riders():
		who.tile = Vector3i(square.x, 0, square.y + _half(who, way))
		who.stay()
	field.player.body.order(MOVE_AGAIN)


func _jolt() -> void: ## The camera goes to and fro.
	var by: int = Gen4Object.UNIT if field.player.body.facing == Gen4Object.Way.SOUTH else -Gen4Object.UNIT
	for jolt: int in JOLTS:
		await field.ticked
		field.put({"kind": "camera_shift", "by": Vector3i(0, 0, by if jolt % 2 == 0 else 0)})
		await field.ticked
