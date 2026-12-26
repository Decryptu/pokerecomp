extends Gen4FieldTest

const Areas = preload("res://game/gen4/gen4_safari_areas.gd")
const Zone = preload("res://game/gen4/gen4_field_puzzle_johto_safari.gd")
const LOCAL: int = 1 # Who is always there.
const LURED: int = 50 # Who only comes for objects, and the next.
const LEVEL: int = 20
const PLAINS: int = 1
const WATER: int = 4
const SHRUB: int = 0
const TREE: int = 3
const BENCH: int = 12

var state: Gen4State


func before_each() -> void:
	state = Gen4State.new(&"heartgold")
	state.trainer_id = 12


static func _dwellers(water: bool) -> PackedByteArray: # Two of the plains come for two and four points; the second only beside something for the water.
	var rows: Array = []
	for time: int in 3:
		for slot: int in 10:
			rows += [LOCAL + time, LEVEL]
	for time: int in 3:
		rows += [LURED, LEVEL + time, LURED + 1, LEVEL + time]
	var out: PackedByteArray = PackedByteArray([2, int(water), 0, 0, 0, 0, 0, 0]) + bytes_of(rows) + PackedByteArray([PLAINS, 2, 0, 0, PLAINS, 4, WATER, 1])
	var swimmers: PackedByteArray = bytes_of(range(33 * 2).map(func(_word: int) -> int: return 7))
	return out + swimmers + PackedByteArray([WATER, 200, 0, 0]) + swimmers + swimmers + swimmers


func _areas() -> Areas:
	var sets := PackedByteArray(range(60).map(func(index: int) -> int: return index % 12))
	var files: Gen4Files = Gen4Files.from_members({&"table/safari_sets": [sets], Areas.ENCOUNTERS: range(12).map(func(area: int) -> PackedByteArray: return _dwellers(area != 11))})
	return Areas.new(files, state)


func _species(rows: Array[Vector2i]) -> Array:
	return rows.map(func(row: Vector2i) -> int: return row.x)


func test_a_game_begins_with_the_set_of_the_players_last_digit() -> void:
	var areas: Areas = _areas()
	assert_eq(areas.numbers(), PackedByteArray([0, 1, 2, 3, 4, 5]), "The third set, from its thirteenth area on.")
	areas.add(0, [SHRUB, 1, 16, 1])
	areas.swap(0, 5)
	assert_eq(areas.numbers(), PackedByteArray([5, 1, 2, 3, 4, 0]))
	assert_eq(areas.objects(5), [[SHRUB, 1, 16, 1]], "What was set up moves along.")
	areas.replace(5, 0)
	assert_eq(areas.objects(5), [])


func test_what_a_call_unlocks_depends_on_who_plays() -> void:
	var areas: Areas = _areas()
	assert_eq(areas.choices(), PackedByteArray())
	state.extra["safari"] = {"unlocked": 1}
	assert_eq(areas.choices(), PackedByteArray([0, 1, 2, 12, 19, 20]))
	state.trainer_id = 8
	assert_eq(areas.choices(), PackedByteArray([9, 10, 11, 15, 16, 18]))
	state.extra["safari"]["unlocked"] = 2
	assert_eq(areas.choices().size(), 12)
	assert_eq(areas.choices()[0], SHRUB, "After the last group comes the first.")
	state.extra["safari"]["unlocked"] = 4
	assert_eq(areas.choices(), PackedByteArray(range(24)))


func test_an_object_is_worth_more_with_time() -> void:
	assert_eq([0, 1, 4, 5, 9, 10, 19, 20, 24, 25].map(Areas.worth.bind(PLAINS)), [1, 2, 2, 3, 3, 4, 5, 6, 6, 7])
	assert_eq([3, 4, 22, 23].map(Areas.worth.bind(WATER)), [1, 2, 5, 6])
	assert_eq(Areas.worth(25, 0), 0)


