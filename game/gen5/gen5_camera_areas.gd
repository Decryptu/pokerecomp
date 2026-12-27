class_name Gen5CameraAreas
extends RefCounted
## Parts of a map where the camera leans as one walks through (`camera_scene_area.c`): across a rectangle from one
## pose to another, or around a point.

enum Does { AIM_AT_CENTRE, STAND_STILL, LEAN, LEAN_AT_ONCE, LEAN_AND_LAG, LEAN_WHOLE, LEAN_WHOLE_AT_ONCE, LEAN_WHOLE_AND_LAG }

const ROW: int = 72
const RING: int = 0
const TILE: float = 16.0
const HALF: float = 8.0
const FX: float = 4096.0

var on: bool = true
var _camera: Gen5FieldCamera
var _rows: PackedByteArray
var _last: int = -1


func _init(camera: Gen5FieldCamera) -> void:
	_camera = camera


func open(rows: PackedByteArray) -> void:
	_rows = rows
	_last = -1


func step(at: Vector3) -> void: ## [param at]: the player, in units.
	if not on or _rows.is_empty():
		return
	var now: int = -1
	for row: int in _rows.size() / ROW:
		if _holds(row * ROW, at):
			now = row
	if now == _last:
		if now >= 0:
			_do(now * ROW, 66, at)
		return
	if _last >= 0:
		_do(_last * ROW, 70, at)
	if now >= 0:
		_do(now * ROW, 68, at)
	_last = now


func _holds(row: int, at: Vector3) -> bool:
	if _rows.decode_u16(row + 64) == RING:
		return _in_ring(row, at)
	var wide: int = _rows.decode_u16(row + 4)
	var across: bool = wide == 1
	var size := Vector2i(_rows.decode_u16(row + 8), _rows.decode_u16(row + 6)) if across else Vector2i(wide, _rows.decode_u16(row + 8))
	var corner := Vector2i(_rows.decode_u16(row), _rows.decode_u16(row + 2))
	return Rect2i(corner, size).has_point(Vector2i(int(at.x - HALF) / 16, int(at.z - HALF) / 16))


func _in_ring(row: int, at: Vector3) -> bool:
	var away := Vector2(at.x, at.z) - Vector2(_rows.decode_s32(row + 16), _rows.decode_s32(row + 24)) / FX
	var far: float = away.length() * FX
	if far < _rows.decode_s32(row + 8) or far >= _rows.decode_s32(row + 12):
		return false
	var angle: int = posmod(roundi(atan2(away.x, away.y) / TAU * 0x10000), 0x10000)
	var from: int = _rows.decode_u32(row)
	var to: int = _rows.decode_u32(row + 4)
	return angle <= to or angle >= from if to < from else angle >= from and angle < to


func _do(row: int, which: int, at: Vector3) -> void:
	match _rows.decode_u16(row + which):
		Does.AIM_AT_CENTRE:
			_aim(row, at)
		Does.STAND_STILL:
			_camera.stand(_vector(row + 48), _vector(row + 36))
		Does.LEAN:
			_lean(row, at)
		Does.LEAN_AT_ONCE, Does.LEAN_WHOLE_AT_ONCE:
			_lag(row, false)
			_lean(row, at)
		Does.LEAN_AND_LAG, Does.LEAN_WHOLE_AND_LAG:
			_lean(row, at)
			_lag(row, true)
	if _rows.decode_u16(row + which) in [Does.LEAN_WHOLE, Does.LEAN_WHOLE_AT_ONCE, Does.LEAN_WHOLE_AND_LAG]:
		var part: float = _part(row, at)
		_camera.offset = _vector(row + 32).lerp(_vector(row + 44), part)
		_camera.half_view = int(lerpf(_rows.decode_u16(row + 56), _rows.decode_u16(row + 58), part))


func _lag(row: int, late: bool) -> void:
	if _rows.decode_u32(row + 28) != 0:
		_camera.set_late(late)


func _lean(row: int, at: Vector3) -> void:
	var part: float = _part(row, at)
	_camera.frame = Gen5FieldCamera.Frame.BY_TARGET
	_camera.pitch = int(lerpf(_rows.decode_u16(row + 12), _rows.decode_u16(row + 20), part))
	_camera.yaw = int(lerpf(_rows.decode_u16(row + 14), _rows.decode_u16(row + 22), part)) & 0xFFFF
	_camera.distance = lerpf(_rows.decode_s32(row + 16), _rows.decode_s32(row + 24), part) / FX


func _part(row: int, at: Vector3) -> float: ## How far through it, along its longer side.
	var walked: float = at.x - HALF - _rows.decode_u16(row) * TILE
	if _rows.decode_u16(row + 4) != 1:
		walked = at.z - HALF - _rows.decode_u16(row + 2) * TILE
	return walked / (_rows.decode_u16(row + 8) * TILE)


func _aim(row: int, at: Vector3) -> void:
	var centre: Vector3 = _vector(row + 16)
	var pitch: float = _rows.decode_s32(row + 28) * TAU / 0x10000
	var far: float = _rows.decode_s32(row + 32) / FX
	var away: Vector3 = (Vector3(at.x, 0.0, at.z) - Vector3(centre.x, 0.0, centre.z)).normalized()
	_camera.stand(centre + away * cos(pitch) * far + Vector3(0.0, sin(pitch) * far, 0.0), centre)


func _vector(at: int) -> Vector3:
	return Vector3(_rows.decode_s32(at), _rows.decode_s32(at + 4), _rows.decode_s32(at + 8)) / FX
