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


class Letters extends Gen3Font:
	func width(_text: Variant, _style: StringName = NORMAL) -> int:
		return 23


func test_ruby_halves_the_room_and_the_text_apart() -> void:
	for row: Array in [[&"ruby", 29], [&"firered", 28], [&"emerald", 28]]:
		assert_eq(Letters.new(Gen3Assets.from_runs({}), row[0]).centered(80, "ODD"), row[1], row[0])


func test_an_affine_sprite_shows_the_texel_each_dot_falls_in() -> void: # Its texel 4 lies on the box's middle, whatever the step.
	var half: Image = Gen3Trig.sized(_numbered(8, 8), Vector2i(128, 256))
	assert_eq(half.get_size(), Vector2i(16, 16))
	assert_eq(range(5, 11).map(func(x: int) -> Vector2i: return _read(half, Vector2i(x, 8))), [Vector2i(0, 0), Vector2i(0, 4), Vector2i(2, 4), Vector2i(4, 4), Vector2i(6, 4), Vector2i(0, 0)])
	assert_eq([5, 6, 9, 10].map(func(x: int) -> float: return half.get_pixel(x, 8).a), [0.0, 1.0, 1.0, 0.0])
	var larger: Image = Gen3Trig.grown(_numbered(8, 8), Vector2i(0x60, 0x100))
	assert_eq([0, 7, 8, 10, 11, 15].map(func(x: int) -> int: return _read(larger, Vector2i(x, 8)).x), [1, 3, 4, 4, 5, 6], "What the box has no room for is cut.")
