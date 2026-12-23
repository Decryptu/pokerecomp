class_name Gen3RouletteWheel
extends RefCounted # The turning wheel and its balls, from the throw to the slot each one keeps; the ball's numbers are the cartridge's 32-bit floats.

const CENTER := Vector2i(116, 80)
const SLOT: int = 30 # Degrees.
const SLOT_MIDDLE: int = 14
const STARTS: Array[int] = [0, 180, 90, 270]
const NOON: int = 13
const RIM: float = 68.0
const SEAT: int = 30 # How far from the centre a ball rests in its slot.
const LIFT: int = 45
const FRIENDLY: int = 192 # Of 256: a helper from the party's own kind puts the ball where the player bet.
const SHROOMISH: int = 285
const TAILLOW: int = 276
const PAN: int = 63
const SE_ROLL: int = 92
const SE_ROLL_SLOWER: int = 93
const SE_BOUNCE: int = 56
const SE_THROW: int = 61
const SE_LAND: int = 71
const ANIMS: Array = [ # `sAnims_Ball`, by the picture's first tile: three speeds, a stop from each of their four frames, and still.
	[[0, 5], [4, 5], [8, 5], [4, 5], [Gen3SpriteAnim.JUMP, 0]], [[0, 10], [4, 10], [8, 10], [4, 10], [Gen3SpriteAnim.JUMP, 0]],
	[[0, 15], [4, 15], [8, 15], [4, 15], [Gen3SpriteAnim.JUMP, 0]],
	[[4, 2], [8, 5], [4, 5], [12, 5]], [[8, 2], [4, 5], [0, 5], [12, 5]], [[4, 2], [0, 4], [4, 4], [8, 4], [12, 4]], [[0, 2], [4, 5], [8, 5], [12, 5]],
	[[0, 2], [4, 5], [8, 5], [12, 5]],
]
const LEFT: int = 0 # The balls' `data[]`; LEFT is `sStillStuck` until the ball is stuck.
const COUNT: int = 2
const ANGLE: int = 3
const DISTANCE: int = 4
const WHEEL_ANGLE: int = 6
const STEPS: int = 7

enum Ball { ROLLING, STUCK, LANDED }

var board: Gen3RouletteBoard
var angle: int = 0
var delay: int
var offset := Vector2i.ZERO # `gSpriteCoordOffset`.
var balls: Array[Gen3RoulettePart] = []
var state: int = Ball.ROLLING
var slot: int = 0
var stuck: bool = false
var freed: bool = false
var helper: Gen3RouletteHelper
var sounds: Array[Dictionary] = []
var _sines: PackedByteArray
var _random: Gen3Random
var _timer: int = 0
var _ball: Gen3RoulettePart
var _stuck_slot: int = 0
var _long: int = 1 # The throw's distance shared out: three fifths fast, then a fifth each for the next two.
var _short: int = 1
var _angle: float = 0.0
var _speed: float = 0.0
var _speed_step: float = 0.0
var _distance: float = 0.0
var _fall: float = 0.0
var _fall_step: float = 0.0
var _land_at: float = 0.0


func _init(rules: Gen3RouletteBoard, sines: PackedByteArray, stream: Gen3Random) -> void:
	board = rules
	_sines = sines
	_random = stream
	delay = rules.wheel_delay
	for index: int in Gen3RouletteBoard.BALLS:
		balls.append(Gen3RoulettePart.new(ANIMS))


static func f32(value: float) -> float:
	return Vector2(value, 0.0).x


func sine(degrees: int) -> int: # `Sin2`, in 4096ths.
	var value: int = _sines.decode_s16(degrees % 180 * 2)
	return -value if degrees / 180 & 1 != 0 else value


func cosine(degrees: int) -> int:
	return sine(degrees + 90)


func around(degrees: int, distance: int) -> Vector2i:
	return Vector2i(sine(degrees) * distance >> 12, -cosine(degrees) * distance >> 12)


func pace(frames: int) -> void:
	delay = frames
	_timer = 0


func spin() -> void: # `Task_SpinWheel`.
	_timer += 1
	if _timer > delay:
		_timer = 0
		angle -= board.wheel_step
		if angle < 0:
			angle = 360 - board.wheel_step


func clear() -> void: # `HideWheelBalls`.
	for ball: Gen3RoulettePart in balls:
		ball.shown = false
		ball.act = &""
		ball.data.fill(0)
		ball.anim.start(0)


func settle() -> void: # `ResetBallDataForNewSpin`.
	stuck = false
	freed = false


func step() -> void: # `AnimateSprites` over the balls, then over what frees one.
	for ball: Gen3RoulettePart in balls:
		if ball.act != &"":
			call(ball.act, ball)
		ball.animate()
	if helper != null:
		helper.step(self, _ball)
		if helper.parts.is_empty():
			helper = null


func sound(id: int) -> void:
	sounds.append({"kind": "sound", "id": id})


func cry(species: int, pan: int) -> void:
	sounds.append({"kind": "cry", "species": species, "mode": 0, "pan": pan})


func pan_sounds(pan: int) -> void:
	sounds.append({"kind": "pan_sounds", "pan": pan})


