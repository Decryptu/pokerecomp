extends Gen4FieldTest

const FLOOR: int = 574
const PITS_FLOOR: int = 580
const HERE := Vector2i(4, 6)
const STEP: int = 8 # Frames a square.


class Deep:
	extends Gen4FieldTest.Cartridge

	func world_map_header(group: int, number: int) -> Dictionary: # Every floor is the room.
		var out: Dictionary = super(group, ROOM if number >= 573 and number <= 583 else number)
		return out


func _overlay(map: int = 0, pits: Array = [], boulder: Array = []) -> PackedByteArray: # Nothing but the pits and one boulder that is always there.
	var out := PackedByteArray()
	out.resize(0x2700)
	var at: int = Gen4FieldPuzzleDistortionData.PITS - Gen4FieldPuzzleDistortionData.BASE
	for row: Array in pits:
		out.encode_u32(at, map)
		out.encode_s16(at + 4, row[0])
		out.encode_s16(at + 6, row[1])
		out.encode_s32(at + 8, row[2])
		at += 12
	out.encode_u32(at, Gen4FieldPuzzleDistortionData.NOWHERE)
	if not boulder.is_empty():
		var people: int = Gen4FieldPuzzleDistortionData.PEOPLE - Gen4FieldPuzzleDistortionData.BASE
		out.encode_u32(people, map)
		out.encode_u32(people + 4, Gen4FieldPuzzleDistortionData.BASE)
		out.encode_u32(0, Gen4FieldPuzzleDistortionData.BASE + 8)
		var row: PackedByteArray = bytes_of([Gen4FieldPuzzleDistortion.When.ALWAYS, 0, 0, 0] + boulder)
		for index: int in row.size():
			out[8 + index] = row[index]
	return out


func _floor_file() -> PackedByteArray: # A floor, a wall east of it with one shut square, the leap between them, a lean and a ghost.
	var slabs: PackedByteArray = bytes_of([2], 4) + bytes_of([Gen4FieldPuzzleDistortionFloor.Kind.FLOOR, 0, 1, 0, 1, 10, 0, 10, 32, 0]) + bytes_of([Gen4FieldPuzzleDistortionFloor.Kind.EAST, 1, 6, 1, 3, 0, 6, 6, 8, 0])
	var leaps: PackedByteArray = bytes_of([1], 4) + bytes_of([0, Gen4Object.Way.EAST, 0, 0, 5, 0, 6, 0, 0, 0, 1, 1, 0, -90, 8, 1, 0, Gen4Object.Way.WEST, Gen4FieldPuzzleDistortionFloor.Kind.EAST, 1])
	var leans: PackedByteArray = bytes_of([1], 4) + bytes_of([5, 0, 6, 0, 0, 0, 30, 220, 0, Gen4Object.Way.EAST]) + bytes_of([4], 4)
	var ghosts: PackedByteArray = bytes_of([1, 1, 2], 4) + bytes_of([0], 4) + bytes_of([3, 7, 0, 7]) \
			+ bytes_of([0], 4) + bytes_of([Gen4Object.Way.EAST, 1, 4, 0, 6, 0, 0, 0])
	return bytes_of([0, slabs.size(), leaps.size(), leans.size(), ghosts.size()], 4) + slabs + leaps + leans + ghosts


func _open(map: int, overlay: PackedByteArray, scripts: Array = [[["end"]]]) -> Gen4Field:
	var plain: Cartridge = cartridge(RomRegistry.PLATINUM, scripts)
	var from := Deep.new()
	from.id = plain.id
	from.generation = plain.generation
	var wall: Array = []
	wall.resize(64)
	wall.fill(0)
	wall[3 * 8 + 3] = Gen4FieldPuzzleDistortionWalk.SHUT
	var flat := PackedByteArray()
	flat.resize(2048)
	from.members = plain.members
	from.members.merge({
		&"tw_arc": [bytes_of([1], 4) + bytes_of([map], 4) + bytes_of([0, 0, 0, 0]), _floor_file() if map == FLOOR else bytes_of([0, 0, 0, 0, 0], 4)], &"tw_arc_attr": [flat, bytes_of(wall)],
		&"table/distortion": [overlay],
	})
	return _enter(from, map)