func test_objects_let_others_in_before_those_who_are_always_there() -> void:
	var areas: Areas = _areas()
	assert_eq(_species(areas.slots(0, 0, 1)), [2, 2, 2, 2, 2, 2, 2, 2, 2, 2])
	areas.add(0, [SHRUB, 1, 16, 1])
	areas.add(0, [SHRUB, 2, 16, 1])
	assert_eq(areas.slots(0, 0, 2).slice(0, 2), [Vector2i(LURED, LEVEL + 2), Vector2i(3, LEVEL)] as Array[Vector2i])
	areas.record["levels"][0] = 10
	assert_eq(_species(areas.slots(0, 0, 0)).slice(0, 2), [LURED, LOCAL], "Four points are not enough without water.")
	areas.add(0, [Areas.FOUNTAIN, 4, 8, 4])
	assert_eq(_species(areas.slots(0, 0, 0)).slice(0, 3), [LURED, LURED + 1, LOCAL])
	assert_eq(_species(areas.slots(1, 0, 0)).slice(0, 1), [LOCAL], "It counts for its own area alone.")


func test_only_one_bites_where_there_is_no_water() -> void:
	var areas: Areas = _areas()
	areas.replace(0, 11)
	for kind: int in range(1, 5):
		assert_eq(areas.slots(0, kind, 0), range(10).map(func(_slot: int) -> Vector2i: return Areas.NOBODY))
	assert_ne(areas.slots(1, 1, 0)[0], Areas.NOBODY)


func test_days_ripen_the_areas_and_tell_who_is_new() -> void:
	var areas: Areas = _areas()
	assert_false(areas.pass_days(5), "Nothing grows before the first objects are given out.")
	state.extra["safari"] = {"unlocked": 1}
	areas.replace(1, 0)
	for place: int in 2:
		areas.add(place, [SHRUB, 1, 16, 1])
	assert_true(areas.pass_days(9))
	assert_eq([state.extra["safari"]["levels"].slice(0, 7), state.extra["safari"]["news"]], [[9, 0, 9, 9, 9, 9, 0], []], "An area that is there twice grows once, one that is not does not.")
	assert_true(areas.pass_days(1))
	assert_eq(state.extra["safari"]["news"], [0], "Named once.")
	areas.pass_days(1000)
	assert_eq(state.extra["safari"]["levels"][0], 255)


func test_days_wait_for_the_end_of_a_game() -> void:
	var areas: Areas = _areas()
	state.extra["safari"] = {"unlocked": 1}
	state.set_flag(Gen4FieldFlags.SAFARI)
	assert_false(areas.pass_days(2))
	assert_false(areas.pass_days(3))
	assert_eq([areas.record["waiting"], areas.record["levels"][0]], [5, 0])
	state.set_flag(Gen4FieldFlags.SAFARI, false)
	assert_true(areas.end())
	assert_eq([areas.record["waiting"], areas.record["levels"][0]], [0, 5])
	assert_false(areas.end())


func test_a_statue_looks_like_whoever_plays() -> void:
	assert_eq([Areas.model(17, 1), Areas.model(18, 0), Areas.model(18, 1), Areas.model(19, 0), Areas.model(19, 1), Areas.model(20, 1), Areas.model(23, 0)], [206, 207, 208, 209, 210, 211, 214])


# --- On the map ------------------------------------------------------------------------------------------------

func _on_the_map(facing: int) -> Gen4Field: # The middle of a yard of eleven squares, in the first of the six areas.
	var from: Cartridge = cartridge(RomRegistry.HEARTGOLD, [[["end"]]])
	var cells: Array = range(20).map(func(index: int) -> int: return 0 if index == 6 else 1)
	from.members[&"map_matrix"][ROOM] = PackedByteArray([5, 4, 0, 0, 0]) + bytes_of(cells)
	state.place = {"map": ROOM, "x": 37, "y": 0, "z": 37, "facing": facing}
	state.extra["safari"] = {"unlocked": 4, "areas": range(6).map(Areas.bare), "levels": range(12).map(func(_area: int) -> int: return 0)}
	var on: Gen4Field = field(from, Vector2i.ZERO, state)
	on.features.begin(&"safari")
	on.features.populate()
	on.take()
	return on


func _zone(on: Gen4Field) -> Zone:
	return on.features.puzzle as Zone


