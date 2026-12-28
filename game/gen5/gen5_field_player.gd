class_name Gen5FieldPlayer
extends RefCounted
## The player in the field (`field_player_grid.c`): what they ride, and where the pad takes them from square to square.

enum Form { WALK, BIKE, SURF, DIVE }
enum Look { WALK, BIKE, SURF, DIVE, POSE_4, POSE_5, POSE_6, TEETERS, POSE_8, POSE_9 } ## The places of [constant LOOKS].
enum State { IDLE, MOVE, TURN, BRAKE, TEETER, SLIP_OFF, FALL }

const LOOKS: Dictionary[StringName, Array] = { ## By family, the boy's and the girl's codes.
	&"black": [[1, 2, 3, 3, 136, 138, 140, 158, 160, 156], [4, 5, 6, 6, 137, 139, 141, 159, 161, 157]],
	&"black2": [[231, 232, 233, 233, 234, 235, 236, 238, 239, 237], [240, 241, 242, 242, 243, 244, 245, 247, 248, 246]],
}
const RESTORE: int = 3 ## The sequence that puts the form's own look back.
const SEQUENCES: Array[int] = [Look.WALK, Look.BIKE, Look.SURF, -1, Look.POSE_4, Look.POSE_5, Look.POSE_6, Look.POSE_9, Look.DIVE, Look.POSE_8]
const RUN: int = 0x58
const UPHILL: Dictionary[int, int] = {0x10: 0x4C, RUN: 0xA3, 0x0C: 0xA7, 0x14: 0x10}
const BIKE_IN_SAND: int = 0x9B
const SOUND_WALL: StringName = &"SEQ_SE_WALL_HIT"
const FALL: int = 8 * Gen4Object.UNIT
const TEETER_FRAMES: int = 60
const NEXT_WAY_DOWN: Array[int] = [3, 2, 0, 1] ## The order in which one falls off a beam.

var body: Gen5Actor
var move_state: int = Gen4FieldPlayer.Move.NONE
var arrival: int = Gen4FieldPlayer.Arrival.NONE
var runs: bool = false ## Is running in the step now taken.
var shoes: bool = false ## May run.
var dropped: bool = false ## Has come down from somewhere, or off the water, without a step.
var stands_on: bool = true ## Does not slide on ice until they have stepped.
var state: State = State.IDLE
var _crowd: Gen5Actors
var _form: Form = Form.WALK
var _sprites: Array
var _custom: int = -1 ## The look a script forces on them.
var _keys := Vector2i(-1, -1)
var _sliding: bool = false
var _teeter: int = 0
var _steps := Gen5FieldSteps.new()
var _slides := Gen5RailSlides.new()


func _init(who: Gen5Actor, others: Gen5Actors, family: StringName, girl: bool) -> void:
	body = who
	body.id = Gen4Object.PLAYER
	body.movement = 0
	body.persistent = true
	_sprites = LOOKS[family][int(girl)]
	_crowd = others
	_crowd.player = body
	body.gfx = _sprites[Look.WALK]
	_crowd.adopt(body)


func form() -> Form: ## `FieldPlayer_GetExState`
	return _form


func change(to: Form) -> void:
	_form = to
	body.gfx = _sprites[to] if _custom < 0 else _custom


func special(sequence: int) -> void: ## `FieldPlayer_SetSpecialSequence`: the lowest bit names it.
	for index: int in SEQUENCES.size():
		if sequence >> index & 1 == 0:
			continue
		var look: int = SEQUENCES[index]
		if index == RESTORE:
			body.gfx = _sprites[_form]
		elif look <= Look.DIVE:
			change(look as Form)
		else:
			body.gfx = _sprites[look]
		return


func form_ready() -> bool:
	return true


func custom_form() -> bool: ## `FieldPlayer_CheckFormModel`
	return _sprites.has(body.gfx)


func force_look(code: int) -> void: ## `FieldPlayer_ForceObjCode`, until [method clear_look].
	_custom = code
	body.gfx = code


