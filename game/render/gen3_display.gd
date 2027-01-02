class_name Gen3Display
extends Control # The GBA's 240x160 picture, scaled by a whole number to fit and centred; the counterpart of [Gen2Screen] for a picture drawn whole.

var _texture := ImageTexture.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func show_picture(image: Image) -> void:
	if _texture.get_width() <= 0 or Vector2i(_texture.get_size()) != image.get_size() or _texture.get_format() != image.get_format():
		_texture.set_image(image)
	else:
		_texture.update(image)
	queue_redraw()


static func fit(area: Vector2) -> Rect2: # Where the picture lands in [param area]; a window smaller than it shrinks it.
	var native := Vector2(Gen3Canvas.SIZE)
	var ratio: float = minf(area.x / native.x, area.y / native.y)
	var drawn: Vector2 = native * (floorf(ratio) if ratio >= 1.0 else maxf(ratio, 0.0))
	return Rect2(((area - drawn) * 0.5).floor(), drawn)


func _draw() -> void:
	if _texture.get_width() > 0:
		draw_texture_rect(_texture, fit(size), false)
