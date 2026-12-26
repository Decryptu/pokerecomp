extends GutTest

const HEART: int = 1
const SMOKE: int = 17
const SPARK: int = 21


func _state() -> Gen4State:
	var out := Gen4State.new(RomRegistry.PLATINUM)
	for index: int in 3:
		out.party.append({"species": index + 1, "capsule": 0, "seals": []})
	return out


func _capsule(seals: Array) -> Array: # Of rows of a kind and its place.
	var out: Array = Gen4Seals.bare()
	for place: int in seals.size():
		for byte: int in Gen4Seals.SEAL:
			out[place * Gen4Seals.SEAL + byte] = seals[place][byte]
	return out


func test_those_on_capsules_count_against_what_the_case_holds() -> void:
	var state: Gen4State = _state()
	assert_true(Gen4Seals.give(state, HEART, 97))
	Gen4Seals.capsules(state)[4] = _capsule([[HEART, 190, 70], [SMOKE, 200, 80], [HEART, 170, 60]])
	assert_eq([Gen4Seals.in_case(state, HEART), Gen4Seals.owned(state, HEART), Gen4Seals.total(state)], [97, 99, 100])
	assert_false(Gen4Seals.give(state, HEART))
	assert_false(Gen4Seals.give(state, HEART, -98), "More than there are.")
	assert_true(Gen4Seals.give(state, HEART, -97))
	assert_eq(Gen4Seals.kinds(state), [HEART, SMOKE])


func test_diamond_lists_what_the_capsule_at_hand_has() -> void:
	var state: Gen4State = _state()
	Gen4Seals.give(state, 5)
	Gen4Seals.capsules(state)[2] = _capsule([[SPARK, 180, 80]])
	assert_eq(Gen4Seals.kinds(state), [5, SPARK])
	assert_eq(Gen4Seals.kinds_with(state, Gen4Seals.capsules(state)[0]), [5])
	assert_eq(Gen4Seals.kinds_with(state, Gen4Seals.capsules(state)[2]), [5, SPARK])


func test_a_capsule_dresses_one_pokemon_with_a_copy() -> void:
	var state: Gen4State = _state()
	Gen4Seals.capsules(state)[3] = _capsule([[HEART, 190, 70]])
	Gen4Seals.dress(state, 1, 3)
	assert_eq([Gen4Seals.wearer(state, 3), state.party[1]["capsule"]], [1, 4])
	Gen4Seals.capsules(state)[3][0] = SMOKE
	assert_eq(Gen4Mon.seals_of(state.party[1]), [[HEART, 190, 70]])
	Gen4Seals.undress(state, 3)
	assert_eq([Gen4Seals.wearer(state, 3), Gen4Mon.seals_of(state.party[1])], [-1, []])


func test_two_capsules_change_places_with_who_wears_them() -> void:
	var state: Gen4State = _state()
	Gen4Seals.capsules(state)[0] = _capsule([[HEART, 190, 70]])
	Gen4Seals.dress(state, 2, 0)
	Gen4Seals.swap(state, 0, 11)
	assert_eq([Gen4Seals.wearer(state, 0), Gen4Seals.wearer(state, 11)], [-1, 2])
	assert_true(Gen4Seals.is_bare(Gen4Seals.capsules(state)[0]))
	assert_eq(Gen4Seals.listed(Gen4Seals.capsules(state)[11]), [[HEART, 190, 70]])


func test_smoke_and_electricity_have_each_others_particles() -> void:
	assert_eq([1, 16, 17, 20, 21, 24, 25, 80].map(Gen4Seals.burst), [1, 16, 21, 24, 17, 20, 25, 80])


func test_the_cartridge_gives_them_back() -> void:
	const AT: int = 16
	const COUNTS: int = AT + Gen4Seals.CAPSULES * Gen4Seals.PLACES * Gen4Seals.SEAL
	var state: Gen4State = _state()
	Gen4Seals.give(state, HEART, 7)
	Gen4Seals.give(state, Gen4Seals.KINDS, 99)
	Gen4Seals.capsules(state)[11] = _capsule([[SPARK, 180, 80], [HEART, 150, 60]])
	var bytes := PackedByteArray()
	bytes.resize(COUNTS + Gen4Seals.KINDS + 8)
	var writer := Gen4SramBlock.new(null, bytes, true)
	Gen4SramFinery.new(writer, {"seals": AT}).run(state.extra)
	assert_eq([writer.bytes[COUNTS], writer.bytes[COUNTS + Gen4Seals.KINDS - 1], writer.bytes[COUNTS + Gen4Seals.KINDS]], [7, 99, 0])
	assert_eq(Array(writer.bytes.slice(COUNTS - 24, COUNTS - 18)), [SPARK, 180, 80, HEART, 150, 60])
	var back: Dictionary = {}
	Gen4SramFinery.new(Gen4SramBlock.new(null, writer.bytes, false), {"seals": AT}).run(back)
	assert_eq(back[Gen4Seals.KEY], state.extra[Gen4Seals.KEY])
	assert_eq(back[Gen4Seals.CAPSULES_KEY], state.extra[Gen4Seals.CAPSULES_KEY])


func test_the_games_own_save_gives_them_back() -> void:
	var state: Gen4State = _state()
	Gen4Seals.give(state, HEART, 7)
	Gen4Seals.capsules(state)[1] = _capsule([[SMOKE, 200, 60]])
	Gen4Seals.dress(state, 0, 1)
	var file := Gen2SaveData.new()
	state.store_in(file)
	var back := Gen4State.from_dict(JSON.parse_string(JSON.stringify(file.gen4)))
	assert_eq([Gen4Seals.in_case(back, HEART), Gen4Seals.in_use(back, SMOKE), Gen4Seals.wearer(back, 1)], [7, 1, 0])
	assert_eq(Gen4Mon.seals_of(back.party[0]), [[SMOKE, 200, 60]])


func test_the_cursor_goes_round_the_twelve() -> void:
	var pad := Gen4Pad.new()
	for row: Array in [[PokeButton.RIGHT, 0, 1], [PokeButton.LEFT, 0, 11], [PokeButton.RIGHT, 11, 0], [PokeButton.DOWN, 1, 5], [PokeButton.UP, 5, 1]]:
		var held: Array[int] = [row[0]]
		assert_eq(Gen4SealsPage.moved(row[1], pad.step(held, held, Gen4Pad.NO_TOUCH)), row[2], str(row))
		pad.step([] as Array[int], [] as Array[int], Gen4Pad.NO_TOUCH)
