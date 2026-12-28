class_name Gen5Rails
extends RefCounted
## The lines that people walk on instead of squares. A spot is `(line, along, aside)` in sixteenths of a step, a place in whole steps.

enum Way { NONE, UP, RIGHT, DOWN, LEFT }
enum Bend { STRAIGHT, ROUND_FLAT, ROUND }

const WAYS: Array[Way] = [Way.UP, Way.DOWN, Way.LEFT, Way.RIGHT] ## Of the pad's.
const FACINGS: Array[Vector2i] = [Vector2i.ZERO, Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)] ## East and north.
const NOWHERE: int = 0xFFFFFFFF
const STEP: int = 16
const POINT: int = 112
const LINE: int = 72
const CAMERA: int = 36
const CURVE: int = 36
const FX: float = 4096.0
const NEAR: float = 256.0
const LEVEL: float = 8.0
const SLACK: float = 0.001 ## Of a step, since a line's very end is part of it.

var closed: Dictionary[int, bool] = {} ## Lines that a script has shut: only their mouths can be stood on.
var step_size: float = 1.0 ## Units in a sixteenth of a step.
var lines: Array[Dictionary] = [] ## `{a, b, way, curve, camera, length, from, to}`, the length in sixteenths, then the half widths at both ends.
var points: Array[Dictionary] = [] ## `{lines, ways, widths, at, camera}`
var cameras: Array[PackedInt32Array] = [] ## What each does, then its eight numbers.
var _curves: Array[Dictionary] = []
var _tiles: Array[Dictionary] = []


static func parse(bytes: PackedByteArray, tiles: PackedByteArray) -> Gen5Rails:
	var out := Gen5Rails.new()
	out.step_size = bytes.decode_s32(bytes.decode_u32(4)) / FX
	for at: int in range(bytes.decode_u32(8), bytes.decode_u32(12), POINT):
		out.points.append({"lines": _numbers(bytes, at, 4), "ways": _numbers(bytes, at + 16, 4), "widths": _numbers(bytes, at + 32, 4),
			"at": _place(bytes, at + 48), "camera": bytes.decode_s32(at + 60)})
	for at: int in range(bytes.decode_u32(20), bytes.decode_u32(24), CURVE):
		out._curves.append({"bend": bytes.decode_u32(at), "middle": _place(bytes, at + 4)})
	for at: int in range(bytes.decode_u32(16), bytes.decode_u32(20), CAMERA):
		out.cameras.append(_numbers(bytes, at, 9))
	for at: int in range(bytes.decode_u32(12), bytes.decode_u32(16), LINE):
		var row: PackedInt32Array = _numbers(bytes, at, 6)
		out.lines.append({"a": row[0], "b": row[1], "way": row[2], "curve": row[3], "camera": row[4], "length": row[5] * STEP, "from": 0, "to": 0})
	for number: int in out.lines.size():
		out._measure(number)
	out._read_tiles(tiles)
	return out


static func _numbers(bytes: PackedByteArray, at: int, count: int) -> PackedInt32Array:
	return bytes.slice(at, at + count * 4).to_int32_array()


static func _place(bytes: PackedByteArray, at: int) -> Vector3:
	return Vector3(bytes.decode_s32(at), bytes.decode_s32(at + 4), bytes.decode_s32(at + 8)) / FX


func _measure(number: int) -> void:
	var line: Dictionary = lines[number]
	var from: int = (points[line.a].lines as PackedInt32Array).rfind(number)
	var to: int = (points[line.b].lines as PackedInt32Array).rfind(number)
	line.from = points[line.a].widths[from] if from >= 0 else points[line.b].widths[to]
	line.to = points[line.b].widths[to] if to >= 0 else line.from


func _read_tiles(bytes: PackedByteArray) -> void:
	var at: int = 4
	for number: int in bytes.decode_u32(0):
		var width: int = bytes.decode_u16(at)
		var length: int = bytes.decode_u16(at + 2)
		_tiles.append({"width": width, "length": length, "squares": bytes.slice(at + 4, at + 4 + width * length * 4)})
		at += 4 + width * length * 4


