class_name Gen4FieldPuzzleTram
extends Gen4FieldPuzzle
## The Great Marsh's tram (`great_marsh_tram.c`): it waits at one of three stops, comes when called and takes the player along.

enum Ride { CALL = 3, WITH_PLAYER = 4 }
const MODEL: int = 475
const TAG: int = 0
const PLACE := Vector2(1056, 16) ## Across the rails, and over the ground.
const STOPS: Array[int] = [640, 1312, 1728] ## Along the rails, from the north, in units.
const FIRST_STOP: int = 2
const SLOWS: Array[Array] = [[46, 46], [74, 88], [100, 100]] ## The row of squares where it starts to brake, coming from the north and from the south.
const CALLED_SPEEDS: Array[float] = [8, 4, 4, 2, 2, 1, 0.5]
const CALLED_FRAMES: Array[int] = [2, 4, 4, 8, 8, 16] ## At each speed but the last, once it brakes.
const WALKS: Array[int] = [
	Gen4ObjectAction.WALK_SLOWER, Gen4ObjectAction.WALK_SLOW, Gen4ObjectAction.WALK, Gen4ObjectAction.WALK, Gen4ObjectAction.WALK_FAST, Gen4ObjectAction.WALK_FAST,
	Gen4ObjectAction.WALK_FASTER,
]
const BELL: StringName = &"SEQ_SE_DP_TRAIN04"
const DEPARTURE: StringName = &"SEQ_SE_DP_TRAIN02"
const BRAKES: StringName = &"SEQ_SE_DP_TRAIN03"


func begin(_how: int) -> void:
	kept["at"] = FIRST_STOP


func enter() -> void:
	field.props.add(TAG, MODEL, _spot(STOPS[int(kept["at"])]))


static func _spot(z: float) -> Vector3:
	return Vector3(PLACE.x, PLACE.y, z)


func ride(to: int, how: int) -> void: ## `GreatMarshTram_MoveToLocation`
	var south: bool = to > int(kept["at"])
	kept["at"] = to
	field.props.play(TAG, 0, &"", 0)
	await field.ticked
	if how == Ride.WITH_PLAYER:
		field.sound(BELL)
	while field.sounds(&"effect"):
		await field.ticked
	await field.ticked
	var slow: int = SLOWS[to][0 if south else 1]
	if how == Ride.CALL:
		await _come(STOPS[to], south, slow)
	else:
		await _carry(STOPS[to], south, slow)
	field.props.still(TAG)
	await field.ticked


func _come(goal: int, south: bool, slow: int) -> void: ## `CallTramToPlayer`
	var z: float = field.props.place_of(TAG).z
	var level: int = 0
	var frames: int = 0
	while z != goal:
		z = move_toward(z, goal, CALLED_SPEEDS[level])
		var row: int = int((z - 8) / 16)
		if level < CALLED_FRAMES.size() and (row >= slow if south else row <= slow):
			frames += 1
			if frames >= CALLED_FRAMES[level]:
				if level == 0:
					field.sound(BRAKES)
				level += 1
				frames = 0
		field.props.move(TAG, _spot(z))
		await field.ticked


func _carry(goal: int, south: bool, slow: int) -> void: ## `RideTramToArea`: the player walks, ever faster, and it comes along.
	var body: Gen4Object = field.player.body
	var way: int = Gen4Object.Way.SOUTH if south else Gen4Object.Way.NORTH
	var level: int = 0
	while true:
		var z: float = body.position.z / float(Gen4Object.UNIT) + 8
		field.props.move(TAG, _spot(z))
		if z == goal:
			break
		if body.ready():
			body.order(WALKS[level] + way)
			var brakes: bool = body.tile.z >= slow if south else body.tile.z <= slow
			if not brakes and level < WALKS.size() - 1:
				if level == 0:
					field.sound(DEPARTURE)
				level += 1
			elif brakes and level > 0:
				if level == WALKS.size() - 1:
					field.sound(BRAKES)
				level -= 1
		await field.ticked
	await field.ticked
