class_name Gen5RailCamera
extends RefCounted
## How the camera stands to whoever walks on a rail (`rail_function.c`): one of twenty ways, and its numbers.

enum Does {
	STAND_OFF, TURNED, BLEND, FIXED, BLEND_FIXED, BLEND_ORBIT, ORBIT, ORBIT_MOVING, FROM_POINT, HEADING, HEADING_SLOPE, HEADING_MIDDLE,
	LINE_START, LINE_END, BLEND_LATE, TURNED_MIDDLE, BLEND_MIDDLE, TURNED_ASIDE, BLEND_ASIDE, TURNED_ASIDE_LATE
}
const FX: float = 4096.0
const BLENDS: Array[Does] = [Does.BLEND, Does.BLEND_FIXED, Does.BLEND_ORBIT, Does.BLEND_LATE, Does.BLEND_MIDDLE, Does.BLEND_ASIDE]
const MIDDLES: Array[Does] = [Does.TURNED_MIDDLE, Does.BLEND_MIDDLE, Does.HEADING_MIDDLE]
const ASIDES: Array[Does] = [Does.TURNED_ASIDE, Does.BLEND_ASIDE, Does.TURNED_ASIDE_LATE]
const NUMBERS: int = 8

var _rails: Gen5Rails
var _spot: Vector3i
var _row: Array[float] = [] ## The eight numbers as they count there.


static func lay(camera: Gen5FieldCamera, rails: Gen5Rails, spot: Vector3i) -> void:
	var number: int = rails.lines[spot.x].camera
	if number < 0 or number >= rails.cameras.size():
		return
	var one := Gen5RailCamera.new()
	one._rails = rails
	one._spot = spot
	one._do(camera, rails.cameras[number][0] as Does, number)


func _do(camera: Gen5FieldCamera, does: Does, number: int) -> void:
	_row = _numbers(number)
	if does in BLENDS:
		_blend(does != Does.BLEND_FIXED)
	elif does == Does.LINE_START or does == Does.LINE_END:
		_row = _numbers(_end_camera(does == Does.LINE_END))
	if does in ASIDES:
		camera.offset = _vector(3)
	match does:
		Does.STAND_OFF:
			camera.stand(_rails.position(_spot) + _vector(0), _rails.position(_spot))
		Does.FIXED, Does.BLEND_FIXED:
			camera.stand(_vector(0), _vector(3))
			camera.bound = false
		Does.ORBIT, Does.BLEND_ORBIT:
			_orbit(camera, _vector(2))
		Does.ORBIT_MOVING:
			_orbit(camera, _vector(2).lerp(_vector(5), _part()))
		Does.FROM_POINT:
			var away: Vector3 = _rails.position(_spot) - Vector3(_row[2], 0.0, _row[3]) / FX
			_turn(camera, _row[0], _angle(away.x, away.z), _row[1])
		Does.HEADING, Does.HEADING_SLOPE, Does.HEADING_MIDDLE:
			_follow(camera, does == Does.HEADING_SLOPE)
		_:
			_turn(camera, _row[0], _row[1], _row[2])
	if does in MIDDLES:
		_look_at(camera, Vector3i(_spot.x, _spot.y, 0))
	elif does == Does.LINE_START or does == Does.LINE_END:
		_look_at(camera, Vector3i(_spot.x, _rails.lines[_spot.x].length if does == Does.LINE_END else 0, _spot.z))


func _numbers(number: int) -> Array[float]:
	var out: Array[float] = []
	for index: int in NUMBERS:
		out.append(float(_rails.cameras[number][index + 1]))
	return out


func _end_camera(last: bool) -> int:
	return maxi(_rails.points[_rails.lines[_spot.x].b if last else _rails.lines[_spot.x].a].camera, 0)


func _part() -> float:
	return float(_spot.y) / _rails.lines[_spot.x].length


func _blend(turns: bool) -> void: ## Between those of the line's two ends, angles the short way.
	var from: Array[float] = _numbers(_end_camera(false))
	var to: Array[float] = _numbers(_end_camera(true))
	for index: int in NUMBERS:
		var by: float = to[index] - from[index]
		if turns and index < 2 and absf(by) < 0x10000 and absf(by) >= 0x8000:
			by -= signf(by) * 0x10000
		_row[index] = from[index] + by * _part()


func _vector(at: int) -> Vector3:
	return Vector3(_row[at], _row[at + 1], _row[at + 2]) / FX


static func _angle(across: float, along: float) -> float:
	return atan2(across, along) / TAU * 0x10000


func _turn(camera: Gen5FieldCamera, pitch: float, yaw: float, distance: float) -> void:
	camera.frame = Gen5FieldCamera.Frame.BY_TARGET
	camera.bound = true
	camera.pitch = int(pitch) & 0xFFFF
	camera.yaw = int(yaw) & 0xFFFF
	camera.distance = distance / FX


func _look_at(camera: Gen5FieldCamera, spot: Vector3i) -> void:
	camera.bound = false
	camera.target = _rails.position(spot)


func _follow(camera: Gen5FieldCamera, slope: bool) -> void:
	var ahead: Vector3 = _rails.heading(_spot)
	var down: float = _angle(-ahead.y, Vector2(ahead.x, ahead.z).length()) if slope else 0.0
	_turn(camera, _row[1] + down, _row[0] + _angle(-ahead.x, -ahead.z), _row[2])


func _orbit(camera: Gen5FieldCamera, middle: Vector3) -> void: ## On the player's side of a point.
	var away: Vector3 = _rails.position(_spot) - middle
	away = Vector3(away.x, 0.0, away.z).normalized()
	var up: float = _row[0] * TAU / 0x10000
	camera.bound = false
	camera.stand(middle + (away * cos(up) + Vector3.UP * sin(up)) * _row[1] / FX, middle)
