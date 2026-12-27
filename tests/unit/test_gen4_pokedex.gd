extends Gen4BattleTest

const Order := Gen4PokedexOrder.Order
const FAMILIES: Array[StringName] = [&"diamond", &"platinum", &"heartgold"]
const REGION: Array[int] = [7, 3, 201, 422, 5] # What the region lists, out of [constant LAST] species.
const LAST: int = 430
const LONGEST: int = 200
const FEMALE_ONLY: int = 254
const HEAVY: Array[int] = [422, 5, 3]
const MAPS: Dictionary[StringName, Array] = {&"diamond": SINNOH_MAPS, &"platinum": SINNOH_MAPS, &"heartgold": [0, 5, 6, 7, 8, 9, 10, 11, 16, 20, 21, 22, 57, 59, 60, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 80, 81, 82, 84, 86, 88, 89, 91, 95, 96, 97, 98, 99, 100, 101, 103]} # Members with a map in.
const SINNOH_MAPS: Array[int] = [37, 38, 39, 40, 41, 42, 50, 57, 59, 60, 62, 63]


class Shelf: # Lists of species, fonts of thin letters and pictures of one colour; every species but the third can be told apart.
	extends Cartridge

	func _init(name: StringName) -> void:
		id = name
		directory = "pokedex of %s" % name # Fonts are kept by it.
		var letters := PackedByteArray()
		letters.resize(4096)
		letters.fill(1)
		for word: Array in [[0, 16], [4, 16], [8, 0]]:
			letters.encode_u32(word[0], word[1])
		var digits := PackedByteArray() # Seventeen clear tiles.
		digits.resize(0x30 + 32 * 17)
		digits.encode_u32(0x28, 32 * 17)
		var lists: Array[PackedByteArray] = []
		lists.resize(102)
		lists[Gen4PokedexOrder.NATIONAL] = _list(range(1, LAST + 1))
		lists[Gen4PokedexOrder.REGIONAL] = _list(REGION)
		lists[Gen4PokedexOrder.REGIONAL + Order.HEAVIEST] = _list(HEAVY)
		lists[Gen4PokedexOrder.FIRST_NAMES] = _list([3, 7])
		lists[Gen4PokedexOrder.FIRST_TYPE] = _list([3, 5])
		lists[Gen4HeartGoldPokedexOrder.LETTER_LISTS + 1] = _list([5, 7])
		lists[Gen4HeartGoldPokedexOrder.TYPE_LISTS + 2] = _list([3, 5])
		for number: int in [Gen4HeartGoldPokedexOrder.HEIGHTS, Gen4HeartGoldPokedexOrder.WEIGHTS]: # As high and as heavy as its number.
			lists[number] = PackedInt32Array(range(LAST + 1)).to_byte_array()
		var numbers: Array = range(LAST + 1).map(func(species: int) -> int: return REGION.find(species) + 1)
		var map := PackedByteArray() # Of nothing, 64 tiles by 32.
		map.resize(0x24 + 64 * 32 * 2)
		map.encode_u16(0x18, 512)
		map.encode_u16(0x1A, 256)
		map.encode_u32(0x20, 64 * 32 * 2)
		var graphics: Array[PackedByteArray] = []
		graphics.resize(130)
		for index: int in MAPS[name]:
			graphics[index] = map
		members = {
			&"font": [letters, letters, letters, letters, letters, digits] as Array[PackedByteArray], &"zukan_data": lists, &"pokezukan": [_list(numbers)],
			&"zukan": graphics, &"zukan_gra": graphics, &"zukan_enc": _places(),
			Gen4HeartGoldPokedexOrder.RANGES: [_list(range(153 * 2).map(func(index: int) -> int: return index / 2)), PackedByteArray([0, 0, 0, 1, 0, 2, 0, 5])] as Array[PackedByteArray],
			&"table/dex_fields": [_list([60, 0, 414])], &"table/dex_caves": [_list([106, 120])],
			&"table/dex_alphabet": [PackedInt32Array([0, 10, 106, 60]).to_byte_array()],
		}

	static func _places() -> Array[PackedByteArray]: # Species 7 lives in Johto's first field by day, and at any time there and in its cave; in Kanto beside Route 2.
		var out: Array[PackedByteArray] = []
		out.resize(8 * Gen4HeartGoldPokedexPlaces.SPECIES + 2)
		out.fill(PackedInt32Array([0]).to_byte_array())
		out[Gen4HeartGoldPokedexPlaces.Member.CAVES] = PackedByteArray([10, 5, 0, 0, 30, 5, 0, 0])
		var fields := PackedByteArray()
		fields.resize(3 * Gen4HeartGoldPokedexPlaces.FIELD_SIZE)
		for word: Array in [[0, 3], [1, 4], [2, 2], [3, 1], [72, 30], [73, 6], [74, 1], [75, 1]]:
			fields[word[0]] = word[1]
		out[Gen4HeartGoldPokedexPlaces.Member.FIELDS] = fields
		for list: Array in [[4, [0, 0]], [7, [0, 2, 0]], [6, [0, 0]]]:
			out[Gen4HeartGoldPokedexPlaces.Member.FIRST_LIST + int(list[0]) * Gen4HeartGoldPokedexPlaces.SPECIES + 7] = PackedInt32Array(list[1]).to_byte_array()
		return out

	func world_map_header(_group: int, map: int) -> Dictionary:
		return {"name": "MAP%d" % map}

	func gen4_text(_bank: int) -> PackedStringArray:
		return gen4_names(&"")

	static func _list(numbers: Array) -> PackedByteArray:
		var out := PackedByteArray()
		out.resize(numbers.size() * 2)
		for index: int in numbers.size():
			out.encode_u16(index * 2, numbers[index])
		return out

	func species(number: int) -> Dictionary:
		return super(number).merged({"gender_ratio": {3: 255, 5: FEMALE_ONLY}.get(number, 127)}, true)


