extends GutTest
## The rails of Generation 5: two lines that meet in a corner, ten steps north then ten steps east.

const POINTS: Array[Vector3i] = [Vector3i(0, 0, 160), Vector3i(0, 0, 0), Vector3i(160, 0, 0)]
const LINES: Array[Array] = [[0, 1, Gen5Rails.Way.UP, -1, 0, 10], [1, 2, Gen5Rails.Way.RIGHT, -1, 0, 10]]
const WIDE: int = 5

var rails: Gen5Rails


func before_each() -> void:
	rails = Gen5Rails.parse(_rails(), _squares())


func _rails() -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(28 + 4 + 3 * Gen5Rails.POINT + 2 * Gen5Rails.LINE + Gen5Rails.CAMERA)
	var at: Array[int] = [28, 32]
	at.append(at[1] + 3 * Gen5Rails.POINT)
	at.append(at[2] + 2 * Gen5Rails.LINE)
	at.append(at[3] + Gen5Rails.CAMERA)
	at.append(at[4])
	for index: int in at.size():
		bytes.encode_u32(4 + index * 4, at[index])
	bytes.encode_s32(28, 0x1000)
	var links: Array[Array] = [[[0], [Gen5Rails.Way.UP]], [[0, 1], [Gen5Rails.Way.DOWN, Gen5Rails.Way.RIGHT]], [[1], [Gen5Rails.Way.LEFT]]]
	for index: int in 3:
		var start: int = 32 + index * Gen5Rails.POINT
		for slot: int in 4:
			var there: bool = slot < (links[index][0] as Array).size()
			bytes.encode_s32(start + slot * 4, links[index][0][slot] if there else -1)
			bytes.encode_s32(start + 16 + slot * 4, links[index][1][slot] if there else 0)
			bytes.encode_s32(start + 32 + slot * 4, Gen5Rails.STEP if there else 0)
		for axis: int in 3:
			bytes.encode_s32(start + 48 + axis * 4, POINTS[index][axis] << 12)
	for index: int in 2:
		for field: int in 6:
			bytes.encode_s32(at[2] + index * Gen5Rails.LINE + field * 4, LINES[index][field])
	return bytes


func _squares() -> PackedByteArray: ## Free, but for a wall on the left of the first line's fourth step.
	var bytes := PackedByteArray()
	bytes.resize(4 + 2 * (4 + WIDE * 11 * 4))
	bytes.encode_u32(0, 2)
	for index: int in 2:
		var start: int = 4 + index * (4 + WIDE * 11 * 4)
		bytes.encode_u16(start, WIDE)
		bytes.encode_u16(start + 2, 11)
	bytes.encode_u32(8 + (WIDE * 4 + 1) * 4, 1 << 16)
	return bytes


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
