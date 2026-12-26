class_name Gen4HeartGoldPokedexScales
extends RefCounted

## What the scales of Johto's Pokédex do (`ov18_021F504C`): a species and the player fall onto them, the arm
## swings or gives way under the heavier one, and the lighter one may be thrown up, as far as the other screen.

const Who := Gen4PokedexMeasures.Who
const PLAYER_WEIGHTS: Array[int] = [400, 410] ## Tenths of a kilogram.
const LANDS: Array[int] = [2283, 2283, 2283, 2283, 2283, 2283, 2283, 2283, 2283, 2284, 2284, 2284, 2285, 2285, 2285, 2285, 2286] ## What is heard as they come down.
const OUTCOMES: Array[Array] = [ ## Up to which difference in kilograms; how fast the arm goes at first, by how much that changes and at what speed it stops; how fast the lighter one leaves.
	[0, 0, 0, 0, 0], [1, 256, -32, -224, 0], [2, 288, -32, -256, 0], [3, 320, -32, -288, 0], [4, 352, -32, -320, 0], [5, 384, -32, -352, 0], [6, 448, -64, -320, 0], [7, 512, -64, -384, 0],
	[15, 768, 0, 0, 0], [30, 768, 0, 0, -4], [50, 1024, 0, 0, -8], [75, 1024, 0, 0, -12], [105, 1280, 0, 0, -14], [155, 1280, 0, 0, -18], [235, 1536, 0, 0, -21], [350, 1792, 0, 0, -24], [0x7FFFFFFF, 2048, 0, 0, -24],
]
const TILT: int = 0xA00 ## The most the arm gives way, in the hardware's circle of 65536.
const ARM: float = 56.0
const STAND: int = -16 ## Who stands on a plate, from its middle.
const FROM: int = -120 ## Where they fall from.
const GONE: int = -552 ## So far up nobody comes back.
enum Stage { FALL, SWING, TILT, THROW, REST }

var angle: int = 0 ## Clockwise: the player, on the right, goes down with it.
var _stage: Stage = Stage.FALL
var _row: int = 0
var _way: int = 1 ## -1 when the species is the heavier.
var _steps: int = 0
var _fall: int = FROM ## From the arm's middle, while they fall.
var _speed: int = 0
var _hop: int = 0


func _init(difference: int) -> void: ## The species' weight less the player's, in tenths of a kilogram.
	_way = -1 if difference >= 0 else 1
	var apart: int = absi(difference) / 10
	_row = OUTCOMES.find_custom(func(each: Array) -> bool: return int(each[0]) >= apart)


func step() -> int: ## The number of the sound it makes, 0 for none.
	match _stage:
		Stage.FALL: return _step_fall()
		Stage.SWING: _step_swing()
		Stage.TILT: _step_tilt()
		Stage.THROW: _step_throw()
	return 0


func settled() -> bool:
	return _stage == Stage.REST


func _step_fall() -> int: ## `ov18_021F50C0`
	_steps += 1
	_fall = mini(_fall + _steps / 4, STAND)
	if _fall < STAND:
		return 0
	_speed = OUTCOMES[_row][1]
	_stage = Stage.REST if _speed == 0 else Stage.SWING if int(OUTCOMES[_row][2]) != 0 else Stage.TILT
	return LANDS[_row]


func _step_swing() -> void: ## `ov18_021F51CC` and those after it
	angle += _speed * _way
	_speed += int(OUTCOMES[_row][2])
	if _speed == int(OUTCOMES[_row][3]):
		_stage = Stage.REST


func _step_tilt() -> void: ## `ov18_021F5638`
	angle += _speed * _way
	if absi(angle) < TILT:
		return
	angle = TILT * _way
	_speed = OUTCOMES[_row][4]
	_stage = Stage.THROW if _speed != 0 else Stage.REST


func _step_throw() -> void: ## `ov18_021F555C`; the lightest beside the heaviest are not pulled back.
	_hop += _speed
	if _row < OUTCOMES.size() - 1:
		_speed += 1
	if _hop >= 0 or _hop <= GONE:
		_hop = mini(_hop, 0)
		_stage = Stage.REST


func end_of(side: int) -> Vector2i: ## The middle of that plate from the arm's.
	var out: Vector2 = Vector2.from_angle(angle * TAU / 65536.0) * ARM
	return Vector2i((out if side == Who.PLAYER else -out).round())


func on(side: int) -> Vector2i: ## The same of who stands there.
	var end: Vector2i = end_of(side)
	if _stage == Stage.FALL:
		return Vector2i(end.x, _fall)
	return end + Vector2i(0, STAND + (_hop if (side == Who.PLAYER) == (_way < 0) else 0))
