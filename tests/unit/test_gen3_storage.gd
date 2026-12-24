extends GutTest


func _mon(species: int) -> Dictionary:
	return {"species": species, "nickname": "MON%d" % species, "hp": 1, "status": Gen3Mon.POISON, "stats": [30, 10, 10, 10, 10, 10], "moves": [], "pp": []}


func test_reset_boxes_match_the_cartridge() -> void:
	var storage := Gen3Storage.new()
	assert_eq([storage.names[0], storage.names[13]], ["BOX1", "BOX14"])
	assert_eq(storage.wallpapers.slice(0, 6), [0, 1, 2, 3, 0, 1])
	assert_false(storage.is_full())


func test_add_starts_at_the_current_box_and_wraps() -> void:
	var storage := Gen3Storage.new()
	storage.current = 13
	storage.add(_mon(1))
	assert_eq(storage.add(_mon(2)), {"box": 13, "slot": 1})
	for slot: int in range(2, Gen3Storage.SLOTS):
		storage.add(_mon(3))
	assert_eq(storage.add(_mon(4)), {"box": 0, "slot": 0}, "past the last box comes the first")
	storage.take(13, 0)
	assert_eq(storage.add(_mon(5)), {"box": 13, "slot": 0}, "the first gap is filled")


func test_a_stored_mon_is_healed_and_a_full_pc_refuses() -> void:
	var storage := Gen3Storage.new()
	storage.add(_mon(1))
	assert_eq([storage.at(0, 0)["hp"], storage.at(0, 0)["status"]], [30, 0])
	for box: int in Gen3Storage.BOXES:
		for slot: int in Gen3Storage.SLOTS:
			storage.put(box, slot, _mon(1))
	assert_true(storage.is_full())
	assert_eq(storage.add(_mon(2)), {})


func test_move_swaps_two_places() -> void:
	var storage := Gen3Storage.new()
	storage.put(2, 5, _mon(7))
	storage.move(Vector2i(2, 5), Vector2i(3, 0))
	assert_eq(storage.at(2, 5), {})
	assert_eq(storage.at(3, 0)["species"], 7)
	assert_eq([storage.count(2), storage.count(3)], [0, 1])


func test_the_box_survives_json() -> void:
	var storage := Gen3Storage.new()
	storage.current = 4
	storage.names[4] = "FIRE"
	storage.wallpapers[4] = 15
	storage.wallpapers[5] = Gen3Storage.FRIENDS
	storage.put(4, 29, _mon(6))
	var loaded := Gen3Storage.new()
	loaded.from_row(JSON.parse_string(JSON.stringify(storage.to_row())))
	assert_eq(loaded.to_row(), storage.to_row())
	assert_typeof(loaded.at(4, 29)["species"], TYPE_INT)
	loaded.from_row({"wallpapers": [99, -1]})
	assert_eq(loaded.wallpapers.slice(0, 2), [Gen3Storage.FRIENDS, 0] as Array[int], "none the PC does not have")
	loaded.from_row({})
	assert_eq(loaded.at(4, 29), {}, "an empty save clears the boxes")


func test_the_overflow_message_shows_once_a_box() -> void:
	var events := Gen3EventData.new(RomRegistry.EMERALD)
	events.storage = Gen3Storage.new()
	for slot: int in Gen3Storage.SLOTS:
		Gen3Storage.send(null, events, _mon(1))
	assert_false(Gen3Storage.box_was_full(events))
	Gen3Storage.send(null, events, _mon(2))
	assert_true(Gen3Storage.box_was_full(events))
	assert_false(Gen3Storage.box_was_full(events), "said once")


func _knower(moves: Array) -> Dictionary:
	return _mon(4).merged({"moves": moves, "egg": false, "item": 0}, true)


func test_the_last_surfer_comes_back() -> void:
	var storage := Gen3Storage.new()
	var surfer: Dictionary = _knower([Gen3StorageRules.SURF])
	storage.put(0, 0, surfer)
	var party: Array[Dictionary] = [_knower([]), _knower([])]
	assert_false(Gen3StorageRules.can_release(surfer, &"firered", {}, party, storage, []))
	storage.put(3, 9, _knower([Gen3StorageRules.SURF]))
	assert_true(Gen3StorageRules.can_release(surfer, &"firered", {}, party, storage, []))


func test_emerald_keeps_three_usable_and_the_league_moves() -> void:
	var storage := Gen3Storage.new()
	var strong: Dictionary = _knower([Gen3StorageRules.STRENGTH])
	storage.put(0, 0, strong)
	var party: Array[Dictionary] = [_knower([])]
	assert_false(Gen3StorageRules.can_release(strong, &"emerald", {}, party, storage, [0, 1]), "only two are left")
	party.append(_knower([]))
	assert_true(Gen3StorageRules.can_release(strong, &"emerald", {}, party, storage, [0, 1]))
	assert_false(Gen3StorageRules.can_release(strong, &"emerald", {}, party, storage, [16.0, 10.0]), "Strength is needed on the League's first floor")


func test_the_last_fighter_stays_in_the_party() -> void:
	var fainted: Dictionary = _knower([]).merged({"hp": 0}, true)
	var egg: Dictionary = _knower([]).merged({"egg": true}, true)
	var party: Array[Dictionary] = [_knower([]), fainted, egg]
	assert_false(Gen3StorageRules.others_can_fight(party, 0))
	assert_true(Gen3StorageRules.others_can_fight(party, 1))


func _glide(cursor: Gen3StorageCursor) -> Array:
	while cursor.step():
		pass
	return [cursor.area, cursor.slot]


func test_the_hand_goes_round_the_box() -> void:
	var cursor := Gen3StorageCursor.new()
	cursor.jump(Gen3StorageCursor.Area.BOX, 0)
	assert_true(cursor.input([PokeButton.LEFT], [], false))
	assert_eq(_glide(cursor), [Gen3StorageCursor.Area.BOX, 5], "left of the first column is the last")
	cursor.input([PokeButton.UP], [], false)
	assert_eq(_glide(cursor), [Gen3StorageCursor.Area.TITLE, 0])
	cursor.input([PokeButton.UP], [], false)
	assert_eq(_glide(cursor), [Gen3StorageCursor.Area.BUTTONS, 0])
	assert_true(cursor.flipped)
	cursor.input([PokeButton.UP], [], false)
	assert_eq(_glide(cursor), [Gen3StorageCursor.Area.BOX, 24])
	assert_false(cursor.flipped)


class Answered extends Gen3Screen: # A page that ends at once with what it was given.
	func _init(answer: Dictionary) -> void:
		finish(answer)


func test_a_box_takes_the_name_typed_for_it_and_keeps_its_own_without_one() -> void:
	var data: Gen3MenuFixture = Gen3MenuFixture.cartridge(RomRegistry.EMERALD)
	var blank := PackedByteArray()
	blank.resize(0x20)
	data.sections[&"storage"] = Gen3Assets.from_runs({"scroll_palette": blank, "window_palette": blank})
	var names: Array = ["", "WALDA"]
	var opened: Array = []
	var page := Gen3StorageScreen.new(data, Gen3MenuFixture.events_for(data), {"open_screen": func(name: StringName, options: Dictionary) -> Gen3Screen:
		opened.append([name, options["kind"]])
		return Answered.new({"name": names[opened.size() - 1]})})
	for name: String in ["BOX1", "WALDA"]:
		page._rename()
		Gen3MenuFixture.settle(page, 80)
		assert_eq(page.storage.names[0], name)
	assert_eq(opened, [[&"naming", "box"], [&"naming", "box"]])
