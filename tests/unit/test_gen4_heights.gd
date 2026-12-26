extends GutTest

const TILE: int = Gen4Heights.TILE


func test_the_ground_is_the_plate_nearest_to_where_one_comes_from() -> void: # A bridge over a path.
	var plates: Gen4Heights = Gen4Heights.parse(Gen4FieldTest.heights([[0, 0, 4 * TILE, 4 * TILE, 0], [TILE, 0, 2 * TILE, 4 * TILE, 5 * TILE]]))
	assert_eq(plates.height(TILE / 2, TILE, 5 * TILE), 0)
	assert_eq(plates.height(TILE + TILE / 2, TILE, 0), 0)
	assert_eq(plates.height(TILE + TILE / 2, TILE, 4 * TILE), 5 * TILE)
	assert_eq(plates.height(-TILE, TILE, 0), Gen4Heights.NONE)


func test_a_slope_rises_with_its_plane() -> void:
	var bytes: PackedByteArray = Gen4FieldTest.heights([[0, 0, 4 * TILE, 4 * TILE, 0]])
	var normals: int = 16 + 4 * 4
	bytes.encode_s32(normals + 4, 0xB50)
	bytes.encode_s32(normals + 8, 0xB50)
	var plates: Gen4Heights = Gen4Heights.parse(bytes)
	assert_eq(plates.height(TILE, 2 * TILE, 0), -2 * TILE)
	assert_almost_eq(plates.height(TILE, TILE, 0), -TILE, 2)


func test_nothing_stands_on_a_block_without_plates() -> void:
	assert_eq(Gen4Heights.parse(PackedByteArray()).height(0, 0, 0), Gen4Heights.NONE)


func test_a_land_block_is_read_with_its_collisions_behaviours_and_plates() -> void:
	var land: Gen4Land = Gen4Land.parse(Gen4FieldTest.land({Vector2i(4, 5): Gen4FieldTest.WALL | 0x69, Vector2i(2, 3): Gen4FieldTest.GRASS}))
	assert_true(land.blocked(0, 0))
	assert_false(land.blocked(1, 1))
	assert_true(land.blocked(4, 5))
	assert_eq(land.behaviour(4, 5), 0x69)
	assert_eq(land.behaviour(2, 3), Gen4FieldTest.GRASS)
	assert_eq(Gen4Heights.parse(land.plates).height(0, 0, 0), 0)


func test_ground_that_moves_stands_above_the_plates_of_the_land() -> void:
	var files: Gen4Files = Gen4Files.from_members({&"land_data": [Gen4FieldTest.land()]})
	var ground := Gen4FieldGround.new(files, Gen4Matrix.parse(PackedByteArray([1, 1, 0, 0, 0, 0, 0])), Gen4FieldTiles.new(&"platinum", PackedByteArray()))
	ground.track(5, 5)
	assert_eq(ground.height(0, Gen4FieldGround.centre(5), Gen4FieldGround.centre(5)), 0)
	assert_eq(ground.collision(0, 5, 5), 0)
	ground.set_plate(1, Rect2i(4, 4, 3, 3), 3 * TILE)
	assert_eq(ground.height(3 * TILE, Gen4FieldGround.centre(5), Gen4FieldGround.centre(5)), 3 * TILE)
	assert_true(ground.on_plate)
	assert_eq(ground.collision(3 * TILE, 5, 5), 0)
	assert_eq(ground.collision(3 * TILE, 8, 5) & Gen4FieldGround.TOO_STEEP, Gen4FieldGround.TOO_STEEP)
	assert_eq(ground.collision(0, 5, 5), 0)