func pose(look: Look) -> void: ## One of their own, until [method clear_look].
	force_look(_sprites[look])


func clear_look() -> void:
	_custom = -1
	body.gfx = _sprites[_form]


func in_front() -> Gen4Object: ## Whom the player looks at.
	return _crowd.at(body.ahead(body.facing), body)


func in_water() -> bool:
	return _form == Form.SURF or _form == Form.DIVE


func track() -> void: ## `FieldPlayer_UpdateActionStatusObserver`
	var was: int = arrival
	var settled: bool = was == Gen4FieldPlayer.Arrival.NONE or was == Gen4FieldPlayer.Arrival.END
	arrival = Gen4FieldPlayer.Arrival.NONE
	if _will_slide() or state == State.SLIP_OFF or state == State.FALL:
		arrival = Gen4FieldPlayer.Arrival.MOVING
	elif not body.ready():
		if move_state == Gen4FieldPlayer.Move.MOVING:
			arrival = Gen4FieldPlayer.Arrival.START if settled else Gen4FieldPlayer.Arrival.MOVING
		elif move_state == Gen4FieldPlayer.Move.TURNING:
			arrival = Gen4FieldPlayer.Arrival.MOVING
	elif body.finished() and move_state != Gen4FieldPlayer.Move.NONE and not settled:
		arrival = Gen4FieldPlayer.Arrival.END


func settled() -> bool:
	return arrival == Gen4FieldPlayer.Arrival.NONE or arrival == Gen4FieldPlayer.Arrival.END


func way_from(pad: Gen4Pad) -> int: ## `FieldPlayerCore_GetMoveDirectionByKey`: of two keys, the one that was not held before.
	var held: Vector2i = Gen4FieldPlayer.way_held(pad)
	if held.x < 0 or held.y < 0:
		return maxi(held.x, held.y)
	if held == _keys and (held.x == body.moving or held.y == body.moving):
		return body.moving
	return held.x if held.x != _keys.x else held.y


func move(pad: Gen4Pad, season: int = 0) -> void: ## `FieldPlayerGrid_UpdateMovement`
	var way: int = way_from(pad)
	_slides.step(body, way)
	if not body.ready() and (way < 0 or state != State.BRAKE or way == body.facing):
		return
	if _will_slide() and _slide():
		return
	_let_go()
	if _slides.sinks(self):
		_carry(Gen4ObjectAction.WALK_SLOW + Gen4Object.Way.SOUTH)
		return
	_keys = Gen4FieldPlayer.way_held(pad)
	runs = false
	dropped = false
	if state == State.SLIP_OFF or state == State.FALL:
		_come_down()
	elif _form == Form.WALK and Gen5FieldTiles.kind(body.under) == Gen5FieldTiles.CATWALK:
		_balance(way)
	else:
		_go(way, pad.down(PokeButton.B) and (shoes or Gen2ModHost.runs_while_held()))
	_steps.listen(self, _crowd, season)


func _go(way: int, wants_to_run: bool) -> void:
	if way < 0:
		_stand()
	elif state == State.IDLE and way != body.facing and (body.rail or _form != Form.WALK or not wants_to_run):
		_turn(way)
	else:
		_walk_on(way, wants_to_run)


func _stand() -> void:
	body.order(Gen4ObjectAction.FACE + body.facing)
	_be(State.IDLE, Gen4FieldPlayer.Move.NONE)


func _turn(way: int) -> void:
	body.order(Gen4ObjectAction.SPOT_FASTER + way)
	_be(State.TURN, Gen4FieldPlayer.Move.TURNING)


func _be(now: State, moves: int) -> void:
	state = now
	move_state = moves


func _walk_on(way: int, wants_to_run: bool) -> void:
	var ahead: int = square_ahead(way)
	var stopped: int = collision(way)
	if _jumps(way, ahead, stopped):
		_step(Gen4ObjectAction.JUMP_FAR + way)
	elif stopped != 0 or _refuses(ahead):
		_bump(way)
	else:
		_step(_gait(way, wants_to_run) + way)