func aim(ball: int, thrown: int) -> void: # `Task_InitBallRoll`: one draw decides where the ball starts and how far it goes.
	var draw: int = _random.next()
	_ball = balls[ball]
	state = Ball.ROLLING
	slot = 0
	_stuck_slot = 0
	var choices: int = board.spread(thrown, draw)
	var late: int = int(board.hour >= NOON)
	_short = (int(board.rates["distance"]) + draw % choices - choices / 2) / 5
	_long = _short * 3
	_angle = STARTS[(draw & 1) + (late if draw % 100 < 80 else 1 - late) * 2]
	_speed = float(board.rates["ball_speed"])
	_speed_step = f32((_speed * 0.5 - _speed) / _long)
	_distance = RIM
	_fall = -f32(8.0 / _long)
	_fall_step = 0.0


func roll() -> void: # `Task_RollBall`.
	_ball.act = &"_start"
	sound(SE_ROLL)


func _move(ball: Gen3RoulettePart) -> void: # `UpdateBallPos`.
	_speed = f32(_speed + _speed_step)
	_angle = f32(_angle + _speed)
	if _angle >= 360.0:
		_angle = f32(_angle - 360.0)
	elif _angle < 0.0:
		_angle = f32(_angle + 360.0)
	ball.data[ANGLE] = int(_angle)
	_fall = f32(_fall + _fall_step)
	_distance = f32(_distance + _fall)
	ball.data[DISTANCE] = int(_distance)
	ball.by = around(ball.data[ANGLE], ball.data[DISTANCE])
	pan_sounds(ball.by.x)


func _on_wheel(ball: Gen3RoulettePart) -> int: # `UpdateBallRelativeWheelAngle`.
	ball.data[WHEEL_ANGLE] = posmod(ball.data[ANGLE] - angle, 360)
	return ball.data[WHEEL_ANGLE]


func _start(ball: Gen3RoulettePart) -> void:
	ball.data[COUNT] = 0
	_move(ball)
	ball.shown = true
	ball.act = &"_fast"


func _fast(ball: Gen3RoulettePart) -> void:
	_move(ball)
	if _distance > 60.0:
		return
	sound(SE_ROLL_SLOWER)
	_fall = -f32(20.0 / _short)
	_speed_step = f32(f32(1.0 - _speed) / _short)
	ball.anim.start(1)
	ball.act = &"_medium"


func _medium(ball: Gen3RoulettePart) -> void:
	_move(ball)
	if _distance > 40.0:
		return
	_fall = -f32(4.0 / _short)
	_speed_step = -f32(_speed / _short)
	ball.anim.start(2)
	ball.act = &"_slow"


func _slow(ball: Gen3RoulettePart) -> void: # It drops only over the middle of a slot.
	_move(ball)
	if _speed > 0.5:
		return
	slot = _slot_below(ball)
	if _on_wheel(ball) % SLOT == SLOT_MIDDLE:
		_speed_step = 0.0
		_speed = f32(_speed - f32(float(board.wheel_step) / (board.wheel_delay + 1)))
		ball.act = &"_drop"
	elif _speed_step != 0.0 and _speed < 0.0:
		_speed_step = 0.0
		_speed = 0.0
		_fall = f32(_fall / 1.2)


func _slot_below(ball: Gen3RoulettePart) -> int:
	return _on_wheel(ball) / SLOT


func _drop(ball: Gen3RoulettePart) -> void: # `SpriteCB_RollBall_TryLand`: off a taken slot it rolls to the next on either side.
	_move(ball)
	slot = _slot_below(ball)
	if not _is_taken(slot):
		_land(ball)
		return
	sound(SE_BOUNCE)
	var right: bool = _random.next() & 1 != 0
	var next: int = (slot + (1 if right else Gen3RouletteBoard.SLOTS - 1)) % Gen3RouletteBoard.SLOTS
	_stuck_slot = next if right else slot
	_speed = 0.0 if right else board.drift * 2.0
	ball.data[LEFT] = int(_is_taken(next))
	ball.data[COUNT] = board.narrow
	if ball.data[LEFT] == 0:
		if board.table != 0:
			ball.data[COUNT] = board.wide
		else:
			_speed = 0.5 if right else -1.5
	_fall = f32(0.085)
	ball.act = &"_bounce"


func _is_taken(which: int) -> bool:
	return board.slot_flag(which) & board.hits != 0


func _bounce(ball: Gen3RoulettePart) -> void: # `SpriteCB_RollBall_TryLandAdjacent`.
	_move(ball)
	if ball.data[COUNT] == 16:
		_fall = -_fall
	ball.data[COUNT] -= 1
	if ball.data[COUNT] != 0:
		return
	if ball.data[LEFT] == 0:
		_land(ball)
	else:
		ball.anim.paused = true
		sound(SE_BOUNCE)
		_stick(ball)


