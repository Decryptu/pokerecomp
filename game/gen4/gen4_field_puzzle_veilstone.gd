class_name Gen4FieldPuzzleVeilstone
extends Gen4FieldPuzzle
## Platinum's Veilstone Gym (`gym_features.c`, `veilstone_gym_object_renderer.c`): punching bags on rails, that knock over
## the stacks of tires they are sent against. Both are unseen people of the map, and are saved with them.

const BODY: int = 0xFD ## The number they all have.
const WIDTH: int = 32 ## Squares, of the table of where bags go.
enum Square { FREE, NO_BAG, NOT_ALONG, NOT_ACROSS, PAUSE, NOT_WEST }
const SHUT_OFF: int = 1 ## What a bag meets, in bits.
const STACK: int = 2
const PAUSES: int = 4
const UP: int = -2 ## From the tables' rows to the map's.
const RAISED: float = 6.0
const FIRST_STACK: int = 20 ## Tags.
const TOPPLED: int = 112 ## In `fldeff`, and what they do.
const TOPPLES: Array[int] = [168, 190, 195, 196]
const BAG: int = 113
const SWINGS: Array[int] = [182, 183, 184, 185, 186, 187, 188, 189] ## By the side it is hit from, then the same for a bag that leaves.
const TIRES: int = 114
const FOLLOWED: Array[int] = [3, 4, 4, 4] ## Squares by way: the camera goes along with a bag that goes further.
const UNIT: int = 0x1000
const PUSH: int = UNIT / 60 ## Added to its speed each frame at first.
const PUSH_FRAMES: int = 30
const FULL_SPEED_FROM: int = 36
const SWING: int = 13 ## Pictures of it, spread over the way.
const HIT_SOUND: StringName = &"SEQ_SE_PL_SUTYA2"
const ROLL_SOUND: StringName = &"SEQ_SE_PL_GYM01"
const STOP_SOUND: StringName = &"SEQ_SE_PL_GYM02"
const TOPPLE_SOUND: StringName = &"SEQ_SE_DP_UG_026"

var _squares: PackedByteArray
var _tags: Dictionary[Gen4Object, int] = {}


func enter() -> void:
	var files: Gen4Files = field.data.gen4_files()
	_squares = Gen4Tables.of(files, &"veilstone_tiles")
	if not kept.has("set"):
		_set_up(Gen4Tables.of(files, &"veilstone_stacks"), false)
		_set_up(Gen4Tables.of(files, &"veilstone_bags"), true)
		kept["set"] = true
	for who: Gen4Object in field.crowd.list:
		if who.id == BODY:
			_show(who)


func _set_up(places: PackedByteArray, bags: bool) -> void:
	for at: int in range(0, places.size(), 8):
		field.crowd.add_unseen(BODY, places.decode_s32(at), places.decode_s32(at + 4) + UP, field.map).data[0] = int(bags)


func _show(who: Gen4Object) -> void:
	var tag: int = _tags.size() + (FIRST_STACK if who.data[0] == 0 else 0)
	_tags[who] = tag
	var at := Vector2i(Gen4FieldGround.centre(who.tile.x), Gen4FieldGround.centre(who.tile.z))
	var place := Vector3(at.x, field.ground.height(who.position.y, at.x, at.y), at.y) / UNIT + Vector3(0, RAISED, 0)
	field.props.add_effect(tag, BAG if who.data[0] != 0 else TIRES, PackedInt32Array(SWINGS if who.data[0] != 0 else []), place)


func _body_at(x: int, z: int, is_bag: bool) -> Gen4Object:
	for who: Gen4Object in _tags:
		if who.tile.x == x and who.tile.z == z and (who.data[0] != 0) == is_bag:
			return who
	return null


func _met(at: Vector2i, way: int) -> int: ## `VeilstoneGym_GetTileFlags`
	var out: int = 0
	var here: int = _squares[at.y * WIDTH + at.x]
	if here == Square.PAUSE:
		out = PAUSES
	elif here == Square.NOT_ACROSS and way >= Gen4Object.Way.WEST or here == Square.NOT_WEST and way == Gen4Object.Way.WEST or here == Square.NOT_ALONG and way < Gen4Object.Way.WEST:
		out = SHUT_OFF
	at += Gen4Object.STEPS[way]
	if _squares[at.y * WIDTH + at.x] == Square.NO_BAG:
		out |= SHUT_OFF
	return out | STACK if _body_at(at.x, at.y, false) != null else out


func _reach(at: Vector2i, way: int) -> int: ## `VeilstoneGym_CalculateDistanceBagWillTravel`, in squares.
	if _met(at, way) & ~PAUSES != 0:
		return 0
	var out: int = 1
	while _met(at + Gen4Object.STEPS[way] * out, way) == 0:
		out += 1
	return out


func on_push(way: int) -> bool: ## `VeilstoneGym_HitPunchingBag`
	var ahead: Vector3i = field.player.body.ahead(way)
	var bag: Gen4Object = _body_at(ahead.x, ahead.z, true)
	if bag == null:
		return false
	var reach: int = _reach(Vector2i(bag.tile.x, bag.tile.z), way)
	field.run_task(_send.bind(bag, way, reach) if reach != 0 else _hit.bind(bag, way))
	return true


