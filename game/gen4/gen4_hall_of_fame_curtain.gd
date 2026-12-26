class_name Gen4HallOfFameCurtain
extends Node2D

## The black background of the Hall of Fame, let in everywhere but in window 0 (`G2_SetWndOutsidePlane`).

const LAST := Vector2i(255, 191) ## The hardware's window ends before the last column and row.

var open := Rect2i()


func open_to(area: Rect2i) -> void: ## [param area] may be partly or all outside the screen.
	var shown: Rect2i = area.intersection(Rect2i(Vector2i.ZERO, LAST))
	if shown != open:
		open = shown
		queue_redraw()


func _sides() -> Array[Rect2i]:
	if not open.has_area():
		return [Rect2i(Vector2i.ZERO, Gen4Surface.SIZE)]
	return [
		Rect2i(0, 0, Gen4Surface.SIZE.x, open.position.y), Rect2i(0, open.end.y, Gen4Surface.SIZE.x, Gen4Surface.SIZE.y - open.end.y),
		Rect2i(0, open.position.y, open.position.x, open.size.y), Rect2i(open.end.x, open.position.y, Gen4Surface.SIZE.x - open.end.x, open.size.y),
	]


func _draw() -> void:
	for side: Rect2i in _sides():
		draw_rect(Rect2(side), Color.BLACK)


func paint(canvas: PackedByteArray, size: Vector2i, _offset: Vector2i) -> void:
	for side: Rect2i in _sides():
		for y: int in range(side.position.y, side.end.y):
			for x: int in range(side.position.x, side.end.x):
				canvas.encode_u32((y * size.x + x) * 4, 0xFF000000)
