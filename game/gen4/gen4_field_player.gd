class_name Gen4FieldPlayer
extends RefCounted
## The player's own feet (`player_avatar.c`, `player_move.c`, `ov5_021DFB54.c`'s changes of dress): walking, running,
## surfing, ice and ledges. [Gen4FieldBike] rides.

enum Ride { WALK, BIKE, SURF, COSTUME }
enum Move { NONE, MOVING, TURNING }
enum Arrival { NONE, START, MOVING, END } ## `PlayerMoveState`: END is the frame a step is over.
enum Dress { WALK, BIKE, SURF, FIELD_MOVE, WATER, FISH, WATCH, SAVE, HEAL, LADDER, COSTUME, COSTUME_HEAL, ATHLETE, SHAKE, COSTUME_SAVE }

const BLOCKED: int = 1 ## The bits of [method collision].
const WARP: int = 2
const SOMEONE: int = 4
const JUMP: int = 8
const JUMP_TWICE: int = 16
const RAMP: int = 32
const WATER: int = 64
const NARROW: int = 128 ## A bridge for bikes, from the side.

## Sprites by [enum Dress], the boy's; the girl's is the next, apart from the first two.
const DRESSES: Dictionary[int, int] = {
	Dress.SURF: 178, Dress.FIELD_MOVE: 176, Dress.WATER: 180, Dress.FISH: 188, Dress.WATCH: 196, Dress.SAVE: 198, Dress.HEAL: 200, Dress.LADDER: 248,
	Dress.COSTUME: 258, Dress.COSTUME_HEAL: 260, Dress.ATHLETE: 407, Dress.SHAKE: 423, Dress.COSTUME_SAVE: 297,
}
const VS_SEEKER_DRESS: int = 256 ## Takes the ladder's place before HeartGold.
const FEET: Array[Array] = [[0, 97], [21, 98]]
const DEEP_SNOW_WALKS: Dictionary[int, int] = {0xA1: Gen4ObjectAction.WALK, 0xA2: Gen4ObjectAction.WALK_SLOW, 0xA3: Gen4ObjectAction.WALK_SLOWER}
const FOOTSTEPS: Array[StringName] = [ ## HeartGold's `sWalkSounds`, by the land's own sound numbers.
	&"SEQ_SE_GS_ASHIOTO_A_WALK", &"SEQ_SE_GS_ASHIOTO_A", &"SEQ_SE_GS_OCHIBA", &"SEQ_SE_GS_EDAPAKI", &"SEQ_SE_GS_KUSA2", &"SEQ_SE_GS_ASHIOTO_B",
	&"SEQ_SE_GS_ASHIOTO_D", &"SEQ_SE_GS_ASHIOTO_D_2", &"SEQ_SE_GS_ASHIOTO_E", &"SEQ_SE_GS_ASHIOTO_B", &"SEQ_SE_GS_ASHIOTO_F", &"SEQ_SE_GS_ASHIOTO_D",
	&"SEQ_SE_GS_ASHIOTO_H", &"SEQ_SE_GS_ASHIOTO_G", &"SEQ_SE_DP_BOX02", &"SEQ_SE_DP_BOX01",
]
const WITH_SONG: Array[int] = [5, 6, 9, 10] ## Those on the instruments of the map's song.
const BRANCHES: int = 3
const TOP_SPEED: int = 3

var body: Gen4Object
var crowd: Gen4Objects
var ride: int = Ride.WALK
var gear: int = 0 ## 1 for the bike's fast one.
var shoes: bool = false ## Has the running shoes.
var shoes_lock: bool = false ## Runs without B, by the button on HeartGold's lower screen.
var speed: int = 0
var move_state: int = Move.NONE
var arrival: int = Arrival.NONE
var on_foot_step: bool = false ## The move now begun is a step of its own accord (`AVATAR_MOVE_STEP`).
var forced: bool = false ## Slides, or is carried.
var keeps_speed: bool = false
var rolled_back: bool = false ## `AVATAR_MOVE_THROUGH_MUD`: slid down a bike slope.
var braking: bool = false
var skips_tile: bool = true ## The square does not carry the player off, until they have stepped.
var out_of_mud: bool = true
var cycling_road: bool = false
var guide: Gen4FieldPuzzleDistortionWalk ## How they walk on a wall, null but in the Distortion World.
var looks: Dictionary[int, int] = {} ## The sprites that one map has instead of [constant DRESSES], by [enum Dress].
var _family: StringName
var _girl: bool = false
var _keys := Vector2i(-1, -1) ## The ways last held, up or down and left or right.
var _step_heard: bool = false


