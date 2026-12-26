class_name Gen4BerryGraph
extends Gen4Pentagon

## The picture of a Berry's flavors on its tag (`applications/berry_tag.c`): spicy, dry, sweet, bitter and sour.

const AREA := Rect2i(136, 24, 74, 72)
const ALPHA: int = 24
const UNIT: float = 4096.0
const CORNERS: Dictionary = {
	Point.TOP: [Vector2i(1408, 1607), Vector2i(0, 28), Vector2i(1408, 2986)], Point.RIGHT: [Vector2i(1549, 1465), Vector2i(20, 8), Vector2i(2540, 1856)],
	Point.LOWER_RIGHT: [Vector2i(1500, 1255), Vector2i(13, -22), Vector2i(2144, 167)], Point.LOWER_LEFT: [Vector2i(1355, 1255), Vector2i(-13, -22), Vector2i(704, 167)],
	Point.LEFT: [Vector2i(1307, 1465), Vector2i(-20, 8), Vector2i(319, 1856)], Point.MIDDLE: [Vector2i(1408, 1410), Vector2i.ZERO, Vector2i(1408, 1410)],
}
const MIDDLE_RIGHT: Array = [Vector2i(1448, 1410), Vector2i.ZERO, Vector2i(1448, 1410)]
const OWN: Array = [
	{}, {Point.TOP: [Vector2i(1448, 1607), Vector2i(0, 28), Vector2i(1448, 2986)], Point.MIDDLE: MIDDLE_RIGHT},
	{Point.MIDDLE: MIDDLE_RIGHT, Point.LOWER_RIGHT: [Vector2i(1535, 1255), Vector2i(12, -22), Vector2i(2144, 167)]},
	{Point.LOWER_LEFT: [Vector2i(1320, 1255), Vector2i(-12, -22), Vector2i(704, 167)]},
]


func _init() -> void:
	super(CORNERS, OWN, AREA, ALPHA)


func _spot(vertex: Vector2) -> Vector2: ## Without a camera: the screen is two units wide and two high.
	return Vector2(vertex.x + UNIT, UNIT - vertex.y) / (2.0 * UNIT) * Vector2(Gen4Surface.SIZE)
