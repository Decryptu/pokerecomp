class_name Gen4ContestFlowers
extends RefCounted
## The six flowers that turn on the front of the contest's stage (`ov17_0223F630`).

const FLOWER := Vector3i(73, 74, 75)
const COLOURS: int = 7
const PRIORITY: int = 3
const ORDER: int = 200
const PLACES: Array[Vector4i] = [ ## Where each is, how far it turns in a step, in 65536ths, and its picture.
	Vector4i(13, 172, -0x180, 1), Vector4i(37, 164, 0x300, 1), Vector4i(64, 176, -0x80, 0),
	Vector4i(192, 176, 0x80, 0), Vector4i(219, 164, -0x300, 1), Vector4i(243, 172, 0x180, 1),
]

var _flowers: Array[Gen4Sprite] = []


func _init(art: Gen4ContestArt, surface: Gen4Surface) -> void: ## Its colours are the screen's first row.
	for place: Vector4i in PLACES:
		_flowers.append(art.sprite(surface, FLOWER, Vector2i(place.x, place.y), 0, Vector2i(PRIORITY, ORDER), place.w))


func step() -> void:
	for index: int in _flowers.size():
		_flowers[index].rotation += PLACES[index].z * TAU / 65536.0


func close() -> void:
	for flower: Gen4Sprite in _flowers:
		flower.queue_free()
	_flowers.clear()