func _init(who: Gen4Object, others: Gen4Objects, family: StringName, gender: int) -> void:
	body = who
	crowd = others
	_family = family
	_girl = gender == 1
	body.id = Gen4Object.PLAYER
	body.movement = Gen4ObjectMind.PLAYER
	body.persistent = true
	body.on_plates = true
	put_on(ride)


func is_heartgold() -> bool:
	return _family == &"heartgold"


func put_on(dress: int) -> void: ## `Player_GetSpriteFromStateAndGender`
	if looks.has(dress):
		body.gfx = looks[dress] + int(_girl)
		return
	if dress < FEET.size():
		body.gfx = FEET[dress][1 if _girl else 0]
		return
	var first: int = VS_SEEKER_DRESS if dress == Dress.LADDER and not is_heartgold() else DRESSES[dress]
	body.gfx = first + (1 if _girl else 0)


func dress() -> void: ## What goes with [member ride].
	put_on([Dress.WALK, Dress.BIKE, Dress.SURF, Dress.COSTUME][ride])


func change(to: int) -> void: ## `PlayerAvatar_RequestStateWalking` and its like.
	ride = to
	speed = 0
	dress()
	if to == Ride.BIKE:
		sound(&"SEQ_SE_DP_JITENSYA")


func dress_as(transitions: int) -> void: ## `PlayerAvatar_RequestChangeState`: a bit for each [enum Dress].
	for dress: int in Dress.size():
		if transitions >> dress & 1 == 0:
			continue
		if dress <= Dress.SURF:
			change(dress)
		elif dress == Dress.COSTUME:
			change(Ride.COSTUME)
		else:
			put_on(dress)


func sound(id: StringName) -> void:
	crowd.notes.append({"kind": "sound", "id": id})


static func way_held(pad: Gen4Pad) -> Vector2i: ## Up or down, and left or right; -1 for neither.
	var up_down: int = Gen4Object.Way.NORTH if pad.down(PokeButton.UP) else (Gen4Object.Way.SOUTH if pad.down(PokeButton.DOWN) else -1)
	var left_right: int = Gen4Object.Way.WEST if pad.down(PokeButton.LEFT) else (Gen4Object.Way.EAST if pad.down(PokeButton.RIGHT) else -1)
	return Vector2i(up_down, left_right)


func way_from(pad: Gen4Pad) -> int: ## `PlayerAvatar_CalcFaceDirection`: of two keys, the one that was not held before.
	var held: Vector2i = way_held(pad)
	if held.y < 0 or held.x < 0:
		return maxi(held.x, held.y)
	if held == _keys:
		return body.moving
	return held.x if held.x != _keys.x else held.y


func can_start(way: int) -> bool: ## `PlayerAvatar_CheckStartMove`
	if body.ready():
		return true
	if way < 0 or not marks_time():
		return false
	if guide != null:
		return guide.may_go(way)
	var stopped: int = collision(way)
	return stopped == 0 or stopped == WATER and ride == Ride.SURF


func marks_time() -> bool: ## Walks against a wall.
	return body.action >= Gen4ObjectAction.SPOT_SLOW and body.action < Gen4ObjectAction.SPOT_SLOW + 4


func runs() -> bool:
	return body.action >= Gen4ObjectAction.RUN and body.action < Gen4ObjectAction.RUN + 4


func settled() -> bool: ## `PlayerAvatar_CheckForceStopMovement`: can be stopped here.
	return move_state != Move.MOVING or arrival == Arrival.NONE or arrival == Arrival.END or body.ready() or marks_time()


func stop(way: int = -1) -> void: ## `PlayerAvatar_ForceStopMovement`
	move_state = Move.NONE
	arrival = Arrival.NONE
	body.face(body.facing if way < 0 else way)
	body.stay()
	body.drop_action()
	body.order(Gen4ObjectAction.FACE + body.facing)


func forget_move() -> void: ## `PlayerAvatar_ClearMoveState`
	move_state = Move.NONE
	arrival = Arrival.NONE
	speed = 0


