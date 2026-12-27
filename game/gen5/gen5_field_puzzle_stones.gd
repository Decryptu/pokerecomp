class_name Gen5FieldPuzzleStones
extends Gen5FieldPuzzle
## Chargestone Cave: stones that float above the ground and fly off, when pushed, to a charged rock that lies that way;
## there they stay until the player comes back to the cave. Small lights on the ground shake off their dust when walked into.

const STONE: int = 0xFD ## `STONE_ACTOR_ID`
const ROW: int = 12
const MODEL: int = 78
const GLOW: int = 81
const LIGHT: int = 79
const MOVEMENTS: Dictionary[StringName, Array] = {Gen5Layout.FIRST: [120, 121, 122, 123], Gen5Layout.SECOND: [124, 125, 126, 127]}
const FLOATS: int = 0
const FLARES: int = 1
const GLOW_AWAY := Vector3(0, -4, 2.5)
const FAR: int = 0x20
const LEAN: int = 0x1C ## `ACTION_COMMAND_STAY_WALK_16F`, up,
const WALK: int = 8 ## `ACTION_COMMAND_WALK_16F`,
const SOON: int = 12 ## `ACTION_COMMAND_WALK_8F`
const LAST: int = 16 ## and `ACTION_COMMAND_WALK_4F`.

var _stones: Array[Gen5Actor] = []
var _lights: Array[Vector2i] = []


func enter() -> void:
	if not kept.has("stones"):
		kept["stones"] = _places("stones").map(func(at: Vector3i) -> Array: return [at.x, at.z])
	var movements: Array = MOVEMENTS[field.family]
	for at: Array in kept["stones"]:
		var stone: Gen5Actor = field.crowd.spawn(int(at[0]), int(at[1]), Gen4Object.Way.NORTH, STONE, 0, 0)
		stone.hidden = true
		stone.fleeting = true
		stone.find_ground(field.ground)
		_stones.append(stone)
		build(&"fldeff", MODEL, movements.slice(0, 2)).play(FLOATS, true)
		build(&"fldeff", GLOW)
		if _is_held(stone):
			_float(stone).motions[FLOATS].paused = true
	for at: Vector3i in _places("lights"):
		_lights.append(Vector2i(at.x, at.z))
		var light: Gen5Thing = build(&"fldeff", LIGHT, movements.slice(2, 4))
		light.at = (Vector3(at) + Vector3.ONE / 2.0) * TILE
		light.play(FLOATS, true)
		light.motions[FLARES].rest()
	_follow()


func _places(what: String) -> Array[Vector3i]:
	var bytes: PackedByteArray = table(StringName("chargestone_%s_%d" % [what, field.zone]))
	var out: Array[Vector3i] = []
	for at: int in range(0, bytes.size(), ROW):
		out.append(Vector3i(bytes.decode_s32(at), bytes.decode_s32(at + 4), bytes.decode_s32(at + 8)))
	return out


func _float(stone: Gen5Actor) -> Gen5Thing:
	return things[_stones.find(stone) * 2]


func _follow() -> void:
	for index: int in _stones.size():
		things[index * 2].at = where(_stones[index])
		things[index * 2 + 1].at = where(_stones[index]) + GLOW_AWAY


func step() -> void:
	super()
	_follow()


func on_push(way: int) -> bool:
	var ahead := Vector2i(body().tile.x, body().tile.z) + Gen4Object.STEPS[way]
	if ahead in _lights:
		var flares: Gen5Thing.Motion = things[_stones.size() * 2 + _lights.find(ahead)].motions[FLARES]
		if not flares.going():
			flares.start()
	var stone: Gen5Actor = who_stands(ahead.x, ahead.y)
	if stone == null or stone.id != STONE or _is_held(stone):
		return false
	field.run_task(_push.bind(stone, way))
	return true


func _is_held(stone: Gen5Actor) -> bool: ## A charged rock is beside it.
	return range(4).any(func(way: int) -> bool: return _squares_to_rock(stone, way, 1) == 0)


func _squares_to_rock(stone: Gen5Actor, way: int, most: int = FAR) -> int: ## How many free ones lie before a charged rock, or -1.
	var step_of := Vector3i(Gen4Object.STEPS[way].x, 0, Gen4Object.STEPS[way].y)
	var ground: Gen5FieldGround = field.ground
	for free: int in most:
		var to: Vector3i = stone.tile + step_of * (free + 1)
		if stone.stopped_at(ground, field.crowd.list, stone.position + step_of * (free << 16), to, way) & ~Gen4Object.OUT_OF_RANGE != 0:
			return free if Gen5FieldTiles.kind(ground.square(stone.grid() + step_of * (free + 1))) == Gen5FieldTiles.CHARGED_ROCK else -1
	return -1


func _push(stone: Gen5Actor, way: int) -> void:
	var left: int = _squares_to_rock(stone, way)
	while not body().ready():
		await field.passed
	body().order(LEAN + way)
	field.sound(&"SEQ_SE_FLD_63" if left > 0 else &"SEQ_SE_WALL_HIT")
	if left > 0:
		await _fly(stone, way, left)
	else:
		_float(stone).play(FLARES)
		await played(_float(stone), FLARES)
	while not body().finished():
		await field.passed
	body().drop_action()


func _fly(stone: Gen5Actor, way: int, squares: int) -> void:
	for left: int in range(squares, 0, -1):
		stone.order(Gen4ObjectAction.towards(way, LAST if left <= 2 else SOON if left <= 4 else WALK))
		while not stone.finished():
			await field.passed
	field.sound(&"SEQ_SE_FLD_50")
	stone.drop_action()
	kept["stones"][_stones.find(stone)] = [stone.tile.x, stone.tile.z]
	_float(stone).motions[FLOATS].paused = true
