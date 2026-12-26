extends Gen4FieldTest

## How a Generation 4 game ends, without a cartridge: what the Champion's room asks for, the machinery of
## the credits, and how the records of victories are walked through.

const PAGE_ROWS: Array = [0, 3, 6, 2] ## From when and for how long, of two pages of names.


class Names extends Gen4HeartGoldCreditsPage: ## Only the turning of its pages.
	var seen: Array = []

	func _init(rows: PackedByteArray) -> void:
		_pages = rows

	func turn() -> void:
		_timer += 1
		_turn_pages()

	func _show_words(shown: bool) -> void:
		seen.append([_timer, "shown" if shown else "gone"])

	func _write_page() -> void:
		seen.append([_timer, "page", _page])


class Pictures extends Gen4HeartGoldCreationPage: ## Only its commands, without a picture.
	var seen: Array = []

	func _init(words: Array) -> void:
		_words = PackedInt32Array(words)

	func _step_scene() -> void:
		seen.append(_own if _blended[0] != 0 else -1)


func after_each() -> void: ## A closed page's nodes go at the end of the frame.
	await get_tree().process_frame


func _end(id: StringName, command: Array, won: Gen4State = null) -> Array: ## [param won] is the game as an earlier victory left it.
	var on: Gen4Field = field(cartridge(id, [[command, ["end"]]]))
	if won != null:
		on.state.set_flag(Gen4FieldFlags.CLEARED, true)
		on.state.extra["hall_of_fame"] = won.extra["hall_of_fame"]
	on.state.party = [Gen4BattleTest.fighter({"species": MATE, "hp": 9})] as Array[Dictionary]
	on.scripts.start(1, null)
	var rows: Array[Dictionary] = run(on)
	on.close()
	return [on.state, rows.filter(func(row: Dictionary) -> bool: return row["kind"] in ["screen", "title"])]


func _screens(rows: Array) -> Array:
	return rows.map(func(row: Dictionary) -> String: return row.get("screen", row["kind"]))


func _sequence(times: Array, mode: int) -> Gen4Cells:
	var out := Gen4Cells.new()
	out.sequences = [{"mode": mode, "loop": 0, "frames": times.map(func(time: int) -> Dictionary: return {"cell": 0, "time": time, "x": 0, "y": 0, "turn": 0, "scale_x": 1.0, "scale_y": 1.0})}]
	return out


func test_a_champion_is_shown_saved_and_credited_before_the_title() -> void:
	for row: Array in [[RomRegistry.DIAMOND, ["clear_game"]], [RomRegistry.PLATINUM, ["clear_game"]], [RomRegistry.HEARTGOLD, ["hall_of_fame_credits", 0]]]:
		var told: Array = _end(row[0], row[1])
		assert_eq(_screens(told[1]), ["hall_of_fame", "ending_save", "credits", "title"], row[0])
		assert_eq([told[1][2]["again"], told[1][2]["red"]], [false, false])
		var state: Gen4State = told[0]
		assert_true(state.flag(Gen4FieldFlags.CLEARED))
		assert_eq([state.extra["hall_of_fame"].size(), state.extra["hall_of_fame"][0]["number"], state.extra["hall_of_fame"][0]["team"].size()], [1, 1, 1])
		told = _end(row[0], row[1], state)
		assert_true(told[1][2]["again"], "the credits can be left from the second time on")
		assert_eq(state.extra["hall_of_fame"][-1]["number"], 2)


func test_reds_defeat_has_the_credits_alone() -> void:
	var told: Array = _end(RomRegistry.HEARTGOLD, ["hall_of_fame_credits", 1])
	assert_eq(_screens(told[1]), ["ending_save", "credits", "title"])
	assert_true(told[1][1]["red"])
	assert_false(told[0].extra.has("hall_of_fame"))


