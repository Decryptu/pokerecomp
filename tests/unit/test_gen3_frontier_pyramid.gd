extends Gen3FrontierTest

const PYRAMID: String = "CallBattlePyramidFunction"
const SITE: int = Gen3Frontier.Site.PYRAMID


class PyramidCartridge extends FrontierCartridge: # Two kinds of square: the first has two trainers, an item and its way up, the second only its way up.
	const EXITS: Array = [Vector2i(2, 3), Vector2i(6, 6)]

	func world_layout_row(id: int) -> Dictionary:
		return {"layout_offset": id}

	func world_layout(offset: int) -> Dictionary:
		var blocks: PackedByteArray = _blank(128)
		var at: Vector2i = EXITS[offset - Gen3PyramidFloor.FIRST_LAYOUT]
		blocks.encode_u16((at.y * 8 + at.x) * 2, 0x3000 | Gen3PyramidFloor.EXIT)
		return {"blocks": {"bytes": blocks}}

	func world_map_events(_group: int, number: int) -> Dictionary:
		var row := func(x: int, y: int, graphics: int) -> Dictionary: return Gen3ObjectEvents.EMPTY_TEMPLATE.merged({"x": x, "y": y, "graphics_id": graphics}, true)
		return {"objects": [row.call(1, 1, 5), row.call(5, 1, 5), row.call(3, 5, Gen3PyramidFloor.ITEM_BALL)] if number == Gen3PyramidFloor.FIRST_MAP.y else []}

	func world_native_script_offset(name: String) -> int:
		return {"pyramid_item": 10, "pyramid_trainer": 20}.get(name, -1)

	func _field() -> Dictionary:
		return super().merged({"pyramid_window": PackedByteArray([0xFD, 2, Gen3Text.EOS]), "pyramid_floor_names": _texts("FLOOR", 8), "pyramid_banners": _texts("BANNER", 8), "pyramid_hints": _texts("HINT", 126)})

	func _tower() -> Dictionary:
		var items: PackedByteArray = _blank(2 * 20 * 10 * 2)
		for row: int in 400:
			items.encode_u16(row * 2, row + 1)
		var borders := PackedByteArray()
		for square: int in 16:
			var beside: Array = []
			for way: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
				var at: Vector2i = Vector2i(square % 4, square / 4) + way
				if Rect2i(0, 0, 4, 4).has_point(at):
					beside.append(at.y * 4 + at.x)
			while beside.size() < 4:
				beside.append(0xFF)
			borders.append_array(beside)
		var slots: PackedByteArray = _blank(7 * 0x38)
		var wild: PackedByteArray = _blank(2 * 0x7D0)
		for floor_index: int in 7:
			slots[floor_index * 0x38 + 48] = 7
		wild.encode_u16(0, 25)
		wild[2] = 45
		wild[3] = 2
		return super().merged({"pyramid_floors": PackedByteArray([2, 3, 0, 0, 100, 0, 1, 0, 1, 0, 1, 0, 1, 0, 0, 0, 2, 3, 1, 2, 50, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]), "pyramid_floor_odds": PackedByteArray([100, 0, 100, 1]),
			"pyramid_floor_starts": PackedByteArray([0, 0, 0, 0, 0, 0, 1]), "pyramid_borders": borders, "pyramid_items": items, "pyramid_item_odds": PackedByteArray([50, 3, 100, 4]) + _blank(122),
			"pyramid_pickup_odds": PackedByteArray(range(10)), "pyramid_speakers": PackedByteArray([0, 0, 1, 1]) + _blank(96), "pyramid_hint_kinds": PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8]),
			"pyramid_wild_mons": wild, "pyramid_wild_slots": slots, "pyramid_songs": PackedByteArray([1, 77, 0, 0]), "pyramid_colors": _blank(7 * 0x20)}, true)


func _maze_group() -> Gen3FrontierPyramid:
	return tower as Gen3FrontierPyramid


func _climb(room: int = 0, layout: int = Gen3FrontierPyramid.FLOOR_LAYOUT) -> void:
	tower.data = PyramidCartridge.new()
	tower.data.id = RomRegistry.EMERALD
	tower._assets = tower.data.gen3_assets(&"battle_tower")
	events.party.assign([Gen3MenuFixture.mon("ONE", {"species": 1}), Gen3MenuFixture.mon("TWO", {"species": 2}), Gen3MenuFixture.mon("THREE", {"species": 3})])
	events.saved_party.assign(events.party.duplicate(true) + [Gen3MenuFixture.mon("HOME", {"species": 4})])
	state["chosen"] = [0, 1, 2]
	_enter(0, 0, SITE, PYRAMID)
	state["battle"] = room
	tower.avatar.objects.camera.header["layout_id"] = layout
	events.hall = tower.hall()
	Gen3FrontierPyramid.maze(events)["randoms"] = [0x1235, 0x4321, 0x0F0F, 0xABC4]


