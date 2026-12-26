class_name Gen4SummaryGraph
extends Gen4Pentagon

## The picture of a Pokémon's contest conditions (`3d_anim.c`): cool, beauty, cute, smart and tough.

const AREA := Rect2i(140, 48, 80, 84)
const ALPHA: int = 20
const SCALE := Vector2(0.0103073, -0.0103111) ## Pixels a unit of the vertices is worth, `Camera_InitWithPosition`'s flat view as the matrix rounds it.
const CORNERS: Dictionary = {
	Point.TOP: [Vector2i(5138, 735), Vector2i(0, 12), Vector2i(5138, 3784)], Point.RIGHT: [Vector2i(5538, 383), Vector2i(11, 2), Vector2i(8344, 965)],
	Point.LOWER_RIGHT: [Vector2i(5380, -106), Vector2i(7, -11), Vector2i(7079, -2955)], Point.LOWER_LEFT: [Vector2i(4803, -106), Vector2i(-7, -11), Vector2i(3106, -2955)],
	Point.LEFT: [Vector2i(4645, 383), Vector2i(-11, 2), Vector2i(1843, 965)], Point.MIDDLE: [Vector2i(5138, 300), Vector2i.ZERO, Vector2i(5138, 300)],
}
const MIDDLE_LEFT: Array = [Vector2i(5045, 300), Vector2i.ZERO, Vector2i(5045, 300)]
const OWN: Array = [
	{}, {Point.TOP: [Vector2i(5045, 735), Vector2i(0, 12), Vector2i(5045, 3784)], Point.MIDDLE: MIDDLE_LEFT},
	{Point.MIDDLE: MIDDLE_LEFT, Point.LOWER_RIGHT: [Vector2i(5299, -106), Vector2i(7, -11), Vector2i(7079, -2955)]},
	{Point.LOWER_LEFT: [Vector2i(4884, -106), Vector2i(-7, -11), Vector2i(3106, -2955)]},
]


func _init() -> void:
	super(CORNERS, OWN, AREA, ALPHA)


func _spot(vertex: Vector2) -> Vector2:
	return Vector2(Gen4Surface.SIZE) / 2.0 + vertex * SCALE
