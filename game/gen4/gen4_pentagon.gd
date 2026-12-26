class_name Gen4Pentagon
extends Gen4Picture

## Five numbers as the corners of a translucent shape that grows from its middle (`include/spider_graph.h`): the
## conditions of a Pokémon, the flavors of a Berry. The console draws it as four quads.

const COLOUR := Color(66.0 / 255.0, 250.0 / 255.0, 122.0 / 255.0) ## `GX_RGB(8, 31, 15)`, its last three bits low because the 3D layer's blend cuts off what this one rounds.
const STEPS: int = 4 ## To the new shape.
const MOST: int = 255
const FINE: float = 16.0 ## Parts of a dot that a vertex is placed by.
enum Point { TOP, RIGHT, LOWER_RIGHT, LOWER_LEFT, LEFT, MIDDLE } ## The first five in the order of the numbers.
const QUADS: Array = [ ## The corners of each, round it.
	[Point.TOP, Point.RIGHT, Point.LOWER_RIGHT, Point.MIDDLE], [Point.LEFT, Point.TOP, Point.MIDDLE, Point.LOWER_LEFT],
	[Point.LEFT, Point.MIDDLE, Point.LOWER_RIGHT, Point.LOWER_LEFT], [Point.MIDDLE, Point.RIGHT, Point.LOWER_RIGHT, Point.LOWER_LEFT],
]

var settled: bool = false ## The shape is whole.
var _corners: Dictionary ## By [enum Point]: where it is for 0, what a point is worth, and where it is for [constant MOST].
var _own: Array ## For each quad the rows of its own that differ from [member _corners].
var _area: Rect2i ## Of the screen, all the shape ever covers.
var _alpha: float
var _now: Array[PackedVector2Array] = []
var _goal: Array[PackedVector2Array] = []
var _by: Array[PackedVector2Array] = []
var _step: int = 0


func _init(corners: Dictionary, own: Array, area: Rect2i, alpha: int) -> void: ## [param alpha] is the polygons', of which the hardware makes one more 32nd.
	_corners = corners
	_own = own
	_area = area
	_alpha = (alpha + 1) / 32.0
	palette = Gen4Palette.new(Gen4Palette.ROW)
	palette.set_colour(1, COLOUR)
	modulate.a = _alpha
	origin = _area.position
	visible = false


func _spot(_vertex: Vector2) -> Vector2: ## The pixel that a vertex falls on.
	return Vector2.ZERO


func shape(numbers: Array) -> Array[PackedVector2Array]: ## The four quads' vertices.
	var out: Array[PackedVector2Array] = []
	for quad: int in QUADS.size():
		var points := PackedVector2Array()
		for corner: Point in QUADS[quad]:
			var row: Array = _row(quad, corner)
			var points_worth: int = int(numbers[corner]) if corner != Point.MIDDLE else 0
			points.append(Vector2(row[2] if points_worth == MOST else row[0] + row[1] * points_worth))
		out.append(points)
	return out


func _row(quad: int, corner: Point) -> Array:
	return (_own[quad] as Dictionary).get(corner, _corners[corner])


func grow(numbers: Array, afresh: bool = false) -> void: ## From the shape as it stands, or [param afresh] from the middle.
	_goal = shape(numbers)
	if afresh or _now.is_empty():
		_now.clear()
		for quad: int in QUADS.size():
			var middle := PackedVector2Array()
			middle.resize(QUADS.size())
			middle.fill(_row(quad, Point.MIDDLE)[0])
			_now.append(middle)
	_by.clear()
	for quad: int in _goal.size():
		var by := PackedVector2Array()
		for vertex: int in _goal[quad].size():
			by.append(((_goal[quad][vertex] - _now[quad][vertex]) / STEPS).round())
		_by.append(by)
	_step = 0
	settled = false
	visible = true


func step() -> void: ## Draws the shape, then moves it on.
	if not visible or settled:
		return
	_draw_shape()
	if _step == STEPS:
		settled = true
		return
	_step += 1
	for quad: int in _now.size():
		for vertex: int in _now[quad].size():
			_now[quad][vertex] = _goal[quad][vertex] if _step == STEPS else _now[quad][vertex] + _by[quad][vertex]


func _draw_shape() -> void:
	var image: Image = Image.create_empty(_area.size.x, _area.size.y, false, Image.FORMAT_R8)
	for quad: PackedVector2Array in _now:
		var spots := PackedVector2Array()
		for vertex: Vector2 in quad:
			spots.append((_spot(vertex) * FINE).floor() / FINE - Vector2(_area.position))
		_fill(image, spots)
	show_pixels(image, _area.position)


static func _fill(image: Image, spots: PackedVector2Array) -> void: ## A dot counts whose top left corner is inside.
	for y: int in image.get_height():
		var left: float = INF
		var right: float = -INF
		for index: int in spots.size():
			var from: Vector2 = spots[index]
			var to: Vector2 = spots[(index + 1) % spots.size()]
			if y >= minf(from.y, to.y) and y < maxf(from.y, to.y):
				var x: float = from.x + (to.x - from.x) * (y - from.y) / (to.y - from.y)
				left = minf(left, x)
				right = maxf(right, x)
		if left < right:
			image.fill_rect(Rect2i(ceili(left), y, ceili(right) - ceili(left), 1), Color8(1, 0, 0))


func paint(canvas: PackedByteArray, size: Vector2i, offset: Vector2i) -> void:
	if pixels == null:
		return
	var shown: PackedByteArray = pixels.get_data()
	for index: int in shown.size():
		if shown[index] != 0:
			var at: int = ((offset.y + origin.y + index / _area.size.x) * size.x + offset.x + origin.x + index % _area.size.x) * 4
			for channel: int in 3:
				canvas[at + channel] = int(canvas[at + channel] * (1.0 - _alpha) + palette.bytes[4 + channel] * _alpha)
