extends GutTest


func _numbered(width: int, height: int) -> Image: # A dot's red is its column and its green its row.
	var out := Image.create(width, height, false, Image.FORMAT_RGBA8)
	for row: int in height:
		for column: int in width:
			out.set_pixel(column, row, Color8(column, row, 0))
	return out


func _read(image: Image, at: Vector2i) -> Vector2i:
	var color: Color = image.get_pixelv(at)
	return Vector2i(color.r8, color.g8)


func test_a_mosaic_repeats_the_first_dot_of_each_square_and_cuts_the_last_short() -> void:
	var out: Image = Gen3Canvas.mosaic(_numbered(10, 7), 4)
	assert_eq(out.get_size(), Vector2i(10, 7))
	assert_eq([Vector2i(3, 3), Vector2i(4, 3), Vector2i(9, 6)].map(func(at: Vector2i) -> Vector2i: return _read(out, at)), [Vector2i(0, 0), Vector2i(4, 0), Vector2i(8, 4)])


func test_a_mosaics_squares_are_the_screens_wherever_the_picture_lies() -> void:
	var out: Image = Gen3Canvas.mosaic(_numbered(8, 8), 4, Vector2i(6, 1))
	assert_eq(out.get_size(), Vector2i(8, 8))
	assert_eq([Vector2i(2, 3), Vector2i(5, 6), Vector2i(7, 7)].map(func(at: Vector2i) -> Vector2i: return _read(out, at)), [Vector2i(2, 3), Vector2i(2, 3), Vector2i(6, 7)])
	assert_eq([Vector2i(1, 3), Vector2i(2, 2)].map(func(at: Vector2i) -> float: return out.get_pixelv(at).a), [0.0, 0.0], "A square that began before it has no dot to show.")
