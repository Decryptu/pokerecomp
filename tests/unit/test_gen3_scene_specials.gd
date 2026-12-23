extends GutTest

const FLAG_LIT: int = 2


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
