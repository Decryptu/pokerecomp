extends GutTest


func _saved(screen: Gen3FieldScreen) -> Dictionary: # As the slot's file holds it.
	return JSON.parse_string(JSON.stringify(Gen3SaveState.capture(screen)))


func _played() -> Gen3FieldScreen:
	var screen: Gen3FieldScreen = Gen3FieldFixture.stand(RomRegistry.EMERALD)
	var events: Gen3EventData = screen.host.objects.events
	events.bag = Gen3Bag.new(screen.data, events)
	events.bag.money = 1234
	events.bag.add(Gen3MenuFixture.POTION, 3)
	events.party.assign([Gen3MenuFixture.mon("PAL", {"personality": 0xFFFFFFFF})])
	events.player_name = "MAY"
	events.trainer_id = 0x12345678
	events.flag_set(0x820)
	events.var_set(0x4050, 7)
	events.set_caught(25)
	events.options["text_speed"] = 2
	return screen


func test_a_game_comes_back_from_its_file_as_it_was_left() -> void:
	var screen: Gen3FieldScreen = _played()
	screen.host.objects.camera.grid.set_metatile_id(10, 9, 0x123)
	screen.host.warps.escape = Gen3Warp.record(0, 1, -1, 4, 4)
	var row: Dictionary = _saved(screen)
	assert_true(Gen3SaveState.validate(row, screen.data)["ok"])
	var back: Gen3FieldScreen = Gen3SaveState.restore(screen.data, row)
	assert_not_null(back)
	if back == null:
		return
	var events: Gen3EventData = back.host.objects.events
	assert_eq([events.bag.money, events.bag.has(Gen3MenuFixture.POTION, 3), events.player_name, events.trainer_id], [1234, true, "MAY", 0x12345678])
	assert_eq([events.party[0]["nickname"], events.party[0]["personality"], typeof(events.party[0]["hp"])], ["PAL", 0xFFFFFFFF, TYPE_INT])
	assert_eq(events.saved_party, events.party, "A Frontier room reads the party the save kept.")
	assert_eq([events.flag_get(0x820), events.var_get(0x4050), events.dex_caught.has(25), events.options["text_speed"]], [true, 7, true, 2])
	assert_eq(back.host.avatar.object().current, screen.host.avatar.object().current)
	assert_eq(back.host.objects.camera.grid.block_at(10, 9) & 0x3FF, 0x123, "The view is saved as the player left it.")
	assert_eq(int(back.host.warps.escape["number"]), 1)
	assert_ne(events.random.value, Gen3SaveState.restore(screen.data, row).host.objects.events.random.value, "A reload does not play the same game again.")


func test_a_continue_opens_again_the_doors_the_map_opens_as_it_loads() -> void:
	var screen: Gen3FieldScreen = _played()
	var rom := RomFile.from_bytes(PackedByteArray([0, 0xA2, 2, 0, 1, 0, 0x55, 1, 0, 0, 2]), RomRegistry.EMERALD)
	for at: int in [1, 10]:
		screen.data._world_scripts["instructions"][str(at)] = Gen3Script.instruction(rom, at)
	screen.data._world_headers["0:0"]["map_scripts"] = [{"type": Gen3FieldScreen.MAP_SCRIPT_ON_LOAD, "script_offset": 1}]
	var back: Gen3FieldScreen = Gen3SaveState.restore(screen.data, _saved(screen))
	assert_eq(back.host.objects.camera.grid.block_at(9, 8) & 0x3FF, 0x155)


func test_the_credits_send_the_next_continue_home_once() -> void:
	var screen: Gen3FieldScreen = _played()
	screen.host.objects.events.continue_warp = Gen3Warp.record(0, 1, -1, 5, 5)
	var back: Gen3FieldScreen = Gen3SaveState.restore(screen.data, _saved(screen))
	assert_eq(back.host.objects.camera.number, 1)
	assert_eq(back.host.objects.events.continue_warp, {})


func test_a_row_that_cannot_be_trusted_is_named_and_not_opened() -> void:
	var screen: Gen3FieldScreen = _played()
	var row: Dictionary = _saved(screen)
	for change: Array in [["field", "map", [9, 9]], ["field", "map", []], ["events", "party", "none"], ["events", "party", [1, 2, 3, 4, 5, 6, 7]], ["events", "party", [3]]]:
		var bad: Dictionary = row.duplicate(true)
		bad[change[0]][change[1]] = change[2]
		var answer: Dictionary = Gen3SaveState.validate(bad, screen.data)
		assert_false(answer["ok"], str(change))
		assert_ne(answer["message"], "")
	assert_false(Gen3SaveState.validate({}, screen.data)["ok"])
	row["field"].erase("player")
	assert_null(Gen3SaveState.restore(screen.data, row))


func test_the_launcher_reads_a_saves_heading_from_its_slot() -> void:
	var screen: Gen3FieldScreen = _played()
	screen.host.objects.events.play_time["hours"] = 12
	var slot := Gen2SaveData.new()
	Gen3SaveState.store_in(slot, Gen3SaveState.capture(screen))
	assert_eq([slot.player_name, slot.player_id, slot.game_time.hours], ["MAY", 0x5678, 12])
