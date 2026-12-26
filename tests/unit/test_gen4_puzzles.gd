extends Gen4FieldTest

const STEP: int = 8 # Frames a square.
const SQUARE: int = 16 # Units.
const HERE := Vector2i(4, 6)


func _open(from: Cartridge) -> Gen4Field: # Facing east, so that the first press walks.
	var state := Gen4State.new(from.id)
	state.place = {"map": ROOM, "x": HERE.x, "y": 0, "z": HERE.y, "facing": Gen4Object.Way.EAST}
	return field(from, HERE, state)


func _with(id: StringName, tables: Dictionary) -> Cartridge:
	var out: Cartridge = cartridge(id, [[["end"]]])
	for name: StringName in tables:
		out.members[StringName("table/" + String(name))] = [tables[name]]
	return out


func _begin(on: Gen4Field, what: StringName, how: int = 0) -> void: # As the map's first script and what loads it do.
	on.features.begin(what, how)
	on.features.populate()


func _saved_and_read(on: Gen4Field) -> Gen4Field:
	on.store()
	var state: Gen4State = Gen4State.from_dict(JSON.parse_string(JSON.stringify(on.state.to_dict())))
	var from: Cartridge = on.data
	on.close()
	return field(from, HERE, state)


func _rows(count: int, width: int, first: Array) -> PackedByteArray:
	var out := PackedByteArray(first)
	out.resize(count * width)
	return out


func test_a_map_whose_puzzle_has_no_class_is_walked_like_any_other() -> void:
	var on: Gen4Field = _open(_with(RomRegistry.PLATINUM, {}))
	_begin(on, &"nothing_known")
	assert_null(on.features.puzzle)
	walk(on, PokeButton.RIGHT, STEP * 2)
	run(on)
	assert_eq(on.player.body.tile, Vector3i(6, 0, 6))
	on.features.press()
	assert_eq(on.features.tram_is_at(0), Gen4FieldFeatures.TRAM_AWAY)
	on.close()


func test_every_puzzle_has_its_class_and_the_first_games_their_own() -> void:
	for name: StringName in Gen4FieldPuzzle.FILES:
		assert_true(ResourceLoader.exists(Gen4FieldPuzzle.FILES[name]), name)
	var platinum: Gen4Field = _open(_with(RomRegistry.PLATINUM, {}))
	assert_true(Gen4FieldPuzzle.make(&"veilstone", platinum, {}) is Gen4FieldPuzzleVeilstone)
	platinum.close()
	var diamond: Gen4Field = _open(_with(RomRegistry.DIAMOND, {}))
	assert_true(Gen4FieldPuzzle.make(&"veilstone", diamond, {}) is Gen4FieldPuzzleVeilstoneDp)
	assert_true(Gen4FieldPuzzle.make(&"canalave", diamond, {}) is Gen4FieldPuzzleCanalave)
	diamond.close()


func test_a_block_on_rails_is_pushed_once_and_stays_there_in_the_save() -> void:
	var on: Gen4Field = _open(_with(RomRegistry.DIAMOND, {
		&"veilstone_blocks": _rows(12, 8, [40, 0, 0, 0, 6, 6, 8, 0]), &"veilstone_block_walls": _rows(12, 8, [6, 2, 0, 0, 8, 2, 0, 0]),
		&"veilstone_pushes": PackedByteArray([5, 6, 0, 0, 10, 6, 1, 0]),
	}))
	_begin(on, &"veilstone")
	assert_eq(on.ground.collision(0, 6, 6, true), Gen4FieldGround.BLOCKED)
	assert_eq(on.ground.collision(0, 6, 6), 0, "Only the player is stopped.")
	var from: Vector3 = on.props.place_of(0)
	walk(on, PokeButton.RIGHT, STEP)
	walk(on, PokeButton.RIGHT, 1)
	run(on)
	assert_eq(on.props.place_of(0) - from, Vector3(2 * SQUARE, 0, 0))
	assert_eq(on.player.body.tile, Vector3i(6, 0, 6))
	assert_eq(on.ground.collision(0, 7, 6, true), 0)
	on = _saved_and_read(on)
	assert_eq(on.props.place_of(0) - from, Vector3(2 * SQUARE, 0, 0))
	assert_eq(on.ground.collision(0, 8, 6, true), Gen4FieldGround.BLOCKED)
	on.close()


