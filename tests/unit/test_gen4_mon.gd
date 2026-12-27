extends Gen4BattleTest

const POTION: PackedByteArray = [0, 0, 0, 0, 0, 4, 0, 0, 0, 0, 0, 0, 0, 20, 0, 0, 0, 0, 0, 0] # The bit of HP, and how much.
const MACHO_BRACE: int = 20
const EVERSTONE: int = 21


class Shop:
	extends Cartridge

	func item(number: int) -> Dictionary:
		return {"name": "ITEM%d" % number, "hold_effect": {MACHO_BRACE: Gen4Mon.HOLD_EVS_UP, EVERSTONE: Gen4Mon.HOLD_NO_EVOLVE}.get(number, 0), "party_use": 1, "use": POTION.hex_encode()}


func _data(id: StringName = &"platinum") -> Cartridge:
	return cartridge(id)


func _made(level: int, options: Dictionary = {}, data: Cartridge = null) -> Dictionary:
	return Gen4Mon.create(_data() if data == null else data, 1, level, Dice.new(), {"personality": 0, "iv": 31}.merged(options, true))


func test_a_new_one_has_its_stats_nature_and_newest_moves() -> void:
	var mon: Dictionary = _made(50, {"personality": 25 + 1}) # Lonely: more attack, less defense.
	assert_eq(mon["stats"], [50 + 15 + 60, 77, 63, 70, 70, 70])
	assert_eq([mon["hp"], mon["exp"], mon["moves"], mon["pp"], mon["friendship"]], [125, 125000, [TACKLE], [10], 70])
	assert_eq(_made(51)["moves"], [TACKLE, EMBER])
	assert_eq([Gen4Mon.nature_effect(1, 1), Gen4Mon.nature_effect(1, 2), Gen4Mon.nature_effect(0, 1)], [1, -1, 0])


func test_the_trainer_and_the_personality_make_it_shiny() -> void:
	assert_true(Gen4Mon.shiny_pair(0x00070000, 0))
	assert_false(Gen4Mon.shiny_pair(0x00080000, 0))
	var random := Gen3Random.new()
	random.value = 99
	assert_true(Gen4Mon.shiny_pair(0x12345678, Gen4Mon.shiny_personality(0x12345678, random)))
	random.value = 3
	var mon: Dictionary = Gen4Mon.create(_data(), 1, 5, random, {"no_shiny": true})
	assert_false(Gen4Mon.is_shiny(mon))


func test_experience_raises_levels_and_keeps_the_wounds() -> void:
	var data: Cartridge = _data()
	var mon: Dictionary = _made(50)
	mon["hp"] = 25
	assert_eq(Gen4Mon.gain_exp(data, mon, 51 * 51 * 51 - 125000), 1)
	assert_eq([mon["level"], int(mon["stats"][0]) - int(mon["hp"])], [51, 100])
	assert_eq(Gen4Mon.gain_exp(data, mon, 5000000), 49)
	assert_eq([mon["level"], mon["exp"]], [100, 1000000])


func test_effort_doubles_with_the_brace_and_stops_at_its_limits() -> void:
	var data := Shop.new()
	data.id = &"platinum"
	var mon: Dictionary = fighter()
	Gen4Mon.gain_evs(data, mon, 1)
	assert_eq(mon["evs"][3], 1)
	mon["item"] = MACHO_BRACE
	mon["pokerus"] = 1
	Gen4Mon.gain_evs(data, mon, 1)
	assert_eq(mon["evs"][3], 5)
	mon["evs"] = [255, 252, 0, 2, 0, 0]
	Gen4Mon.gain_evs(data, mon, 1)
	assert_eq(mon["evs"][3], 3, "510 in all")


func test_a_medicine_heals_what_is_missing() -> void:
	var data := Shop.new()
	data.id = &"platinum"
	var mon: Dictionary = fighter({"hp": 90})
	assert_true(Gen4MonItems.use(data, mon, 17))
	assert_eq(mon["hp"], 100)
	assert_false(Gen4MonItems.can_use(data, mon, 17), "nothing is missing")
	mon["hp"] = 0
	assert_false(Gen4MonItems.can_use(data, mon, 17), "it wakes nobody up")


func test_friendship_grows_less_the_closer_it_is_and_only_johto_keeps_a_mood() -> void:
	for row: Array in [[&"platinum", 0], [&"heartgold", 40]]:
		var data: Cartridge = _data(row[0])
		var mon: Dictionary = fighter({"friendship": 99, "mood": 0, "egg_location": 0})
		Gen4Mon.adjust_friendship(data, mon, Gen4Mon.Friendship.LEVEL_UP, 5, Dice.new())
		assert_eq([mon["friendship"], mon["mood"]], [104, row[1]])
		Gen4Mon.adjust_friendship(data, mon, Gen4Mon.Friendship.LEVEL_UP, 5, Dice.new())
		assert_eq(mon["friendship"], 107)


func test_a_level_evolves_unless_an_everstone_holds_it() -> void:
	var data := Shop.new()
	data.id = &"platinum"
	assert_eq(Gen4Mon.level_evolution(data, _made(50), true), 0)
	var mon: Dictionary = _made(51)
	mon["item"] = EVERSTONE
	assert_eq(Gen4Mon.level_evolution(data, mon, true), 0)
	mon["item"] = 0
	assert_eq(Gen4Mon.level_evolution(data, mon, true), 2)
	Gen4Mon.evolve(data, mon, 2)
	assert_eq([mon["species"], mon["nickname"]], [2, "MON2"], "it had no name of its own")