func _mon(species: int, more: Dictionary = {}) -> Dictionary:
	return {"species": species, "form": 0, "personality": 0xFF, "ot_id": 1, "language": Gen4PokedexRecords.ENGLISH}.merged(more, true)


func _state(data: GameData, seen: Array, owned: Array = []) -> Gen4State:
	var out := Gen4State.new(data.id)
	for species: int in seen:
		Gen4PokedexRecords.meet(data, out, _mon(species))
	for species: int in owned:
		Gen4PokedexRecords.own(data, out, _mon(species))
	return out


func _wait(page: Gen4Page, steps: int = 60) -> void:
	for step: int in steps:
		page.advance(Gen4Pad.new().step([], []))


func _press(page: Gen4Page, buttons: Array) -> void:
	for button: int in buttons:
		page.advance(Gen4Pad.new().step([button], [button]))
		_wait(page)


func test_the_first_and_the_last_gender_met_are_kept() -> void:
	var data := Shelf.new(&"platinum")
	var state: Gen4State = _state(data, [])
	Gen4PokedexRecords.meet(data, state, _mon(7, {"personality": 0}))
	assert_eq(Gen4PokedexRecords.gender(data, state, 7), Gen4Mon.GENDER_FEMALE)
	assert_eq(Gen4PokedexRecords.gender(data, state, 7, true), Gen4PokedexRecords.NONE)
	Gen4PokedexRecords.meet(data, state, _mon(7))
	assert_eq(Gen4PokedexRecords.gender(data, state, 7), Gen4Mon.GENDER_FEMALE)
	assert_eq(Gen4PokedexRecords.gender(data, state, 7, true), Gen4Mon.GENDER_MALE)
	Gen4PokedexRecords.meet(data, state, _mon(3))
	assert_eq(Gen4PokedexRecords.gender(data, state, 3), Gen4Mon.GENDERLESS)


