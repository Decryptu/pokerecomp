extends GutTest

const NONE: Array[int] = []
const LONGEST: int = 2000


class Voyage extends Gen3FieldFixture: # The scenery is one white tile over nothing: the water, the ferry and the mountain's ground are solid, the sky is black.
	static func at(game: StringName) -> Voyage:
		var from: Gen3FieldFixture = Gen3FieldFixture.cartridge_with_maps(game)
		var out := Voyage.new()
		out.id = game
		out.generation = RomRegistry.GEN3
		out._sections = from._sections
		out._world_tilesets = from._world_tilesets
		out._world_headers = from._world_headers
		out._world_scripts = from._world_scripts
		return out


	func _runs_of(section: StringName) -> Dictionary:
		if section != &"voyage":
			return super(section)
		var out: Dictionary = _table(Gen3VoyageAssets)
		var solid: PackedByteArray = _blank(0x20)
		for name: String in out:
			if name.ends_with("_palette"):
				out[name] = _blank(0x80)
				for bank: int in 4:
					out[name].encode_u16(bank * 32 + 2, 0x7FFF)
			elif name in ["water_tiles", "ferry"]:
				out[name].fill(0x11)
		solid.fill(0x11)
		out["hill_tiles"] = _blank(0x20) + solid
		for row: Array in [["ground_map", 1], ["water_east", 0x4000]]: # The water's colours are the fourth sixteen.
			var map: PackedByteArray = out[row[0]]
			for cell: int in map.size() / 2:
				map.encode_u16(cell * 2, row[1])
			out[row[0]] = map
		return out


	func world_weather() -> Dictionary:
		return {"sheets": {"ash": _blank(0x2000)}, "palette": _blank(0x20)}


func _events(quiet: bool = true) -> Gen3EventData:
	var events := Gen3EventData.new(RomRegistry.EMERALD)
	if quiet: # The stream's first number is 0, which sends one.
		events.random.next()
	return events


func _pixel(screen: Gen3Screen, x: int, y: int) -> Color:
	return screen.picture().get_pixel(x, y)


func _play(screen: Gen3Screen, frames: int) -> Array[Dictionary]:
	for frame: int in frames:
		screen.frame(NONE, NONE)
	return screen.take_sounds()


func test_a_ferry_heads_for_the_side_its_harbour_lies_on() -> void:
	var data: Voyage = Voyage.at(RomRegistry.FIRERED)
	for row: Array in [[0, 1, true], [1, 0, false], [5, 4, false], [8, 0, true], [40, 0, true]]:
		assert_eq(Gen3SeagallopScreen.new(data, {"from": row[0], "to": row[1]}).eastward, row[2], str(row))


func test_a_ferry_lands_at_its_harbour_and_in_vermilion_from_nowhere() -> void:
	var one: Dictionary = Gen3SeagallopScreen.destination(1)
	assert_eq([one["group"], one["number"], one["x"], one["y"]], [32, 4, 8, 5])
	assert_eq(Gen3SeagallopScreen.destination(11), Gen3SeagallopScreen.destination(0))


func test_the_crossing_shows_a_band_of_sea_and_waits_for_the_music() -> void:
	var heard: Array = [true]
	var ferry := Gen3SeagallopScreen.new(Voyage.at(RomRegistry.FIRERED), {"from": 0, "to": 1, "music_playing": func() -> bool: return heard[0]})
	assert_eq(_play(ferry, 60), [{"kind": "sound", "id": Gen3SeagallopScreen.SE_SHIP}] as Array[Dictionary])
	assert_eq([_pixel(ferry, 120, 23), _pixel(ferry, 120, 24), _pixel(ferry, 120, 135), _pixel(ferry, 120, 136)], [Color.BLACK, Color.WHITE, Color.WHITE, Color.BLACK])
	assert_eq(_play(ferry, 200).map(func(row: Dictionary) -> String: return row["kind"]), ["music_fade"])
	assert_false(ferry.finished)
	assert_eq(_pixel(ferry, 120, 80), Color.BLACK)
	heard[0] = false
	assert_eq(_play(ferry, 1), [{"kind": "sound", "id": Gen3SeagallopScreen.SE_EXIT}] as Array[Dictionary])
	assert_true(ferry.finished)


