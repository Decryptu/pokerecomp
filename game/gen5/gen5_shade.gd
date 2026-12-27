class_name Gen5Shade
extends Gen4Sprite

## The shadow of a [Gen5Sprite] on a floor: its shape laid down as the camera sees it, all in one
## shade, no darker where two of its parts meet.

const SHARE: Vector2i = Vector2i(3, 32) ## What a polygon of alpha 2 covers of what is behind it.

var lie := Transform2D.IDENTITY: ## From the sprite's own pixels to those of the floor.
	set(value):
		if lie != value:
			lie = value
			_shape.queue_redraw()
var of: Gen5Sprite
var _group := CanvasGroup.new()
var _shape := Node2D.new()


static func under(sprite: Gen5Sprite, priority: int, order: int) -> Gen5Shade: ## Added after it, to be stepped after it.
	var out := Gen5Shade.new()
	out.of = sprite
	out.z_index = Gen4Surface.depth(priority, order)
	out.speed = SPEED
	sprite.get_parent().add_child(out)
	return out


func _init() -> void:
	var dark := Gen4Palette.new(Gen4Palette.ROW)
	for index: int in range(1, Gen4Palette.ROW):
		dark.set_colour(index, Color.BLACK)
	palette = dark
	_shape.material = dark.material()
	_shape.draw.connect(_draw_shape)
	_group.self_modulate.a = SHARE.x / float(SHARE.y)
	_group.add_child(_shape)
	add_child(_group)


func advance(_time: float) -> void:
	if of.puppet.changed:
		_shape.queue_redraw()


func _draw() -> void:
	pass


func _draw_shape() -> void:
	of.puppet.pose()
	of.put_on(_shape, lie)


func paint(canvas: PackedByteArray, extent: Vector2i, offset: Vector2i) -> void:
	of.puppet.pose()
	of.puppet.points = lie * of.puppet.points
	var covered: Dictionary[Vector2i, bool] = {}
	of.puppet.paint(func(x: int, y: int, _index: int) -> void: covered[offset + Vector2i(position) + Vector2i(x, y)] = true)
	of.puppet.pose()
	for at: Vector2i in covered:
		if Rect2i(Vector2i.ZERO, extent).has_point(at):
			for part: int in 3:
				canvas[(at.y * extent.x + at.x) * 4 + part] = canvas[(at.y * extent.x + at.x) * 4 + part] * (SHARE.y - SHARE.x) / SHARE.y