func test_forms_are_kept_in_the_order_they_were_met() -> void:
	for id: StringName in FAMILIES:
		var data := Shelf.new(id)
		var state: Gen4State = _state(data, [])
		for form: int in [4, 1, 4, 0]:
			Gen4PokedexRecords.meet(data, state, _mon(Gen4PokedexRecords.UNOWN, {"form": form}))
		assert_eq(Gen4PokedexRecords.forms(id, state, Gen4PokedexRecords.UNOWN), [4, 1, 0] as Array[int])
		assert_eq((state.extra["dex"] as Dictionary).get("letters", []), [] if id == &"heartgold" else [4, 1, 0])
		assert_eq(Gen4PokedexRecords.forms(id, state, 7), [0] as Array[int])
		assert_eq(Gen4PokedexRecords.has_forms(id, 479), id != &"diamond")
		assert_eq(Gen4PokedexRecords.has_forms(id, 172), id == &"heartgold")


func test_johto_counts_three_kinds_of_pichu() -> void:
	var data := Shelf.new(&"heartgold")
	var state: Gen4State = _state(data, [])
	for how: Dictionary in [{"form": 1}, {"personality": 0xFF}, {"personality": 0}]:
		Gen4PokedexRecords.meet(data, state, _mon(Gen4PokedexRecords.PICHU, how))
	assert_eq(Gen4PokedexRecords.forms(data.id, state, Gen4PokedexRecords.PICHU), [2, 0, 1] as Array[int])
	assert_eq(Gen4PokedexRecords.first_form(data.id, state, Gen4PokedexRecords.PICHU), 1, "The Spiky-eared one's picture.")
	var looks: Array = Gen4HeartGoldPokedexForms.known(data, state, Gen4PokedexRecords.PICHU).map(func(look: Dictionary) -> Array: return [look["form"], look["gender"], look["line"]])
	assert_eq(looks, [[1, Gen4Mon.GENDER_FEMALE, 166], [0, Gen4Mon.GENDER_MALE, 114], [0, Gen4Mon.GENDER_FEMALE, 115]])


func test_johto_keeps_the_letters_that_were_caught() -> void:
	var data := Shelf.new(&"heartgold")
	var state: Gen4State = _state(data, [])
	Gen4PokedexRecords.own(data, state, _mon(Gen4PokedexRecords.UNOWN, {"form": 9}))
	assert_eq(state.extra["dex"]["letters"], [9])


func test_owning_one_counts_it_met_and_an_egg_does_not() -> void:
	var data := Shelf.new(&"heartgold")
	var state: Gen4State = _state(data, [])
	Gen4PokedexRecords.own(data, state, _mon(7, {"egg": true}))
	assert_false(state.dex_seen.has(7))
	Gen4PokedexRecords.own(data, state, _mon(7))
	assert_true(state.dex_seen.has(7))
	assert_true(state.dex_caught.has(7))
	assert_false(Gen4PokedexRecords.has_language(state, 7, Gen4PokedexRecords.ENGLISH), "No entry in others before one comes from abroad.")
	Gen4PokedexRecords.own(data, state, _mon(7, {"language": 3}))
	assert_true(Gen4PokedexRecords.has_language(state, 7, 3))
	assert_false(Gen4PokedexRecords.has_language(state, 7, 5))


func test_the_list_ends_at_the_last_species_met() -> void:
	var data := Shelf.new(&"platinum")
	var order := Gen4PokedexOrder.new(data, _state(data, [3, 422, 9], [3]))
	assert_eq(order.species, [0, 3, 0, 422] as Array[int])
	assert_eq([order.seen, order.caught], [2, 1])
	assert_eq(order.current(), 3)
	assert_eq(order.next_met(1), 3)
	assert_eq(order.next_met(-1), -1)
	assert_eq(order.number_of(422), 4)
	order.national = true
	order.sort()
	order.stand_on(9)
	assert_eq(order.species.size(), 422)
	assert_eq([order.seen, order.current(), order.number_of(9)], [3, 9, 9])


func test_a_search_leaves_only_what_fits() -> void:
	var data := Shelf.new(&"platinum")
	var order := Gen4PokedexOrder.new(data, _state(data, REGION, [3, 5]))
	order.order = Order.HEAVIEST
	assert_true(order.sort(true))
	assert_eq(order.species, [5, 3] as Array[int], "The weight of what was only seen is not known.")
	order.clear_search()
	order.letters = 1
	assert_true(order.sort(true))
	assert_eq(order.species, [7, 3] as Array[int])
	order.types = [1, 0]
	assert_true(order.sort(true))
	assert_eq(order.species, [3] as Array[int])
	order.types = [2, 0]
	assert_false(order.sort(true))
	assert_eq(order.species, [3] as Array[int], "As it was when nothing is found.")
	order.clear_search()
	order.sort()
	assert_eq(order.species, REGION)


