extends GutTest

const NONE: Array[int] = []


func _warp(engine: StringName, mode: String, behavior: int = 0) -> Dictionary: # Plays a warp of [param mode] through to its end.
	var screen: Gen3FieldScreen = Gen3FieldFixture.stand(engine)
	for frame: int in 60:
		screen.frame(NONE, NONE)
	var player: Gen3ObjectEvents.ObjectEvent = screen.host.avatar.object()
	screen.host.warps.destination = Gen3Warp.record(0, 1, -1, 5, 5)
	var out: Dictionary = {"sounds": [], "up": 0, "hidden": 0, "arrived": false}
	screen.host.warp_pending = true
	screen.host.objects.events.controls_locked = true
	var begun: Array = []
	screen.warp.begin({"kind": "warp", "mode": mode, "behavior": behavior}, begun)
	for frame: int in 600:
		for row: Dictionary in begun + Array(screen.frame(NONE, NONE)):
			if row["kind"] == "sound":
				(out["sounds"] as Array).append(row["name"])
			elif row["kind"] == "map_loaded":
				out["arrived"] = true
				player = screen.host.avatar.object()
		out["up"] = mini(out["up"], player.jump_y)
		out["hidden"] += int(player.invisible)
		begun = []
		if screen.warp.task == Gen3FieldWarp.Task.NONE and frame > 4:
			break
	out["free"] = not screen.host.objects.events.controls_locked and not screen.host.avatar.prevent_step
	out["rest"] = [player.x2, player.jump_y, player.invisible, player.fixed_priority, screen.host.objects.camera.pan]
	return out


func _assert_over(out: Dictionary, sounds: Array, what: String) -> void:
	assert_true(out["arrived"], what + " loads its map")
	assert_true(out["free"], what + " gives the player back")
	assert_eq(out["rest"], [0, 0, false, false, Vector2i.ZERO], what + " leaves nothing behind")
	assert_eq(out["sounds"], sounds, what)


func test_a_fall_drops_the_player_from_over_the_screen() -> void:
	for engine: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var out: Dictionary = _warp(engine, "fall")
		_assert_over(out, ["fall", "m_strength"], "%s's fall" % engine)
		assert_lt(int(out["up"]), -64)


func test_lavaridge_gym_blows_the_player_up_and_swallows_them() -> void:
	var up: Dictionary = _warp(RomRegistry.EMERALD, "lavaridge_b1f")
	_assert_over(up, ["m_explosion", "m_dig"], "the geyser")
	assert_lt(int(up["up"]), -64)
	var down: Dictionary = _warp(RomRegistry.EMERALD, "lavaridge_1f")
	_assert_over(down, ["lavaridge_fall_warp", "lavaridge_fall_warp", "lavaridge_fall_warp", "lavaridge_fall_warp", "fall", "m_strength"], "the sand")
	assert_gt(int(down["hidden"]), 0)


func test_an_escalator_carries_the_player_off_and_on() -> void:
	for behavior: int in [Gen3WarpScene.MB_UP_ESCALATOR, Gen3WarpScene.MB_DOWN_ESCALATOR]:
		var out: Dictionary = _warp(RomRegistry.FIRERED, "escalator", behavior)
		_assert_over(out, ["escalator"], "an escalator")
		assert_lt(int(out["up"]), 0)


func test_firereds_stairs_are_climbed_at_both_ends() -> void:
	for behavior: int in Gen3WarpScene.STAIRS:
		var out: Dictionary = _warp(RomRegistry.FIRERED, "stairs", behavior)
		_assert_over(out, ["exit"], "the stairs %x" % behavior)
		assert_eq(int(out["up"]) < 0, Gen3WarpScene.STAIRS[behavior].y < 0)
	var screen: Gen3FieldScreen = Gen3FieldFixture.stand(RomRegistry.FIRERED)
	var player: Gen3ObjectEvents.ObjectEvent = screen.host.avatar.object()
	var scene := Gen3WarpScene.new(screen)
	assert_false(scene.arrive("warp", 0))
	assert_true(scene.arrive("warp", 0x6C))
	scene.step([])
	assert_eq([player.x2, player.jump_y], [8, -5])
	for frame: int in 17:
		scene.step([])
	assert_eq([player.x2, player.jump_y], [0, 0])


func test_a_teleport_spins_by_engine() -> void:
	_assert_over(_warp(RomRegistry.RUBY, "teleport"), ["warp_in", "warp_out"], "Ruby's pad")
	assert_eq(_warp(RomRegistry.RUBY, "teleport")["up"], 0)
	var emerald: Dictionary = _warp(RomRegistry.EMERALD, "teleport")
	_assert_over(emerald, ["warp_in", "warp_out"], "Emerald's pad")
	assert_lt(int(emerald["up"]), -32)
	_assert_over(_warp(RomRegistry.FIRERED, "teleport"), ["warp_in", "warp_out"], "FireRed's pad")


func test_an_escalator_turns_its_steps_a_section_a_frame() -> void:
	var screen: Gen3FieldScreen = Gen3FieldFixture.stand(RomRegistry.EMERALD)
	var player: Gen3ObjectEvents.ObjectEvent = screen.host.avatar.object()
	var grid: Gen3MapGrid = screen.host.objects.camera.grid
	var at: Vector2i = player.current - Vector2i.ONE
	var scene := Gen3WarpScene.new(screen)
	scene.leave({"mode": "escalator", "behavior": Gen3WarpScene.MB_DOWN_ESCALATOR})
	var seen: Array = []
	grid.set_metatile_id(at.x, at.y, Gen3WarpScene.HOENN_ESCALATOR[0][0])
	for frame: int in 24:
		scene.step([])
		if grid.metatile_id_at(at.x, at.y) not in seen:
			seen.append(grid.metatile_id_at(at.x, at.y))
	assert_eq(seen, [0x282, 0x280, 0x284])


class Previews extends Gen3FieldFixture:
	func gen3_assets(_section: StringName) -> Gen3Assets: # Section 5 is a cave with a picture and 6 a forest.
		var rows := PackedByteArray()
		rows.resize(32)
		rows[0] = 5
		rows[16] = 6
		rows[17] = Gen3MapTransition.FOREST
		return Gen3Assets.from_runs({"previews": rows})


func test_only_another_sections_picture_is_shown_on_the_way_in() -> void:
	var data := Previews.new()
	for row: Array in [[1, 5, Gen3MapTransition.CAVE], [5, 5, Gen3MapTransition.NEITHER], [1, 6, Gen3MapTransition.FOREST], [1, 7, Gen3MapTransition.NEITHER]]:
		assert_eq(Gen3MapTransition.pictured(data, {"region_map_section": row[0]}, {"region_map_section": row[1]}), row[2], str(row))


func test_a_cave_is_crossed_into_and_out_of_but_not_within() -> void:
	var screen: Gen3FieldScreen = Gen3FieldFixture.stand(RomRegistry.EMERALD)
	screen.host.warps.destination = Gen3Warp.record(0, 1, -1, 5, 5)
	for row: Array in [[1, 4, {"enter": true}], [4, 1, {"enter": false}], [4, 4, {}], [1, 8, {}]]:
		screen.host.objects.camera.header = {"map_type": row[0], "region_map_section": 0}
		screen.data._world_headers["0:1"]["map_type"] = row[1]
		screen.data._world_headers["0:1"]["region_map_section"] = 0
		assert_eq(Gen3MapTransition.between(screen), row[2], str(row))