func track() -> void: ## `PlayerAvatar_UpdatePlayerMoveState`, before the frame's own move.
	var was: int = arrival
	arrival = Arrival.NONE
	if not skips_tile and _carries(body.under):
		arrival = Arrival.MOVING
	elif not body.ready():
		if move_state == Move.TURNING:
			arrival = Arrival.MOVING
		elif move_state == Move.MOVING and not marks_time():
			arrival = Arrival.START if was == Arrival.NONE or was == Arrival.END else Arrival.MOVING
	elif body.finished() and move_state != Move.NONE and was != Arrival.NONE and was != Arrival.END:
		arrival = Arrival.END


func _carries(tile: int) -> bool:
	return tile == Gen4FieldTiles.ICE or not is_heartgold() and (Gen4FieldTiles.bike_slope(tile) or _is_ramp(tile))


static func _is_ramp(tile: int) -> bool:
	return tile == Gen4FieldTiles.RAMP_EAST or tile == Gen4FieldTiles.RAMP_WEST


func move(way: int, pad: Gen4Pad, looks_at_watch: bool = false) -> void: ## `PlayerAvatar_MoveMain`
	if way < 0:
		way = way_from(pad)
	if ride == Ride.BIKE and not is_heartgold() and pad.hit(PokeButton.B) and not _is_ramp(body.under):
		gear = 1 - gear
		sound(&"SEQ_SE_DP_GEAR" if gear == 1 else &"SEQ_SE_DP_GEAR2")
	if not can_start(way):
		return
	_keys = way_held(pad)
	on_foot_step = false
	if _tile_moves(way):
		_lower_watch()
		return
	if ride == Ride.WALK:
		if way >= 0:
			_lower_watch()
		elif looks_at_watch and body.gfx < 100:
			put_on(Dress.WATCH)
	if ride == Ride.BIKE:
		Gen4FieldBike.move(self, way)
	else:
		_walk(way, shoes_lock or pad.down(PokeButton.B))
	if on_foot_step and move_state == Move.MOVING:
		skips_tile = false
		if out_of_mud:
			out_of_mud = false
			body.dry_feet = false
	_step_sounds()


func _lower_watch() -> void: ## `ov5_021E0EEC`
	if ride == Ride.WALK and body.gfx - DRESSES[Dress.WATCH] in [0, 1]:
		put_on(Dress.WALK)


func act(action: int) -> void: ## `PlayerAvatar_SetMovement`
	crowd.player_action = action
	body.order(action)


func bump(way: int, stopped: int) -> void: ## Walks on the spot against whatever is in the way.
	var to: Vector3i = body.ahead(way)
	if stopped & WARP == 0 and (crowd.ground.puzzle == null or not crowd.ground.puzzle.bumps(to.x, to.z)):
		sound(&"SEQ_SE_DP_WALL_HIT")
	body.moving = way
	act(Gen4ObjectAction.SPOT_SLOW + way)


func update_move_state(way: int) -> int:
	if way < 0:
		move_state = Move.NONE
	elif heading() != way and move_state != Move.MOVING:
		move_state = Move.TURNING
	else:
		move_state = Move.MOVING
	return move_state


func _walk(way: int, wants_to_run: bool) -> void: ## `PlayerAvatar_SetMovement_Normal`
	match update_move_state(way):
		Move.NONE:
			act(Gen4ObjectAction.FACE + body.facing)
		Move.TURNING:
			act(Gen4ObjectAction.SPOT_FASTER + (way if guide == null else guide.face(way)))
			body.moving = way
			_step_heard = true
		Move.MOVING when guide != null:
			guide.walk(way, wants_to_run and (shoes or Gen2ModHost.runs_while_held()))
		Move.MOVING:
			_walk_on(way, wants_to_run)


func _walk_on(way: int, wants_to_run: bool) -> void: ## `PlayerAvatar_SetMovement_NormalOverworld`
	var stopped: int = collision(way)
	if ride == Ride.SURF:
		if stopped & ~WATER != 0:
			bump(way, stopped)
			return
		on_foot_step = true
		act(Gen4ObjectAction.WALK_FAST + way)
	elif stopped & JUMP != 0:
		act(Gen4ObjectAction.JUMP_FAR + way)
	elif stopped & JUMP_TWICE != 0:
		act(Gen4ObjectAction.JUMP_TWICE + way)
	elif stopped != 0:
		bump(way, stopped)
	else:
		on_foot_step = true
		var gait: int = Gen4ObjectAction.RUN if wants_to_run and (shoes or Gen2ModHost.runs_while_held()) else Gen4ObjectAction.WALK
		if not is_heartgold():
			gait = DEEP_SNOW_WALKS.get(body.under, gait)
		act(gait + way)