func test_diamond_has_its_words_elsewhere() -> void:
	for id: StringName in [&"diamond", &"platinum"]:
		var data := Shelf.new(id)
		var early: int = 0 if id == &"platinum" else 1
		assert_eq(Gen4PokedexText.say(data, Gen4PokedexText.Entry.SEARCH).get_slice(" ", 0), "7")
		assert_eq(Gen4PokedexText.say(data, Gen4PokedexText.Entry.REGISTERED).get_slice(" ", 0), str(Gen4PokedexText.Entry.REGISTERED - early))


func test_each_region_has_a_pokedex_of_its_own() -> void:
	for id: StringName in FAMILIES:
		var data := Shelf.new(id)
		var page: Gen4Page = Gen4PokedexPage.for_game(data, _state(data, REGION, REGION), {"species": 201})
		assert_eq(page is Gen4HeartGoldPokedexPage, id == &"heartgold")
		_wait(page)
		_press(page, [PokeButton.B])
		_wait(page, LONGEST)
		assert_true(page.finished)
		assert_eq(page.result, {"species": 201, "national": false})
		page.close()


func test_sinnoh_opens_a_species_and_goes_to_the_next_one_met() -> void:
	var data := Shelf.new(&"platinum")
	var page := Gen4PokedexPage.for_game(data, _state(data, [7, 201], [7])) as Gen4PokedexPage
	_wait(page)
	_press(page, [PokeButton.A])
	assert_not_null(page.view)
	_press(page, [PokeButton.DOWN])
	assert_eq(page.order.current(), 201)
	page.close()


func test_johtos_cover_slides_off_the_grid() -> void:
	var data := Shelf.new(&"heartgold")
	var state: Gen4State = _state(data, [])
	state.extra["dex"] = {"obtained": true, "national": true}
	for species: int in range(1, 41):
		Gen4PokedexRecords.meet(data, state, _mon(species))
	var page := Gen4PokedexPage.for_game(data, state, {"species": 14}) as Gen4HeartGoldPokedexPage
	assert_true(page.order.national, "which comes first once it is known")
	_wait(page)
	assert_true(page.grid.covered)
	_press(page, [PokeButton.A])
	assert_false(page.grid.covered)
	assert_eq(page.grid.cover_at(), Gen4Surface.SIZE.x)
	_press(page, [PokeButton.DOWN])
	assert_eq(page.order.current(), 19, "Down from the last row is the next page.")
	_press(page, [PokeButton.L, PokeButton.L])
	assert_eq(page.order.current(), 4)
	_press(page, [PokeButton.START])
	assert_true(page.grid.covered)
	assert_eq(page.grid.cover_at(), 0)
	_press(page, [PokeButton.LEFT, PokeButton.RIGHT])
	page.close()


func test_the_page_after_a_capture_waits_for_a_key() -> void:
	for id: StringName in FAMILIES:
		var data := Shelf.new(id)
		var below := Gen4Surface.new()
		var page: Gen4Page = Gen4PokedexCaughtPage.for_game(data, _state(data, [], [7]), {"mon": _mon(7)}, below)
		assert_eq(page is Gen4HeartGoldPokedexCaughtPage, id == &"heartgold")
		_wait(page, LONGEST)
		assert_false(page.finished)
		assert_eq(page.take_sounds().filter(func(row: Dictionary) -> bool: return row.get("kind", "") == "cry").size(), 1)
		_press(page, [PokeButton.A])
		assert_true(page.finished)
		page.close()
		assert_true(is_instance_valid(below), "The battle's own screen is left alone.")
		below.free()