func test_pokerus_passes_to_the_neighbours_and_ages_away() -> void:
	var party: Array = [fighter(), fighter({"pokerus": 0x23}), fighter()]
	var dice := Dice.new()
	dice.queue = [3]
	Gen4Mon.spread_pokerus(party, dice)
	assert_eq(party.map(func(mon: Dictionary) -> int: return mon["pokerus"]), [0x23, 0x23, 0x23])
	Gen4Mon.age_pokerus(party, 1)
	assert_eq(party[0]["pokerus"], 0x22)
	Gen4Mon.age_pokerus(party, 4)
	assert_eq(party[0]["pokerus"], 0x20, "cured, and never again")


func test_the_blocks_lie_in_the_order_the_personality_picks() -> void:
	assert_eq(Gen4MonCodec.order_of(0), [0, 1, 2, 3] as Array[int])
	assert_eq(Gen4MonCodec.order_of(1 << 13), [0, 1, 3, 2] as Array[int])
	assert_eq(Gen4MonCodec.order_of(23 << 13), [3, 2, 1, 0] as Array[int])
	assert_eq(Gen4MonCodec.order_of(24 << 13), Gen4MonCodec.order_of(0))


func test_the_stored_structure_reads_back_as_it_was() -> void:
	var data: Cartridge = _data()
	for order: int in 24:
		var mon: Dictionary = _made(51, {"personality": order << 13 | 5, "ot_id": 0xDEADBEEF, "ot_name": "Dawn", "nickname": "Pip", "item": 12, "met_location": 70, "ivs": [1, 2, 3, 4, 5, 6]})
		mon["evs"] = [10, 20, 30, 40, 50, 60]
		mon["met_date"] = [8, 12, 25]
		var bytes: PackedByteArray = Gen4MonCodec.encode(data, mon)
		assert_eq(bytes.size(), Gen4MonCodec.PARTY_SIZE)
		var read: Dictionary = Gen4MonCodec.decode(data, bytes)
		for key: String in ["species", "nickname", "personality", "ot_id", "ot_name", "exp", "level", "item", "moves", "pp", "ivs", "evs", "hp", "stats", "ability", "met_location", "met_date", "met_game"]:
			assert_eq(str(read.get(key)), str(mon[key]), key)
		assert_eq(Gen4MonCodec.encode(data, read), bytes)
		assert_eq(Gen4MonCodec.encode(data, mon, true), bytes.slice(0, Gen4MonCodec.BOX_SIZE))
	var broken: PackedByteArray = Gen4MonCodec.encode(data, _made(5))
	broken[40] ^= 1
	assert_eq(Gen4MonCodec.decode(data, broken), {}, "its checksum fails")


func _bank(rows: Array[String]) -> PackedByteArray: # A message bank as the import leaves it.
	var out := PackedByteArray()
	out.resize(4 + rows.size() * 8)
	out.encode_u16(0, rows.size())
	for row: int in rows.size():
		var words: PackedByteArray = Gen4Text.encode(rows[row])
		out.encode_u32(4 + row * 8, out.size())
		out.encode_u32(8 + row * 8, words.size() / 2)
		out.append_array(words)
	return out


func test_what_diamond_numbers_lower_is_read_as_platinum_numbers_it() -> void:
	for row: Array in [[RomRegistry.DIAMOND, 1, 3], [RomRegistry.PLATINUM, 1, 2], [RomRegistry.HEARTGOLD, 1, 2]]:
		var banks: Array = []
		banks.resize(1000)
		banks.fill(PackedByteArray())
		for name: StringName in [&"item_names", &"item_descriptions"]:
			banks[Gen4Records.bank_number(row[0], name)] = _bank(["-", "Potion", "Orb"] as Array[String])
		var archive := PackedByteArray()
		archive.resize(24)
		archive.encode_u16(8, 1)
		archive.encode_u16(16, 2)
		var held: Array = [PackedByteArray(), PackedByteArray([0, 0, 1]), PackedByteArray([0, 0, 2])]
		var items: Array = Gen4Records.items(row[0], Gen4Files.from_members({&"msg": banks, &"table/item_archives": [archive], &"item_data": held}))
		assert_eq(items.map(func(item: Dictionary) -> int: return item["hold_effect"]), row.slice(1), String(row[0]))


func test_a_ball_of_johtos_has_a_byte_of_its_own() -> void: # The byte that the other games know says a Poké Ball.
	var owner: Dictionary = {"ot_id": 1, "ot_name": "P", "ot_gender": 0}
	for row: Array in [[RomRegistry.HEARTGOLD, 499, 4, 24], [RomRegistry.HEARTGOLD, 2, 2, 2], [RomRegistry.PLATINUM, 2, 2, 0]]:
		var mon: Dictionary = _made(5, {}, _data(row[0]))
		Gen4Mon.set_catch_data(_data(row[0]), mon, owner, row[1], 0, 0)
		assert_eq([mon["ball"], mon["ball_hgss"]], [row[2], row[3]])
