class_name Gen5Drift
extends RefCounted

## How anything in a battle goes from one value to another (`BattleViewEffectTool_Move`), in 4096ths
## and sixtieths of a second.

enum Way { JUMP, STEP, SWING, SHAKE, SCROLL }

var way: int
var goal: Vector3i
var pace := Vector3i.ZERO
var done: bool = false
var _from: Vector3i
var _frames: int
var _left: int
var _wait: int
var _pause: int = 0
var _count: int


## [param count] is of whole swings there and back. [param mirrored]: a swing that starts the other way, but for its height.
func _init(how: int, from: Vector3i, to: Vector3i, frames: int, wait: int, count: int, mirrored: bool = false) -> void:
	way = how
	goal = to
	_from = from
	_frames = frames
	_left = frames
	_wait = wait
	_count = count * (4 if way == Way.SHAKE else 2)
	if way == Way.STEP or way == Way.SCROLL:
		pace = stride(from, to, frames)
	elif way != Way.JUMP:
		pace = shared(to, frames)
		if mirrored:
			pace *= Vector3i(-1, 1, -1)


static func shared(whole: Vector3i, frames: int) -> Vector3i:
	var out := Vector3i.ZERO
	for axis: int in 3:
		out[axis] = NdsFixed.over(whole[axis], maxi(frames, 1) * NdsFixed.ONE)
	return out


static func stride(from: Vector3i, to: Vector3i, frames: int) -> Vector3i: ## Never too short to get there.
	var out: Vector3i = shared(to - from, frames)
	for axis: int in 3:
		if out[axis] == 0:
			out[axis] = signi(to[axis] - from[axis])
	return out


static func nearer(value: Vector3i, by: Vector3i, to: Vector3i) -> Vector3i:
	value += by
	for axis: int in 3:
		value[axis] = maxi(value[axis], to[axis]) if by[axis] < 0 else mini(value[axis], to[axis])
	return value


func tick(value: Vector3i) -> Vector3i:
	if way == Way.JUMP:
		done = true
		return goal
	var waits: bool = _pause > 0
	_pause = _pause - 1 if waits else _wait
	if way == Way.STEP or way == Way.SCROLL:
		if not waits:
			value = nearer(value, pace, goal)
			done = value == goal
		return value
	if not waits:
		value += pace
		_left -= 1
		if _left == 0:
			_left = _frames
			_count -= 1
			if way == Way.SWING or _count & 1 != 0:
				pace = -pace
	done = _count <= 0
	return _from if done else value
