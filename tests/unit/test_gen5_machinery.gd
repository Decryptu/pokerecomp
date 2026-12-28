extends GutTest
## What Unova's gyms and bridges are made of, without a cartridge.

const FLAGS: String = "open"


func test_a_motion_goes_round_or_stops_at_either_end() -> void:
	var motion := Gen5Thing.Motion.new()
	motion.frames = 4
	motion.start(true)
	_step(motion, 5)
	assert_eq([motion.at, motion.going()], [1.0, true])
	motion.start(false, -1.0)
	_step(motion, 2)
	assert_eq([motion.at, motion.going()], [1.0, true])
	_step(motion, 5)
	assert_eq([motion.at, motion.going()], [0.0, false])
	motion.finish()
	assert_eq([motion.at, motion.going()], [3.0, false])


func _step(motion: Gen5Thing.Motion, times: int) -> void:
	for frame: int in times:
		motion.step()


func test_what_a_puzzle_keeps_outlives_a_save() -> void:
	var kept: Dictionary = {}
	Gen5FieldPuzzle.set_bit(kept, FLAGS, 3)
	Gen5FieldPuzzle.set_bit(kept, FLAGS, 0)
	kept = JSON.parse_string(JSON.stringify(kept))
	Gen5FieldPuzzle.set_bit(kept, FLAGS, 0, false)
	assert_eq(range(4).map(func(index: int) -> bool: return Gen5FieldPuzzle.bit(kept, FLAGS, index)), [false, false, false, true])


func test_the_fighter_s_ring_comes_down_ever_faster() -> void:
	var heights: PackedFloat32Array = Gen5FieldPuzzleMarshal.falls()
	assert_eq(heights[-1], Gen5FieldPuzzleMarshal.RING_BELOW)
	for index: int in range(2, heights.size() - 1):
		assert_gt(heights[index - 1] - heights[index], heights[index - 2] - heights[index - 1])


func test_a_path_is_read_frame_by_frame() -> void:
	var bytes := PackedByteArray([2, 0, 0, 0, 0, 1, 1, 0])
	for number: float in [0.0, 90.0, 0.0, 1.0, 2.0, 3.0, 0.0, 180.0, 0.0, 4.0, 5.0, 6.0]:
		bytes.append_array(PackedFloat32Array([number]).to_byte_array())
	var path := NdsCurve.new(bytes)
	assert_eq([path.place(), path.turn(), path.size()], [Vector3(1, 2, 3), Vector3(0, 90, 0), Vector3.ONE])
	path.frame += 1
	assert_eq([path.place(), path.over()], [Vector3(4, 5, 6), false])
	path.frame += 1
	assert_true(path.over())


func test_numbers_beside_the_variables_stand_for_themselves() -> void:
	var host := NdsScriptHost.new()
	host._locals.resize(4)
	host.set_variable(NdsScriptHost.LOCAL + 1, 7)
	assert_eq([host.value_of(12), host.value_of(NdsScriptHost.LOCAL + 1), host.value_of(0xFFFF)], [12, 7, 0xFFFF])