func _hit(bag: Gen4Object, way: int) -> void: ## `FieldTask_VeilstoneGym_HitPunchingBagNoMovement`
	var body: Gen4Object = field.player.body
	while not body.ready():
		await field.ticked
	body.order(Gen4ObjectAction.SPOT_FASTER + way)
	field.props.play(_tags[bag], Gen4Object.opposite(way), HIT_SOUND)
	await field.ticked
	while not body.finished() or not field.props.finished(_tags[bag]):
		await field.ticked
	body.release()


func _send(bag: Gen4Object, way: int, reach: int) -> void: ## `FieldTask_VeilstoneGym_HitPunchingBag`
	var body: Gen4Object = field.player.body
	await field.ticked
	while not body.ready():
		await field.ticked
	body.order(Gen4ObjectAction.SPOT_SLOW + way)
	field.props.play(_tags[bag], Gen4Object.opposite(way) + 4, HIT_SOUND)
	var eye := Eye.new(field, reach) if reach > FOLLOWED[way] else null
	await _roll(bag, way, reach, eye)
	var stack: Gen4Object = _body_at(bag.tile.x + Gen4Object.STEPS[way].x, bag.tile.z + Gen4Object.STEPS[way].y, false)
	if stack != null:
		await _topple(stack, eye, way)
	while eye != null and not eye.there:
		eye.step(Gen4ObjectAction.WALK + way)
		await field.ticked
	while not field.props.finished(_tags[bag]):
		await field.ticked
	if eye != null:
		eye.turn_back()
		while not eye.there:
			await field.ticked
			eye.step(Gen4ObjectAction.WALK_FAST + Gen4Object.opposite(way))
		field.crowd.drop_marker()
	await field.ticked
	while not body.finished():
		await field.ticked
	body.release()
	await field.ticked


func _roll(bag: Gen4Object, way: int, reach: int, eye: Eye) -> void:
	var tag: int = _tags[bag]
	var ahead := Vector3(Gen4Object.STEPS[way].x, 0, Gen4Object.STEPS[way].y) / UNIT
	var at: Vector3 = field.props.place_of(tag)
	var speed: int = PUSH
	var gone: int = 0
	var frame: int = 0
	var square := Vector2i(bag.tile.x, bag.tile.z)
	var squares: int = 0
	while true:
		at += ahead * speed
		field.props.move(tag, at)
		frame += 1
		if frame <= PUSH_FRAMES:
			speed += PUSH
			gone += speed
			if frame == PUSH_FRAMES:
				field.props.pace(tag, float(SWING * UNIT / (reach * 8)) / UNIT)
				field.sound(ROLL_SOUND)
			await field.ticked
			continue
		gone += speed
		if frame < FULL_SPEED_FROM and speed < UNIT:
			speed += speed
		elif frame == FULL_SPEED_FROM:
			speed = maxi(speed, UNIT * 2)
		if eye != null and speed >= UNIT:
			eye.step(Gen4ObjectAction.WALK + way)
		if (gone >> 4) / UNIT > squares:
			squares = (gone >> 4) / UNIT
			square += Gen4Object.STEPS[way]
			if _met(square, way) != 0:
				break
		await field.ticked
	bag.put(Vector3i(square.x, bag.tile.y, square.y), bag.facing)
	field.props.pace(tag, 1.0)
	field.put({"kind": "stop_sound", "id": ROLL_SOUND})
	field.sound(HIT_SOUND)
	field.sound(STOP_SOUND)
	await field.ticked


func _topple(stack: Gen4Object, eye: Eye, way: int) -> void:
	var tag: int = _tags[stack]
	for frame: int in 4:
		if eye != null:
			eye.step(Gen4ObjectAction.WALK + way)
		if frame == 3:
			var at: Vector3 = field.props.place_of(tag)
			field.props.take_away(tag)
			field.props.add_effect(tag, TOPPLED, PackedInt32Array(TOPPLES), at)
			field.props.play_all(tag, PackedInt32Array(range(TOPPLES.size())))
			field.sound(TOPPLE_SOUND)
		await field.ticked
	while true:
		if eye != null:
			eye.step(Gen4ObjectAction.WALK + way)
		if field.props.finished(tag):
			break
		await field.ticked
	field.props.take_away(tag)
	_tags.erase(stack)
	field.crowd.remove(stack)
	await field.ticked


class Eye extends RefCounted: ## What the camera follows instead of the player, `VeilstoneGymCameraManager`.
	var there: bool = false
	var _body: Gen4Object
	var _reach: int
	var _gone: int = 0
	var _arrived: bool = false

	func _init(field: Gen4Field, reach: int) -> void:
		var home: Vector3i = field.player.body.tile
		_body = field.crowd.add_marker(home.x, home.z, field.map)
		_body.flies = true
		_reach = reach

	func turn_back() -> void:
		there = false
		_arrived = false
		_gone = 0

	func step(action: int) -> void: ## `VeilstoneGym_MoveCamera`
		if _arrived:
			there = true
		elif _body.ready():
			if _gone >= _reach:
				_arrived = true
			else:
				_body.order(action)
				_gone += 1
