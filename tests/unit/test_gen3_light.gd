extends GutTest

const SCREEN := Vector2i(128, 128)


func _shades(across: bool) -> Image: # Every five-bit level against every other: [param across] or down.
	var out := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for at: int in 1024:
		var cell := Vector2i(at % 32, at / 32)
		var level: int = cell.x if across else cell.y
		out.set_pixelv(cell, PokePalette.from_packed(level | (31 - level) << 5 | (level ^ 21) << 10))
	return out


func _levels(image: Image, at: Vector2i) -> Array:
	var color: Color = image.get_pixelv(at)
	return [color.r8, color.g8, color.b8].map(func(byte: int) -> int: return roundi(byte * 31 / 255.0))


func _wrong(drawn: Image, wanted: Callable) -> int: # Channels off what [param wanted] makes of the two levels there.
	var count: int = 0
	var over: Image = _shades(true)
	var under: Image = _shades(false)
	for at: int in 1024:
		var cell := Vector2i(at % 32, at / 32)
		var seen: Array = _levels(drawn, cell)
		var first: Array = _levels(over, cell)
		var second: Array = _levels(under, cell)
		for channel: int in 3:
			count += int(seen[channel] != wanted.call(first[channel], second[channel], channel))
	return count


func test_two_layers_mix_to_the_bit_as_the_hardware_adds_sixteenths_up() -> void:
	for weights: Vector2i in [Vector2i(16, 0), Vector2i(12, 8), Vector2i(7, 9), Vector2i(16, 16), Vector2i(1, 16), Vector2i(0, 5)]:
		var drawn: Image = _shades(false)
		Gen3Light.mix(drawn, _shades(true), Vector2i.ZERO, weights.x, weights.y)
		assert_eq(_wrong(drawn, func(first: int, second: int, _channel: int) -> int: return mini((first * weights.x + second * weights.y) >> 4, 31)), 0, str(weights))


func test_a_fade_steps_each_level_as_blend_palette_does() -> void:
	var color: int = 31 | 9 << 5 | 2 << 10
	for coefficient: int in [1, 6, 11, 16]:
		var drawn: Image = Gen3Light.toward(_shades(true), coefficient, color)
		assert_eq(_wrong(drawn, func(first: int, _second: int, channel: int) -> int:
			return first + (((color >> (channel * 5) & 31) - first) * coefficient >> 4)), 0, str(coefficient))


class Ground extends Gen3MapGrid: # One metatile over all of it, but for a column with no layer at all, where the backdrop shows.
	func layer_type_at(x: int, _y: int) -> int:
		return Gen3FieldVram.LAYER_TYPES if x == 3 else 1

	func metatile_id_at(_x: int, _y: int) -> int:
		return 0


func _fog(matrix: bool) -> Array: # Sprites around a screen a scroll has moved; one with a [param matrix] is drawn pixel by pixel.
	var tiles := PackedByteArray()
	for at: int in 64 * GbaTiles.TILE_BYTES:
		tiles.append((at % 15 + 1) | (at / 7 % 15 + 1) << 4)
	var oam: Array = [{"x": 40, "y": 30, "size": Vector2i(8, 8), "flip": Vector2i.ZERO, "priority": 2, "palette": 1, "tiles": tiles.slice(0, GbaTiles.TILE_BYTES), "blend": false}]
	for at: int in 9:
		oam.append({"x": (at % 3 * 64 - 27) & 0x1FF, "y": (at / 3 * 64 - 50) & 0xFF, "size": Vector2i(64, 64), "flip": Vector2i.ZERO, "priority": 2, "palette": 0, "tiles": tiles, "blend": true})
		if matrix:
			oam.back()["matrix"] = Vector4i(256, 0, 0, 256)
	return oam


func test_fog_over_the_whole_screen_is_what_its_sprites_would_draw() -> void:
	var grid := Ground.new()
	var metatiles := PackedByteArray()
	for at: int in 8:
		metatiles.append_array([1, 0])
	grid.primary = {"metatile_count": 1, "metatiles": {"bytes": metatiles}, "attributes": {"bytes": PackedByteArray([0, 0])}, "attribute_size": 2}
	var vram := Gen3FieldVram.new()
	vram.palette = Gen3Palette.new()
	var colors := PackedByteArray()
	for at: int in Gen3Palette.COLORS * 2:
		colors.append(at * 37 % 251 & (0x7F if at % 2 == 1 else 0xFF))
	vram.palette.load(colors, 0)
	vram.tiles.resize(Gen3FieldVram.TILE_COUNT * GbaTiles.TILE_BYTES)
	for at: int in GbaTiles.TILE_BYTES: # The first tile stays blank, for the layer above.
		vram.tiles[GbaTiles.TILE_BYTES + at] = 0x21
	assert_not_null(Gen3FieldVeil.of(_fog(false), SCREEN, vram.palette))
	assert_null(Gen3FieldVeil.of(_fog(true), SCREEN, vram.palette))
	for overlay: Dictionary in [{}, {"winin": 0x3F2F, "winout": 0x0D, "win0h": 0x1050, "win0v": 0x2060, "win1h": 0x4070, "win1v": 0x3040}]:
		for bldalpha: int in [12 | 8 << 8, 16 | 16 << 8, 7]:
			var shown: Array = [false, true].map(func(matrix: bool) -> PackedByteArray:
				return vram.draw_screen(grid, Vector2i.ZERO, SCREEN, _fog(matrix), bldalpha, overlay).get_data())
			assert_true(shown[0] == shown[1], "%d %s" % [bldalpha, overlay.keys()])


func test_the_fog_alone_says_what_it_adds_and_what_it_takes() -> void:
	var colors := Gen3Palette.new()
	colors.load(PackedByteArray(range(Gen3Palette.COLORS * 2).map(func(at: int) -> int: return at * 37 % 251 & (0x7F if at % 2 == 1 else 0xFF))), 0)
	var full: Image = Gen3FieldVram.sprites_picture(_fog(false).slice(1), SCREEN, colors)
	for weights: Vector2i in [Vector2i(12, 8), Vector2i(4, 16)]:
		var shown: Array = [false, true].map(func(matrix: bool) -> Image:
			return Gen3FieldVram.sprites_picture(_fog(matrix).slice(1), SCREEN, colors, weights.x | weights.y << 8))
		assert_true(shown[0].get_data() == shown[1].get_data(), "One tile or each pixel, %s." % weights)
		var pixel: Color = shown[0].get_pixel(20, 20)
		assert_eq(pixel.a8, 255 * (16 - weights.y) / 16)
		assert_almost_eq(pixel.r, full.get_pixel(20, 20).r * weights.x / 16.0, 1.0 / 255.0)