func square(place: Vector3i) -> int: ## What is there, as [Gen5FieldTiles] counts.
	if place.x >= _tiles.size():
		return Gen5FieldTiles.NOWHERE
	var map: Dictionary = _tiles[place.x]
	var across: int = place.z + map.width / 2
	if across < 0 or across >= map.width or place.y < 0 or place.y >= map.length:
		return Gen5FieldTiles.NOWHERE
	return (map.squares as PackedByteArray).decode_u32((across + map.width * place.y) * 4)


func width_at(number: int, along: int) -> int:
	var line: Dictionary = lines[number]
	var last: int = line.length - STEP
	var here: int = last if along < 0 or along > last else along
	return line.from + ((line.to - line.from) * here / last if last != 0 else 0)


func holds(place: Vector3i) -> bool: ## `RailUnit_IsRailPositionInBounds`
	var along: int = place.y * STEP
	return (place.x >= 0 and place.x < lines.size() and absi(place.z * STEP) <= width_at(place.x, along)
		and along >= 0 and along <= lines[place.x].length)


static func spot(place: Vector3i) -> Vector3i:
	return Vector3i(place.x, place.y * STEP, place.z * STEP)


static func whole(at: Vector3i) -> Vector3i:
	return Vector3i(at.x, at.y / STEP, at.z / STEP)


static func opposite(way: Way) -> Way:
	return posmod(way + 1, 4) + 1 as Way if way != Way.NONE else Way.NONE


static func right_of(way: Way) -> Way:
	return way % 4 + 1 as Way if way != Way.NONE else Way.NONE


static func left_of(way: Way) -> Way:
	return opposite(right_of(way))


func _leaving(point: int, way: Way, open_only: bool = false) -> int: ## The line that goes that way from a point, or -1.
	var at: int = (points[point].ways as PackedInt32Array).find(way)
	var found: int = points[point].lines[at] if at >= 0 else -1
	return -1 if found < 0 or open_only and closed.has(found) else mini(found, lines.size() - 1)


func moved(from: Vector3i, way: Way, by: int) -> Vector3i: ## `RailUnit_MoveOnLine`
	var line: Dictionary = lines[from.x]
	if way == line.way or way == opposite(line.way):
		return _moved_along(from, way, by)
	if way != right_of(line.way) and way != left_of(line.way):
		return from
	var by_side: int = by if way == right_of(line.way) else -by
	var to: Vector3i = _stepped(from, Vector2i(0, by_side), way)
	if signi(to.z) == signi(by_side) and to.z % STEP == 0:
		for end: int in 2:
			var next: Vector3i = _into(_leaving(line.b if end == 1 else line.a, way), line.b if end == 1 else line.a, _from_point(to, end == 1), way)
			if next.x >= 0:
				return next
	return _kept(to) if signi(to.z) == signi(by_side) and absi(to.z) <= width_at(from.x, from.y) else to


func _moved_along(from: Vector3i, way: Way, by: int) -> Vector3i:
	var line: Dictionary = lines[from.x]
	var forth: bool = way == line.way
	var to: Vector3i = _stepped(from, Vector2i(by if forth else -by, 0), way)
	var past: bool = to.y >= line.length if forth else to.y < 0
	var too_wide: bool = not past and absi(to.z) > width_at(to.x, to.y)
	if not past and not too_wide:
		return to
	var point: int = line.b if forth else line.a
	var there: Vector2i = _from_point(to, forth)
	var turned: int = to.z if forth else -to.z
	for turn: Way in [way, left_of(way), right_of(way)]:
		if turn == way and too_wide or turn == left_of(way) and turned > 0 or turn == right_of(way) and turned < 0:
			continue
		var next: Vector3i = _into(_leaving(point, turn), point, there, way)
		if next.x >= 0:
			return next
	if too_wide:
		return _kept(to)
	return to if forth and to.y <= line.length else from


func _from_point(at: Vector3i, end: bool) -> Vector2i: ## East and north of one of a line's ends.
	var line: Dictionary = lines[at.x]
	return FACINGS[line.way] * (at.y - (line.length if end else 0)) + FACINGS[right_of(line.way)] * at.z


