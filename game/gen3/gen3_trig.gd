class_name Gen3Trig
extends RefCounted # `gSineTable` and the affine sprites that turn by it: 256 steps a circle, 256 to the unit.


static func sine(angle: int) -> int:
	return Gen3ObjectEvents.SINE[angle & 0xFF]


static func transformed(source: Image, matrix: Array[int]) -> Image: # `SetOamMatrix`: each screen pixel's place in the picture, a, b, c and d in 256ths; the frame keeps its size.
	var size: Vector2i = source.get_size()
	var pixels: PackedInt32Array = source.get_data().to_int32_array()
	var out := PackedInt32Array()
	out.resize(pixels.size())
	var half := size / 2
	for y: int in size.y:
		for x: int in size.x:
			var column: int = (matrix[0] * (x - half.x) + matrix[1] * (y - half.y) >> 8) + half.x
			var row: int = (matrix[2] * (x - half.x) + matrix[3] * (y - half.y) >> 8) + half.y
			if column >= 0 and column < size.x and row >= 0 and row < size.y:
				out[y * size.x + x] = pixels[row * size.x + column]
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, out.to_byte_array())


static func turned(source: Image, angle: int) -> Image:
	return transformed(source, [sine(angle + 64), sine(angle), -sine(angle), sine(angle + 64)])


static func shadow(source: Image, scale: int, color: int) -> Image: # The picture at 256 / [param scale] of its size, in one colour.
	var pixels: PackedInt32Array = transformed(source, [scale, 0, 0, scale]).get_data().to_int32_array()
	for index: int in pixels.size():
		if pixels[index] != 0:
			pixels[index] = color
	return Image.create_from_data(source.get_width(), source.get_height(), false, Image.FORMAT_RGBA8, pixels.to_byte_array())
