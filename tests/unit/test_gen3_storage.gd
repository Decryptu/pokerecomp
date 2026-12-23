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
	storage.put(4, 29, _mon(6))
	var loaded := Gen3Storage.new()
	loaded.from_row(JSON.parse_string(JSON.stringify(storage.to_row())))
	assert_eq(loaded.to_row(), storage.to_row())
	assert_typeof(loaded.at(4, 29)["species"], TYPE_INT)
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