func _spot_on(number: int, point: int, there: Vector2i) -> Vector3i:
	var line: Dictionary = lines[number]
	var along: Vector2i = FACINGS[line.way] * there
	var aside: Vector2i = FACINGS[right_of(line.way)] * there
	return Vector3i(number, along.x + along.y + (0 if line.a == point else int(line.length)), aside.x + aside.y)


func _into(number: int, point: int, there: Vector2i, way: Way) -> Vector3i: ## `RailUnit_TryEnterLine`, its x -1 where that does not go.
	var no := Vector3i(-1, 0, 0)
	if number < 0:
		return no
	var at: Vector3i = _spot_on(number, point, there)
	if not _open(at) or absi(at.z) > width_at(number, at.y):
		return no
	var length: int = lines[number].length
	if at.y >= 0 and at.y < length:
		return at
	var past: bool = at.y >= length
	var next: int = _leaving(lines[number].b if past else lines[number].a, lines[number].way if past else opposite(lines[number].way), true)
	if next < 0:
		return no if at.y > length else at
	at = Vector3i(next, at.y - length if past else at.y + int(lines[next].length), at.z)
	return no if way == Way.NONE or at.y >= lines[next].length or absi(at.z) > width_at(next, at.y) else at


func _stepped(from: Vector3i, by: Vector2i, way: Way) -> Vector3i: ## `RailUnit_ApplyLineStep`
	var to := Vector3i(from.x, from.y + by.x, from.z + by.y)
	if not closed.has(from.x):
		return to
	var mouth: Vector2i = _mouth(from.x)
	to.y = mini(to.y, mouth.x)
	if _leaving(lines[from.x].a, way) < 0:
		to.z = clampi(to.z, -mouth.y, mouth.y)
	return to


func _open(at: Vector3i) -> bool: ## `RailDisabledLines_AllowsPosition`
	if not closed.has(at.x):
		return true
	var mouth: Vector2i = _mouth(at.x)
	return at.y <= mouth.x and absi(at.z) <= mouth.y


func _mouth(number: int) -> Vector2i: ## How much of a closed line belongs to those it meets.
	var line: Dictionary = lines[number]
	var deep: int = 0
	var wide: int = width_at(number, 0)
	var before: int = _leaving(line.a, opposite(line.way), true)
	if before >= 0:
		wide = maxi(wide, width_at(before, lines[before].length))
	for turn: Way in [left_of(line.way), right_of(line.way)]:
		var beside: int = _leaving(line.a, turn, true)
		if beside >= 0:
			deep = maxi(deep, width_at(beside, 0 if lines[beside].a == line.a else int(lines[beside].length)))
	return Vector2i(deep, wide)


func _kept(at: Vector3i) -> Vector3i:
	var width: int = width_at(at.x, at.y)
	return Vector3i(at.x, at.y, clampi(at.z, -width, width))


func next(place: Vector3i, way: Way) -> Vector3i: ## A whole step further, the same place where there is none.
	return whole(moved(spot(place), way, STEP))


func position(at: Vector3i) -> Vector3: ## Of a spot, in units.
	var line: Dictionary = lines[at.x]
	var curve: Dictionary = _curves[line.curve] if line.curve >= 0 and line.curve < _curves.size() else {"bend": Bend.STRAIGHT}
	var from: Vector3 = points[line.a].at
	var to: Vector3 = points[line.b].at
	var part: float = float(at.y) / float(line.length)
	if curve.bend == Bend.STRAIGHT:
		return from + (to - from) * part + (to - from).cross(Vector3.UP).normalized() * at.z * step_size
	return _on_curve(from, to, curve, part, at.z * step_size)


func _on_curve(from: Vector3, to: Vector3, curve: Dictionary, part: float, aside: float) -> Vector3:
	var middle: Vector3 = curve.middle
	var flat: bool = curve.bend == Bend.ROUND_FLAT
	if flat:
		middle.y = lerpf(from.y, to.y, part)
	var a: Vector3 = from - middle
	var b: Vector3 = to - middle
	if flat:
		a.y = 0.0
		b.y = 0.0
	var arm: Vector3 = a.normalized().slerp(b.normalized(), part) * lerpf(a.length(), b.length(), part)
	var out: Vector3 = Vector3(arm.x, 0.0, arm.z).normalized() if arm.x != 0.0 and arm.z != 0.0 or flat else (to - from).cross(Vector3.UP).normalized()
	var along: Vector3 = (b - a).normalized()
	return middle + arm + out * (-aside if out.cross(along).y < 0.0 else aside)


