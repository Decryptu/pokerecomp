extends Gen5FieldTest
## The rails of Generation 5.

var rails: Gen5Rails


func before_each() -> void:
	rails = Gen5Rails.parse(rail_lines(), rail_squares())


func test_a_step_goes_along_the_line_and_turns_at_its_end() -> void:
	assert_eq(rails.next(Vector3i(0, 3, 0), Gen5Rails.Way.UP), Vector3i(0, 4, 0))
	assert_eq(rails.next(Vector3i(0, 3, 0), Gen5Rails.Way.RIGHT), Vector3i(0, 3, 1))
	assert_false(rails.holds(rails.next(Vector3i(0, 3, 1), Gen5Rails.Way.RIGHT)), "No further than the edge.")
	assert_eq(rails.next(Vector3i(1, 4, 0), Gen5Rails.Way.RIGHT), Vector3i(1, 5, 0))


func test_someone_on_a_rail_stands_where_the_line_passes() -> void:
	var who := Gen5Actor.new()
	who.rails = rails
	who.set_rail(Vector3i(0, 3, 1))
	assert_almost_eq(Vector3(who.position) / 4096.0, Vector3(16, 0, 112), Vector3.ONE * 0.1)
	assert_eq(who.collision(null, [], Gen4Object.Way.EAST), Gen4Object.STEEP | Gen4Object.OUT_OF_RANGE)
	who.set_rail(Vector3i(0, 3, -1))
	assert_true(who.lost, "It has yet to feel what it stands on there.")
	assert_eq(who.collision(null, [], Gen4Object.Way.NORTH) & Gen4Object.WALL, Gen4Object.WALL)
	who.step_towards(Gen4Object.Way.SOUTH)
	for frame: int in 8:
		who.advance(null, Gen4Object.Way.SOUTH, 0x2000)
	who.stay()
	assert_eq([who.place, who.spot], [Vector3i(0, 2, -1), Vector3i(0, 32, -16)])


func test_scripts_count_from_the_left_edge() -> void:
	assert_eq(rails.from_edge(Vector3i(0, 3, -1)), 0)
	assert_eq(rails.by_edge(0, 3, 2), Vector3i(0, 3, 1))


func test_what_falls_lands_on_the_rail_below() -> void:
	assert_eq(rails.met(Vector3(100, 60, 0), Vector3(100, -60, 0)).x, 1)
	assert_eq(rails.met(Vector3(100, 60, 90), Vector3(100, -60, 90)).x, -1)


func test_a_slide_ends_next_to_the_wall_that_it_came_down() -> void:
	assert_eq(rails.landing(Vector3i(0, 2, 0)), Vector3i(0, 2, -1))
	assert_eq(rails.landing(Vector3i(0, 4, 0)), Vector3i(0, 4, 0))


func test_the_very_end_of_a_sloping_line_is_part_of_it() -> void:
	rails.points[rails.lines[0].a].at = Vector3(248, 0, 744)
	rails.points[rails.lines[0].b].at = Vector3(248, 64, 632)
	rails.lines.resize(1)
	assert_eq(rails.met(Vector3(248, -4, 744), Vector3(248, 4, 744)), Vector3i.ZERO, "Where a dragon's back in Opelucid begins.")


func test_a_camera_that_stands_still_leaves_the_player() -> void:
	var here: Gen5Field = field(cartridge(RomRegistry.BLACK, [[["end"]]]), Vector2i.ZERO, BRIDGE)
	var line: Gen5Rails = here.rails.here
	line.cameras.assign([PackedInt32Array([Gen5RailCamera.Does.FIXED, 0, 100 << 12, 200 << 12, 0, 0, 50 << 12, 0, 0])])
	line.lines[0].camera = 0
	here.put_on_rail(here.player.body, Vector3i(0, 3, 1))
	Gen4FieldTest.run(here)
	assert_eq([here.camera.eye, here.camera.target], [Vector3(0, 100, 200), Vector3(0, 0, 50)])
	here.close()
