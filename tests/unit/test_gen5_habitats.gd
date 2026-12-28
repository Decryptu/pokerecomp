extends GutTest
## The Habitat List: what a place holds, whose it is to find, and the stamps for it.

const LAND := Gen5Habitats.Kind.LAND
const WATER := Gen5Habitats.Kind.WATER
const FISHING := Gen5Habitats.Kind.FISHING
const FLAG: int = 0x980
const ZONE: int = 437


class Deck: # One place with that much in it.
	extends Gen4Files
	var bytes: PackedByteArray
	var rows := PackedByteArray([0, 0, 0, 0, 0, 0])

	func _init(of: PackedByteArray) -> void:
		bytes = of
		rows.encode_u16(0, FLAG)
		rows.encode_u16(2, ZONE)

	func member(archive: StringName, _number: int = 0) -> PackedByteArray:
		return bytes if archive == &"pokedex_habitat" else rows


## Two on the land, the second only in winter and in another form, and one in the water; nobody to fish.
func _bytes() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(Gen5Habitats.FIRST + 3 * Gen5Habitats.ENTRY)
	for at: int in [0, 3, 4]:
		out[at] = 1
	out[8] = 3
	for index: int in 3:
		var at: int = Gen5Habitats.FIRST + index * Gen5Habitats.ENTRY
		out.encode_u16(at, 504 + index)
		for season: int in Gen5Habitats.SEASONS:
			out[at + 2 + season * 3 + (WATER if index == 2 else LAND)] = int(index != 1 or season == 3)
	out[Gen5Habitats.FIRST + Gen5Habitats.ENTRY + Gen5Habitats.FORMS_AT + 9] = 2
	return out


func _habitats() -> Gen5Habitats:
	return Gen5Habitats.new(Gen5Dex.new(Deck.new(_bytes()), Gen5State.new(&"black2")))


func test_a_place_holds_what_its_file_says() -> void:
	var habitats: Gen5Habitats = _habitats()
	var area: Dictionary = habitats.of_zone(ZONE)
	assert_eq([habitats.residents(area, LAND, 0), habitats.residents(area, LAND, 3)], [[0], [0, 1]])
	assert_eq([habitats.residents(area, WATER, 1), habitats.residents(area, FISHING, 1)], [[2], []])
	assert_eq([Gen5Habitats.form_at(area, 1, LAND, 3), Gen5Habitats.by_season(area, LAND), Gen5Habitats.by_season(area, WATER)], [2, true, false])
	assert_eq(habitats.of_zone(ZONE + 1), {})


func test_a_place_is_listed_once_it_was_reached() -> void:
	var habitats: Gen5Habitats = _habitats()
	assert_eq(habitats.open_areas().size(), 0)
	habitats.dex.state.set_flag(FLAG, true)
	var area: Dictionary = habitats.open_areas()[0]
	assert_eq(habitats.kinds(area), [LAND], "who cannot surf does not know of the water")
	habitats.dex.state.set_flag(Gen5Habitats.OPENED_BY[WATER], true)
	assert_eq(habitats.kinds(area), [LAND, WATER])


func test_a_stamp_waits_for_whoever_met_them_all() -> void:
	var habitats: Gen5Habitats = _habitats()
	var state: Gen4State = habitats.dex.state
	var area: Dictionary = habitats.of_zone(ZONE)
	state.dex_seen[504] = true
	assert_eq([habitats.met(area, LAND, 3), habitats.due(area, LAND), habitats.mark(area, LAND)], [[504], Gen5Habitats.Found.NOT_ALL, Gen5Habitats.Mark.NONE])
	state.dex_seen[505] = true
	assert_eq([habitats.due(area, LAND), habitats.mark(area, LAND)], [Gen5Habitats.Found.SEEN, Gen5Habitats.Mark.WAITING])
	habitats.stamps(area)[LAND] = int(Gen5Habitats.Found.SEEN)
	assert_eq([habitats.due(area, LAND), habitats.mark(area, LAND)], [Gen5Habitats.Found.NOT_ALL, Gen5Habitats.Mark.SEEN])
	for species: int in [504, 505, 506]:
		state.dex_seen[species] = true
		state.dex_caught[species] = true
	assert_eq([habitats.due(area, LAND), habitats.all_caught(area)], [Gen5Habitats.Found.CAUGHT, false], "the water is not known yet")
	state.set_flag(Gen5Habitats.OPENED_BY[WATER], true)
	assert_true(habitats.all_caught(area))