func _enter(from: Cartridge, map: int, state: Gen4State = null) -> Gen4Field:
	var fresh: bool = state == null
	if fresh:
		state = Gen4State.new(from.id)
		state.place = {"map": map, "x": HERE.x, "y": 0, "z": HERE.y, "facing": Gen4Object.Way.EAST}
	var out: Gen4Field = field(from, HERE, state)
	if fresh:
		out.features.begin(&"distortion", 0)
		out.features.populate()
	return out


func test_a_floor_is_read_with_its_walls_its_leaps_and_its_ghosts() -> void:
	var floor: Gen4FieldPuzzleDistortionFloor = Gen4FieldPuzzleDistortionFloor.parse(_floor_file(), FLOOR, Vector3i(1, 2, 3))
	assert_eq(floor.corner, Vector3i(1, 2, 3))
	assert_eq(floor.slabs.map(func(row: Dictionary) -> int: return row.kind), [Gen4FieldPuzzleDistortionFloor.Kind.FLOOR, Gen4FieldPuzzleDistortionFloor.Kind.EAST])
	assert_eq(floor.slab_at(Vector3i(11, 0, 11)), 0, "Both ends count.")
	assert_eq(floor.slab_at(Vector3i(12, 0, 11)), 2)
	assert_eq(floor.slab_at(Vector3i(6, 7, 9)), 1)
	assert_eq(Gen4FieldPuzzleDistortionFloor.found(floor.leaps, Vector3i(5, 0, 6), Gen4Object.Way.EAST).by, Vector3i(1, 1, 0))
	assert_true(Gen4FieldPuzzleDistortionFloor.found(floor.leaps, Vector3i(5, 0, 6), Gen4Object.Way.WEST).is_empty())
	assert_eq(floor.leans[0].angles, Vector3i(30, 220, 0))
	assert_eq([floor.ghosts[0].at, floor.triggers[0].shows, floor.shown], [Vector3i(7, 0, 7), true, 2])


func test_a_step_at_the_edge_leaps_to_the_wall_which_is_walked_up() -> void:
	var on: Gen4Field = _open(FLOOR, _overlay())
	walk(on, PokeButton.RIGHT, STEP)
	run(on)
	walk(on, PokeButton.RIGHT, 1)
	run(on)
	var body: Gen4Object = on.player.body
	assert_eq(body.tile, Vector3i(6, 2, 6), "Heights count halves.")
	assert_eq(body.tilt, 270.0)
	assert_eq(on.features.puzzle.kept["camera"], [30, 220, 0])
	walk(on, PokeButton.UP, STEP * 5)
	run(on)
	assert_eq(body.tile, Vector3i(6, 6, 6), "The square above is shut.")
	on.store()
	var state: Gen4State = Gen4State.from_dict(JSON.parse_string(JSON.stringify(on.state.to_dict())))
	var from: Cartridge = on.data
	on.close()
	on = _enter(from, FLOOR, state)
	assert_eq(on.player.body.tile, Vector3i(6, 6, 6))
	assert_eq(on.player.body.tilt, 270.0)
	walk(on, PokeButton.RIGHT, STEP)
	run(on)
	assert_eq(on.player.body.tile, Vector3i(6, 6, 7), "Along the wall.")
	on.close()


func _pushed(goal: int) -> Gen4Field: # A boulder two squares before a pit, and pushed into it.
	var scripts: Array = range(7).map(func(_index: int) -> Array: return [["end"]])
	var on: Gen4Field = _open(PITS_FLOOR, _overlay(PITS_FLOOR, [[6, 6, goal]], person(128, Vector2i(5, 6), 0)), scripts)
	on.crowd.find(128).gfx = Gen4FieldPuzzleDistortionFalls.BOULDER
	on.state.set_flag(Gen4FieldFlags.STRENGTH)
	on.features.puzzle.note(&"puzzle", 0, false)
	on.features.puzzle.note(&"puzzle", 3, true)
	walk(on, PokeButton.RIGHT, 2)
	run(on)
	return on