func test_ash_starts_on_the_way_up_and_stops_on_the_way_down() -> void:
	for down: bool in [false, true]:
		var car := Gen3CableCarScreen.new(Voyage.at(RomRegistry.EMERALD), _events(), {"down": down})
		var seen: Dictionary = {}
		var frames: int = 0
		while not car.finished and frames < LONGEST:
			car.frame(NONE, NONE)
			frames += 1
			seen[frames] = car.weather.sprites.all_sprites().size()
		assert_true(car.finished)
		assert_gt(frames, Gen3CableCarScreen.RIDE)
		assert_eq([seen[1], seen[200], seen[Gen3CableCarScreen.RIDE]], [20, 20, 0] if down else [0, 0, 20])
		assert_eq(car.take_sounds(), [{"kind": "music_in", "id": Gen3CableCarScreen.MUSIC, "speed": 1}, {"kind": "music_fade", "speed": 4}] as Array[Dictionary])


func test_the_ground_keeps_up_with_the_car() -> void:
	for down: bool in [false, true]:
		var car := Gen3CableCarScreen.new(Voyage.at(RomRegistry.EMERALD), _events(), {"down": down})
		_play(car, 60)
		for turn: int in 24:
			_play(car, 17)
			assert_eq([_pixel(car, 4, 159), _pixel(car, 4, 60)], [Color.WHITE, Color.BLACK], "%s, turn %d" % [down, turn])


func test_one_ride_in_sixty_four_passes_a_hiker() -> void:
	var data: Voyage = Voyage.at(RomRegistry.EMERALD)
	assert_true(Gen3CableCarScreen.new(data, _events()).hiker.is_empty())
	for down: bool in [false, true]:
		var car := Gen3CableCarScreen.new(data, _events(false), {"down": down})
		var from: Vector2i = car.hiker["at"]
		_play(car, 40)
		assert_eq(car.hiker["at"] - from, Vector2i(-40, -10) if down else Vector2i(40, 10))
		_play(car, 300)
		assert_true(car.hiker.is_empty())


func test_the_liner_sails_out_of_sight_before_the_script_goes_on() -> void:
	var field: Gen3FieldScreen = Gen3FieldScreen.open(Voyage.at(RomRegistry.FIRERED), 0, 0, Vector2i(3, 3), 1, 0)
	var objects: Gen3ObjectEvents = field.host.objects
	var slot: int = objects.spawn({"x": 3, "y": 5, "kind": 0, "local_id": Gen3LinerDeparture.LINER, "graphics_id": 7, "movement_type": 8, "elevation": 3,
		"movement_range_x": 0, "movement_range_y": 0, "trainer_type": 0, "trainer_sight_or_berry_tree_id": 0}, 0, 0)
	var departure := Gen3LinerDeparture.new(objects)
	var phases: Array = []
	var most: int = 0
	while phases.is_empty() or phases.back() != Gen3LinerDeparture.Phase.OVER and phases.size() < LONGEST:
		phases.append(departure.step())
		objects.sprites.step_pics()
		most = maxi(most, objects.sprites.pics.size())
	assert_eq(phases.count(Gen3LinerDeparture.Phase.GONE), 1)
	assert_eq(phases.size() - phases.find(Gen3LinerDeparture.Phase.GONE), Gen3LinerDeparture.SILENCE + 1)
	assert_lt(objects.objects[slot].x2, -200)
	assert_eq(most, 3, "Its wake, and two puffs of smoke at once.")
	assert_true(objects.sprites.pics.is_empty())


func test_a_ride_ends_on_the_map_it_leads_to() -> void:
	for row: Array in [[RomRegistry.EMERALD, "CableCar"], [RomRegistry.LEAFGREEN, "DoSeagallopFerryScene"]]:
		var game := Gen3Game.new(Gen3FieldScreen.open(Voyage.at(row[0]), 0, 0, Vector2i(3, 3), 1, 0))
		game.data._world_headers["32:4"] = game.data._world_headers["0:1"]
		game.field.host.warps.destination = Gen3Warp.record(0, 1, -1, 2, 2)
		game.events.var_set(0x8006, 1)
		Gen3GameSpecials.new(game).run({"name": row[1]})
		for frame: int in LONGEST:
			game.frame(NONE, NONE)
			if game.map() != [0, 0]:
				break
		assert_eq(game.map(), [0, 1] if row[0] == RomRegistry.EMERALD else [32, 4])
		assert_null(game.page())
		assert_eq(game.problems, [])