func test_the_save_of_the_ending_leads_home_on_a_cartridge_too() -> void:
	for row: Array in [[RomRegistry.PLATINUM, ["clear_game"], 415], [RomRegistry.HEARTGOLD, ["hall_of_fame_credits", 0], 64], [RomRegistry.HEARTGOLD, ["hall_of_fame_credits", 1], 64]]:
		var state: Gen4State = _end(row[0], row[1])[0]
		assert_true(state.flag(Gen4FieldFlags.CLUB), "CONTINUE goes to the special place")
		assert_eq(state.extra["field"]["places"].get("special", {}).get("map"), row[2])


func test_mods_hear_of_the_hall_of_fame() -> void:
	assert_eq(Gen4Mods.REQUESTS.get("hall_of_fame"), &"hall_of_fame_requested")
	assert_false(Gen4Mods.REQUESTS.has("credits"))


func test_names_go_up_and_are_done_with() -> void:
	var colours := PackedByteArray()
	colours.resize(Gen4Palette.ROW * 4)
	var lines := Gen4CreditsRoll.Lines.new(bytes_of([0, 100, 0, 1, 130, 1, 2, 400, 0]), ["a", "b", "Fin"], null, colours)
	assert_eq([lines.last, lines.end, Array(lines.places)], ["Fin", 400, [100, 130]])
	var roll := Gen4CreditsRoll.new(lines, 0, Rect2i(0, 20, 256, 100))
	assert_eq(roll.seen(), [Vector2i(0, 100)])
	for step: int in 97:
		roll.step()
	assert_eq(roll.seen(), [Vector2i(1, 33)], "the first has left the part it is let into")
	assert_false(roll.gone())
	for step: int in 400 + Gen4CreditsRoll.TALL + 2 - 97:
		roll.step()
	assert_true(roll.gone())
	roll.free()


func test_a_row_of_trees_begins_again_from_the_far_end() -> void:
	var row := Gen4CreditsTrees.Row.new(3, 6, 50)
	assert_eq(row.each, Gen4CreditsTrees.APART / 2)
	assert_eq([row.step(), row.step(), row.step(), row.step()], [0, 1, -1, 2])
	assert_eq(row.places[1], row.start - Gen4CreditsTrees.APART * 2)


func test_lights_take_turns_with_colours() -> void:
	var file := PackedByteArray()
	file.resize(Gen4Palette.ROW * 4 * 4)
	for row: int in 4:
		file[row * Gen4Palette.ROW * 4] = 10 * row
	var palette := Gen4Palette.new()
	var light := Gen4DiamondCreditsNight.Twinkle.new(palette, 2, [3, 1], 2)
	var seen: Array = []
	for step: int in 6:
		light.step(file)
		seen.append(roundi(palette.colour(2 * Gen4Palette.ROW).r8))
	assert_eq(seen.slice(1), [30, 30, 10, 10, 30])


func test_a_shape_bobs_to_the_left_and_leaves() -> void:
	var shape := Gen4DiamondCreditsShapes.Shape.new()
	shape.round_sprite = autofree(Gen4Sprite.new())
	shape.mon = autofree(Gen4Sprite.new())
	var random := Gen3Random.new()
	random.value = Gen4DiamondCreditsShapes.SEED
	shape.set_out(random)
	assert_eq(shape.mon.position.x, float(Gen4DiamondCreditsShapes.RIGHT))
	var ticks: int = 0
	while shape.shown and ticks < 2000:
		shape.tick()
		ticks += 1
	assert_between(ticks, 460, 921, "between a tenth more than eight tenths of a dot and under four tenths a frame")
	assert_eq(shape.mon.position, shape.round_sprite.position)


func test_johtos_pages_of_names_turn_by_their_table() -> void:
	var rows: PackedByteArray = bytes_of(PAGE_ROWS)
	rows.resize(Gen4HeartGoldCreditsPage.PAGES * Gen4HeartGoldCreditsPage.PAGE_ROW)
	var page := Names.new(rows)
	for step: int in 12:
		page.turn()
	assert_eq(page.seen.slice(0, 4), [[3, "gone"], [4, "page", 1], [6, "shown"], [9, "gone"]])
	page.close()