func test_a_platform_carries_whoever_steps_on_it_to_its_other_end() -> void:
	var walls := PackedByteArray()
	walls.resize(4 * 1024)
	walls[1024 + 6 * 32 + 7] = 1
	var on: Gen4Field = _open(_with(RomRegistry.PLATINUM, {&"canalave_paths": _rows(24, 16, [44, 1, 0, 0, 5, 0, 6, 5, 10, 6, 0, 1, 0, 0]), &"canalave_walls": walls}))
	_begin(on, &"canalave")
	on.ground.set_plate(1, Rect2i(1, 1, 10, 10), 10 * SQUARE * Gen4Object.UNIT) # The floor above.
	walk(on, PokeButton.RIGHT, STEP)
	run(on)
	assert_eq(on.player.body.position.y, 10 * SQUARE * Gen4Object.UNIT)
	assert_eq(on.features.puzzle.stops(7, 6, on.player.body.position.y), Gen4FieldPuzzle.SHUT)
	assert_eq(on.features.puzzle.stops(7, 6, 0), Gen4FieldPuzzle.FREE)
	on = _saved_and_read(on)
	assert_eq(on.props.place_of(Gen4FieldPuzzleCanalave.PLATFORM).y, 10.0 * SQUARE)
	on.close()


func test_a_button_turns_the_gears_a_quarter_and_other_squares_are_shut() -> void:
	var lists := PackedByteArray()
	lists.resize(30)
	lists.fill(1)
	lists[24] = 0
	var on: Gen4Field = _open(_with(RomRegistry.PLATINUM, {
		&"sunyshore_gears_1": PackedByteArray([1, 1, 0, 0, 6, 0, 6, 0]), &"sunyshore_walls_1": PackedByteArray([7, 3, 1, 6, 0, 0, 0, 0]), &"sunyshore_shut_1": lists,
	}))
	_begin(on, &"sunyshore")
	on.features.record["kept"]["turned"] = 0
	on.features.wake()
	on.features.populate()
	assert_eq(on.ground.collision(0, 7, 6, true), 0)
	on.run_task(on.features.press.bind(0))
	run(on)
	assert_eq(on.props.turn_of(0), Vector3(0, Gen4FieldPuzzleSunyshore.QUARTER, 0))
	assert_eq(on.ground.collision(0, 7, 6, true), Gen4FieldGround.BLOCKED)
	on = _saved_and_read(on)
	assert_eq(on.props.turn_of(0), Vector3(0, Gen4FieldPuzzleSunyshore.QUARTER, 0))
	assert_eq(on.ground.collision(0, 7, 6, true), Gen4FieldGround.BLOCKED)
	on.close()


func test_another_map_leaves_the_puzzle_behind() -> void:
	var from: Cartridge = _with(RomRegistry.DIAMOND, {&"veilstone_blocks": _rows(12, 8, []), &"veilstone_block_walls": _rows(12, 8, []), &"veilstone_pushes": PackedByteArray()})
	from.members[&"scr_seq"][SCRIPTS] = written(&"diamond", [[["warp", YARD, 0, 4, 4, 1], ["end"]]])
	var on: Gen4Field = _open(from)
	_begin(on, &"veilstone")
	assert_not_null(on.ground.puzzle)
	on.scripts.start(1)
	run(on)
	assert_eq(on.map, YARD)
	assert_null(on.features.puzzle)
	assert_null(on.ground.puzzle)
	assert_eq(on.features.record, {})
	on.close()