func _refuses(ahead: int) -> bool: ## On a rail only those in the water ask what is ahead.
	var wet: bool = Gen5FieldTiles.has(ahead, Gen5FieldTiles.Flag.WATER)
	if in_water() or body.rail:
		return in_water() and not wet
	return wet or _form == Form.BIKE and Gen5FieldTiles.stops_bikes(ahead)


func _jumps(way: int, ahead: int, stopped: int) -> bool:
	var there: Vector3i = body.ahead(way)
	if _crowd.ground.puzzle != null and _crowd.ground.puzzle.jumps(there.x, there.z, way):
		return true
	if stopped & Gen4Object.WALL == 0 or in_water() or Gen5FieldTiles.kind(ahead) != Gen5FieldTiles.LEDGES[way]:
		return false
	return _crowd.ground.puzzle == null or not _crowd.ground.puzzle.refuses(there, way)


func _step(action: int) -> void:
	if state == State.BRAKE:
		body.drop_action()
	stands_on = false
	body.order(action)
	_be(State.MOVE, Gen4FieldPlayer.Move.MOVING)


func _gait(way: int, wants_to_run: bool) -> int:
	var out: int = Gen4ObjectAction.WALK
	if in_water():
		return Gen4ObjectAction.WALK_FAST
	if _form == Form.BIKE:
		out = Gen4ObjectAction.WALK_FASTER
		if Gen5FieldTiles.kind(body.under) == Gen5FieldTiles.DEEP_SAND:
			out = BIKE_IN_SAND
			_crowd.notes.append({"kind": "field_effect", "effect": "dust", "object": body})
	elif wants_to_run:
		out = RUN
		runs = true
	return UPHILL.get(out, out) if _climbs(way) else out


func _climbs(way: int) -> bool: ## `FieldPlayerGrid_CompareHeightChange`
	if body.rail:
		return false
	var step: Vector2i = Gen4Object.STEPS[way] * Gen4FieldGround.TILE
	var there: int = _crowd.ground.height(body.position.y, body.position.x + step.x, body.position.z + step.y)
	return there != Gen4FieldGround.NO_HEIGHT and body.position.y < there


func _bump(way: int) -> void:
	if state == State.BRAKE:
		body.drop_action()
	body.order(Gen4ObjectAction.SPOT_SLOW + way)
	_be(State.BRAKE, Gen4FieldPlayer.Move.NONE)
	var there: Vector3i = body.ahead(way)
	if not _crowd.leads_out(body, way) and (_crowd.ground.puzzle == null or not _crowd.ground.puzzle.bumps(there.x, there.z)):
		_crowd.notes.append({"kind": "sound", "id": SOUND_WALL})


func stop() -> void: ## `FieldPlayer_ForceBrake`
	if state != State.TURN and state != State.BRAKE:
		return
	body.drop_action()
	body.set_pace(Gen4Object.Pace.STILL)
	_be(State.IDLE, Gen4FieldPlayer.Move.NONE)


func forget_move() -> void: ## Wherever they are now, they have just come there.
	_let_go()
	stands_on = true
	_teeter = 0
	arrival = Gen4FieldPlayer.Arrival.NONE
	_be(State.IDLE, Gen4FieldPlayer.Move.NONE)


func forget_ground() -> void: ## They have come from squares onto a rail, or back.
	state = State.IDLE if state == State.BRAKE else state
	body.feel(_crowd.ground)


func square_ahead(way: int) -> int:
	return body.square_ahead(_crowd.ground, way)