func test_a_heavier_one_sinks_and_a_much_lighter_one_flies_off() -> void:
	for row: Array in [[0, 0, 0], [40, 1, 0], [-40, -1, 0], [120, -Gen4HeartGoldPokedexScales.TILT, 0], [-120, Gen4HeartGoldPokedexScales.TILT, 0], [-900, Gen4HeartGoldPokedexScales.TILT, 0], [9000, -Gen4HeartGoldPokedexScales.TILT, 1]]:
		var scales := Gen4HeartGoldPokedexScales.new(row[0])
		var heard: Array[int] = []
		for step: int in 200:
			heard.append(scales.step())
		assert_true(scales.settled())
		assert_eq(heard.filter(func(id: int) -> bool: return id != 0).size(), 1, "They land once.")
		if absi(row[1]) > 1:
			assert_eq(scales.angle, row[1])
		var player: Vector2i = scales.on(Gen4HeartGoldPokedexScales.Who.PLAYER) - scales.end_of(Gen4HeartGoldPokedexScales.Who.PLAYER)
		assert_eq(player.y < Gen4HeartGoldPokedexScales.STAND, row[2] == 1, "Only the lightest never comes back.")


func test_johtos_places_go_by_time_and_region() -> void:
	var data := Shelf.new(&"heartgold")
	var by_day := Gen4HeartGoldPokedexPlaces.new(data, 7, 1, false)
	assert_eq(by_day.rows.map(func(row: Dictionary) -> String: return row["name"]), ["MAP106", "MAP60"], "By the alphabet.")
	assert_eq(by_day.rows[1]["kinds"], Gen4HeartGoldPokedexPlaces.Kind.TIMED | Gen4HeartGoldPokedexPlaces.Kind.SPECIAL)
	assert_eq(by_day.rows[1]["marks"], [Vector3i(1, 96, 76)] as Array[Vector3i])
	assert_eq(by_day.rows[0]["marks"], [Vector3i(0, 148, 84), Vector3i(0, 148, 76)] as Array[Vector3i])
	assert_eq(Gen4HeartGoldPokedexPlaces.new(data, 7, 0, false).rows[1]["kinds"], Gen4HeartGoldPokedexPlaces.Kind.SPECIAL)
	var kanto := Gen4HeartGoldPokedexPlaces.new(data, 7, 1, true)
	assert_eq(kanto.rows.size(), 1)
	assert_eq(kanto.rows[0]["name"], "MAP10", "Both sides of its gate are Route 2.")
	assert_eq(Gen4HeartGoldPokedexPlaces.new(data, 3, 1, false).rows, [] as Array[Dictionary])


func test_johtos_details_lead_around_and_back_to_the_grid() -> void:
	var data := Shelf.new(&"heartgold")
	var page := Gen4PokedexPage.for_game(data, _state(data, REGION, [7]), {"species": 7}) as Gen4HeartGoldPokedexPage
	_wait(page)
	_press(page, [PokeButton.A, PokeButton.A])
	assert_eq(page.details.tab, Gen4HeartGoldPokedexDetails.Tab.AREA)
	_press(page, [PokeButton.A, PokeButton.DOWN, PokeButton.RIGHT])
	assert_eq(page.details.tab, Gen4HeartGoldPokedexDetails.Tab.SIZE)
	_press(page, [PokeButton.A, PokeButton.RIGHT, PokeButton.RIGHT])
	assert_eq(page.details.tab, Gen4HeartGoldPokedexDetails.Tab.BACK)
	_press(page, [PokeButton.A])
	assert_null(page.details)
	assert_false(page.grid.covered)
	page.order.stand_on(3)
	_press(page, [PokeButton.A, PokeButton.RIGHT])
	assert_eq(page.details.tab, Gen4HeartGoldPokedexDetails.Tab.FORMS, "The size of one never caught is not known.")
	_press(page, [PokeButton.LEFT, PokeButton.B])
	assert_null(page.details)
	page.close()