func heading(at: Vector3i) -> Vector3: ## Where the line leads there (`RailUnit_GetStepVector`).
	var here := Vector3i(at.x, at.y, 0)
	var to: Vector3i = here + Vector3i(0, STEP, 0)
	if to.y >= lines[at.x].length:
		to = moved(here, lines[at.x].way as Way, STEP)
	if to == here:
		here.y -= STEP
	return (position(to) - position(here)).normalized()


func facing(at: Vector3i, way: int) -> Vector3: ## Where somebody there looks who faces that way of the pad's.
	var ahead: Vector3 = heading(at)
	var turns: int = posmod(WAYS[way] - lines[at.x].way, 4)
	var angle: float = -turns * PI / 2.0
	return Vector3(ahead.x, ahead.y * roundf(cos(angle)), ahead.z).rotated(Vector3.UP, angle).normalized()


func met(from: Vector3, to: Vector3) -> Vector3i: ## Where a fall first meets a line (`CalculateRailCurves`), its x -1 for none.
	var best := Vector3i(-1, 0, 0)
	var nearest_yet: float = INF
	for number: int in lines.size():
		if closed.has(number):
			continue
		var a: Vector3 = points[lines[number].a].at
		var b: Vector3 = points[lines[number].b].at
		var hit: Variant = Plane((a - b).cross((a - b).cross(Vector3.UP)).normalized(), b).intersects_segment(from, to)
		var place: Vector3i = _place_near(number, hit) if hit != null else best
		if hit == null or place.x < 0:
			continue
		var far: float = from.distance_to(position(spot(place)))
		if far < nearest_yet:
			nearest_yet = far
			best = place
	return best


func _place_near(number: int, at: Vector3) -> Vector3i:
	var no := Vector3i(-1, 0, 0)
	var steps: int = lines[number].length / STEP
	for along: int in steps:
		var here: Vector3 = position(Vector3i(number, along * STEP, 0))
		var ahead: Vector3 = position(Vector3i(number, (along + 1) * STEP, 0)) - here
		var part: float = (at - here).dot(ahead) / ahead.length_squared()
		if part < -SLACK or part > 1.0 + SLACK:
			continue
		var off: Vector3 = at - here - ahead * part
		if off.length() >= NEAR or absf(off.y) > LEVEL:
			return no
		var aside: float = Vector2(off.x, off.z).length() / step_size
		var out := Vector3i(number, along + roundi(part), roundi(aside / STEP) * (1 if ahead.cross(off).y <= 0.0 else -1))
		return out if holds(out) else no
	return no


func landing(place: Vector3i) -> Vector3i: ## Of a slide that meets a line there: the last free step before a wall, from a little to the right.
	if place.x < 0:
		return place
	var out: Vector3i = Vector3i(-1, 0, 0) if _walled(place) else place
	var wide: int = rows_wide(place)
	for aside: int in range(mini(place.z + 2, wide) - 1, -wide - 1, -1):
		var there := Vector3i(place.x, place.y, aside)
		if _walled(there):
			break
		out = there
	return out


func _walled(place: Vector3i) -> bool:
	return Gen5FieldTiles.has(square(place), Gen5FieldTiles.Flag.WALL)


func rows_wide(place: Vector3i) -> int: ## Whole steps from the middle to the edge there.
	return width_at(place.x, place.y * STEP) / STEP


func from_edge(place: Vector3i) -> int: ## As scripts count how far aside: from the left edge of the wider end.
	return place.z + maxi(lines[place.x].from, width_at(place.x, lines[place.x].length)) / STEP


func by_edge(number: int, along: int, aside: int) -> Vector3i: ## The other way round (`RailUnit_SetLineLocation`).
	return Vector3i(number, along, aside - width_at(number, along * STEP) / STEP)
