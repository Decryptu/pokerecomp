class_name Gen5Shadow
extends Node2D
## A band of black let through by `G2_SetBlendAlpha`, for a text over a scene.

const WHOLE: float = 16.0

var area: Rect2:
	set(value):
		area = value
		queue_redraw()
var darkness: int = 0: ## In sixteenths.
	set(value):
		darkness = value
		queue_redraw()


static func over(surface: Gen4Surface, priority: int, where: Rect2, how: int = 0) -> Gen5Shadow:
	var out := Gen5Shadow.new()
	out.z_index = Gen4Surface.plane(priority, 0)
	out.area = where
	out.darkness = how
	surface.add_child(out)
	return out


func _draw() -> void:
	draw_rect(area, Color(Color.BLACK, darkness / WHOLE))
