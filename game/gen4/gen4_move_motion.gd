class_name Gen4MoveMotion
extends RefCounted

## The paths things follow in a move animation (`battle_anim_helpers.c`), in the cartridge's fixed point:
## a straight one, one round a circle, both at once for an arc, or a way back and forth. [method update]
## takes a step and is false once none is left.

const ONE: int = 4096
const WHOLE: int = 0x100 ## A picture's scale at its own size.
const TURN: int = 0x10000
const REFERENCE: int = 100 ## What scales are usually given in parts of.
const SWINGS: int = 4 ## Moves of a shake that make one of its count.

var x: int = 0
var y: int = 0
var steps: int = 0
var _at := Vector2i.ZERO ## In [constant ONE]s.
var _pace := Vector2i.ZERO
var _angle := Vector2i.ZERO
var _spin := Vector2i.ZERO
var _reach := Vector2i.ZERO
var _swing: Array[int] = [] ## Of a shake: how far it goes next, how often it moves, steps since, moves so far.


static func line(from: Vector2i, to: Vector2i, count: int) -> Gen4MoveMotion: ## `PosLerpContext`.
	var out := Gen4MoveMotion.new()
	out._set_line(from, to, count)
	return out


static func round_about(from: Vector2i, to: Vector2i, reach: Vector2i, count: int) -> Gen4MoveMotion: ## `RevolutionContext`, angles in degrees, [param reach] in pixels.
	var out := Gen4MoveMotion.new()
	out._set_round(from, to, reach * ONE, count)
	return out


static func oval(revolutions: int, each: int) -> Gen4MoveMotion: ## `RevolutionContext_InitOvalRevolutions`.
	var out: Gen4MoveMotion = round_about(Vector2i.ZERO, Vector2i(360, 360), Vector2i(32, -8), each)
	out.steps *= revolutions
	return out


static func arc(from: Vector2i, to: Vector2i, count: int, height: int) -> Gen4MoveMotion: ## `XYTransformContext_InitParabolic`; [param height] is how far up the screen it goes.
	var out: Gen4MoveMotion = line(from, to, count)
	out._set_round(Vector2i(0, 90), Vector2i(0, 270), Vector2i(0, height * ONE), count)
	return out


static func value(from: int, to: int, count: int, way: int = 1) -> Gen4MoveMotion: ## `ValueLerpContext`: whole numbers only, in [member x]; the other [param way], not to [param to].
	var out: Gen4MoveMotion = line(Vector2i(from, 0), Vector2i(to, 0), 0)
	out.steps = count
	out._pace.x = (_ratio((to - from) * ONE, maxi(count, 1)) >> 12) * way * ONE
	return out


static func swell(from: Vector2i, to: Vector2i, count: int, reference: int = REFERENCE) -> Gen4MoveMotion: ## `ScaleLerpContext`, in [constant WHOLE]s.
	return line(from * WHOLE / reference, to * WHOLE / reference, count)


static func shake(reach: Vector2i, every: int, count: int) -> Gen4MoveMotion: ## `ShakeContext`.
	var out := Gen4MoveMotion.new()
	out.steps = count
	out._reach = reach
	out._swing.assign([every, every, 0])
	return out


func _set_line(from: Vector2i, to: Vector2i, count: int) -> void:
	steps = count
	_at = from * ONE
	if count > 0:
		_pace = Vector2i(_ratio((to.x - from.x) * ONE, count), _ratio((to.y - from.y) * ONE, count))
	x = from.x
	y = from.y


func _set_round(from: Vector2i, to: Vector2i, reach: Vector2i, count: int) -> void:
	steps = count
	_reach = reach
	_angle = Vector2i(angle(from.x), angle(from.y))
	if count > 0:
		_spin = Vector2i((angle(to.x) - _angle.x) / count, (angle(to.y) - _angle.y) / count)


static func _ratio(value_of: int, by: int) -> int: ## `FX_Div`, to the nearest.
	return floori(float(value_of) / by + 0.5)


static func angle(degrees: int) -> int: ## `DEG_TO_IDX`.
	return degrees * 0xFFFF / 360


static func sine(of: int) -> int: ## `FX_SinIdx`.
	return roundi(sin((of >> 4) * TAU / ONE) * ONE)


static func cosine(of: int) -> int:
	return roundi(cos((of >> 4) * TAU / ONE) * ONE)


static func times(a: int, b: int) -> int: ## `FX_Mul`.
	return (a * b + (ONE >> 1)) >> 12


func update() -> bool:
	if steps <= 0:
		return false
	if not _swing.is_empty():
		_step_shake()
		return true
	steps -= 1
	_at += _pace
	x = _at.x >> 12
	y = _at.y >> 12
	if _reach != Vector2i.ZERO:
		_angle = Vector2i(_angle.x + _spin.x & TURN - 1, _angle.y + _spin.y & TURN - 1)
		x += times(sine(_angle.x), _reach.x) >> 12
		y += times(cosine(_angle.y), _reach.y) >> 12
	return true


func shrink(by: int) -> void: ## A smaller round.
	_reach /= by


func mirror() -> void: ## The round goes the other way.
	_reach.x = -_reach.x


func _step_shake() -> void: ## Out, back, out the other way and back; `ShakeContext_FlipPosition` keeps the place before.
	_swing[0] += 1
	if _swing[0] < _swing[1]:
		return
	_swing[0] = 0
	var way: int = [1, 0, -1, 0][_swing[2]]
	x = _reach.x * way
	y = _reach.y * way
	_swing[2] = (_swing[2] + 1) % SWINGS
	if _swing[2] == 0:
		steps -= 1


func at() -> Vector2i:
	return Vector2i(x, y)


## How much lower a picture is put when it is scaled about its feet, or higher when about its head
## (`BattleAnimUtil_GetGroundAnchoredScaleOffset`); [param height] is what is empty under it.
static func sunk(height: int, scale: int) -> int:
	var reach: int = 80 - height * 2
	return (reach * ONE - reach * scale * ONE / WHOLE + (ONE >> 1) >> 12) / 2


static func toward(from: int, to: int, by: int) -> int: ## `BattleAnimUtil_StepValue`: there when it returns [param to].
	return maxi(from + by, to) if by < 0 else mini(from + by, to)