func _people() -> Array:
	var templates: Array = tower.avatar.objects.templates
	tower.people(templates)
	return templates


func test_a_floor_keeps_one_way_out_and_comes_in_by_another() -> void:
	_climb()
	var grid: Gen3MapGrid = tower.avatar.objects.camera.grid
	tower.lay(grid)
	var here: Gen3PyramidFloor = _maze_group()._maze()
	var ways: Array = []
	for y: int in 32:
		for x: int in 32:
			if grid.blocks[(y + Gen3MapGrid.MAP_OFFSET) * grid.width + x + Gen3MapGrid.MAP_OFFSET] & Gen3MapGrid.METATILE_MASK == Gen3PyramidFloor.EXIT:
				ways.append(Vector2i(x, y))
	assert_eq([grid.layout_width, grid.layout_height, ways], [32, 32, [here.hatch()]])
	assert_ne(here.way_in(), here.hatch())
	assert_eq(here.squares, _maze_group()._maze().squares, "The same numbers lay the same floor.")


func test_people_stand_apart_and_nobody_comes_twice() -> void:
	for room: int in [0, 6]: # Anywhere, then round the way in and the way out.
		_climb(room)
		var templates: Array = _people()
		assert_eq(templates.map(func(row: Dictionary) -> int: return row["local_id"]), [1, 2, 3, 4, 5])
		var places: Dictionary = {}
		templates.map(func(row: Dictionary) -> void: places[Vector2i(row["x"], row["y"])] = true)
		assert_eq(places.size(), 5)
		assert_eq(templates.map(func(row: Dictionary) -> int: return row["script_offset"]), [20, 20, 20, 10, 10])
		var met: Dictionary = {}
		[1, 2, 3].map(func(person: int) -> void: met[tower.trainer_of(person)] = true)
		assert_eq([met.size(), tower.trainer_of(4)], [3, 0xFFFF])


func test_a_new_streak_packs_the_battle_bag_and_a_running_one_keeps_it() -> void:
	_climb()
	assert_eq(events.bag.contents(Gen3PyramidBag.POCKET), [Vector2i(21, 1), Vector2i(34, 1)] as Array[Vector2i])
	assert_true(events.bag.add(21, 99))
	assert_eq(Gen3PyramidBag.contents(events), [Vector2i(21, 99), Vector2i(34, 1), Vector2i(21, 1)] as Array[Vector2i])
	events.hall = &""
	assert_false(events.bag.has(21, 1), "The player's own bag is another.")
	state["streaks_live"]["6_0_0"] = 1
	_enter(0, 0, SITE, PYRAMID)
	assert_eq(Gen3PyramidBag.slots(events)[0], [21, 99])
	state["level_mode"] = 1
	assert_eq(Gen3PyramidBag.contents(events), [] as Array[Vector2i], "Each level has its own.")
	state["level_mode"] = 0
	events.frontier = Gen3Mon.integers(JSON.parse_string(JSON.stringify(state)))
	assert_eq(Gen3PyramidBag.slots(events)[0], [21, 99], "A reload finds it packed.")


func test_a_full_battle_bag_takes_all_that_is_held_or_nothing() -> void:
	_climb()
	events.party[0]["item"] = 100
	events.party[2]["item"] = 101
	for place: int in 9:
		Gen3PyramidBag.slots(events)[place] = [50 + place, 1]
	Gen3PyramidBag.slots(events)[9] = [0, 0]
	tower.run("TryStoreHeldItemsInPyramidBag")
	assert_eq([events.var_get(Gen3ScriptServices.VAR_RESULT), events.party[0]["item"], Gen3PyramidBag.slots(events)[9]], [1, 100, [0, 0]])
	Gen3PyramidBag.slots(events)[0] = [0, 0]
	tower.run("TryStoreHeldItemsInPyramidBag")
	assert_eq([events.var_get(Gen3ScriptServices.VAR_RESULT), events.party[0]["item"], Gen3PyramidBag.slots(events)[0], Gen3PyramidBag.slots(events)[9]], [0, 0, [100, 1], [101, 1]])
	tower.run("DoBattlePyramidMonsHaveHeldItem")
	assert_eq(events.var_get(Gen3ScriptServices.VAR_RESULT), 0)


