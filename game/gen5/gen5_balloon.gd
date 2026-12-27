class_name Gen5Balloon
extends Node2D

## The white shapes behind a speech window: the tail from the speaker to its frame and, while the
## window opens, the window itself growing out of the speaker's end of it.

const STEPS: int = 8 ## That it opens over.
const TAIL_BASE := Vector2i(64, 16) ## From the frame's end, and its width.
const TAIL_INSIDE: int = 4
const SHADE := Color8(197, 197, 197)

var frame := Rect2() ## Of the window with its frame, on the screen.
var tip := Vector2.ZERO:
	set(value):
		if tip != value:
			tip = value
			queue_redraw()
var side := Vector2i.ZERO ## As [member Gen5Window.tail].
var grown: int = 0: ## Of [constant STEPS].
	set(value):
		grown = value
		queue_redraw()
var opened: bool = false: ## The window itself is up: only the tail is left to draw.
	set(value):
		opened = value
		queue_redraw()


func shape() -> Array[PackedVector2Array]: ## The tail's corners, then the window's while it opens.
	var y: float = frame.position.y + TAIL_INSIDE if side.y < 0 else frame.end.y - TAIL_INSIDE
	var from: float = frame.position.x + TAIL_BASE.x if side.x < 0 else frame.end.x - TAIL_BASE.x - TAIL_BASE.y
	var out: Array[PackedVector2Array] = [PackedVector2Array([tip, Vector2(from, y), Vector2(from + TAIL_BASE.y, y)])]
	if not opened:
		out.append(PackedVector2Array([frame.position, Vector2(frame.end.x, frame.position.y), frame.end, Vector2(frame.position.x, frame.end.y)]))
	for corners: PackedVector2Array in out:
		for index: int in corners.size():
			corners[index] = tip.lerp(corners[index], grown / float(STEPS))
	return out


func _draw() -> void:
	if grown <= 0:
		return
	var parts: Array[PackedVector2Array] = shape()
	draw_colored_polygon(parts[0], Color.WHITE)
	if parts.size() > 1:
		var area := Rect2(parts[1][0], parts[1][2] - parts[1][0])
		draw_rect(area, Color.WHITE)
		draw_rect(Rect2(area.position + area.size * Vector2(0.75, 0.875), area.size * Vector2(0.25, 0.125)), SHADE) # Two texels of the window's picture are grey.


func paint(canvas: PackedByteArray, size: Vector2i, _offset: Vector2i) -> void:
	if grown <= 0:
		return
	for corners: PackedVector2Array in shape():
		var area: Rect2 = Rect2(corners[0], Vector2.ZERO).expand(corners[1]).expand(corners[2])
		for y: int in range(maxi(int(area.position.y), 0), mini(ceili(area.end.y), size.y)):
			for x: int in range(maxi(int(area.position.x), 0), mini(ceili(area.end.x), size.x)):
				if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), corners):
					canvas.encode_u32((y * size.x + x) * 4, 0xFFFFFFFF)
