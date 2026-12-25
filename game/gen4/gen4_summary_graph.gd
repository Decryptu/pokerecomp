class_name Gen4SummaryGraph
extends Gen4Picture

## The five-sided picture of a Pokémon's contest conditions (`3d_anim.c`): four translucent quads that
## grow from the middle, drawn where the console's camera puts them.

const AREA := Rect2i(140, 48, 80, 84) ## Of the screen, all the shape ever covers.
const COLOUR: int = 15 << 10 | 31 << 5 | 8 ## `GX_RGB(8, 31, 15)`
const ALPHA: float = 21.0 / 32.0 ## What the hardware makes of the polygons' 20.
const SCALE := Vector2(0.0103073, 0.0103111) ## Pixels a unit of the vertices is worth, `Camera_InitWithPosition`'s flat view as the matrix rounds it.
const STEPS: int = 4 ## To the new shape.
enum Condition { COOL, BEAUTY, CUTE, SMART, TOUGH, CENTRE }
const CORNERS: Dictionary = { ## Where a condition of 0 is, a point's worth, and where one of 255 is.
	Condition.COOL: [Vector2i(5138, 735), Vector2i(0, 12), Vector2i(5138, 3784)],
	Condition.BEAUTY: [Vector2i(5538, 383), Vector2i(11, 2), Vector2i(8344, 965)],
	Condition.CUTE: [Vector2i(5380, -106), Vector2i(7, -11), Vector2i(7079, -2955)],
	Condition.SMART: [Vector2i(4803, -106), Vector2i(-7, -11), Vector2i(3106, -2955)],
	Condition.TOUGH: [Vector2i(4645, 383), Vector2i(-11, 2), Vector2i(1843, 965)],
	Condition.CENTRE: [Vector2i(5138, 300), Vector2i.ZERO, Vector2i(5138, 300)],
}
const QUADS: Array = [ ## The corners of each, round it, then how far its own copies of some lie to the side.
	[[Condition.COOL, Condition.BEAUTY, Condition.CUTE, Condition.CENTRE], {}],
	[[Condition.TOUGH, Condition.COOL, Condition.CENTRE, Condition.SMART], {Condition.COOL: -93, Condition.CENTRE: -93}],
	[[Condition.TOUGH, Condition.CENTRE, Condition.CUTE, Condition.SMART], {Condition.CENTRE: -93, Condition.CUTE: -81}],
	[[Condition.CENTRE, Condition.BEAUTY, Condition.CUTE, Condition.SMART], {Condition.SMART: 81}],
]

var settled: bool = false ## The shape is whole, and the marks on its best corners may show.
var _now: Array[PackedVector2Array] = []
var _goal: Array[PackedVector2Array] = []
var _by: Array[PackedVector2Array] = []
var _step: int = 0


func _init() -> void:
	palette = Gen4Palette.new(Gen4Palette.ROW)
	palette.set_colour(1, Color8((COLOUR & 31) << 3 | (COLOUR & 31) >> 2, (COLOUR >> 5 & 31) << 3 | (COLOUR >> 5 & 31) >> 2, (COLOUR >> 10) << 3 | COLOUR >> 12))
	modulate.a = ALPHA
	origin = AREA.position
	visible = false


static func corner(condition: Condition, points: int) -> Vector2i:
	var row: Array = CORNERS[condition]
	return row[2] if points == Gen4SummaryRules.MOST else row[0] + row[1] * points


static func shape(contest: Array) -> Array[PackedVector2Array]: ## The four quads for [param contest]'s cool, beauty, cute, smart and tough.
	var out: Array[PackedVector2Array] = []
	for quad: Array in QUADS:
		var points := PackedVector2Array()
		for condition: Condition in quad[0]:
			var value: int = int(contest[condition]) if condition != Condition.CENTRE else 0
			var spot: Vector2i = corner(condition, value)
			if not (condition == Condition.CUTE or condition == Condition.SMART) or value < Gen4SummaryRules.MOST:
				spot.x += int((quad[1] as Dictionary).get(condition, 0))
			points.append(spot)
		out.append(points)
	return out


func show_mon(contest: Array, afresh: bool) -> void: ## From the middle when the page opens, else from the last Pokémon's shape.
	_goal = shape(contest)
	if afresh or _now.is_empty():
		_now.clear()
		for index: int in QUADS.size():
			var middle := PackedVector2Array()
			middle.resize(QUADS.size())
			middle.fill(_goal[index][(QUADS[index][0] as Array).find(Condition.CENTRE)])
			_now.append(middle)
	_by.clear()
	for index: int in _goal.size():
		var by := PackedVector2Array()
		for vertex: int in _goal[index].size():
			by.append(((_goal[index][vertex] - _now[index][vertex]) / STEPS).round())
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
	for index: int in _now.size():
		for vertex: int in _now[index].size():
			_now[index][vertex] = _goal[index][vertex] if _step == STEPS else _now[index][vertex] + _by[index][vertex]


func _draw_shape() -> void:
	var image: Image = Image.create_empty(AREA.size.x, AREA.size.y, false, Image.FORMAT_R8)
	for quad: PackedVector2Array in _now:
		var spots := PackedVector2Array()
		for vertex: Vector2 in quad:
			spots.append((Vector2(128.0, 96.0) + vertex * SCALE * Vector2(1.0, -1.0)).floor() - Vector2(AREA.position))
		_fill(image, spots)
	show_pixels(image, AREA.position)


static func _fill(image: Image, spots: PackedVector2Array) -> void: ## Every pixel a side passes through counts, as it does for the hardware's translucent polygons.
	for y: int in image.get_height():
		var left: float = INF
		var right: float = -INF
		for index: int in spots.size():
			var from: Vector2 = spots[index]
			var to: Vector2 = spots[(index + 1) % spots.size()]
			var rows := Vector2(maxf(y, minf(from.y, to.y)), minf(y + 1, maxf(from.y, to.y)))
			if rows.x >= rows.y:
				continue
			for row: float in [rows.x, rows.y]:
				var x: float = from.x + (to.x - from.x) * (row - from.y) / (to.y - from.y)
				left = minf(left, x)
				right = maxf(right, x)
		if left < right:
			image.fill_rect(Rect2i(floori(left), y, ceili(right) - floori(left), 1), Color8(1, 0, 0))


func paint(canvas: PackedByteArray, size: Vector2i, offset: Vector2i) -> void:
	if pixels == null:
		return
	var shown: PackedByteArray = pixels.get_data()
	for index: int in shown.size():
		if shown[index] != 0:
			var at: int = ((offset.y + origin.y + index / AREA.size.x) * size.x + offset.x + origin.x + index % AREA.size.x) * 4
			for channel: int in 3:
				canvas[at + channel] = int(canvas[at + channel] * (1.0 - ALPHA) + palette.bytes[4 + channel] * ALPHA)
