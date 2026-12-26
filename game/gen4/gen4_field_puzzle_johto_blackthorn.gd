class_name Gen4FieldPuzzleJohtoBlackthorn
extends Gen4FieldPuzzleJohto
## Blackthorn Gym's three platforms on the lava (`blackthorn.c`), each with three plates on its floor: one turns it a
## quarter to the right, the others send it to its own right or left. `at` holds `[x, z, quarters]` of each.
## Squares are counted from the middle plate, as they lie while the platform has not been turned.

const MODELS: Array[int] = [120, 121, 120]
const FIRST: Array[Vector3i] = [Vector3i(13, 75, 0), Vector3i(9, 58, 1), Vector3i(14, 32, 0)]
const SIZES: Array[Vector2i] = [Vector2i(5, 7), Vector2i(4, 8), Vector2i(5, 7)]
const SWEPT: Array[int] = [2, 3, 2] ## Columns of squares its long side passes over while it turns.
const HEIGHT: float = 48.0
const FLOOR := Rect2i(-1, -1, 3, 6)
const MAGMA: int = 0x2C
const PUSH: int = 8 * Gen4Object.UNIT ## A frame, twice a square.
const PUSHES: int = 2
const QUARTER: int = 0x4000
const TURN: int = 0x400 ## A frame.
const EXTENTS: Array[Array] = [[0x24, 0x04], [0x34, 0x00], [0x24, 0x04]] ## Where in `table/platform_turns` how far each square lets a platform turn, in 256ths, begins: those swept by its long side, and by its near edge.


func begin(_how: int) -> void:
	kept["at"] = FIRST.map(func(place: Vector3i) -> Array: return [place.x, place.y, place.z])


func enter() -> void:
	for which: int in MODELS.size():
		field.props.add(PROP + which, MODELS[which], _stand(which), _angles(_quarters(which) * QUARTER))


func _middle(which: int) -> Vector2i:
	return Vector2i(int(kept.at[which][0]), int(kept.at[which][1]))


func _quarters(which: int) -> int:
	return int(kept.at[which][2])


func _stand(which: int) -> Vector3:
	var square: Vector2i = _middle(which)
	return Vector3(square.x * 16.0 + 8.0, HEIGHT, square.y * 16.0 + 8.0)


static func _angles(turned: int) -> Vector3:
	return Vector3(0.0, -turned, 0.0)


static func _rotated(by: Vector2i, quarters: int) -> Vector2i:
	for quarter: int in quarters:
		by = Vector2i(-by.y, by.x)
	return by


func _own(which: int, x: int, z: int) -> Vector2i: ## A square of the map as the platform counts it.
	return _rotated(Vector2i(x, z) - _middle(which), (4 - _quarters(which)) % 4)


func _line(which: int, from: Vector2i, step: Vector2i, count: int) -> Array[Vector2i]: ## Squares of the map.
	var out: Array[Vector2i] = []
	for index: int in count:
		out.append(_middle(which) + _rotated(from + step * index, _quarters(which)))
	return out


func _side(which: int, side: int) -> Array[Vector2i]: ## What lies along its right, or its left for -1.
	return _line(which, Vector2i(SIZES[which].x - 2 if side > 0 else -3, -2), Vector2i(0, 1), SIZES[which].y)


func stops(x: int, z: int, _height: int) -> int: ## `GymmickCheckCollision_Blackthorn`
	for which: int in MODELS.size():
		if FLOOR.has_point(_own(which, x, z)):
			return FREE
	return SHUT if field.ground.behaviour(x, z) == MAGMA else UNSAID


func on_step() -> bool: ## `BlackthornGymmick_TryStartBlackthornAction`
	var tile: Vector3i = field.player.body.tile
	for which: int in MODELS.size():
		var plate: Vector2i = _own(which, tile.x, tile.z)
		if plate.y == 0 and absi(plate.x) <= 1:
			field.sound(&"SEQ_SE_GS_GONDORA_IDOU")
			field.run_task(_turn.bind(which) if plate.x == 0 else _push.bind(which, plate.x))
			return true
	return false


