class_name Gen4Picture
extends Node2D

## Indexed pixels on a screen, coloured through a [Gen4Palette] row.

var palette: Gen4Palette:
	set(value):
		palette = value
		_recolour()
var row: int = 0:
	set(value):
		if row != value:
			row = value
			_recolour()
var parts: Vector2i = Gen4Palette.SOLID: ## As [member Gen4Sprite.parts].
	set(value):
		if parts != value:
			parts = value
			_recolour()
var origin := Vector2i.ZERO ## Of the pixels, from [member Node2D.position].
var pixels: Image ## R8, one palette index a pixel.
var _texture: ImageTexture
var _dirty: bool = false


func _recolour() -> void:
	material = palette.material(row, parts) if palette != null else null


func show_pixels(image: Image, from: Vector2i = Vector2i.ZERO) -> void:
	pixels = image
	origin = from
	_dirty = true
	queue_redraw()


func touch() -> void: ## [member pixels] were written to.
	_dirty = true


func flush() -> void:
	if palette != null:
		palette.flush()
	if not _dirty or pixels == null or pixels.is_empty():
		return
	_dirty = false
	if _texture == null or Vector2i(_texture.get_size()) != pixels.get_size():
		_texture = ImageTexture.create_from_image(pixels)
		queue_redraw()
	else:
		_texture.update(pixels)


func _draw() -> void:
	flush()
	if _texture != null and pixels != null:
		draw_texture(_texture, Vector2(origin))


func paint(canvas: PackedByteArray, size: Vector2i, offset: Vector2i) -> void: ## The same picture into RGBA8 bytes, for whoever has no renderer.
	if pixels == null or palette == null:
		return
	paint_indices(canvas, size, pixels, palette, row * Gen4Palette.ROW, offset + Vector2i(position) + origin, false, false, parts)


static func paint_indices(canvas: PackedByteArray, size: Vector2i, image: Image, colours: Gen4Palette, first: int, at: Vector2i, flip_x: bool, flip_y: bool, parts: Vector2i = Gen4Palette.SOLID) -> void: ## [param parts] as [member Gen4Sprite.parts].
	var data: PackedByteArray = image.get_data()
	var extent: Vector2i = image.get_size()
	for y: int in range(maxi(-at.y, 0), mini(extent.y, size.y - at.y)):
		var from: int = (extent.y - 1 - y if flip_y else y) * extent.x
		var to: int = ((at.y + y) * size.x + at.x) * 4
		for x: int in range(maxi(-at.x, 0), mini(extent.x, size.x - at.x)):
			var index: int = data[from + (extent.x - 1 - x if flip_x else x)]
			if index != 0 and parts == Gen4Palette.SOLID:
				canvas.encode_u32(to + x * 4, colours.bytes.decode_u32((first + index) * 4))
			elif index != 0:
				for part: int in 3:
					var own: int = colours.bytes[(first + index) * 4 + part] >> 3
					var mixed: int = mini((own * parts.x + (canvas[to + x * 4 + part] >> 3) * parts.y) / 16, 31)
					canvas[to + x * 4 + part] = mixed << 3 | mixed >> 2