func test_a_ball_holds_what_the_round_and_the_level_say_and_goes_away() -> void:
	_climb()
	_people()
	for row: Array in [[0, 0, 0], [7, 0, 10], [140, 1, 200]]:
		state["streaks_won"]["6_0_%d" % row[1]] = row[0]
		state["level_mode"] = row[1]
		events.var_set(Gen3ScriptHost.VAR_LAST_TALKED, 4)
		_call(PYRAMID, 7)
		assert_has([row[2] + 4, row[2] + 5], events.var_get(Gen3FrontierPyramid.VAR_ITEM))
		assert_eq(events.var_get(Gen3FrontierPyramid.VAR_ITEM + 1), 1)
	_call(PYRAMID, 8)
	assert_eq([tower.avatar.objects.templates[3]["x"], tower.avatar.objects.templates[4]["x"] == Gen3FrontierPyramid.AWAY], [Gen3FrontierPyramid.AWAY, false])


func test_a_fight_is_marked_as_it_starts_and_each_brings_one_pokemon() -> void:
	_climb()
	_people()
	tower.battle.opponent_a = tower.trainer_of(2)
	var foe: Dictionary = tower.fight(false)
	assert_eq([foe["party"].size(), foe["flags"]], [1, Gen3BattleState.Type.PYRAMID])
	var person := Gen3ObjectEvents.ObjectEvent.new()
	tower.beaten(tower.battle.opponent_a, person)
	assert_eq([1, 2, 3].map(tower.has_fought), [false, true, false])
	_call(PYRAMID, 6)
	assert_eq([1, 2, 3].map(tower.has_fought), [false, false, false], "The next floor starts afresh.")


func test_the_way_out_is_told_by_its_side() -> void:
	for row: Array in [[Vector2i(5, 2), 2], [Vector2i(2, 5), 3], [Vector2i(-2, -5), 0], [Vector2i(-5, -2), 1], [Vector2i(0, 4), 3], [Vector2i(0, -4), 0], [Vector2i(4, 0), 2], [Vector2i(-4, 0), 1],
			[Vector2i(-2, 5), 3], [Vector2i(-5, 2), 1], [Vector2i(5, -2), 2], [Vector2i(2, -5), 0]]:
		assert_eq(Gen3FrontierPyramid._side(row[0]), row[1], str(row[0]))


func test_the_light_grows_a_step_at_a_time_and_stops_at_its_widest() -> void:
	_climb()
	_call(PYRAMID, 13, 118)
	assert_eq(tower.light(), 118)
	events.var_set(0x8007, 5)
	events.var_set(Gen3ScriptServices.VAR_RESULT, 1)
	for step: int in [1, 1, 2]:
		assert_eq(_call(PYRAMID, 13, 9, Gen3FrontierPyramid.LIGHT_GROWS), step)
	assert_eq([tower.light(), _requested("setflashradius").size()], [Gen3FrontierPyramid.WIDEST, 1])


func test_a_rest_gives_back_the_whole_party_however_the_three_were_reordered() -> void:
	_climb()
	events.party.reverse()
	events.party[0]["hp"] = 7
	tower.pause()
	assert_eq([state["status"], events.party.map(func(mon: Dictionary) -> String: return mon["nickname"])], [Gen3Frontier.Status.PAUSED, ["ONE", "TWO", "THREE", "HOME"]])
	assert_eq([state["chosen"], events.party[2]["hp"]], [[2, 1, 0], 7])


func test_a_floor_and_the_top_say_where_they_are() -> void:
	_climb(2)
	assert_eq([tower.floor_note(), tower.map_name(), tower.way_up(), _call(PYRAMID, 12)], [{"width": 10, "text": "FLOOR2"}, "BANNER2", "pyramid_next_floor", 1])
	_climb(7, Gen3FrontierPyramid.TOP_LAYOUT)
	assert_eq([tower.floor_note(), tower.map_name(), tower.way_up(), _call(PYRAMID, 12)], [{"width": 12, "text": "FLOOR7"}, "BANNER7", "", 2])
	_climb(0, 0)
	assert_eq([tower.floor_note(), tower.map_name(), _call(PYRAMID, 12)], [{}, "", 0])


func test_wild_pokemon_and_battles_follow_the_floor() -> void:
	_climb()
	assert_eq(tower.wild_floor()["rate"], 7)
	var mon: Dictionary = _maze_group()._tune_pyramid_mon(1)
	assert_eq([mon["species"], mon["level"] in range(40, 51), mon["flags"], mon.has("ability_num")], [25, true, Gen3BattleState.Type.PYRAMID, false])
	assert_eq([tower.rules()["run"], tower.rules()["finds"][0]], [100, 1])
	_climb(6)
	assert_eq(tower.rules()["run"], 50)
	_climb(0, 0)
	assert_eq(tower.wild_floor(), {}, "Only in the maze.")


func test_the_lobby_opens_both_ways_to_make_room() -> void:
	for page: String in ["ChooseItemsToTossFromPyramidBag", "BattlePyramidChooseMonHeldItems"]:
		tower.run(page)
		assert_false(tower.waits, "The script goes on.")
		assert_eq(_requested("field_special").back()["name"], page)
