extends GutTest

## The `TEX0` formats of the Nintendo DS, eight by eight texels each, on bytes built here.

const Fixture := preload("res://tests/unit/nds_model_fixture.gd")
const RED: int = 0x001F
const GREEN: int = 0x03E0
const BLUE: int = 0x7C00
const WHITE: int = 0x7FFF


func _texture(kind: int, texels: PackedByteArray, colours: Array, clear: bool = false) -> NdsTexture:
	var parameters: int = kind << 26 | (1 << 29 if clear else 0)
	return NdsTexture.open(Fixture.file({"TEX0": Fixture.textures({"one": [parameters, texels]}, {"one_pl": colours})}))


func _filled(size: int, value: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(size)
	out.fill(value)
	return out


func test_a_file_without_textures_opens_as_nothing() -> void:
	assert_null(NdsTexture.open(PackedByteArray([1, 2, 3])))
	assert_null(NdsTexture.open(Fixture.file({"MDL0": PackedByteArray()})))


func test_names_and_sizes_come_from_the_dictionaries() -> void:
	var rows: Dictionary = {"grass": [3 << 26 | 1 << 20 | 2 << 23, _filled(256, 0)], "stone": [2 << 26, _filled(16, 0)]}
	var set_: NdsTexture = NdsTexture.open(Fixture.file({"TEX0": Fixture.textures(rows, {"grass_pl": [0], "stone_pl": [0]})}))
	assert_eq(set_.count(), 2)
	assert_eq(set_.textures.find("stone"), 1)
	assert_eq(set_.palettes.find("grass_pl"), 0)
	assert_eq(set_.size(0), Vector2i(16, 32))
	assert_eq(set_.format(1), NdsTexture.COLOURS_4)


func test_the_plain_paletted_formats() -> void:
	var four: Image = _texture(NdsTexture.COLOURS_4, _filled(16, 0b11100100), [RED, GREEN, BLUE, WHITE]).image(0, 0)
	assert_eq(four.get_pixel(0, 0), Color.RED)
	assert_eq(four.get_pixel(1, 0), Color(0, 1, 0))
	assert_eq(four.get_pixel(2, 3), Color.BLUE)
	assert_eq(four.get_pixel(7, 7), Color.WHITE)
	var sixteen: Image = _texture(NdsTexture.COLOURS_16, _filled(32, 0x21), [RED, GREEN, BLUE]).image(0, 0)
	assert_eq(sixteen.get_pixel(0, 0), Color(0, 1, 0), "The low half of a byte is the left texel.")
	assert_eq(sixteen.get_pixel(1, 0), Color.BLUE)
	var many: Image = _texture(NdsTexture.COLOURS_256, _filled(64, 2), [RED, GREEN, BLUE]).image(0, 0)
	assert_eq(many.get_pixel(5, 5), Color.BLUE)


func test_a_palette_that_counts_in_eights_is_read_twice_as_far_by_sixteen_colours() -> void:
	var colours: Dictionary = {"none": _reds(16), "one": _reds(16), "two": [GREEN, GREEN, GREEN, GREEN]}
	var file: PackedByteArray = Fixture.file({"TEX0": Fixture.textures({"one": [NdsTexture.COLOURS_16 << 26, _filled(32, 0)]}, colours)})
	var set_: NdsTexture = NdsTexture.open(file)
	assert_eq(set_.image(0, 1).get_pixel(0, 0), Color.RED)
	file.encode_u16(set_.palettes.offsets[1] + 2, 1)
	assert_eq(NdsTexture.open(file).image(0, 1).get_pixel(0, 0), Color(0, 1, 0))


func _reds(count: int) -> Array:
	var out: Array = []
	out.resize(count)
	out.fill(RED)
	return out


func test_the_first_colour_is_empty_only_when_the_texture_says_so() -> void:
	assert_eq(_texture(NdsTexture.COLOURS_16, _filled(32, 0), [RED], true).image(0, 0).get_pixel(0, 0).a, 0.0)
	assert_eq(_texture(NdsTexture.COLOURS_16, _filled(32, 0), [RED], false).image(0, 0).get_pixel(0, 0), Color.RED)


func test_the_translucent_formats_keep_their_alpha() -> void:
	var few: NdsTexture = _texture(NdsTexture.A3I5, _filled(64, 4 << 5 | 1), [RED, GREEN])
	assert_true(few.has_part_alpha(0))
	assert_eq(few.image(0, 0).get_pixel(0, 0), Color8(0, 255, 0, roundi(18 * 255.0 / 31.0)), "3 bits of alpha spread over 5: 4 is 18 of 31.")
	var many: NdsTexture = _texture(NdsTexture.A5I3, _filled(64, 31 << 3 | 1), [RED, GREEN])
	assert_false(many.has_part_alpha(0), "All solid.")
	assert_eq(many.image(0, 0).get_pixel(0, 0), Color(0, 1, 0))
	assert_true(_texture(NdsTexture.A5I3, _filled(64, 9 << 3), [RED]).has_part_alpha(0))


func test_a_direct_texture_has_its_own_solid_bit() -> void:
	var texels: PackedByteArray = _filled(128, 0)
	texels.encode_u16(0, 0x8000 | BLUE)
	texels.encode_u16(2, BLUE)
	var image: Image = _texture(NdsTexture.DIRECT, texels, [0]).image(0, 0)
	assert_eq(image.get_pixel(0, 0), Color.BLUE)
	assert_eq(image.get_pixel(1, 0).a, 0.0)


func test_a_compressed_block_fills_its_last_colours_four_ways() -> void:
	var blocks: PackedByteArray = Fixture.words([0xFFFFFFFF, 0xAAAAAAAA, 0xAAAAAAAA, 0xFFFFFFFF])
	var links: PackedByteArray = Fixture.halves([0, 1 << 14, 3 << 14, 3 << 14])
	var part: PackedByteArray = Fixture.textures({"one": [NdsTexture.COMPRESSED << 26, PackedByteArray()]}, {"one_pl": [0, 31, 7, 9]}, blocks, links)
	var image: Image = NdsTexture.open(Fixture.file({"TEX0": part})).image(0, 0)
	assert_eq(image.get_pixel(0, 0).a, 0.0, "Way 0: the fourth colour is empty.")
	assert_almost_eq(image.get_pixel(4, 0).r8, 123, 8, "Way 1: the third is half of the first two.")
	assert_almost_eq(image.get_pixel(0, 4).r8, 90, 8, "Way 3: five eighths and three.")
	assert_almost_eq(image.get_pixel(4, 4).r8, 156, 8)