func test_a_sequence_passes_the_pictures_that_have_no_time() -> void:
	var sprite: Gen4Sprite = autofree(Gen4Sprite.new())
	sprite.cells = _sequence([2, 0, 2, 0], Gen4Sprite.FORWARD)
	sprite.speed = Gen4Sprite.SPEED
	sprite.play(0, true)
	sprite.step()
	assert_eq([sprite.frame, sprite.finished()], [2, false])
	sprite.step()
	assert_true(sprite.finished())
	sprite.cells = _sequence([0, 0], Gen4Sprite.FORWARD_LOOP)
	sprite.play(0, true)
	sprite.step()
	assert_false(sprite.finished(), "it comes back from a loop of nothing else")


func test_the_records_cursor_stays_after_a_touch() -> void:
	var grid := Gen4HeartGoldHallOfFameRecordsGrid.new()
	var pad := Gen4Pad.new()
	assert_eq(grid.step(pad.step([], [], Vector2i(200, 100))), 5, "inside its circle")
	pad.step([])
	assert_eq(grid.step(pad.step([], [], Vector2i(169, 97))), Gen4HeartGoldStorageGrid.NOTHING, "in the corner between four")
	var down: Array[int] = [PokeButton.DOWN]
	var up: Array[int] = [PokeButton.UP]
	var seen: Array = []
	for press: Array[int] in [down, up, up, up]:
		pad.step([])
		grid.step(pad.step(press, press))
		seen.append(grid.at)
	assert_eq(seen, [Gen4HeartGoldHallOfFameRecordsGrid.RETURN, 5, 2, 2])


func test_the_lakes_three_circle_and_go_where_they_are_called() -> void:
	var ball := Gen4SpearPillarSky.Ball.new()
	ball.round_by = 360 - Gen4SpearPillarSky.TURN
	ball.step()
	assert_eq(ball.at, Vector2(128, 72), "below the middle, and round from there")
	ball.way = Gen4SpearPillarSky.Way.COME
	var steps: int = 0
	while ball.near(Vector2(128, 40), 5.0, 8.0) and steps < 100:
		steps += 1
	assert_between(steps, 3, 20)
	assert_lt(ball.at.distance_to(Vector2(128, 40)), 8.0)


func test_scripts_that_ask_whether_the_pillar_is_out_go_on() -> void:
	for part: int in [0, 1, 4, 6]:
		var on: Gen4Field = field(cartridge(RomRegistry.PLATINUM, [[["start_spear_pillar_sequence", part, 0x4000], ["end"]]]))
		on.run_script(1)
		for frame: int in 4:
			on.step(Gen4Pad.new())
			if on.asking:
				on.answer(1)
		assert_eq(on.state.variable(0x4000), int(part in Gen4ScriptProgress.PILLAR_OVER))
		on.close()


func test_a_picture_fades_into_the_next_by_the_scenes_commands() -> void:
	var page := Pictures.new([9, 0, 1, 15, 9, 1, 2, 0, 8, 0, 2, 0, 2, 10, 0, 4, 11, 19])
	var steps: int = 0
	while not page.finished and steps < 20:
		page.step(Gen4Pad.new())
		steps += 1
	assert_eq(page.seen, [-1, -1, -1, -1, 15, 12, 8, 4, 0, -1], "a wait has one step more, a blend one before and one at its end")
	page.close()


func test_a_prop_stands_in_its_place_before_its_map_is_shown() -> void:
	var block := Node3D.new()
	block.position = Vector3(512, 0, 0)
	var prop := Gen4MapViewProp.new()
	prop.node = MeshInstance3D.new()
	block.add_child(prop.node)
	prop.position = Vector3(520, 8, 4)
	prop.update()
	assert_eq(prop.node.position, Vector3(8, 8, 4))
	block.free()