func test_johto_compares_two_looks_that_are_not_the_same() -> void:
	assert_eq(Gen4HeartGoldPokedexCompare.next_of(0, 1, 1, 3), 2)
	assert_eq(Gen4HeartGoldPokedexCompare.next_of(0, 2, -1, 3), 1)
	var data := Shelf.new(&"heartgold")
	var state: Gen4State = _state(data, REGION)
	for form: int in [2, 5]:
		Gen4PokedexRecords.meet(data, state, _mon(201, {"form": form}))
	var looks: Array[Dictionary] = Gen4HeartGoldPokedexForms.known(data, state, 201)
	assert_eq(looks.map(func(look: Dictionary) -> int: return look["form"]), [0, 2, 5])
	assert_eq(Gen4HeartGoldPokedexForms.known(data, state, 351).size(), 4)
	var page := Gen4PokedexPage.for_game(data, state, {"species": 201}) as Gen4HeartGoldPokedexPage
	_wait(page)
	_press(page, [PokeButton.A, PokeButton.A, PokeButton.RIGHT, PokeButton.DOWN, PokeButton.A, PokeButton.X, PokeButton.RIGHT, PokeButton.DOWN])
	assert_eq(page.details.tab, Gen4HeartGoldPokedexDetails.Tab.FORMS)
	_press(page, [PokeButton.B, PokeButton.B])
	assert_null(page.details)
	page.close()


func test_sinnohs_pages_follow_one_another() -> void:
	for id: StringName in [&"diamond", &"platinum"]:
		var data := Shelf.new(id)
		var state: Gen4State = _state(data, REGION, REGION)
		state.extra["dex"]["forms"] = true
		var page := Gen4PokedexPage.for_game(data, state, {"species": 7}) as Gen4PokedexPage
		_wait(page)
		_press(page, [PokeButton.A, PokeButton.RIGHT, PokeButton.RIGHT, PokeButton.RIGHT, PokeButton.RIGHT])
		assert_not_null(page.view)
		assert_eq(page.order.current(), 7)
		page.close()


func test_the_first_key_after_the_pen_acts_on_diamond_alone() -> void:
	var pad := Gen4Pad.new()
	assert_eq(Gen4PokedexTabs.keys_after(pad.step([], [], Vector2i.ZERO), 2, &"diamond"), 0)
	pad.step([PokeButton.RIGHT], [PokeButton.RIGHT])
	assert_eq([&"diamond", &"platinum"].map(func(game: StringName) -> int: return Gen4PokedexTabs.keys_after(pad, 0, game)), [2, 1])


func test_an_area_has_an_edge_all_around() -> void:
	var cells := PackedByteArray()
	cells.resize(Gen4PokedexPlaces.ACROSS * Gen4PokedexPlaces.ACROSS)
	cells[Gen4PokedexPlaces.ACROSS * 5 + 5] = Gen4PokedexPlaces.FULL
	var out: PackedByteArray = Gen4PokedexPlaces.smoothed(cells)
	assert_eq(Array(out).filter(func(cell: int) -> bool: return cell != 0).size(), 9)
	assert_eq(out[Gen4PokedexPlaces.ACROSS * 5 + 5], Gen4PokedexPlaces.FULL)


func test_the_time_of_an_area_follows_the_clock() -> void:
	assert_eq([5, 12, 18, 23].map(func(hour: int) -> int: return Gen4PokedexArea.time_at(hour)), [Gen4PokedexPlaces.Part.MORNING, Gen4PokedexPlaces.Part.DAY, Gen4PokedexPlaces.Part.DAY, Gen4PokedexPlaces.Part.NIGHT])


func test_the_dial_of_a_cry_stops_on_both_sides() -> void:
	assert_eq(Gen4PokedexCry.dialled(30, 4), Gen4PokedexCry.DIAL_STOP)
	assert_eq(Gen4PokedexCry.dialled(0, -4), Gen4PokedexCry.DIAL_ROUND - 4)
	assert_eq(Gen4PokedexCry.dialled(Gen4PokedexCry.DIAL_ROUND - 30, -4), Gen4PokedexCry.DIAL_ROUND - Gen4PokedexCry.DIAL_STOP)


func test_silence_does_not_move_the_meter() -> void:
	var samples := PackedByteArray()
	assert_eq(Gen4PokedexMeter.swings(samples, 50), PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0]))
	for at: int in 200:
		samples.append(255 if at / 8 % 2 == 0 else 0)
	var out: PackedInt32Array = Gen4PokedexMeter.swings(samples, 200)
	assert_gt(Array(out).max(), 0)