func heading() -> int: ## `PlayerAvatar_GetDistortionDir`: on a wall their picture is turned another way.
	return body.facing if guide == null else guide.heading()


func facing_square() -> Vector3i:
	return body.ahead(body.facing) if guide == null else guide.ahead(guide.heading())


func collision(way: int) -> int: ## `PlayerAvatar_CheckCollision`
	if guide != null:
		return guide.collision(way)
	var stopped: int = body.collision(crowd.ground, crowd.list, way)
	if not crowd.taken.is_empty() and crowd.taken.has(Vector2i(body.ahead(way).x, body.ahead(way).z)):
		stopped |= Gen4Object.SOMEONE
	var next: int = tile_ahead(way)
	var bits: int = 0
	if stopped & (Gen4Object.WALL | Gen4Object.STEEP) != 0:
		bits |= BLOCKED
		if body.under == Gen4FieldTiles.WARP_ENTRANCES[way] or next == Gen4FieldTiles.DOOR:
			bits |= WARP
	if stopped & Gen4Object.SOMEONE != 0:
		bits |= SOMEONE
	if next == Gen4FieldTiles.JUMPS[way] or _leaps(way):
		bits |= JUMP
	if body.on_water(crowd.ground, next):
		bits |= WATER
	if not is_heartgold():
		bits |= _rougher_ground(way, next)
	if ride == Ride.BIKE and _stops_bikes(next):
		bits |= BLOCKED
	return bits


func _leaps(way: int) -> bool:
	var to: Vector3i = body.ahead(way)
	return crowd.ground.puzzle != null and crowd.ground.puzzle.jumps(to.x, to.z, way)


func _is_kept_from(way: int) -> bool:
	return crowd.ground.puzzle != null and crowd.ground.puzzle.refuses(body.ahead(way), way)


func _rougher_ground(way: int, next: int) -> int:
	var bits: int = JUMP_TWICE if _family == &"platinum" and next == Gen4FieldTiles.DOUBLE_JUMPS[way] and not _is_kept_from(way) else 0
	if way == Gen4Object.Way.EAST and next == Gen4FieldTiles.RAMP_EAST or way == Gen4Object.Way.WEST and next == Gen4FieldTiles.RAMP_WEST:
		bits |= RAMP
	if narrow(next) and (ride != Ride.BIKE or crosses(way, next)):
		bits |= NARROW | BLOCKED
	return bits


func narrow(tile: int) -> bool: ## On one of the bridges a bike's wheels fit.
	return body.on_bridge and (Gen4FieldTiles.bike_bridge_vertical(tile) or Gen4FieldTiles.bike_bridge_horizontal(tile))


func crosses(way: int, tile: int) -> bool: ## Would ride off its side.
	return narrow(tile) and (way < 2) != Gen4FieldTiles.bike_bridge_vertical(tile)


func _stops_bikes(tile: int) -> bool: ## `PlayerAvatar_CheckBikeCollision`
	return body.on_water(crowd.ground, tile) or body.on_snow(tile) or tile == Gen4FieldTiles.VERY_TALL_GRASS or Gen4FieldTiles.mud(tile) or Gen4FieldTiles.grassy_mud(tile)


func tile_ahead(way: int) -> int:
	if guide != null:
		return guide.tile_ahead(way)
	var to: Vector3i = body.ahead(way)
	return crowd.ground.behaviour(to.x, to.z)


func _tile_moves(way: int) -> bool: ## `PlayerAvatar_TryMoveFromCurTileBehavior`
	var tile: int = body.under
	if way < 0 and ride == Ride.BIKE and cycling_road and body.on_bridge and Gen4FieldTiles.bridge(tile):
		return Gen4FieldBike.roll_down(self)
	if skips_tile or not _carries(tile):
		let_go()
		return false
	if tile == Gen4FieldTiles.ICE:
		return _slide()
	return Gen4FieldBike.ramp(self, tile) if _is_ramp(tile) else Gen4FieldBike.slope(self, way)


func let_go() -> void: ## `PlayerAvatar_ClearTileForcedMovement`
	if not forced:
		return
	body.way_locked = false
	body.frozen = false
	if not keeps_speed:
		speed = 0
	forced = false
	keeps_speed = false
	rolled_back = false


