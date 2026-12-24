extends GutTest

const HOENN: Array[StringName] = [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.EMERALD]
const SIDE: int = Gen3ContestPainter.SIDE
const CLEAR: int = Gen3ContestPainter.CLEAR
const WHITE: int = Gen3ContestPainter.WHITE
const RED: int = 31
const SHADE: int = 8 << 10 | 8 << 5 | 8
const LIGHTER: int = 6 << 3 | 2 << 1 # A stroke of six dots.
const MIDDLE: int = SIDE * 32 + 32


func _paint(category: int, color: int, points: Array = [], personality: int = 0) -> PackedInt32Array: # A square of one colour with sixteen clear dots around it.
	var indices := PackedByteArray()
	indices.resize(SIDE * SIDE)
	for row: int in range(16, 48):
		for column: int in range(16, 48):
			indices[row * SIDE + column] = 1
	var palette := PackedByteArray([0, 0, 0, 0])
	palette.encode_u16(2, color)
	return Gen3ContestPainter.paint(indices, palette, category, personality, PackedByteArray(points))


func _open(game: StringName, place: StringName, category: int = 0) -> Gen3ContestPainting:
	var data: Gen3ContestFixture = Gen3ContestFixture.hall(game)
	var portrait: Dictionary = {"personality": 7, "ot_id": 1, "species": 3, "category": category, "nickname": "MON", "trainer": "MAY", "rank": 2}
	return Gen3ContestPainting.new(data, Gen3MenuFixture.events_for(data), {"portrait": JSON.parse_string(JSON.stringify(portrait)), "place": place})


func test_what_was_clear_stays_so_in_every_manner() -> void:
	for category: int in 5:
		var dots: PackedInt32Array = _paint(category, RED, [32, 32, 0x14])
		assert_eq([dots[0], dots[SIDE * 32 + 15], dots[SIDE * 32 + 48]], [CLEAR, CLEAR, CLEAR], str(category))
		assert_ne(dots[MIDDLE], CLEAR, str(category))


func test_cool_is_an_outline_in_the_pokemons_own_tint() -> void:
	var tints: Dictionary = {}
	for personality: int in 6:
		var dots: PackedInt32Array = _paint(0, WHITE, [], personality)
		tints[dots[SIDE * 32 + 16]] = true
		assert_ne(dots[SIDE * 32 + 16], dots[MIDDLE])
	assert_eq(tints.size(), 6)


func test_smart_and_tough_keep_no_colour() -> void:
	for category: int in [3, 4]:
		for dot: int in _paint(category, RED):
			if dot != CLEAR and dot & 31 != dot >> 5 & 31:
				fail_test("%d is no gray" % dot)
				return
	pass_test("Every dot is gray.")


func test_cute_is_dabbed_only_where_its_points_say() -> void:
	var plain: PackedInt32Array = _paint(2, SHADE)
	var dabbed: PackedInt32Array = _paint(2, SHADE, [32, 32, LIGHTER, 2, 2, LIGHTER])
	assert_eq(range(SIDE * SIDE).filter(func(at: int) -> bool: return plain[at] != dabbed[at]), range(6).map(func(dot: int) -> int: return MIDDLE + dot * (SIDE - 1)))


func test_a_portrait_takes_the_light_a_step_at_a_time_then_waits_for_a_key() -> void:
	for game: StringName in HOENN:
		for place: StringName in [Gen3ContestPainting.ARTIST, Gen3ContestPainting.LOBBY, Gen3ContestPainting.MUSEUM]:
			var page: Gen3ContestPainting = _open(game, place)
			assert_almost_eq(page.picture().get_pixel(0, 0).r, 0.0, 0.15)
			Gen3MenuFixture.step(page, PokeButton.A, 20)
			assert_false(page.finished, "No key counts before it is lit.")
			Gen3MenuFixture.settle(page, 200)
			assert_eq([page.finished, page.picture().get_size()], [false, Gen3Canvas.SIZE])
			Gen3MenuFixture.step(page, PokeButton.B)
			assert_true(page.finished, game)


func test_each_game_words_a_caption_its_own_way() -> void:
	assert_eq(_open(RomRegistry.RUBY, Gen3ContestPainting.LOBBY, 3)._caption(), "CATEGORY 3  WINNER MAY OF MON")
	assert_eq(_open(RomRegistry.RUBY, Gen3ContestPainting.MUSEUM, 7)._caption(), "AROUND 14 MONAROUND 15 ")
	assert_eq(_open(RomRegistry.EMERALD, Gen3ContestPainting.LOBBY, 3)._caption(), " LOBBY ")
	assert_eq(_open(RomRegistry.EMERALD, Gen3ContestPainting.MUSEUM, 14)._caption(), "MUSEUM 14 ")
