extends GutTest

## The naming screen's keyboard over a table of codes that only say where they stand.

var _keys: Gen4NamingKeys


func before_each() -> void:
	var table := PackedByteArray()
	table.resize(646)
	for page: int in Gen4NamingKeys.PAGES.size():
		for row: int in Gen4NamingKeys.ROWS - 1:
			for column: int in Gen4NamingKeys.COLUMNS:
				table.encode_u16(int(Gen4NamingKeys.PAGES[page][row]) + column * 2, 1 + page * 100 + row * 13 + column)
	_keys = Gen4NamingKeys.new(table)


func test_every_page_has_its_own_rows() -> void:
	var seen: Dictionary = {}
	for page: int in Gen4NamingKeys.PAGES.size():
		_keys.page = page
		for row: int in range(1, Gen4NamingKeys.ROWS):
			for column: int in Gen4NamingKeys.COLUMNS:
				seen[_keys.key(Vector2i(column, row))] = true
	assert_eq(seen.size(), 3 * 65)
	assert_eq(_keys.key(Vector2i(12, 5)), 1 + 200 + 4 * 13 + 12)


func test_a_code_has_ten_figures_and_no_tabs() -> void:
	_keys.page = Gen4NamingKeys.NUMBERS
	var figures: Array = range(10).map(func(figure: int) -> int: return _keys.key(Vector2i(figure % 5, 1 + figure / 5)))
	assert_eq(figures, range(Gen4NamingKeys.ZERO, Gen4NamingKeys.ZERO + 10))
	assert_eq([_keys.key(Vector2i(5, 1)), _keys.key(Vector2i(0, 3))], [Gen4NamingKeys.BLANK, Gen4NamingKeys.BLANK])
	assert_eq([_keys.key(Vector2i(0, 0)), _keys.key(Vector2i(8, 0)), _keys.key(Vector2i(12, 0))], [Gen4NamingKeys.SKIP, Gen4NamingKeys.BACK, Gen4NamingKeys.OK])


func test_the_cursor_goes_round_the_edges() -> void:
	_keys.at = Vector2i(0, 3)
	_keys.move(Vector2i.LEFT)
	assert_eq(_keys.at, Vector2i(12, 3))
	_keys.move(Vector2i.RIGHT)
	assert_eq(_keys.at, Vector2i(0, 3))
	_keys.at = Vector2i(4, 5)
	_keys.move(Vector2i.DOWN)
	assert_eq(_keys.current(), Gen4NamingKeys.OTHERS)
	_keys.move(Vector2i.UP)
	assert_eq(_keys.at, Vector2i(4, 5))


func test_a_button_is_one_stop_however_wide() -> void:
	_keys.at = Vector2i(0, 0)
	var stops: Array[int] = []
	for step: int in 5:
		stops.append(_keys.current())
		_keys.move(Vector2i.RIGHT)
	assert_eq(stops, [Gen4NamingKeys.UPPER, Gen4NamingKeys.LOWER, Gen4NamingKeys.OTHERS, Gen4NamingKeys.BACK, Gen4NamingKeys.OK] as Array[int])
	assert_eq(_keys.current(), Gen4NamingKeys.UPPER)
	_keys.at = Vector2i(12, 0)
	_keys.move(Vector2i.LEFT)
	assert_eq(_keys.at, Vector2i(10, 0))


func test_going_up_between_the_buttons_passes_them_by() -> void:
	_keys.at = Vector2i(6, 1)
	_keys.move(Vector2i.UP)
	assert_eq(_keys.at, Vector2i(6, 5))


func test_the_pen_finds_what_it_is_on() -> void:
	assert_eq(Gen4NamingKeys.under(Vector2i(28, 88)), Vector2i(0, 1))
	assert_eq(Gen4NamingKeys.under(Vector2i(44, 107)), Vector2i(0, 1), "a shared edge is the first key's")
	assert_eq(Gen4NamingKeys.under(Vector2i(45, 108)), Vector2i(1, 2))
	assert_eq(Gen4NamingKeys.under(Vector2i(236, 183)), Vector2i(12, 5))
	assert_eq(Gen4NamingKeys.under(Vector2i(237, 183)), Gen4NamingKeys.NOWHERE)
	assert_eq(Gen4NamingKeys.under(Vector2i(60, 70)), Vector2i(2, 0))
	assert_eq(Gen4NamingKeys.under(Vector2i(229, 82)), Vector2i(11, 0))
	assert_eq(Gen4NamingKeys.under(Vector2i(130, 70)), Gen4NamingKeys.NOWHERE)


func test_an_image_becomes_tiles_and_back() -> void:
	var pixels := PackedByteArray()
	for index: int in 24 * 16:
		pixels.append(index % 251)
	var image: Image = Image.create_from_data(24, 16, false, Image.FORMAT_R8, pixels)
	var tiles: PackedByteArray = Nds2d.image_to_tiles(image)
	assert_eq(tiles[Nds2d.TILE_PIXELS], pixels[8])
	assert_eq(Nds2d.tiles_to_image(tiles, 3).get_data(), pixels)
