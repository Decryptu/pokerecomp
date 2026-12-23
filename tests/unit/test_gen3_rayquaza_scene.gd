extends GutTest

const NONE: Array[int] = []
const PARTS: Array[String] = ["Gen3RayquazaDuo", "Gen3RayquazaFlight", "Gen3RayquazaDescent", "Gen3RayquazaCharge", "Gen3RayquazaChase"]
const LONGEST: int = 4000


class FlatAssets extends Gen3Assets: # Every tile of one opaque colour, and no colour but black.
	func has(_name: String) -> bool:
		return true


	func bytes(name: String) -> PackedByteArray:
		var out := PackedByteArray()
		out.resize(0x4000)
		if not name.ends_with("_map") and not name.ends_with("_palette"):
			out.fill(0x11)
		return out


class FlatData extends GameData:
	var flat := FlatAssets.new()


	func gen3_assets(_section: StringName) -> Gen3Assets:
		return flat


class Page extends Gen3Screen:
	func frame(_held: Array[int], _pressed: Array[int]) -> void:
		pass


class Bare extends Gen3Game: # Every page it opens is a [Page], whose name and options it keeps.
	var opened: Array = []


	func open(screen: StringName, options: Dictionary = {}) -> Gen3Screen:
		opened.append([screen, options])
		return Page.new()


func _data() -> FlatData:
	var data := FlatData.new()
	data.id = RomRegistry.EMERALD
	data.generation = RomRegistry.GEN3
	return data


func _watch(options: Dictionary) -> Dictionary: # The whole scene: its parts in order, what each played, and the frames that showed none.
	var screen := Gen3RayquazaScreen.new(_data(), options)
	var out: Dictionary = {"parts": [], "sounds": {}, "gap": 0, "frames": 0, "finished": false}
	while not screen.finished and out["frames"] < LONGEST:
		screen.frame(NONE, NONE)
		out["frames"] += 1
		if screen.part != null:
			var name: String = screen.part.get_script().get_global_name()
			if out["parts"].is_empty() or out["parts"].back() != name:
				out["parts"].append(name)
		elif not screen.finished:
			out["gap"] += 1
		var last: String = out["parts"].back()
		out["sounds"][last] = out["sounds"].get(last, []) + screen.take_sounds()
	out["finished"] = screen.finished
	return out


func _chase_until(part: Gen3RayquazaPart, ready: Callable) -> void:
	for frame: int in LONGEST:
		part.frame(NONE, NONE)
		if ready.call():
			return
	fail_test("The scene never got there.")


func test_the_whole_scene_shows_its_five_parts_in_order_and_ends() -> void:
	var seen: Dictionary = _watch({"full": true})
	assert_eq(seen["parts"], PARTS)
	assert_true(seen["finished"])
	assert_eq(seen["gap"], PARTS.size() * Gen3RayquazaScreen.GAP, "Black between two parts, and before the script goes on.")
	assert_has(seen["sounds"][PARTS[1]], {"kind": "music", "id": Gen3RayquazaFlight.MUS_RAYQUAZA_APPEARS})
	assert_eq(seen["sounds"][PARTS[4]].filter(func(row: Dictionary) -> bool: return row["kind"] == "cry").size(), 1)


func test_the_fight_alone_ends_after_its_first_part_and_keeps_the_music() -> void:
	var seen: Dictionary = _watch({"full": false})
	assert_eq(seen["parts"], PARTS.slice(0, 1))
	assert_true(seen["finished"])
	assert_eq(seen["sounds"][PARTS[0]].map(func(row: Dictionary) -> int: return row["id"]),
		[Gen3RayquazaDuo.SE_DOWNPOUR, Gen3RayquazaDuo.SE_THUNDER, Gen3RayquazaDuo.SE_THUNDER, Gen3RayquazaDuo.SE_DOWNPOUR_STOP])


func test_lightning_whitens_the_sky_between_the_two_bars() -> void:
	var part := Gen3RayquazaDuo.new(_data(), {"full": true})
	_chase_until(part, func() -> bool: return part.lightning == 16)
	var shown: Image = part.picture()
	assert_eq(shown.get_size(), Gen3Canvas.SIZE)
	assert_eq(shown.get_pixel(236, 60), Color.WHITE)
	for y: int in [0, 23, 136, 159]:
		assert_eq(shown.get_pixel(236, y), Color.BLACK)
	_chase_until(part, func() -> bool: return part.lightning == 0)
	assert_eq(part.picture().get_pixel(236, 60), Color.BLACK)


func test_the_cry_pushes_the_two_apart_before_they_leave() -> void:
	var part := Gen3RayquazaChase.new(_data(), {})
	var heard: Array = []
	var cried := func() -> bool:
		heard.append_array(part.take_sounds())
		return heard.any(func(row: Dictionary) -> bool: return row["kind"] == "cry")
	_chase_until(part, cried)
	var before: Array = [part._groudon[0].x, part._kyogre[0].x]
	_chase_until(part, func() -> bool: return part._floating)
	assert_eq([part._groudon[0].x, part._kyogre[0].x], [before[0] - 8, before[1] + 8])
	_chase_until(part, func() -> bool: return part.finished)
	assert_lt(part._groudon[0].x, before[0] - 8)
	assert_gt(part._kyogre[0].y2, 0)


func test_the_script_picks_the_scene_and_goes_on_after_it() -> void:
	for full: int in 2:
		var game := Bare.new(Gen3FieldFixture.stand(RomRegistry.EMERALD))
		var special: int = range(0x300).find_custom(func(id: int) -> bool: return Gen3SpecialNames.of(RomRegistry.EMERALD, id) == "Script_DoRayquazaScene")
		var script := PackedByteArray([0, 0x16, 0x04, 0x80, full, 0, 0x25, special & 0xFF, special >> 8, 0x27, 0x29, 5, 0, 0x02])
		var rom := RomFile.from_bytes(script, RomRegistry.EMERALD)
		var at: int = 1
		while at < script.size():
			var row: Dictionary = Gen3Script.instruction(rom, at)
			game.data._world_scripts["instructions"][str(at)] = row
			at = int(row["next_offset"])
		game.field.host.start(1, 1)
		for frame: int in 60:
			game.frame(NONE, NONE)
		assert_true(game.page() is Page)
		assert_eq([game.opened.back()[0], game.opened.back()[1]["full"]], [&"rayquaza_scene", full == 1])
		assert_false(game.events.flag_get(5), "The script waits for the scene.")
		game.page().finish({})
		for frame: int in 60:
			game.frame(NONE, NONE)
		assert_true(game.events.flag_get(5))
		assert_false(game.field.is_dark())
		assert_eq(game.problems, [])