func test_something_new_stands_before_the_player_whichever_way_they_look() -> void:
	var wanted: Dictionary[int, Vector2i] = {
		Gen4Object.Way.NORTH: Vector2i(37, 36), Gen4Object.Way.SOUTH: Vector2i(37, 39), Gen4Object.Way.WEST: Vector2i(35, 37), Gen4Object.Way.EAST: Vector2i(38, 37),
	}
	for way: int in wanted:
		var on: Gen4Field = _on_the_map(way)
		assert_eq(_zone(on).spot(Vector2i(2, 2)), wanted[way], "By the left square of its lowest row, looking %d" % way)
		on.close()


func test_it_moves_aside_where_there_is_too_little_room() -> void:
	var on: Gen4Field = _on_the_map(Gen4Object.Way.NORTH)
	var zone: Zone = _zone(on)
	zone.areas.add(0, [SHRUB, 6, 0, 4])
	assert_eq(zone.spot(Vector2i(2, 1)), Vector2i(36, 36))
	zone.areas.add(0, [SHRUB, 4, 0, 4])
	assert_eq(zone.spot(Vector2i(2, 1)), Vector2i(-1, -1))
	assert_eq(zone.spot(Vector2i.ONE), Vector2i(37, 36))
	var refused: PackedInt32Array = zone.refusals()
	assert_eq([refused[SHRUB], refused[TREE], refused[Areas.FOUNTAIN], refused[BENCH]], [Zone.Refusal.NONE, Zone.Refusal.NO_ROOM, Zone.Refusal.NOT_ON_LAND, Zone.Refusal.NO_ROOM])
	on.close()


func test_what_is_set_up_is_in_the_way_until_it_is_taken_back() -> void:
	var on: Gen4Field = _on_the_map(Gen4Object.Way.EAST)
	var zone: Zone = _zone(on)
	assert_eq(zone.look(), Gen4FieldFeatures.NO_SCRIPT, "Only during a game.")
	state.set_flag(Gen4FieldFlags.SAFARI)
	assert_eq(zone.look(), Zone.PUT_SCRIPT)
	zone.put(TREE)
	assert_eq(zone.areas.objects(0), [[TREE, 6, 0, 5]])
	assert_eq(kinds(on.take()), ["prop_add"])
	assert_eq([zone.stops(38, 36, 0), zone.stops(39, 37, 0), zone.stops(38, 38, 0)], [Gen4FieldPuzzle.SHUT, Gen4FieldPuzzle.SHUT, Gen4FieldPuzzle.UNSAID])
	assert_eq([zone.ahead(), zone.look(), zone.left()], [Vector2i(0, TREE), Zone.REMOVE_SCRIPT, 29])
	zone.remove(0)
	assert_eq([zone.areas.objects(0), zone.ahead().x, kinds(on.take())[-1]], [[], -1, "prop_remove"])
	on.close()


func test_an_area_holds_thirty() -> void:
	var on: Gen4Field = _on_the_map(Gen4Object.Way.EAST)
	var zone: Zone = _zone(on)
	for index: int in 31:
		zone.areas.add(0, [SHRUB, index, 0, 31])
	assert_eq([zone.areas.objects(0).size(), zone.left(), zone.room(), zone.refusals()[SHRUB]], [30, 0, Zone.Room.FULL, Zone.Refusal.FULL])
	on.close()


func test_the_list_opens_next_time_where_it_was_left() -> void:
	var on: Gen4Field = _on_the_map(Gen4Object.Way.EAST)
	var script := Gen4ScriptSafari.new(on.scripts)
	on.run_task(func() -> void: script.cmd_choose_safari_object(null, PackedInt32Array([RESULT])))
	var asked: Array[Dictionary] = run(on, [{"object": BENCH, "at": 7}]).filter(func(row: Dictionary) -> bool: return row.kind == "screen")
	assert_eq([asked[0]["left"], asked[0]["at"]], [30, 0])
	assert_eq([on.memory["safari_object"], _zone(on).areas.objects(0)], [7, [[BENCH, 6, 0, 5]]])
	on.close()
