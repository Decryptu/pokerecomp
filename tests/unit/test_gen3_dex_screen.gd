extends GutTest

const NAMES: Array[String] = ["ABRA", "BALTOY", "CORPHISH", "DUSKULL"]

var _data: GameData
var _events: Gen3EventData


func _words(values: Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(values.size() * 2)
	for index: int in values.size():
		out.encode_u16(index * 2, values[index])
	return out


func before_each() -> void: # Four species whose regional numbers run backwards, by weight 3, 1, 4, 2 from the lightest.
	_data = GameData.new()
	_data.id = RomRegistry.EMERALD
	var rows: Array = []
	for index: int in NAMES.size():
		rows.append({"number": index + 1, "hoenn_number": 4 - index if index < 3 else 300, "name": NAMES[index], "types": [index, 11], "body_color": index % 2, "dex": {}})
	_data._species = rows
	_data._gen3_assets[&"dex"] = Gen3Assets.from_runs({"order_name": _words([1, 2, 3, 4]), "order_weight": _words([3, 1, 4, 2]), "order_height": _words([4, 3, 2, 1])})
	_events = Gen3EventData.new(RomRegistry.EMERALD)


func test_numbered_list_runs_to_the_last_seen() -> void:
	_events.set_seen(2)
	var dex := Gen3Dex.new(_data, _events)
	assert_eq(dex.entries(false), [3, 2] as Array[int], "regional order, up to the last seen")
	assert_eq(dex.entries(true), [2] as Array[int], "the national list also starts at the first seen")
	assert_eq([dex.number(2, false), dex.number(2, true)], [3, 2])


func test_orders_hold_what_each_may_show() -> void:
	var dex := Gen3Dex.new(_data, _events)
	for national: int in [1, 2, 3, 4]:
		_events.set_seen(national)
	for national: int in [1, 3, 4]:
		_events.set_caught(national)
	assert_eq(dex.entries(true, Gen3Dex.Order.ALPHABETICAL), [1, 2, 3, 4] as Array[int])
	assert_eq(dex.entries(true, Gen3Dex.Order.LIGHTEST), [3, 1, 4] as Array[int], "only the caught are weighed")
	assert_eq(dex.entries(true, Gen3Dex.Order.HEAVIEST), [4, 1, 3] as Array[int])
	assert_eq(dex.entries(false, Gen3Dex.Order.LIGHTEST), [3, 1] as Array[int], "the fourth is no regional species")


func test_catching_also_sees_and_counts_by_region() -> void:
	_events.set_caught(4)
	_events.set_seen(1)
	assert_eq([_events.seen_count(), _events.caught_count()], [2, 1])
	assert_eq([_events.seen_count(Gen3Dex.regional(_data)), _events.caught_count(Gen3Dex.regional(_data))], [1, 0])


func test_a_species_of_many_looks_keeps_the_one_it_was_first_met_in() -> void:
	_events.set_seen(201, 7)
	_events.set_seen(201, 9)
	_events.set_seen(1, 9)
	assert_eq([_events.dex_look(201), _events.dex_look(1)], [7, 0])
	_events.set_caught(201, 11)
	assert_eq(_events.dex_look(201), 11, "until one is caught")


func test_search_narrows_by_letter_color_and_type() -> void:
	var dex := Gen3Dex.new(_data, _events)
	for national: int in [1, 2, 3]:
		_events.set_seen(national)
	_events.set_caught(3)
	var numerical := Gen3Dex.Order.NUMERICAL
	assert_eq(dex.search(true, numerical, 0, -1, []), [1, 2, 3] as Array[int])
	assert_eq(dex.search(true, numerical, 1, -1, []), [] as Array[int])
	assert_eq(dex.search(true, numerical, -1, 1, []), [2] as Array[int])
	assert_eq(dex.search(true, numerical, -1, -1, [11]), [3] as Array[int], "types are known once caught")
	assert_eq(dex.search(true, numerical, -1, -1, [11, 0]), [] as Array[int])


func test_measures_round_like_the_cartridge() -> void:
	assert_eq(Gen3Dex.feet_and_inches(5), Vector2i(1, 8))
	assert_eq(Gen3Dex.feet_and_inches(3), Vector2i(1, 0))
	assert_eq(Gen3Dex.pounds(50).strip_edges(), "11.0")


func test_glow_edges_hide_the_corners_they_run_into() -> void:
	assert_eq(Gen3DexArea.glow_tile(Gen3DexArea.FULL, &"emerald"), 16)
	assert_eq(Gen3DexArea.glow_tile(2 | 0x10, &"emerald"), 2)
	assert_eq(Gen3DexArea.glow_tile(0x80, &"emerald"), 24)
	assert_eq([Gen3DexArea.glow_tile(5 | 0x10, &"ruby"), Gen3DexArea.glow_tile(5 | 0x10, &"emerald")], [44, 45])


func _kanto() -> Gen3Dex: # The same species in FireRed, numbered 11 to 14 inside its cartridge.
	_data = GameData.new()
	_data.id = RomRegistry.FIRERED
	_data.generation = RomRegistry.GEN3
	var rows: Array = []
	for index: int in NAMES.size():
		rows.append({"number": index + 1, "index": index + 11, "name": NAMES[index], "types": [0, 0], "dex": {}})
	_data._species = rows
	_data._gen3_assets[&"dex"] = Gen3Assets.from_runs({"order_type": _words([13, 11, 14, 12]), "habitat_0": _words([2, 11, 12, 0, 0, 1, 13, 0, 0, 0, 2, 14, 11, 0, 0])})
	_events = Gen3EventData.new(RomRegistry.FIRERED)
	return Gen3Dex.new(_data, _events)


func test_type_order_translates_the_cartridge_species() -> void:
	var dex: Gen3Dex = _kanto()
	for national: int in [1, 3, 4]:
		_events.set_caught(national)
	assert_eq(dex.entries(true, Gen3Dex.Order.TYPE), [3, 1, 4] as Array[int])


func test_fire_red_numbers_start_at_one_unseen() -> void:
	var dex: Gen3Dex = _kanto()
	_events.set_seen(3)
	assert_eq(dex.entries(true), [1, 2, 3] as Array[int])


func test_habitat_pages_close_up_over_the_unseen() -> void:
	var dex: Gen3Dex = _kanto()
	assert_eq(Gen3DexHabitats.open_pages(dex, 0), [] as Array[Array])
	_events.set_seen(2)
	_events.set_seen(4)
	assert_eq(Gen3DexHabitats.open_pages(dex, 0), [[2], [4]] as Array[Array], "the page of the third species alone is locked")


func test_zoom_grows_from_the_label_and_stays_on_the_page() -> void:
	assert_eq(Gen3DexHabitats.zoomed(Vector2i(11, 3), 0)[0].size, Vector2i(6, 3))
	for label: Vector2i in [Vector2i(0, 12), Vector2i(22, 11), Vector2i(11, 3)]:
		assert_eq(Gen3DexHabitats.zoomed(label, Gen3DexHabitats.ZOOM_FULL), [Gen3DexData.FULL_CELLS, Gen3DexData.FULL_DIVIDER])


func test_row_list_steps_past_headers_and_scrolls_from_its_middle() -> void:
	var list := Gen3RowList.new(12, 9, Vector2i(0, 1), [0, 3] as Array[int])
	assert_true(list.move(1))
	assert_true(list.move(1))
	assert_eq(list.at(), 4, "over the header")
	for step: int in 2:
		list.move(1)
	assert_eq(list.place(), Vector2i(1, 5), "the list moves under the middle row")
	for step: int in 9:
		list.move(1)
	assert_eq([list.at(), list.below()], [11, false])
	assert_false(list.move(1))
	for step: int in 20:
		list.move(-1)
	assert_eq(list.place(), Vector2i(0, 1), "never on the header at the top")


func test_row_list_seeks_a_row_to_its_middle() -> void:
	var list := Gen3RowList.new(20, 9)
	list.seek(10)
	assert_eq(list.place(), Vector2i(6, 4))
	list.seek(19)
	assert_eq(list.place(), Vector2i(11, 8))