func _on_magma(square: Vector2i) -> bool: ## Nothing in a platform's way.
	return not field.ground.blocked(square.x, square.y) and field.ground.behaviour(square.x, square.y) == MAGMA


func _stop() -> void:
	field.put({"kind": "stop_sound", "id": &"SEQ_SE_GS_GONDORA_IDOU"})


func _push(which: int, side: int) -> void: ## `SysTask_BlackthornGymmick_MovePlatform`: as many squares as it is wide, or none.
	var way: Vector2i = _rotated(Vector2i(side, 0), _quarters(which))
	var before: Array[Vector2i] = _side(which, side)
	var place: Vector3 = _stand(which)
	var moved: int = 0
	await field.ticked
	while moved < SIZES[which].x:
		await field.ticked
		if not before.all(func(square: Vector2i) -> bool: return _on_magma(square + way * moved)):
			await field.ticked
			field.sound(&"SEQ_SE_GS_GONDORA_KABEHIT")
			await field.ticked
			await _carry(which, place + Vector3(way.x, 0.0, way.y) * 16.0 * moved, -way, moved)
			_stop()
			return
		await _carry(which, place + Vector3(way.x, 0.0, way.y) * 16.0 * moved, way, 1)
		moved += 1
	var body: Gen4Object = field.player.body
	body.tile += Vector3i(way.x, 0, way.y) * moved
	body.stay()
	kept.at[which][0] = _middle(which).x + way.x * moved
	kept.at[which][1] = _middle(which).y + way.y * moved
	await field.ticked
	_stop()


func _carry(which: int, from: Vector3, way: Vector2i, squares: int) -> void:
	for push: int in range(1, squares * PUSHES + 1):
		await field.ticked
		field.props.move(PROP + which, from + Vector3(way.x, 0.0, way.y) * 16.0 * push / PUSHES)
		field.player.body.position += Vector3i(way.x, 0, way.y) * PUSH


func _turn(which: int) -> void: ## `Task_BlackthornGymmick_RotatePlatform`: the player keeps to the middle.
	await field.ticked
	var from: int = _quarters(which) * QUARTER
	var extent: int = _room_to_turn(which)
	if extent == QUARTER:
		await _swing(which, from, from + QUARTER)
		kept.at[which][2] = (_quarters(which) + 1) % 4
	elif extent > 0:
		field.sound(&"SEQ_SE_GS_GONDORA_KABEHIT")
		await _swing(which, from, from + extent)
		await _swing(which, from + extent, from)
	await field.ticked
	_stop()


func _swing(which: int, from: int, to: int) -> void:
	for turned: int in range(TURN, absi(to - from) + TURN, TURN):
		await field.ticked
		field.props.turn(PROP + which, _angles(int(move_toward(from, to, turned))))


func _room_to_turn(which: int) -> int: ## `ov04_02255CBC`: none when anything touches the platform already.
	var size: Vector2i = SIZES[which]
	var around: Array[Vector2i] = _line(which, Vector2i(-2, size.y - 2), Vector2i(1, 0), size.x) + _line(which, Vector2i(-2, -3), Vector2i(1, 0), size.x)
	around += _side(which, -1) + _side(which, 1).slice(0, size.x - 1)
	if not around.all(_on_magma):
		return 0
	var swept: Array[Vector2i] = []
	for column: int in SWEPT[which]:
		swept += _line(which, Vector2i(-4 - column, size.y - 3), Vector2i(0, -1), size.y)
	return mini(_extent(swept, EXTENTS[which][0]), _extent(_line(which, Vector2i(3, -2), Vector2i(0, 1), size.x), EXTENTS[which][1]))


func _extent(squares: Array[Vector2i], table: int) -> int: ## `BlackthornGymmick_GetMaxRotationExtent`: the first square in the way says, not the nearest.
	var extents: PackedByteArray = Gen4Tables.of(field.files, &"platform_turns")
	for index: int in squares.size():
		var extent: int = extents[table + index] << 8
		if extent < QUARTER and not _on_magma(squares[index]):
			return extent
	return QUARTER
