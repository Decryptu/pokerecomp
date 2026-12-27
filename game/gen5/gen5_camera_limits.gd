class_name Gen5CameraLimits
extends RefCounted
## How far the camera may go on one map (`field_camera_map_boundary`): neither what it looks at nor its own place
## leaves a rectangle or a ring's part, or comes into a rectangle. Lengths are units, 16 to a tile.

enum Shape { NONE, INSIDE, ROUND, OUTSIDE }

const FX: float = 4096.0
const ROW: int = 24
const TARGET: int = 0
const EYE: int = 1
const TURN: int = 0x10000

var _rows: PackedByteArray


static func of(files: Gen4Files, number: int) -> Gen5CameraLimits:
	var out := Gen5CameraLimits.new()
	if number >= 0 and number < files.count(&"field_camera_map_boundary"):
		var bytes: PackedByteArray = files.member(&"field_camera_map_boundary", number)
		out._rows = bytes.slice(4, 4 + bytes.decode_u32(0) * ROW)
	return out


func held(at: Vector3, which: int) -> Vector3: ## [param at], brought back to where [constant TARGET] or [constant EYE] may be.
	for row: int in range(0, _rows.size(), ROW):
		if _rows.decode_u32(row + 4) != which:
			continue
		match _rows.decode_u32(row):
			Shape.INSIDE:
				var area: Rect2 = _area(row)
				at = Vector3(clampf(at.x, area.position.x, area.end.x), at.y, clampf(at.z, area.position.y, area.end.y))
			Shape.ROUND:
				at = _round(row, at)
			Shape.OUTSIDE:
				at = _outside(_area(row), at)
	return at


func _area(row: int) -> Rect2: ## Its numbers are west, east, north and south.
	var corner := Vector2(_rows.decode_s32(row + 8), _rows.decode_s32(row + 16))
	return Rect2(corner, Vector2(_rows.decode_s32(row + 12), _rows.decode_s32(row + 20)) - corner)


func _round(row: int, at: Vector3) -> Vector3:
	var centre := Vector2(_rows.decode_s32(row + 8), _rows.decode_s32(row + 12)) / FX
	var radius: float = _rows.decode_s32(row + 16) / FX
	var from: int = _rows.decode_u16(row + 20)
	var to: int = _rows.decode_u16(row + 22)
	var away: Vector2 = Vector2(at.x, at.z) - centre
	var angle: int = posmod(roundi(atan2(away.x, away.y) / TAU * TURN), TURN)
	var kept: int = angle
	if from > to and angle > to and angle <= from:
		kept = from if absi(to - angle) > absi(from - angle) else to
	elif from < to:
		kept = clampi(angle, from, to)
	if kept == angle and away.length() <= radius:
		return at
	var turned: float = kept * TAU / TURN
	var out: Vector2 = centre + Vector2(sin(turned), cos(turned)) * minf(away.length(), radius)
	return Vector3(out.x, at.y, out.y)


static func _outside(area: Rect2, at: Vector3) -> Vector3: ## By the nearest side.
	if at.x <= area.position.x or at.x >= area.end.x or at.z <= area.position.y or at.z >= area.end.y:
		return at
	var ways: Array[float] = [at.x - area.position.x, area.end.x - at.x, at.z - area.position.y, area.end.y - at.z]
	match ways.find(ways.min()):
		0:
			at.x = area.position.x
		1:
			at.x = area.end.x
		2:
			at.z = area.position.y
		3:
			at.z = area.end.y
	return at