func hold_still() -> void: ## Slides without turning or moving a foot.
	body.way_locked = true
	body.frozen = true


func _slide() -> bool: ## `PlayerAvatar_TileMove_Ice`
	var way: int = body.moving
	var rise: int = _rise_ahead(way)
	var stopped: bool = collision(way) != 0
	if not stopped and speed - rise >= 0:
		speed = mini(speed - rise, TOP_SPEED)
		forced = true
		hold_still()
		act([Gen4ObjectAction.WALK_FAST, Gen4ObjectAction.GEAR_FOUR, Gen4ObjectAction.WALK_FASTER, Gen4ObjectAction.WALK_FASTER][speed] + way)
		move_state = Move.MOVING
		return true
	forced = true
	let_go()
	if stopped and (rise <= 0 or is_heartgold()):
		skips_tile = true
		move_state = Move.NONE
		return false
	way = Gen4Object.opposite(way)
	if collision(way) != 0:
		return false
	hold_still()
	act(Gen4ObjectAction.WALK_SLOW + way)
	skips_tile = true
	forced = true
	_keys = Vector2i(-1, -1)
	move_state = Move.MOVING
	return true


func _rise_ahead(way: int) -> int: ## 1 uphill, -1 downhill.
	var by: Vector2i = Gen4Object.STEPS[way] * (4 * Gen4Object.UNIT)
	var there: int = crowd.ground.height(body.position.y, body.position.x + by.x, body.position.z + by.y)
	return 0 if there == Gen4FieldGround.NO_HEIGHT else signi(there - body.position.y)


func forget_keys() -> void:
	_keys = Vector2i(-1, -1)


func _step_sounds() -> void: ## `PlayerAvatar_PlayWalkSE`
	if move_state != Move.MOVING:
		return
	var tile: int = body.under
	var way: int = Gen4ObjectAction.way_of(body.action)
	var next: int = tile if way < 0 else tile_ahead(way)
	if not is_heartgold() and (body.on_snow(tile) or tile == Gen4FieldTiles.SNOW_SHADED):
		sound(&"SEQ_SE_PL_YUKI")
	if Gen4FieldTiles.puddle(tile):
		sound(&"SEQ_SE_DP_FOOT3_0")
	if tile == Gen4FieldTiles.SHALLOW_WATER:
		sound(&"SEQ_SE_DP_FOOT3_1")
	if tile == 0xA4:
		sound(&"SEQ_SE_DP_MARSH_WALK")
	if not marks_time() and (tile == Gen4FieldTiles.VERY_TALL_GRASS or next == Gen4FieldTiles.VERY_TALL_GRASS):
		sound(&"SEQ_SE_DP_KUSA")
	if is_heartgold():
		_footstep(tile, next, way)


func _footstep(tile: int, next: int, way: int) -> void: ## `PlayWalkSEWithCooldown`: every other step.
	if not marks_time() and (tile == Gen4FieldTiles.TALL_GRASS or next == Gen4FieldTiles.TALL_GRASS):
		sound(&"SEQ_SE_GS_KUSA2")
	if way < 0 or Gen4FieldTiles.grass(tile) or Gen4FieldTiles.puddle(tile) or tile == Gen4FieldTiles.SHALLOW_WATER:
		return
	var to: Vector3i = body.ahead(way)
	var kind: int = crowd.ground.step_sound(to.x, to.z)
	_step_heard = false if kind == BRANCHES or arrival == Arrival.NONE else not _step_heard
	if _step_heard or ride == Ride.BIKE or ride == Ride.SURF or kind >= FOOTSTEPS.size():
		return
	crowd.notes.append({"kind": "sound", "id": FOOTSTEPS[1 if kind == 0 and runs() else kind], "with_song": kind in WITH_SONG})


func to_dict() -> Dictionary:
	return {"ride": ride, "gear": gear, "shoes": shoes, "shoes_lock": shoes_lock}


func restore(row: Dictionary) -> void:
	gear = int(row.get("gear", 0))
	shoes = bool(row.get("shoes", false))
	shoes_lock = bool(row.get("shoes_lock", false))
	ride = int(row.get("ride", Ride.WALK))
	put_on([Dress.WALK, Dress.BIKE, Dress.SURF, Dress.COSTUME][ride])