func test_a_boulder_in_the_wrong_pit_is_back_on_the_floor_above() -> void:
	var on: Gen4Field = _pushed(-1)
	var puzzle: Gen4FieldPuzzleDistortion = on.features.puzzle
	assert_null(on.crowd.find(128))
	assert_true(puzzle.has(&"puzzle", 0))
	assert_false(puzzle.has(&"puzzle", 3))
	on.close()


func test_a_boulder_in_a_spirits_pit_stays_there() -> void:
	var on: Gen4Field = _pushed(6)
	var puzzle: Gen4FieldPuzzleDistortion = on.features.puzzle
	assert_eq(on.crowd.find(144).tile, Vector3i(7, -4, 6), "Two squares down, one past the edge.")
	assert_true(puzzle.has(&"puzzle", 6))
	assert_false(puzzle.has(&"puzzle", 0))
	assert_false(puzzle.has(&"puzzle", 15), "The spirit is gone.")
	on.close()


func test_the_sky_darkens_with_the_height_and_as_giratina_comes() -> void:
	var on: Gen4Field = _open(FLOOR, _overlay())
	var asked: Array[Dictionary] = []
	var shown: Callable = func(sky: Gen4FieldPuzzleDistortionSky) -> Vector2i:
		asked.clear()
		on.take()
		sky.step()
		asked.append_array(on.take())
		return Vector2i(asked[0].dark, asked[0].turning) if not asked.is_empty() else Vector2i(-1, -1)
	var sky := Gen4FieldPuzzleDistortionSky.new(on, false, 0)
	assert_eq(shown.call(sky), Vector2i(0, Gen4FieldPuzzleDistortionSky.Turning.NORMAL))
	assert_eq(shown.call(sky), Vector2i(-1, -1), "Nothing to say when nothing changes.")
	on.player.body.position.y = Gen4FieldPuzzleDistortionSky.HIGHEST * Gen4FieldGround.TILE
	assert_eq(shown.call(sky), Vector2i(Gen4FieldPuzzleDistortionSky.DARKEST, Gen4FieldPuzzleDistortionSky.Turning.NORMAL))
	sky.storm()
	assert_eq(shown.call(sky), Vector2i(0, Gen4FieldPuzzleDistortionSky.Turning.STORM))
	var frames: int = 1
	while not sky.darken():
		frames += 1
	assert_eq(frames, 136)
	assert_eq(shown.call(sky), Vector2i(Gen4FieldPuzzleDistortionSky.DARKEST, Gen4FieldPuzzleDistortionSky.Turning.STORM))
	assert_eq(shown.call(Gen4FieldPuzzleDistortionSky.new(on, true, Gen4FieldPuzzleDistortionSky.WON_AGAINST_CYRUS)).y, Gen4FieldPuzzleDistortionSky.Turning.ROOM)
	on.close()


func test_what_is_surfed_on_turns_with_the_fall() -> void:
	var on: Gen4Field = _open(FLOOR, _overlay())
	var mount := Gen4FieldPuzzleDistortionMount.new(on, Gen4FieldPuzzleDistortionMount.Ride.DOWN)
	mount.turn(false, 32)
	on.take()
	for left: int in 32:
		mount.step(0.0)
	var row: Dictionary = on.take().back()
	assert_almost_eq(row.angles, Vector3(90, 270, 0), Vector3.ONE * 0.01)
	assert_almost_eq(row.orbit, 20.0, 0.01)
	assert_almost_eq(mount.south, 10.0, 0.01)
	mount.turn(true, 16)
	for left: int in 16:
		mount.step(0.0)
	row = on.take().back()
	assert_almost_eq(row.angles, Vector3(0, 270, 0), Vector3.ONE * 0.01)
	assert_almost_eq(row.orbit, -90.0, 0.01)
	on.close()
