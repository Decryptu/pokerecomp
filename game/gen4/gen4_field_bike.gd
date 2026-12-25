class_name Gen4FieldBike
extends RefCounted
## The player on a bike (`player_move.c`'s `*Bike*`): a steady gear that stops where told, a fast one that has to
## pick up speed, slopes, ramps and narrow bridges. HeartGold and SoulSilver ride the fast gear alone.

const GAITS: Array[int] = [Gen4ObjectAction.GEAR_THREE, Gen4ObjectAction.WALK_FAST, Gen4ObjectAction.GEAR_FOUR, Gen4ObjectAction.WALK_FASTER] ## By speed.
const CRUISE: int = 2 ## The steady gear's speed, and the least the fast one rolls on at.
const TOP: int = Gen4FieldPlayer.TOP_SPEED

static func move(rider: Gen4FieldPlayer, way: int) -> void:
	var fast: bool = rider.is_heartgold() or rider.gear == 1
	var rolls: bool = rider.speed >= CRUISE if fast else rider.braking
	if way < 0:
		if rolls:
			_roll_out(rider)
		else:
			rider.move_state = Gen4FieldPlayer.Move.NONE
			rider.act(Gen4ObjectAction.FACE + rider.body.facing)
			rider.speed = 0
		return
	if not fast:
		rider.braking = false
	if rider.body.facing == way or rider.move_state == Gen4FieldPlayer.Move.MOVING:
		rider.move_state = Gen4FieldPlayer.Move.MOVING
		_ride_on(rider, way, fast)
	elif fast and rolls:
		_roll_out(rider)
	else:
		rider.move_state = Gen4FieldPlayer.Move.TURNING
		rider.speed = 0
		if not rider.crosses(way, rider.body.under):
			rider.act(Gen4ObjectAction.SPOT_FASTER + way)
			rider.body.moving = way


static func _pick_up(rider: Gen4FieldPlayer) -> void: ## `PlayerAvatar_AccelerateBike`
	rider.speed = mini(rider.speed + 1, TOP)
	if rider.speed >= CRUISE:
		rider.braking = true


static func _ride_on(rider: Gen4FieldPlayer, way: int, fast: bool) -> void: ## `PlayerAvatar_SetMovement_BikeThirdGearMoving` and `...FourthGearMoving`.
	var stopped: int = rider.collision(way)
	if stopped & (Gen4FieldPlayer.JUMP | Gen4FieldPlayer.JUMP_TWICE) != 0:
		rider.on_foot_step = true
		if fast:
			_pick_up(rider)
		rider.act((Gen4ObjectAction.JUMP_FAR if stopped & Gen4FieldPlayer.JUMP != 0 else Gen4ObjectAction.JUMP_TWICE) + way)
	elif stopped & Gen4FieldPlayer.RAMP != 0 and (not fast or rider.speed >= TOP):
		rider.on_foot_step = true
		rider.act((GAITS[rider.speed] if fast else Gen4ObjectAction.GEAR_FOUR) + way)
		rider.forced = true
	elif stopped == 0:
		rider.on_foot_step = true
		rider.act((GAITS[rider.speed] if fast else Gen4ObjectAction.GEAR_FOUR) + way)
		if fast:
			_pick_up(rider)
		else:
			rider.speed = CRUISE
	else:
		rider.speed = 0
		if stopped & Gen4FieldPlayer.NARROW != 0 or stopped & Gen4FieldPlayer.RAMP == 0 and rider.crosses(way, rider.body.under):
			rider.act(Gen4ObjectAction.FACE + rider.body.moving)
			rider.forget_keys()
		else:
			rider.bump(way, stopped)


static func _roll_out(rider: Gen4FieldPlayer) -> void: ## `PlayerAvatar_SetMovement_BikeFourthGearBrake`
	rider.move_state = Gen4FieldPlayer.Move.MOVING
	var rolls: bool = rider.speed > 0
	rider.speed = maxi(rider.speed - 1, 0)
	if rider.speed == 0:
		rider.braking = false
	var way: int = rider.body.moving
	var stopped: int = rider.collision(way)
	if stopped & Gen4FieldPlayer.JUMP != 0:
		rider.act(Gen4ObjectAction.JUMP_FAR + way)
	elif stopped & Gen4FieldPlayer.JUMP_TWICE != 0:
		rider.act(Gen4ObjectAction.JUMP_TWICE + way)
	elif stopped & Gen4FieldPlayer.NARROW != 0:
		rider.act(Gen4ObjectAction.FACE + way)
		rider.speed = 0
	elif stopped != 0:
		rolls = false
		rider.bump(way, stopped)
		rider.speed = 0
	else:
		rider.act(GAITS[rider.speed] + way)
	if not rolls:
		rider.braking = false


static func roll_down(rider: Gen4FieldPlayer) -> bool: ## `PlayerAvatar_TileMove_CyclingRoadDown`
	var south: int = Gen4Object.Way.SOUTH
	if rider.collision(south) == 0:
		rider.act(Gen4ObjectAction.WALK_FASTER + south)
		rider.move_state = Gen4FieldPlayer.Move.MOVING
		rider.speed = TOP
	else:
		rider.act(Gen4ObjectAction.FACE + south)
		rider.speed = 0
		rider.move_state = Gen4FieldPlayer.Move.NONE
		rider.braking = false
	return true


static func ramp(rider: Gen4FieldPlayer, tile: int) -> bool: ## `PlayerAvatar_TileMove_BikeRampEast` and `...West`.
	var east: int = 1 if tile == Gen4FieldTiles.RAMP_EAST else 0
	if rider.gear == 1:
		rider.sound(&"SEQ_SE_DP_DANSA4")
	rider.act((Gen4ObjectAction.RAMP_WEST if rider.gear == 1 else Gen4ObjectAction.RAMP_SLOW_WEST) + east)
	rider.forced = true
	rider.keeps_speed = true
	return true


static func slope(rider: Gen4FieldPlayer, way: int) -> bool: ## `PlayerAvatar_TileMove_BikeSlope`: up only at full speed.
	rider.sound(&"SEQ_SE_DP_SUNA")
	var heading: int = rider.body.moving
	if heading == Gen4Object.Way.NORTH:
		if rider.ride == Gen4FieldPlayer.Ride.BIKE and rider.speed >= TOP and way == heading:
			rider.act(Gen4ObjectAction.WALK_FASTER + heading)
			rider.move_state = Gen4FieldPlayer.Move.MOVING
			return true
		if rider.collision(Gen4Object.Way.SOUTH) != 0:
			return false
		rider.speed = 0
		_slip(rider)
		return true
	if heading != Gen4Object.Way.SOUTH:
		return false
	if rider.rolled_back:
		_slip(rider)
	else:
		rider.act(Gen4ObjectAction.WALK_FASTER + heading)
		rider.move_state = Gen4FieldPlayer.Move.MOVING
		if rider.gear == 1:
			rider.speed = TOP
		rider.forget_keys()
	return true


static func _slip(rider: Gen4FieldPlayer) -> void:
	rider.hold_still()
	rider.act(Gen4ObjectAction.WALK_SLOW + Gen4Object.Way.SOUTH)
	rider.forced = true
	rider.move_state = Gen4FieldPlayer.Move.MOVING
	rider.rolled_back = true
	rider.forget_keys()