func _land(ball: Gen3RoulettePart) -> void: # `LandBall`.
	state = Ball.LANDED
	ball.anim.start(ball.anim.cmd_index + 3)
	slot = _slot_below(ball)
	ball.data[DISTANCE] = SEAT
	ball.data[WHEEL_ANGLE] = slot * SLOT + SLOT / 2
	ball.act = &"_ride"
	sound(SE_LAND)


func _ride(ball: Gen3RoulettePart) -> void: # `SpriteCB_BallLandInSlot`.
	ball.data[ANGLE] = (angle + ball.data[WHEEL_ANGLE]) % 360
	ball.by = around(ball.data[ANGLE], ball.data[DISTANCE]) + Vector2i(0, offset.y)


func _stick(ball: Gen3RoulettePart) -> void: # `SetBallStuck`: where the ball is chooses who comes, and which free slot it will reach.
	var draw: int = _random.next()
	state = Ball.STUCK
	stuck = true
	freed = false
	_angle = ball.data[ANGLE]
	_fall = 0.0
	_speed = board.drift
	var edge: int = board.table * SLOT + 48
	var quarter: int = 0
	while quarter < 3 and not (edge < ball.data[ANGLE] and ball.data[ANGLE] <= edge + 90):
		quarter += 1
		edge += 90
	var left: bool = quarter >= 2
	var bird: bool = quarter % 2 == 1
	ball.data[LEFT] = int(left)
	cry(TAILLOW if bird else SHROOMISH, PAN if bird and not left else -PAN)
	var open: Array[int] = []
	var wanted: int = 0
	for away: int in range(2, 11 if bird and board.table == 1 else 7):
		var other: int = (_stuck_slot + away) % Gen3RouletteBoard.SLOTS
		if not _is_taken(other):
			open.append(away)
			if wanted == 0 and board.slot_flag(other) & board.covers(board.bet) != 0:
				wanted = away
	var friend: bool = board.friends & (2 if bird else 1) != 0
	ball.data[STEPS] = wanted if friend and wanted != 0 and draw % 256 < FRIENDLY else open[draw % open.size()]
	ball.act = &"_call_bird" if bird else &"_call_mon"


func _call_mon(ball: Gen3RoulettePart) -> void: # `SpriteCB_UnstickBall`.
	_move(ball)
	helper = Gen3RouletteHelper.new(board, ball, false)
	ball.act = &"_await_quake"


func _call_bird(ball: Gen3RoulettePart) -> void:
	_move(ball)
	helper = Gen3RouletteHelper.new(board, ball, true)
	ball.act = &"_await_bird"


func _await_quake(ball: Gen3RoulettePart) -> void: # `SpriteCB_UnstickBall_Shroomish`: thrown up from the top or the bottom, to fall [constant STEPS] slots on.
	_move(ball)
	var left: bool = ball.data[LEFT] != 0
	if ball.data[ANGLE] != (180 if left else 0):
		return
	var steps: float = ball.data[STEPS]
	var span: float = f32(steps * board.wide + (board.narrow - 1))
	_land_at = _distance
	_fall = f32(steps / int(board.rates["mon_slowdown"])) * (-1.0 if left else 1.0)
	_fall_step = -f32(f32(_fall * 2.0 / span) + f32(2.0 / f32(span * span)))
	_speed = 0.0
	ball.replay(0)
	ball.data[COUNT] = 0
	ball.act = &"_fly"


func _fly(ball: Gen3RoulettePart) -> void: # `SpriteCB_UnstickBall_ShroomishBallFall`.
	_move(ball)
	ball.data[COUNT] += 1
	ball.shown = ball.data[DISTANCE] >= -132 and ball.data[DISTANCE] <= 80
	var back: float = f32(_land_at - 2.0)
	if ball.data[COUNT] >= SLOT and (_distance >= back if ball.data[LEFT] != 0 else _distance <= back):
		_land(ball)


func _await_bird(ball: Gen3RoulettePart) -> void: # `SpriteCB_UnstickBall_Taillow`.
	_move(ball)
	if ball.data[ANGLE] == (270 if ball.data[LEFT] != 0 else 90):
		ball.data[COUNT] = 0
		ball.act = &"_carried"


func _carried(ball: Gen3RoulettePart) -> void: # `SpriteCB_UnstickBall_TaillowPickUp`: it bobs with the wings.
	var wings: Gen3SpriteAnim = helper.mon.anim
	var flap: int = 1 if wings.cmd_index == 1 else -1
	ball.data[COUNT] += 1
	if ball.data[COUNT] <= LIFT:
		ball.by.y -= 1
		if ball.data[COUNT] == LIFT and flap == 1:
			ball.by.y += 1
	elif ball.data[COUNT] < ball.data[STEPS]:
		if wings.delay == 0:
			ball.by.y += flap
	else:
		ball.replay(1)
		ball.data[COUNT] = 0
		ball.act = &"_dropped"
		sound(SE_THROW)


func _dropped(ball: Gen3RoulettePart) -> void:
	var time: int = ball.data[COUNT]
	ball.by.y = int(f32(f32(time * f32(0.05)) * time)) - LIFT
	ball.data[COUNT] += 1
	if ball.data[COUNT] >= SLOT and ball.by.y >= 0:
		_land(ball)
		freed = true
