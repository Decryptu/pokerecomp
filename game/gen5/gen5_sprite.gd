class_name Gen5Sprite
extends Gen4Sprite

## A [Gen5Rig] in motion among the sprites of a [Gen4Surface], in colours of its own.

const CORNERS: Array[int] = [0, 1, 2, 0, 2, 3]

var puppet: Gen5Puppet


static func on(surface: Gen4Surface, rig: Gen5Rig, at: Vector2i, priority: int = 0, order: int = 0) -> Gen5Sprite: ## Standing where its shadow would be, not about its middle.
	var out := Gen5Sprite.new()
	out.show_rig(rig)
	out.position = at
	out.z_index = Gen4Surface.depth(priority, order)
	out.speed = SPEED
	surface.add_child(out)
	return out


func show_rig(rig: Gen5Rig) -> void:
	puppet = Gen5Puppet.new(rig)
	palette = Gen4Palette.new(Gen4Palette.ROW)
	palette.put(rig.colours)
	queue_redraw()


func play(number: int, _anew: bool = false) -> void:
	puppet.play(number)
	queue_redraw()


func finished() -> bool:
	return not puppet.playing()


func advance(time: float) -> void:
	puppet.tick(int(time))
	if puppet.changed:
		queue_redraw()


func _draw() -> void:
	puppet.pose()
	var side := Vector2(-1.0 if flip_x else 1.0, -1.0 if flip_y else 1.0) * enlarged
	put_on(self, Transform2D(tilt * TAU / 65536.0, side, 0.0, Vector2.ZERO))


func put_on(item: CanvasItem, lie: Transform2D) -> void: ## In the pose it has now.
	if puppet.points.is_empty():
		return
	var order := PackedInt32Array()
	var texels: PackedVector2Array = puppet.texels.duplicate()
	var sheet: Vector2 = puppet.rig.sheet.get_size()
	for first: int in range(0, puppet.points.size(), 4):
		for corner: int in CORNERS:
			order.append(first + corner)
	for index: int in texels.size():
		texels[index] /= sheet
	RenderingServer.canvas_item_add_triangle_array(
		item.get_canvas_item(), order, lie * puppet.points, PackedColorArray([Color.WHITE]), texels, PackedInt32Array(), PackedFloat32Array(), puppet.rig.texture().get_rid()
	)


func paint(canvas: PackedByteArray, extent: Vector2i, offset: Vector2i) -> void: ## Without turning or scaling.
	var side := Vector2i(-1 if flip_x else 1, -1 if flip_y else 1)
	puppet.paint(func(x: int, y: int, index: int) -> void:
		var at: Vector2i = offset + Vector2i(position) + Vector2i(x, y) * side
		if Rect2i(Vector2i.ZERO, extent).has_point(at):
			canvas.encode_u32((at.y * extent.x + at.x) * 4, palette.bytes.decode_u32(index * 4)))