func collision(way: int) -> int: ## `PlayerMoveCollCheck`: a hole that a boulder fills can be walked on.
	var stopped: int = body.collision(_crowd.ground, _crowd.list, way)
	if not _crowd.taken.is_empty() and _crowd.taken.has(Vector2i(body.ahead(way).x, body.ahead(way).z)):
		stopped |= Gen4Object.SOMEONE
	if _crowd.ground.puzzle != null:
		var there: Vector3i = body.ahead(way)
		match _crowd.ground.puzzle.stops(there.x, there.z, body.position.y):
			NdsFieldPuzzle.FREE:
				stopped &= Gen4Object.SOMEONE
			NdsFieldPuzzle.SHUT:
				stopped |= Gen4Object.WALL
	if stopped & Gen4Object.WALL != 0 and Gen5FieldTiles.kind(square_ahead(way)) == Gen5FieldTiles.HOLE and _crowd.filled(body.ahead(way)):
		return stopped & ~Gen4Object.WALL
	return stopped


func _will_slide() -> bool:
	return not stands_on and (Gen5FieldTiles.slides(body.under) or body.rail and _slides.takes(body.under))


func _slide() -> bool: ## `FieldPlayerGrid_ConstMoveUpdate_STRAIGHT`
	if collision(body.moving) != 0:
		stands_on = true
		move_state = Gen4FieldPlayer.Move.NONE
		return false
	_slides.begin(body, _crowd.notes)
	_carry(Gen4ObjectAction.WALK_FAST + body.moving)
	return true


func _carry(action: int) -> void: ## A step that their feet do not take.
	_sliding = true
	body.order(action)
	body.way_locked = true
	body.frozen = true
	_be(State.MOVE, Gen4FieldPlayer.Move.MOVING)


func _let_go() -> void:
	if _sliding:
		body.way_locked = false
		body.frozen = false
		_slides.end(body, _crowd.notes)
	_sliding = false


func _balance(way: int) -> void: ## `FieldPlayerGrid_DecideCommandCatwalk`
	if way < 0 and state in [State.IDLE, State.TEETER, State.MOVE, State.TURN]:
		if _teeter == 0:
			body.gfx = _sprites[Look.TEETERS]
		_teeter += 1
		state = State.TEETER
		if _teeter >= TEETER_FRAMES:
			_slip_off(_way_down())
		return
	if _teeter > 0:
		_teeter = 0
		body.gfx = _sprites[_form]
	if way < 0:
		_stand()
	elif state == State.IDLE and way != body.facing:
		_turn(way)
	elif Gen5FieldTiles.kind(square_ahead(way)) in [Gen5FieldTiles.CATWALK, Gen5FieldTiles.CATWALK_END]:
		if collision(way) == 0:
			_step(Gen4ObjectAction.WALK + way)
		else:
			_bump(way)
	elif Gen5FieldTiles.shut(square_ahead(way)):
		_bump(way)
	else:
		_slip_off(way)


func _way_down() -> int:
	var way: int = body.facing
	for turn: int in 4:
		var there: int = square_ahead(way)
		if not Gen5FieldTiles.shut(there) and Gen5FieldTiles.kind(there) not in [Gen5FieldTiles.CATWALK, Gen5FieldTiles.CATWALK_END]:
			return way
		way = NEXT_WAY_DOWN[way]
	return body.facing


func _slip_off(way: int) -> void:
	_teeter = 0
	body.gfx = _sprites[_form]
	body.flies = true
	body.dustless = true
	body.no_shadow = true
	body.order(Gen4ObjectAction.JUMP + way)
	_be(State.SLIP_OFF, Gen4FieldPlayer.Move.NONE)


func _come_down() -> void: ## `FieldPlayerGrid_UpdateNormalFall`
	var floor_there: int = _crowd.ground.height(body.position.y, body.position.x, body.position.z)
	state = State.FALL
	body.position.y = maxi(floor_there, body.position.y - FALL)
	if body.position.y > floor_there:
		return
	body.flies = false
	body.dustless = false
	body.no_shadow = false
	body.stand_at(body.position, true)
	dropped = true
	_stand()


func to_dict() -> Dictionary:
	return {"form": _form, "look": _custom, "rail": [body.place.x, body.place.y, body.place.z] if body.rail else []}


func restore(row: Dictionary) -> void:
	_custom = int(row.get("look", -1))
	change(int(row.get("form", Form.WALK)) as Form)
