class_name Gen3Trig
extends RefCounted # `gSineTable` and the affine sprites that turn by it: 256 steps a circle, 256 to the unit. It names no other class, so the table is there whichever loads first.

static var SINE: PackedInt32Array = _sine_table()


static func _sine_table() -> PackedInt32Array:
	var out := PackedInt32Array()
	for index: int in 320:
		out.append(int(sin(index * PI / 128.0) * 256.0))
	return out


static func sine(angle: int) -> int:
	return SINE[angle & 0xFF]


static func transformed(source: Image, matrix: Array[int]) -> Image: # `SetOamMatrix`: a, b, c and d in 256ths; the frame keeps its size.
	var size: Vector2i = source.get_size()
	return sampled(source.get_data().to_int32_array(), size, Vector4i(matrix[0], matrix[1], matrix[2], matrix[3]), Rect2i(Vector2i.ZERO, size))


static func sampled(pixels: PackedInt32Array, size: Vector2i, matrix: Vector4i, box: Rect2i, middle: Vector2i = box.size / 2) -> Image: # The affine units: each screen pixel of [param box] shows the texel its [param matrix] names, the picture's centre lying at [param middle].
	var out := PackedInt32Array()
	out.resize(box.size.x * box.size.y)
	var left: int = box.position.x - middle.x
	for row: int in box.size.y:
		var down: int = box.position.y + row - middle.y
		var u: int = left * matrix.x + down * matrix.y + (size.x << 7)
		var v: int = left * matrix.z + down * matrix.w + (size.y << 7)
		var to: int = row * box.size.x
		var span: Vector2i = _span(_span(Vector2i(0, box.size.x), u, matrix.x, size.x << 8), v, matrix.z, size.y << 8)
		u += matrix.x * span.x
		v += matrix.z * span.x
		for column: int in range(to + span.x, to + span.y):
			out[column] = pixels[(v >> 8) * size.x + (u >> 8)]
			u += matrix.x
			v += matrix.z
	return Image.create_from_data(box.size.x, box.size.y, false, Image.FORMAT_RGBA8, out.to_byte_array())


static func grown(source: Image, step: Vector2i) -> Image: # A double-sized affine sprite, whose texels lie 256 / [param step] dots apart; what its box has no room for is cut.
	var size: Vector2i = source.get_size()
	return sampled(source.get_data().to_int32_array(), size, Vector4i(step.x, 0, 0, step.y), Rect2i(Vector2i.ZERO, size * 2))


static func sized(source: Image, scale: Vector2i) -> Image: # The same by an affine animation's scales, through `ConvertScaleParam`.
	return grown(source, Vector2i(0x10000 / maxi(scale.x, 1), 0x10000 / maxi(scale.y, 1)))


static func _span(within: Vector2i, start: int, step: int, limit: int) -> Vector2i: # The columns of [param within] whose coordinate stays in 0 to [param limit].
	if step == 0:
		return within if start >= 0 and start < limit else Vector2i.ZERO
	var from: int = within.x
	var to: int = within.y
	if step > 0:
		from = maxi(from, ceili(float(-start) / step))
		to = mini(to, ceili(float(limit - start) / step))
	else:
		from = maxi(from, floori(float(limit - start) / step) + 1)
		to = mini(to, floori(float(-start) / step) + 1)
	return Vector2i(from, to) if to > from else Vector2i.ZERO


static func turned(source: Image, angle: int) -> Image:
	return transformed(source, [sine(angle + 64), sine(angle), -sine(angle), sine(angle + 64)])


static func shadow(source: Image, scale: int, color: int) -> Image: # The picture at 256 / [param scale] of its size, in one colour.
	var pixels: PackedInt32Array = transformed(source, [scale, 0, 0, scale]).get_data().to_int32_array()
	for index: int in pixels.size():
		if pixels[index] != 0:
			pixels[index] = color
	return Image.create_from_data(source.get_width(), source.get_height(), false, Image.FORMAT_RGBA8, pixels.to_byte_array())
