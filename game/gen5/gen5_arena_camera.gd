class_name Gen5ArenaCamera
extends Gen4MapViewCamera

## The camera of a battle (`view_camera.c`), which moves and shakes on its own clock. Its picture is a
## little wider than the screen, as the games ask for 1.35 to 1.

const HOME_EYE := Vector3i(0x6B33, 0x6B33, 0x114CD)
const HOME_AIM := Vector3i(0, 0x299A, 0)
const SLOPE: float = 921.0 / 3991.0 ## 13 degrees from the middle to the top.
const WIDE: float = 1.35
const NEAR: float = 1.0
const FAR: float = 512.0

var eye: Vector3i = HOME_EYE
var aim: Vector3i = HOME_AIM
var _eye_goal: Vector3i
var _aim_goal: Vector3i
var _eye_pace: Vector3i
var _aim_pace: Vector3i
var _moves: bool = false
var _wait: int = 0
var _pause: int = 0
var _brake: int = 0
var _shake: Gen5Drift
var _shaken := Vector3i.ZERO
var _angles: Array[int] = [] ## Up, around and how far, once it has been turned.


func _init() -> void:
	super()
	set_half_view(atan(SLOPE))
	set_clip(Vector2(NEAR, FAR))
	stretch = Vector2(ASPECT / WIDE, 1.0)
	look()


func sight() -> Projection: ## What it sees, for whoever draws without it.
	var tall: float = SLOPE * NEAR
	var corner: Vector2 = CORNER * tall * 2.0 / lines
	return Projection.create_frustum(corner.x - tall * WIDE, corner.x + tall * WIDE, corner.y - tall, corner.y + tall, NEAR, FAR)


func busy() -> bool:
	return _moves or _shake != null


func set_at(to_eye: Vector3i, to_aim: Vector3i) -> void:
	eye = to_eye
	aim = to_aim
	_angles.clear()
	look()


func go(to_eye: Vector3i, to_aim: Vector3i, frames: int, wait: int, brake: int) -> void: ## [param brake] is how many steps from now it slows down to a half, 0 for never.
	_eye_goal = to_eye
	_aim_goal = to_aim
	_eye_pace = Gen5Drift.stride(eye, to_eye, frames)
	_aim_pace = Gen5Drift.stride(aim, to_aim, frames)
	_brake = brake
	_wait = wait
	_pause = wait
	_moves = true


func turned(pitch: int, yaw: int) -> Vector3i: ## Where it would be once turned about what it looks at, by its angles so far.
	if _angles.is_empty():
		var from: Vector3i = eye - aim
		_angles = [NdsFixed.angle(Vector2i(from.z, from.y)), NdsFixed.angle(Vector2i(from.x, from.z)), roundi(Vector3(from).length())]
	_angles[0] = _angles[0] + pitch & 0xFFFF
	_angles[1] = _angles[1] + yaw & 0xFFFF
	var level: int = NdsFixed.cosine(_angles[0])
	var way := Vector3i(NdsFixed.times(NdsFixed.cosine(_angles[1]), level), NdsFixed.sine(_angles[0]), NdsFixed.times(NdsFixed.sine(_angles[1]), level))
	for axis: int in 3:
		way[axis] = NdsFixed.times(way[axis], _angles[2])
	return aim + way


func shake(across: bool, far: int, frames: int, wait: int, count: int) -> void:
	_shake = Gen5Drift.new(Gen5Drift.Way.SHAKE, Vector3i.ZERO, Vector3i(far, 0, 0) if across else Vector3i(0, far, 0), frames, wait, count)
	if not _moves:
		_wait = 0


func stop() -> void:
	_moves = false
	_shake = null
	_shaken = Vector3i.ZERO


func tick() -> void:
	if not busy():
		return
	if _pause > 0:
		_pause -= 1
		return
	_pause = _wait
	if _brake > 0:
		_brake -= 1
		if _brake == 0:
			_eye_pace = _halved(_eye_pace)
			_aim_pace = _halved(_aim_pace)
	if _moves:
		eye = Gen5Drift.nearer(eye, _eye_pace, _eye_goal)
		aim = Gen5Drift.nearer(aim, _aim_pace, _aim_goal)
		_moves = eye != _eye_goal or aim != _aim_goal
	if _shake != null:
		_shaken = _shake.tick(_shaken)
		if _shake.done:
			_shake = null
	_angles.clear()
	look()


static func _halved(pace: Vector3i) -> Vector3i:
	for axis: int in 3:
		if pace[axis] >> 1 != 0:
			pace[axis] >>= 1
	return pace


func look() -> void:
	look_at_from_position(Vector3(eye + _shaken) / UNITS, Vector3(aim + _shaken) / UNITS)
