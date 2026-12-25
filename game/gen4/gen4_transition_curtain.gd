class_name Gen4TransitionCurtain
extends Node2D

## The black a battle's transition fills background 3 with, a piece at a time, under its sprites.

var _parts: Array[Rect2i] = []
var _shape: Array[Rect2i] = []


func _init() -> void:
	z_index = Gen4Surface.plane(0, 0) + Gen4Surface.SPRITES - 5


func fill(part: Rect2i) -> void: ## `Window_FillRectWithColor`: what is filled stays.
	var inside: Rect2i = part.intersection(Rect2i(Vector2i.ZERO, Gen4Surface.SIZE))
	if not inside.has_area():
		return
	if not _parts.is_empty() and _parts[-1].merge(inside).get_area() == _parts[-1].get_area() + inside.get_area() - _parts[-1].intersection(inside).get_area():
		_parts[-1] = _parts[-1].merge(inside)
	else:
		_parts.append(inside)
	queue_redraw()


func shape(parts: Array[Rect2i]) -> void: ## What is black besides, until the next one is given.
	_shape = parts
	queue_redraw()


func _draw() -> void:
	for part: Rect2i in _parts + _shape:
		draw_rect(Rect2(part), Color.BLACK)


func paint(canvas: PackedByteArray, extent: Vector2i, _offset: Vector2i) -> void:
	for part: Rect2i in _parts + _shape:
		for y: int in range(part.position.y, part.end.y):
			for x: int in range(part.position.x, part.end.x):
				canvas.encode_u32((y * extent.x + x) * 4, 0xFF000000)