func test_johtos_search_puts_a_blank_before_what_it_finds() -> void:
	var data := Shelf.new(&"heartgold")
	var order := Gen4HeartGoldPokedexOrder.new(data, _state(data, REGION, [3, 5]))
	order.stand_on(5)
	order.wanted[Gen4HeartGoldPokedexOrder.Asked.LETTER] = 1
	assert_true(order.search())
	assert_eq(order.species, [0, 7, 5] as Array[int])
	assert_eq([order.seen, order.at, order.filtered], [2, 0, true])
	order.close()
	assert_eq([order.species.size(), order.current(), order.filtered], [REGION.size(), 5, false], "Where one was before.")
	order.wanted[Gen4HeartGoldPokedexOrder.Asked.TYPE_2] = 2
	assert_true(order.search())
	assert_eq(order.species, [0, 5] as Array[int])
	order.close()
	order.wanted[Gen4HeartGoldPokedexOrder.Asked.TYPE_1] = 4
	assert_false(order.search())
	assert_eq([order.species.size(), order.filtered], [REGION.size(), false])


func test_johto_searches_between_two_sizes_and_by_area() -> void:
	var data := Shelf.new(&"heartgold")
	var state: Gen4State = _state(data, REGION, [3, 5])
	var order := Gen4HeartGoldPokedexOrder.new(data, state)
	order.wanted[Gen4HeartGoldPokedexOrder.Asked.HEAVIEST] = 4
	assert_true(order.search())
	assert_eq(order.species, [0, 3] as Array[int], "The weight of what was only seen is not known.")
	for row: Array in [[0, false, [0, 7, 3]], [1, true, [0, 5]], [2, true, [0, 7]], [2, false, [0, 5]]]:
		order.wanted = Gen4HeartGoldPokedexOrder.ANYTHING.duplicate()
		order.wanted[Gen4HeartGoldPokedexOrder.Asked.AREA] = row[0]
		(state.extra["dex"] as Dictionary)["national"] = row[1]
		assert_true(order.search())
		assert_eq(order.species, Array(row[2], TYPE_INT, &"", null))


func test_the_searchs_cursor_comes_back_the_way_it_went() -> void:
	var pad := Gen4Pad.new()
	var menu := Gen4HeartGoldPokedexCursor.new(Gen4HeartGoldPokedexSearch.BOXES, Gen4HeartGoldPokedexSearch.NEIGHBOURS)
	menu.at = Gen4HeartGoldPokedexSearch.Item.TYPE
	for row: Array in [[PokeButton.RIGHT, 6], [PokeButton.LEFT, 2], [PokeButton.DOWN, 3], [PokeButton.DOWN, 4], [PokeButton.DOWN, 5], [PokeButton.DOWN, 8], [PokeButton.LEFT, 7], [PokeButton.UP, 5], [PokeButton.DOWN, 7]]:
		assert_eq(menu.step(pad.step([row[0]] as Array[int], [row[0]] as Array[int])), Gen4HeartGoldPokedexCursor.NOTHING)
		assert_eq(menu.at, row[1])
	var boxes: Array[Rect2i] = []
	boxes.resize(18)
	var types: Gen4HeartGoldPokedexCursor = Gen4HeartGoldPokedexCursor.grid(boxes, Array(range(18), TYPE_INT, &"", null), 4)
	types.off = [2]
	types.at = 1
	for row: Array in [[PokeButton.RIGHT, 3], [PokeButton.UP, 19], [PokeButton.UP, 15], [PokeButton.LEFT, 14], [PokeButton.DOWN, 19], [PokeButton.LEFT, 18], [PokeButton.DOWN, 0], [PokeButton.LEFT, 3], [PokeButton.RIGHT, 0], [PokeButton.RIGHT, 1], [PokeButton.UP, 18], [PokeButton.UP, 17]]:
		types.step(pad.step([row[0]] as Array[int], [row[0]] as Array[int]))
		assert_eq(types.at, row[1])


