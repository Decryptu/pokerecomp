extends GutTest

## What Unova's summary finds out before it draws anything.


class Deck: # Three ribbons, and a region that knows one species in two.
	extends Gen4Files

	func _init() -> void:
		pass

	func count(_archive: StringName) -> int:
		return 1

	func member(archive: StringName, _number: int = 0) -> PackedByteArray:
		var out := PackedByteArray()
		if archive == &"personal":
			for place: int in [Gen5Dex.NOWHERE, 7, Gen5Dex.NOWHERE]:
				out.resize(out.size() + 2)
				out.encode_u16(out.size() - 2, place)
			return out
		for ribbon: int in [0x7A, 0x19, 0x4E]:
			out.resize(out.size() + Gen5SummaryRibbons.ROW_BYTES)
			out.encode_u32(out.size() - Gen5SummaryRibbons.ROW_BYTES, ribbon)
		return out


class Atlas:
	extends GameData

	func gen4_names(bank: StringName) -> PackedStringArray:
		return PackedStringArray(range(5).map(func(number: int) -> String: return "%s %d" % [bank, number]))


func test_ribbons_come_in_the_tables_order_from_the_three_sets_a_pokemon_has() -> void:
	var files := Deck.new()
	assert_eq(Gen5SummaryRibbons.listed(files, {"ribbons": {"sinnoh": 1, "hoenn": 2, "contest": 4}}), [0, 1, 2] as Array[int])
	assert_eq(Gen5SummaryRibbons.listed(files, {"ribbons": {"sinnoh": 2, "hoenn": 2, "contest": 1}}), [2] as Array[int])
	assert_eq(Gen5SummaryRibbons.listed(files, {}), [] as Array[int])


func test_a_species_has_a_number_in_the_region_or_none() -> void:
	var dex := Gen5Dex.new(Deck.new(), Gen5State.new(&"black"))
	assert_eq(dex.place(1), 7)
	assert_eq(dex.place(2), -1)
	assert_eq(dex.place(600), -1)


func test_a_place_that_no_bank_names_is_far_away() -> void:
	var data := Atlas.new()
	assert_eq(Gen5SummaryMemo.place_name(data, 3), "locations 3")
	assert_eq(Gen5SummaryMemo.place_name(data, 40002), "event_places 1")
	assert_eq(Gen5SummaryMemo.place_name(data, 391), "locations 2")
