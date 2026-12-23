class_name Gen3ConditionGraph
extends RefCounted # The five-cornered condition graph of `menu_specialized.c`, as the pixels each line of the screen shows of its filled picture.

const CENTER := Vector2i(155, 91)
const TOP: int = 56
const BOTTOM: int = 121
const ROWS: int = BOTTOM - TOP + 1
const AREA := Rect2i(13, 7, 13, 9) # The cells it can reach.
const STEPS: int = 10 # Frames from one shape to the next.
const EMPTY: Array[Vector2i] = [CENTER, CENTER, CENTER, CENTER, CENTER]
const ORDER: Array[int] = [0, 4, 3, 2, 1] # The sine turns to the left, from cool to tough.
const CUTE: int = 2
const FLAT_CUTE: int = 32 # A cute line of this length alone is not moved over the middle.
const SHEEN: int = 255
const SPARKLES: int = 9
const SHEEN_STEP: int = 29
const START: int = 0 # A line's columns: its first pixel,
const END: int = 1 # and the one past its last.

enum { COOL, BEAUTY, CUTES, SMART, TOUGH }


static func corners(contest: Array, lengths: PackedByteArray) -> Array[Vector2i]: # `ConditionGraph_CalcPositions`: [param contest] in the Pokémon's own order, cool, beauty, cute, smart and tough.
	var out: Array[Vector2i] = EMPTY.duplicate()
	var angle: int = 64
	for index: int in ORDER:
		if index != COOL:
			angle += 51 + int(index == CUTE)
		var length: int = lengths[clampi(int(contest[index]), 0, 255)]
		out[index] = CENTER + Vector2i((length * _sine(angle + 64)) >> 8, -((length * _sine(angle)) >> 8))
		if index in [BEAUTY, CUTE] and (index != CUTE or length != FLAT_CUTE):
			out[index].x += 1
	return out


static func _sine(angle: int) -> int: # `gSineTable`.
	return int(sin(angle * TAU / 256.0) * 256.0 + signf(sin(angle * TAU / 256.0)) * 0.0001)


static func between(from: Array[Vector2i], to: Array[Vector2i], step: int) -> Array[Vector2i]: # `ConditionGraph_SetNewPositions`: [param step] of [constant STEPS] on the way, the last one [param to].
	if step >= STEPS - 1:
		return to
	var out: Array[Vector2i] = []
	for index: int in to.size():
		var way: Vector2i = (to[index] - from[index]) * 256 / STEPS
		out.append(Vector2i(_rounded(from[index].x * 256 + way.x * step, 8), _rounded(from[index].y * 256 + way.y * step, 8)))
	return out


static func _rounded(value: int, bits: int) -> int:
	return (value >> bits) + ((value >> (bits - 1)) & 1)


static func sparkles(sheen: int) -> int: # How many go round the Pokémon after the first.
	return SPARKLES if sheen >= SHEEN else sheen / SHEEN_STEP


static func lines(points: Array[Vector2i]) -> Array[PackedInt32Array]: # The right half and the left: a pair of columns for each of [constant ROWS], both 0 where nothing shows.
	var right := PackedInt32Array()
	right.resize(ROWS * 2)
	var left: PackedInt32Array = right.duplicate()
	_edge(right, points[COOL], points[BEAUTY], END if points[COOL].y < points[BEAUTY].y else START)
	_edge(right, points[BEAUTY], points[CUTE], END)
	_edge(left, points[COOL], points[TOUGH], START if points[COOL].y < points[TOUGH].y else END)
	_edge(left, points[TOUGH], points[SMART], START)
	var bottom: int = _under(right, left, points[CUTE], points[SMART])
	for y: int in range(points[COOL].y, bottom + 1):
		right[(y - TOP) * 2 + START] = CENTER.x
		left[(y - TOP) * 2 + END] = CENTER.x
	_trim(right, mini(points[COOL].y, points[BEAUTY].y), maxi(bottom, points[CUTE].y))
	_trim(left, mini(points[COOL].y, points[TOUGH].y), maxi(bottom - 1, points[SMART].y))
	return [right, left]


static func _edge(side: PackedInt32Array, from: Vector2i, to: Vector2i, column: int) -> void: # `ConditionGraph_CalcLine`.
	var upper: Vector2i = from if from.y < to.y else to
	var lower: Vector2i = to if from.y < to.y else from
	for y: int in range(upper.y, lower.y + 1):
		side[(y - TOP) * 2 + column] = _across(upper, lower, y) + column


static func _across(upper: Vector2i, lower: Vector2i, y: int) -> int: # Where the line is at [param y].
	return lower.x if y == lower.y else _rounded(_fine(upper, lower, y), 10)


static func _fine(upper: Vector2i, lower: Vector2i, y: int) -> int: # The same in 1024ths.
	return upper.x * 1024 + ((lower.x - upper.x) * 1024) / maxi(lower.y - upper.y, 1) * (y - upper.y)


static func _under(right: PackedInt32Array, left: PackedInt32Array, cute: Vector2i, smart: Vector2i) -> int: # The edge from cute to smart, which changes sides; the row where it does.
	if cute.y == smart.y or cute.x == smart.x:
		var row: int = mini(cute.y, smart.y) - TOP
		right[row * 2 + END] = cute.x + 1
		left[row * 2 + START] = smart.x
		return row + TOP
	var falls: bool = cute.y < smart.y
	var upper: Vector2i = cute if falls else smart
	var lower: Vector2i = smart if falls else cute
	var column: int = END if falls else START
	var bottom: int = lower.y + 1
	for y: int in range(upper.y, lower.y + 1):
		var beyond: bool = (_fine(upper, lower, y) < CENTER.x * 1024) == falls
		if beyond and bottom > lower.y:
			bottom = y
		var side: PackedInt32Array = right if beyond != falls else left
		side[(y - TOP) * 2 + column] = _across(upper, lower, y) + column
	return bottom


static func _trim(side: PackedInt32Array, first: int, last: int) -> void: # Nothing outside the shape, and lines that began past the middle begin there.
	for row: int in ROWS:
		var shown: bool = row + TOP >= first and row + TOP <= last
		if shown and side[row * 2 + START] == 0:
			side[row * 2 + START] = CENTER.x
		if not shown or side[row * 2 + START] >= side[row * 2 + END]:
			side[row * 2 + START] = 0
			side[row * 2 + END] = 0


static func draw(canvas: Gen3Canvas, filled: Image, points: Array[Vector2i], rise: int = 0) -> void: # [param filled] is [constant AREA] as it looks inside the graph, which shows [param rise] pixels higher.
	for side: PackedInt32Array in lines(points):
		for row: int in ROWS - 1:
			var start: int = side[row * 2 + START]
			if side[row * 2 + END] > start:
				var area := Rect2i(start, row + TOP, side[row * 2 + END] - start, 1)
				canvas.image.blit_rect(filled, Rect2i(area.position - AREA.position * 8, area.size), area.position - Vector2i(0, rise))
