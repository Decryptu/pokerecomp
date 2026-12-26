class_name Gen4DressUpPiece
extends RefCounted
## What the pen moves about while a Pokemon is dressed up (`ov22_02259560.c`): an accessory, a backdrop's sample, or the
## Pokemon itself.

enum Kind { ACCESSORY, BACKDROP, MON }

const MARGINS: Dictionary[int, int] = {32: 10, 64: 20} ## By the length of a side, what of it does not count at either end.
const NEAR := Rect2i(-4, -4, 8, 8) ## An accessory is found by a dot of it this near the pen.
const GRID: int = 4 ## Points across and down that are tried for whether it touches another.

var kind: Kind
var id: int = 0
var at := Vector2i.ZERO ## Its top left corner.
var size := Vector2i.ZERO
var depth: int = 0
var shown: bool = false
var inset := Vector2i.ZERO ## What does not count at the left and at the top,
var outset := Vector2i.ZERO ## at the right and at the bottom.
var pixels := PackedByteArray() ## An index a dot, row by row.


func _init(of_kind: Kind, number: int, picture: PackedByteArray, extent: Vector2i) -> void:
	kind = of_kind
	id = number
	pixels = picture
	size = extent
	inset = Vector2i(MARGINS.get(size.x, 0), MARGINS.get(size.y, 0))
	outset = inset


func measure(photographed: int) -> void: ## `ov22_022590D4`: a Pokemon's margins. Only at leisure in Platinum they are four; else two stand for all.
	var drawn := Rect2i(size / 2, Vector2i.ZERO)
	for y: int in size.y:
		for x: int in size.x:
			if pixels[y * size.x + x] != 0:
				drawn = drawn.expand(Vector2i(x, y))
	inset = drawn.position
	outset = size - drawn.end
	if photographed >= 0:
		inset.y = photographed
		outset = inset


func rect() -> Rect2i:
	return Rect2i(at, size)


func area() -> Rect2i: ## Its box without the margins.
	return Rect2i(at + inset, size - inset - outset)


func opaque(spot: Vector2i) -> bool: ## `ov22_02255420`, [param spot] from its own corner.
	return Rect2i(Vector2i.ZERO, size).has_point(spot) and pixels[spot.y * size.x + spot.x] != 0


func under(pen: Vector2i) -> bool: ## `ov22_022595AC`
	if not rect().has_point(pen):
		return false
	var spot: Vector2i = pen - at
	if kind == Kind.MON:
		return opaque(spot)
	for y: int in range(NEAR.position.y, NEAR.end.y):
		for x: int in range(NEAR.position.x, NEAR.end.x):
			if opaque(spot + Vector2i(x, y)):
				return true
	return false


func points() -> Array[Vector2i]: ## `ov22_022577EC`: sixteen of its area, the edges included.
	var box: Rect2i = area()
	var part: Vector2i = box.size / (GRID - 1)
	var out: Array[Vector2i] = []
	for x: int in GRID:
		for y: int in GRID:
			out.append(Vector2i(box.end.x if x == GRID - 1 else box.position.x + part.x * x, box.end.y if y == GRID - 1 else box.position.y + part.y * y))
	return out