func test_two_types_at_most_are_searched_for() -> void:
	var wanted: Array[int] = Gen4HeartGoldPokedexOrder.ANYTHING.duplicate()
	for row: Array in [[3, true, 3, 17], [3, false, 3, 17], [5, true, 3, 5], [5, false, 3, 5], [9, true, 5, 9], [17, true, 5, 17], [17, true, 17, 17]]:
		assert_eq(Gen4HeartGoldPokedexChoice.choose_type(wanted, row[0]), row[1])
		assert_eq([wanted[Gen4HeartGoldPokedexOrder.Asked.TYPE_1], wanted[Gen4HeartGoldPokedexOrder.Asked.TYPE_2]], [row[2], row[3]])


func test_a_plate_shows_feet_and_pounds() -> void:
	assert_eq(Gen4HeartGoldPokedexRange.digits(false, Vector2i(10, 0)), [-1, 3, 0, 3] as Array[int])
	assert_eq(Gen4HeartGoldPokedexRange.digits(false, Vector2i(999, 0)), [9, 9, 0, 0] as Array[int])
	assert_eq(Gen4HeartGoldPokedexRange.digits(true, Vector2i(0, 0)), [-1, -1, -1, 0, 0] as Array[int])
	assert_eq(Gen4HeartGoldPokedexRange.digits(true, Vector2i(0, 1000)), [-1, 2, 2, 0, 5] as Array[int])
	assert_eq(Gen4HeartGoldPokedexRange.digits(true, Vector2i(0, 9999)), [9, 9, 9, 9, 0] as Array[int])


func test_johtos_search_is_led_through_and_left() -> void:
	var data := Shelf.new(&"heartgold")
	var page := Gen4HeartGoldPokedexPage.new(data, _state(data, REGION, [3, 5]))
	_wait(page)
	_press(page, [PokeButton.A, PokeButton.Y])
	assert_not_null(page.finder)
	for item: int in Gen4HeartGoldPokedexSearch.Item.RESET:
		page.finder.view.cursor.at = item
		_press(page, [PokeButton.A])
		assert_eq(page.finder.view.from_item, item)
		assert_true(page.finder.view is Gen4HeartGoldPokedexRange if item in [3, 4] else page.finder.view is Gen4HeartGoldPokedexChoice)
		_press(page, [PokeButton.B])
		assert_eq((page.finder.view as Gen4HeartGoldPokedexSearch).cursor.at, item)
	assert_eq(page.order.wanted, Gen4HeartGoldPokedexOrder.ANYTHING)
	_press(page, [PokeButton.START])
	page.finder.view.board.bar.playing = false
	_wait(page)
	assert_null(page.finder)
	assert_true(page.order.filtered)
	_press(page, [PokeButton.RIGHT, PokeButton.RIGHT])
	assert_eq(page.order.current(), 3)
	_press(page, [PokeButton.B])
	assert_eq([page.order.filtered, page.order.current(), page.grid.covered], [false, 3, false], "The cover comes and goes, and the species stays.")


func test_johtos_rulers_do_not_pass_one_another() -> void:
	var data := Shelf.new(&"heartgold")
	var page := Gen4HeartGoldPokedexPage.new(data, _state(data, REGION))
	var ruler := Gen4HeartGoldPokedexRange.new(page, false)
	page.lower.clear()
	page.upper.clear()
	ruler.open()
	var pad := Gen4Pad.new()
	var asked: Array[int] = page.order.wanted
	var pen := Vector2i(152, 60)
	ruler.step(pad.step([], [], pen))
	ruler.step(pad.step([], [], pen))
	ruler.step(pad.step([], []))
	assert_eq(asked[Gen4HeartGoldPokedexOrder.Asked.TALLEST], 100)
	pen = Vector2i(190, 130)
	ruler.step(pad.step([], [], pen))
	ruler.step(pad.step([], [], pen))
	assert_eq(asked[Gen4HeartGoldPokedexOrder.Asked.SHORTEST], 138)
	ruler.step(pad.step([], []))
	assert_eq(asked[Gen4HeartGoldPokedexOrder.Asked.SHORTEST], 0, "It goes back when it is let go past the other.")
