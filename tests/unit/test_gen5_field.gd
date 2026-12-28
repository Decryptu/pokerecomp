extends GutTest
## The parts of Generation 5's field that need no cartridge.


func test_events_read_grid_and_rail_rows() -> void:
	var bytes := PackedByteArray()
	bytes.resize(8 + 36 + 20 + 20 + 22)
	bytes[4] = 0
	bytes[5] = 1
	bytes[6] = 2
	bytes[7] = 1
	var person: Array[int] = [3, 20, 14, 0, 640, 4, 1, 7, 8, 9, 2, 1, 0, 0, 798, 642, 0, 5]
	for index: int in person.size():
		bytes.encode_u16(8 + index * 2, person[index])
	var warp: Array[int] = [390, 1, 0x0302, 0, 12520, 8, 11976, 2, 1]
	var on_rail: Array[int] = [12, 0, 0, 1, 5, 40, 0xFFFE, 3, 4]
	for index: int in warp.size():
		bytes.encode_u16(44 + index * 2, warp[index])
		bytes.encode_u16(64 + index * 2, on_rail[index])
	var trigger: Array[int] = [5, 2, 16512, 0, 0, 786, 740, 6, 1, 16]
	for index: int in trigger.size():
		bytes.encode_u16(84 + index * 2, trigger[index])
	var events: Gen5Events = Gen5Events.parse(bytes)
	assert_eq([events.person(3).x, events.person(3).y, events.person(3).z], [798, 5 << 16, 642])
	assert_eq([events.warps[0].transition, events.warps[0].x, events.warps[0].y, events.warps[0].z, events.warps[0].width], [3, 782, 8, 748, 2])
	assert_eq([events.warps[1].line, events.warps[1].front, events.warps[1].side, events.warps[1].front_span], [5, 40, -2, 3])
	assert_eq([events.triggers[0].x, events.triggers[0].z, events.triggers[0].width, events.triggers[0].y], [786, 740, 6, 16])


func test_fades_take_the_cartridge_s_frames() -> void:
	var fade := Gen5FieldFade.new()
	fade.screens(true, false, true)
	assert_eq(_frames(fade), 4)
	assert_eq([fade.main, fade.sub], [-16, -16])
	fade.start(Gen5FieldFade.MAIN_WHITE, 16, 0, 0)
	assert_eq(_frames(fade), 8)
	assert_eq([fade.main, fade.sub], [0, -16], "The other screen stays as it was.")


func _frames(fade: Gen5FieldFade) -> int:
	var count: int = 0
	while fade.running():
		fade.step()
		count += 1
	return count


func test_a_leap_lands_on_its_square_and_a_slide_takes_its_frames() -> void:
	var who := Gen5Actor.new()
	who.put_on_grid(Vector3i(4, 1, 5), Gen4Object.Way.EAST)
	who.glide = Gen5ActorGlide.leap(who, Vector3i(Gen4FieldGround.centre(6), 0, Gen4FieldGround.centre(5)))
	assert_false(who.finished())
	while not who.glide.over:
		who.glide.step()
	assert_true(who.glide.landed)
	assert_eq(who.grid(), Vector3i(6, 0, 5))
	var slide: Gen5ActorGlide = Gen5ActorGlide.along(who, Vector3i(Gen4FieldGround.centre(6), 0x20000, Gen4FieldGround.centre(9)), 10)
	for step: int in 9:
		slide.step()
	assert_false(slide.over)
	slide.step()
	assert_true(slide.over)
	assert_eq(who.grid(), Vector3i(6, 2, 9))


func test_variables_choose_sixteen_looks_of_people() -> void:
	var state := Gen5State.new()
	var crowd := Gen5Actors.new(state, Gen5FieldGround.new(null, Gen4Matrix.new()), [] as Array[Dictionary], &"black")
	state.set_variable(0x402F, 31)
	assert_eq([110, 161, 177, 178].map(crowd.graphics), [110, 161, 31, 178])


func test_a_big_boulder_is_found_on_each_of_its_squares() -> void:
	var crowd := Gen5Actors.new(Gen5State.new(), Gen5FieldGround.new(null, Gen4Matrix.new()), [] as Array[Dictionary], &"black")
	var boulder := Gen5Actor.new()
	boulder.size = Vector2i(2, 2)
	boulder.put_on_grid(Vector3i(5, 0, 5), 0)
	crowd.list.append(boulder)
	for square: Vector2i in [Vector2i(5, 5), Vector2i(6, 5), Vector2i(5, 4), Vector2i(6, 4)]:
		assert_eq(crowd.at(Vector3i(square.x, 0, square.y)), boulder)
		assert_false(crowd.filled(Vector3i(square.x, 0, square.y)))
	crowd.fill_hole(boulder)
	assert_true(crowd.filled(Vector3i(6, 0, 4)))
	assert_null(crowd.at(Vector3i(7, 0, 5)))


func test_the_part_of_the_day_follows_the_season() -> void:
	var clock := Gen5FieldClock.new(PackedByteArray([5, 10, 17, 20, 0, 4, 9, 19, 21, 0, 6, 10, 17, 20, 0, 7, 11, 17, 19, 0]))
	clock.season = Gen5FieldClock.Season.SUMMER
	assert_eq([clock.part_at(3), clock.part_at(4), clock.part_at(18), clock.part_at(20)], [4, 0, 1, 2])
	clock.season = Gen5FieldClock.Season.WINTER
	assert_eq([clock.part_at(6), clock.part_at(18), clock.part_at(19)], [4, 2, 3])


func test_action_codes_take_the_frames_of_the_cartridge() -> void:
	var rows: Array[Dictionary] = []
	var crowd := Gen5Actors.new(Gen5State.new(), Gen5FieldGround.new(null, Gen4Matrix.new()), rows, &"black2")
	var took: Dictionary = {}
	for code: int in [0x04, 0x0C, 0x58, 0x4C, 0xA7, 0x34, 0x4B, 0x66, 0xA2, 0xAB, 0xAD, 0xAE]:
		var who: Gen5Actor = crowd.spawn(40, 40, Gen4Object.Way.SOUTH, code, 11, 0)
		who.order(code)
		var frames: int = 0
		while not who.finished():
			crowd.step()
			frames += 1
		took[code] = [frames, who.grid() - Vector3i(40, 0, 40)]
		crowd.remove(who)
	var north := Vector3i(0, 0, -1)
	assert_eq(took, {
		0x04: [32, north], 0x0C: [8, north], 0x58: [4, north], 0x4C: [6, north], 0xA7: [12, north], 0x34: [8, north], 0x4B: [37, Vector3i.ZERO],
		0x66: [42, Vector3i.ZERO], 0xA2: [10, Vector3i.ZERO], 0xAB: [24, Vector3i.ZERO], 0xAD: [2, Vector3i(-1, 0, 0)], 0xAE: [158, Vector3i.ZERO],
	})
	assert_true(rows.any(func(row: Dictionary) -> bool: return row.get("id", &"") == &"SEQ_SE_FLD_07"))
