extends GutTest

const FLAG_LIT: int = 2
const LOOK_OUT: int = 273 # `LookThroughPorthole` among Emerald's specials.
const ORB_LIGHT: int = 284 # `DoOrbEffect`.


func _scenes(id: StringName, runs: Dictionary = {}) -> Gen3SceneSpecials:
	var screen: Gen3FieldScreen = Gen3FieldFixture.stand(id)
	(screen.data as Gen3FieldFixture).sections[&"field"] = Gen3Assets.from_runs(runs)
	return screen.host.scene_specials


func _ends(scenes: Gen3SceneSpecials, most: int) -> int: # The frame the script goes on, or -1.
	for frame: int in most:
		if scenes.step().any(func(row: Dictionary) -> bool: return row["kind"] == "script_enable"):
			return frame
	return -1


func _filled(size: int, value: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(size)
	out.fill(value)
	return out


func _black() -> Image:
	return Gen3Canvas.solid(Vector2i(240, 160), 0xFF000000).duplicate()


func test_the_orbs_light_fills_the_screen_then_fades_and_steadies_the_camera() -> void:
	var scenes: Gen3SceneSpecials = _scenes(RomRegistry.EMERALD)
	scenes.events.var_set(Gen3ScriptServices.VAR_RESULT, 1)
	scenes.run("DoOrbEffect")
	assert_true(scenes.waits)
	var field: Image = _black()
	scenes.draw(field)
	assert_eq(field.get_pixel(0, 0), field.get_pixel(239, 159), "It starts as a point.")
	assert_between(_ends(scenes, 400), 150, 170)
	var lit: Image = _black()
	scenes.draw(lit)
	assert_gt(lit.get_pixel(1, 1).b, 0.5, "The blue orb.")
	for frame: int in 8:
		scenes.step()
	assert_ne(scenes.avatar.objects.camera.pan, Vector2i.ZERO)
	scenes.run("FadeOutOrbEffect")
	assert_eq(scenes.avatar.objects.camera.pan, Vector2i.ZERO)
	assert_gt(_ends(scenes, 400), 100)
	var dark: Image = _black()
	scenes.draw(dark)
	assert_eq(dark.get_pixel(1, 1), Color.BLACK)


func test_the_drought_breaks_in_a_white_flash_that_dies_down() -> void:
	var scenes: Gen3SceneSpecials = _scenes(RomRegistry.RUBY)
	scenes.run("StartDroughtWeatherBlend")
	assert_true(scenes.waits)
	var seen: Array[float] = []
	for frame: int in 160:
		assert_true(scenes.step().is_empty())
		var field: Image = _black()
		scenes.draw(field)
		seen.append(field.get_pixel(120, 80).r)
	assert_eq(seen.find(1.0), 5, "White in six frames.")
	assert_between(seen[85], 0.4, 0.6)
	assert_lt(seen[159], 0.1)
	assert_eq(_ends(scenes, 20), 7)


func test_a_script_goes_on_beside_the_light_until_it_waits_for_it() -> void:
	var screen: Gen3FieldScreen = Gen3FieldFixture.stand(RomRegistry.EMERALD)
	screen.data._world_scripts["instructions"] = {"1": {"command": "special", "operands": [ORB_LIGHT], "offset": 1, "next_offset": 4},
		"4": {"command": "delay", "operands": [150], "offset": 4, "next_offset": 7}, "7": {"command": "setvar", "operands": [0x8009, 1], "offset": 7, "next_offset": 12},
		"12": {"command": "waitstate", "operands": [], "offset": 12, "next_offset": 13}, "13": {"command": "setvar", "operands": [0x8009, 2], "offset": 13, "next_offset": 18},
		"18": {"command": "end", "operands": [], "offset": 18, "next_offset": 19}}
	screen.host.start(1)
	var reached: Array[int] = [0, 0, 0]
	for frame: int in 400:
		screen.frame()
		reached[screen.host.objects.events.var_get(0x8009)] += 1
	assert_between(reached[0], 145, 155, "The delay runs while the light spreads.")
	assert_between(reached[1], 5, 20, "Then the script waits for the light to fill the screen.")
	assert_gt(reached[2], 200)


func test_fading_a_light_that_is_not_lit_does_not_hold_the_script() -> void:
	var scenes: Gen3SceneSpecials = _scenes(RomRegistry.RUBY)
	scenes.run("FadeOutOrbEffect")
	assert_false(scenes.waits)


func test_mirage_tower_leaves_the_map_and_comes_apart_pixel_by_pixel() -> void:
	var scenes: Gen3SceneSpecials = _scenes(RomRegistry.EMERALD, {"mirage_tower": _filled(48 * 96 / 2 + 32, 0x11)})
	scenes.run("StartMirageTowerShake")
	assert_true({"kind": "redraw_map"} in scenes.requests)
	assert_eq(_ends(scenes, 100), -1, "It shakes until the script lets it fall.")
	var tower: Image = scenes.scenery()[0]
	assert_eq(tower.get_size(), Vector2i(48, 96))
	assert_gt(tower.get_pixel(0, 95).a, 0.0)
	scenes.run("StartMirageTowerDisintegration")
	for frame: int in 100:
		scenes.step()
	assert_eq(tower.get_pixel(0, 95).a, 0.0, "The foot goes first.")
	assert_gt(tower.get_pixel(0, 0).a, 0.0)
	assert_gt(_ends(scenes, 400), 0)
	assert_eq(scenes.scenery(), [])


func test_the_fossil_lands_and_sinks_before_the_script_goes_on() -> void:
	var scenes: Gen3SceneSpecials = _scenes(RomRegistry.EMERALD, {"mirage_fossil": _filled(128, 0x11)})
	scenes.run("StartMirageTowerFossilFallAndSink")
	assert_eq(_ends(scenes, 600), Gen3SceneSpecials.FOSSIL_GROUND + 16 + 16 * 16 / 2 - 1)


func test_bills_teleporter_and_its_cable_leave_the_map_at_rest_without_holding_the_script() -> void:
	var scenes: Gen3SceneSpecials = _scenes(RomRegistry.FIRERED)
	var grid: Gen3MapGrid = scenes.avatar.objects.camera.grid
	var at := Vector2i(10, 13)
	scenes.avatar.object().current = at
	scenes.events.var_set(Gen3ScriptHost.VAR_0X8004, 1)
	scenes.run("AnimateTeleporterHousing")
	assert_false(scenes.waits)
	scenes.step()
	assert_eq(grid.block_at(at.x - 1, at.y - 5) & 0x3FF, 0x2B5)
	for frame: int in 13 * 16:
		scenes.step()
	assert_eq([grid.block_at(at.x - 1, at.y - 5) & 0x3FF, grid.block_at(at.x - 1, at.y - 3) & 0x3FF], [0x28A, 0x296])
	scenes.run("AnimateTeleporterCable")
	for frame: int in 20:
		scenes.step()
	for cell: int in 4:
		assert_eq(grid.block_at(at.x + 4 - cell, at.y - 5) & 0x3FF, 0x285)


func test_the_leagues_lights_turn_while_lit_and_stop_on_their_last_row() -> void:
	var rows := PackedByteArray()
	for row: int in 12:
		rows.append_array(_filled(32, row + 1))
	var scenes: Gen3SceneSpecials = _scenes(RomRegistry.FIRERED, {"league_lights": rows})
	var palette: Gen3Palette = scenes.avatar.objects.sprites.palette
	palette.fade_active = false
	scenes.run("DoPokemonLeagueLightingEffect")
	for frame: int in 100:
		scenes.step()
	assert_eq(palette.unfaded_color(7 * 16 + 1), 0x0101)
	scenes.events.flag_set(FLAG_LIT)
	for frame: int in 40 + 12:
		scenes.step()
	assert_eq(palette.unfaded_color(7 * 16 + 1), 0x0303)
	scenes.events.flag_set(FLAG_LIT + 1)
	scenes.events.flag_set(FLAG_LIT + 2)
	scenes.run("DoPokemonLeagueLightingEffect")
	scenes.step()
	assert_eq(palette.unfaded_color(7 * 16 + 1), 0x0C0C)


func test_the_museum_shows_only_the_two_fossils_it_has() -> void:
	var scenes: Gen3SceneSpecials = _scenes(RomRegistry.FIRERED, {"kabutops_fossil": _filled(64 * 32, 0x11), "kabutops_fossil_palette": _filled(32, 0)})
	scenes.events.var_set(Gen3ScriptHost.VAR_0X8004, 25)
	assert_eq([scenes.run("OpenMuseumFossilPic"), scenes.requests.size()], [0, 0])
	scenes.events.var_set(Gen3ScriptHost.VAR_0X8004, 141)
	assert_eq(scenes.run("OpenMuseumFossilPic"), 1)
	assert_eq((scenes.requests[0]["image"] as Image).get_width(), 64)
	scenes.run("CloseMuseumFossilPic")
	assert_null(scenes.requests[0]["image"])


func test_a_link_without_a_cable_waits_for_b_and_says_it_failed() -> void:
	var specials: Gen3MapSpecials = Gen3FieldFixture.stand(RomRegistry.EMERALD).host.map_specials
	specials.run("TryTradeLinkup")
	assert_true(specials.waits)
	specials.pressed = 1 # A
	var asked: Array = range(60).map(func(_frame: int) -> int: return specials.step().size())
	assert_eq(asked.max(), 0)
	specials.pressed = 2 # B
	assert_eq(specials.step(), [{"kind": "script_enable"}] as Array[Dictionary])
	assert_eq(specials.events.var_get(Gen3ScriptServices.VAR_RESULT), Gen3MapSpecials.LINKUP_FAILED)


func test_the_link_results_stay_up_until_the_script_takes_them_down() -> void:
	var screen: Gen3FieldScreen = Gen3FieldFixture.stand(RomRegistry.EMERALD)
	for name: String in ["ShowLinkBattleRecords", "RemoveRecordsWindow"]:
		screen.host.map_specials.run(name)
		assert_true(screen.windows.command(screen.host.map_specials.requests[0]))
		assert_eq(screen.windows._board.is_empty(), name != "ShowLinkBattleRecords")
		assert_false(screen.host.map_specials.waits)


func test_the_powder_and_the_rankings_outlast_the_message_that_closes_under_them() -> void:
	var screen: Gen3FieldScreen = Gen3FieldFixture.stand(RomRegistry.FIRERED)
	var specials: Gen3MapSpecials = screen.host.map_specials
	specials.run("DisplayBerryPowderVendorMenu")
	screen.windows.command(specials.requests[0])
	specials.run("ShowBerryCrushRankings")
	screen.windows.command(specials.requests[0])
	screen.windows.hide_text()
	assert_eq(screen.windows._counters, ["powder_window", "crush_board"] as Array[String])
	specials.pressed = 1 # The A that read the sign, then nothing, then another.
	assert_eq(specials.step(), [] as Array[Dictionary])
	specials.pressed = 0
	assert_eq(specials.step(), [] as Array[Dictionary])
	specials.pressed = 1
	assert_eq(specials.step(), [{"kind": "crush_board", "shown": false}, {"kind": "script_enable"}] as Array[Dictionary])
	screen.windows.command(specials.requests[0])
	specials.run("RemoveBerryPowderVendorMenu")
	screen.windows.command(specials.requests[0])
	assert_eq(screen.windows._counters, [] as Array[String])


func test_the_wireless_games_records_are_empty_and_close_on_a_button() -> void:
	for id: StringName in [RomRegistry.FIRERED, RomRegistry.EMERALD]:
		for row: Array in [["ShowPokemonJumpRecords", "jump_board"], ["ShowDodrioBerryPickingRecords", "dodrio_board"]]:
			var screen: Gen3FieldScreen = Gen3FieldFixture.stand(id)
			var specials: Gen3MapSpecials = screen.host.map_specials
			specials.run(row[0])
			assert_true(specials.waits)
			assert_true(screen.windows.command(specials.requests[0]))
			assert_eq(screen.windows._counters, [row[1]] as Array[String])
			specials.pressed = 0
			specials.step()
			specials.pressed = 1
			assert_eq(specials.step()[0], {"kind": row[1], "shown": false})


func _aboard(state: int, steps: int) -> Gen3FieldScreen: # Beside a porthole on 0:0, once the picture is lit at sea.
	var screen: Gen3FieldScreen = Gen3FieldFixture.stand(RomRegistry.EMERALD)
	var data: Gen3FieldFixture = screen.data
	for route: int in [47, 48, 49]:
		data._world_headers["0:%d" % route] = data._world_headers["0:1"]
	data._world_scripts["instructions"] = {"1": {"command": "special", "operands": [LOOK_OUT], "offset": 1, "next_offset": 4},
		"4": {"command": "end", "operands": [], "offset": 4, "next_offset": 5}}
	var events: Gen3EventData = screen.host.objects.events
	events.var_set(Gen3Porthole.VAR_STATE, state)
	events.var_set(screen.host.input.flags["cruise_steps"], steps)
	for frame: int in 60:
		screen.frame()
	screen.host.start(1)
	for frame: int in 400:
		screen.frame()
		if screen.scene.is_valid():
			break
	return screen


func _ashore(screen: Gen3FieldScreen, pressed: Array[int] = []) -> bool: # Whether the player gets back to where they looked from.
	screen.frame(pressed, pressed)
	for frame: int in 400:
		screen.frame()
		if not screen.scene.is_valid() and not screen.host.objects.events.controls_locked:
			break
	var camera: Gen3FieldCamera = screen.host.objects.camera
	return camera.number == 0 and screen.host.avatar.object().current - Vector2i.ONE * Gen3MapGrid.MAP_OFFSET == Vector2i(3, 3)


func test_the_ship_sails_past_the_porthole_until_a_is_pressed() -> void:
	var screen: Gen3FieldScreen = _aboard(Gen3Porthole.DEPART_SLATEPORT, 61)
	var events: Gen3EventData = screen.host.objects.events
	assert_eq(screen.host.objects.camera.number, 48, "The route it is on by now.")
	assert_true(events.flag_get(Gen3MapPopup.HIDE_FLAG))
	for frame: int in 100:
		screen.frame()
	assert_gt(events.var_get(screen.host.input.flags["cruise_steps"]), 65, "Looking takes the ship along.")
	assert_true(_ashore(screen, [PokeButton.A] as Array[int]))
	assert_false(events.flag_get(Gen3MapPopup.HIDE_FLAG))
	assert_eq(events.var_get(Gen3Porthole.VAR_STATE), Gen3Porthole.DEPART_SLATEPORT)


func test_the_view_ends_where_the_currents_do() -> void:
	var screen: Gen3FieldScreen = _aboard(Gen3Porthole.HALFWAY_SLATEPORT, Gen3FieldInput.SS_TIDAL_MAX_STEPS - 2)
	assert_true(_ashore(screen))
	assert_eq(screen.host.objects.events.var_get(Gen3Porthole.VAR_STATE), 10)


func _beside_mew() -> Gen3FieldScreen: # Mew hides in the long grass north of the player.
	var screen: Gen3FieldScreen = Gen3FieldFixture.stand(RomRegistry.EMERALD)
	var data: Gen3FieldFixture = screen.data
	data._world_tilesets.merge({"sprite_images": {"1": {"bytes": _filled(128, 0x11)}}, "object_palettes": {"9": {"bytes": _filled(32, 0)}}})
	data._world_scripts["sprite_images"] = {"5": [[1, 128]]}
	data._world_scripts["grass_templates"] = {str(Gen3SceneSpecials.LONG_GRASS): {"width": 16, "height": 16, "images": 5, "anims": [[0x30000, 0xFFFF]], "palette_tag": 0x1005, "palette_offset": 9}}
	var mew: Gen3ObjectEvents.ObjectEvent = screen.host.objects.objects[3]
	mew.active = true
	mew.local_id = Gen3SceneSpecials.MEW
	mew.map_group = screen.host.objects.camera.group
	mew.map_number = screen.host.objects.camera.number
	mew.current = screen.host.avatar.object().current + Vector2i.UP
	mew.invisible = true
	mew.subpriority = 90
	return screen


func test_mew_rises_out_of_the_grass_that_hid_it() -> void:
	for facing: int in [Gen3MapGrid.Connection.NORTH, Gen3MapGrid.Connection.SOUTH]:
		var screen: Gen3FieldScreen = _beside_mew()
		var mew: Gen3ObjectEvents.ObjectEvent = screen.host.objects.objects[3]
		var scenes: Gen3SceneSpecials = screen.host.scene_specials
		scenes.events.var_set(Gen3ScriptHost.VAR_FACING, facing)
		scenes.run("SetMewAboveGrass")
		assert_eq([mew.invisible, mew.fixed_priority], [false, true])
		assert_eq(mew.subpriority, 90 if facing == Gen3MapGrid.Connection.NORTH else 1, "only from below does the player stay in front")
		assert_true(screen.host.objects.field_effect_active(Gen3SceneSpecials.LONG_GRASS))
		scenes.run("DestroyMewEmergingGrassSprite")
		assert_false(screen.host.objects.field_effect_active(Gen3SceneSpecials.LONG_GRASS))


func test_mew_is_still_there_after_a_battle_it_did_not_lose() -> void:
	var screen: Gen3FieldScreen = _beside_mew()
	screen.host.scene_specials.events.var_set(Gen3ScriptHost.VAR_0X8004, 1)
	screen.host.scene_specials.run("SetMewAboveGrass")
	assert_eq([screen.host.objects.objects[3].invisible, screen.host.objects.objects[3].subpriority], [false, 1])
	assert_false(screen.host.objects.field_effect_active(Gen3SceneSpecials.LONG_GRASS))
