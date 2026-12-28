extends GutTest

const NONE: int = 0
const FEMALE_RATIO: int = 127
const CORD: int = 1024 ## A mod's, that stands for a trade.


class Cartridge:
	extends GameData

	var members: Dictionary = {&"growtbl": [_growth()],
		&"table/friendship_changes": [PackedByteArray([5, 4, 3, 0, 0, 0, 5, 4, 3, 2, 2, 1, 255, 255, 255, 251, 251, 246, 4, 3, 2, 1, 1, 0])],
		&"table/evolution_zones": [PackedByteArray([203, 0, 155, 0, 195, 0, 196, 0, 197, 0])]}
	var files: Gen4Files
	var rows: Dictionary = {}
	var evolution_rows: Dictionary = {}
	var uses: Dictionary[int, String] = {}

	func _init(game: StringName = &"black") -> void:
		id = game
		generation = RomRegistry.GEN5

	static func _growth() -> PackedByteArray:
		var out := PackedInt32Array()
		for level: int in 101:
			out.append(level * level * level if level > 1 else 0)
		return out.to_byte_array()

	func gen4_files() -> Gen4Files:
		if files == null:
			files = Gen4Files.from_members(members)
		return files

	func species(number: int) -> Dictionary:
		return {"name": "MON%d" % number, "growth_rate": 0, "abilities": [1, 2], "hidden_ability": 3, "types": [0, 0], "gender_ratio": FEMALE_RATIO,
			"friendship": 70,
			"stats": {"hp": 50, "attack": 50, "defense": 50, "speed": 50, "sp_attack": 50, "sp_defense": 50}, "learnset": [{"level": 1, "move": 1}], "tmhm": [],
			"items": [0, 0, 0], "first_form": 0, "forms": 3}.merged(rows.get(number, {}), true)

	func evolutions(number: int) -> Array:
		return evolution_rows.get(number, [])

	func move(_number: int) -> Dictionary:
		return {"pp": 10}

	func item(number: int) -> Dictionary:
		return {"hold_effect": number, "party_use": 1, "use": uses.get(number, "")}.merged({"evolution": {"method": Gen2Layout.EVOLVE_TRADE}} if number == CORD else {})


func _random(value: int = 7) -> Gen5Random:
	var out := Gen5Random.new()
	out.value = value
	return out


func _trainer_item(change: int, unlimited: bool, friendship: int) -> String: ## For its attack.
	var use := PackedByteArray()
	use.resize(18)
	var gives: int = 1 << 6 | int(unlimited) << Gen4MonItems.UNLIMITED | int(friendship > 0) << 12
	use.encode_u16(4, gives << 6 & 0xFFFF)
	use[6] = gives >> 10
	use.encode_s8(8, change)
	use[15] = friendship
	return use.hex_encode()


func test_its_nature_is_its_own() -> void:
	var mon: Dictionary = Gen5Mon.create(Cartridge.new(), 1, 50, _random(), {"personality": 0, "nature": 1, "iv": 31})
	assert_eq(mon["stats"], [125, 77, 63, 70, 70, 70])
	assert_eq(Gen5Mon.nature(mon), 1)


func test_a_personality_is_made_to_order() -> void:
	var data := Cartridge.new()
	var random: Gen5Random = _random()
	for turn: int in 64:
		var wanted := {"gender": turn & 1, "ability_num": turn >> 1 & 1, "shiny": Gen5Mon.Shiny.ALWAYS if turn & 4 != 0 else Gen5Mon.Shiny.NEVER,
			"ot_id": 0x1234ABCD}
		var mon: Dictionary = Gen5Mon.create(data, 1, 5, random, wanted)
		assert_eq([Gen5Mon.gender(data, mon), mon["ability_num"], mon["ability"]], [wanted["gender"], wanted["ability_num"], int(wanted["ability_num"]) + 1])
		assert_eq(Gen5Mon.is_shiny(mon), turn & 4 != 0)
		var gift: int = Gen5Mon.special_personality(data, 1, 0, 0x1234ABCD, turn & 1, turn >> 1 & 1, turn & 4 != 0)
		assert_eq([Gen5Mon.gender_of(data, 1, gift), gift >> 16 & 1, Gen5Mon.shiny_pair(0x1234ABCD, gift)], [turn & 1, turn >> 1 & 1, turn & 4 != 0])


func test_the_hidden_ability_stays_hidden_as_it_evolves() -> void:
	var data := Cartridge.new()
	data.rows[2] = {"hidden_ability": 9}
	data.rows[3] = {"hidden_ability": 0}
	var mon: Dictionary = Gen5Mon.create(data, 1, 5, _random(), {"hidden_ability": true})
	assert_eq(mon["ability"], 3)
	Gen5Mon.evolve(data, mon, 2)
	assert_eq(mon["ability"], 9)
	assert_false(Gen5Mon.create(data, 3, 5, _random(), {"hidden_ability": true})["hidden_ability"])


func test_friendship_reads_the_cartridge_and_the_place_it_was_met() -> void:
	var data := Cartridge.new()
	var mon: Dictionary = Gen5Mon.create(data, 1, 5, _random(), {"met_location": 12, "friendship": 100})
	Gen5Mon.adjust_friendship(data, mon, Gen5Mon.Friendship.LEVEL_UP, 11, _random())
	assert_eq(mon["friendship"], 104)
	Gen5Mon.adjust_friendship(data, mon, Gen5Mon.Friendship.LEVEL_UP, 12, _random())
	assert_eq(mon["friendship"], 109)
	mon["item"] = Gen5Mon.HOLD_FRIENDSHIP_UP
	Gen5Mon.adjust_friendship(data, mon, Gen5Mon.Friendship.LEVEL_UP, 12, _random())
	assert_eq(mon["friendship"], 116)
	Gen5Mon.adjust_friendship(data, mon, Gen5Mon.Friendship.BATTLE_FAINT_STRONG, 12, _random(), 3)
	assert_eq(mon["friendship"], 111, "A Pass Power softens no loss.")
	Gen5Mon.adjust_friendship(data, mon, Gen5Mon.Friendship.LEVEL_UP, 12, _random(), 3)
	assert_eq(mon["friendship"], 121)


func test_the_methods_from_seven_on_are_one_further() -> void:
	var data := Cartridge.new()
	data.evolution_rows = {588: [{"method": 7, "parameter": 0, "target": 589}], 1: [{"method": 8, "parameter": 80, "target": 2}],
		4: [{"method": 26, "parameter": 0, "target": 5}]}
	var beetle: Dictionary = Gen5Mon.create(data, 588, 5, _random())
	var snail: Dictionary = Gen5Mon.create(data, 616, 5, _random())
	assert_eq([Gen5Mon.trade_evolution(data, beetle, snail), Gen5Mon.trade_evolution(data, beetle, beetle)], [589, NONE])
	snail["item"] = Gen5Mon.HOLD_NO_EVOLVE
	assert_eq(Gen5Mon.trade_evolution(data, beetle, snail), NONE)
	assert_eq(Gen5Mon.item_evolution(data, beetle, CORD), 589, "A mod's item stands for the partner too.")
	assert_eq(Gen5Mon.item_evolution(data, Gen5Mon.create(data, 1, 5, _random()), 80), 2)
	assert_eq(Gen5Mon.level_evolution(data, Gen5Mon.create(data, 4, 5, _random()), true, [], Gen5Mon.evolution_place(data, 155)), 5)
	assert_eq(Gen5Mon.level_evolution(data, Gen5Mon.create(data, 4, 5, _random()), true, [], Gen5Mon.evolution_place(data, 203)), NONE)


func test_kyurem_trades_two_moves_with_its_form() -> void:
	var data := Cartridge.new(&"black2")
	var mon: Dictionary = Gen5Mon.create(data, Gen5Mon.KYUREM, 78, _random(), {"moves": [549, 33, 184]})
	assert_true(Gen5Mon.can_fuse(mon, Gen5Mon.create(data, Gen5Mon.ZEKROM, 70, _random())))
	Gen5Mon.set_kyurem_form(data, mon, 2)
	assert_eq([mon["form"], mon["moves"]], [2, [553, 33, 559]])
	Gen5Mon.set_kyurem_form(data, mon, 0)
	assert_eq([mon["form"], mon["moves"]], [0, [549, 33, 184]])


func test_forms_follow_items_moves_and_the_mirror() -> void:
	var data := Cartridge.new(&"black2")
	var insect: Dictionary = Gen5Mon.create(data, Gen5Mon.GENESECT, 15, _random(), {"item": 118})
	Gen5Mon.update_held_form(data, insect)
	assert_eq(insect["form"], 3)
	var colt: Dictionary = Gen5Mon.create(data, Gen5Mon.KELDEO, 15, _random(), {"moves": [Gen5Mon.SECRET_SWORD]})
	Gen5Mon.update_moves_form(data, colt)
	assert_eq(colt["form"], 1)
	var cloud: Dictionary = Gen5Mon.create(data, 641, 40, _random())
	assert_true(Gen5Mon.toggle_therian(data, cloud))
	assert_eq(cloud["form"], 1)
	assert_false(Gen5Mon.toggle_therian(data, colt))


func test_a_trainers_gender_and_ability_carry_over() -> void:
	var data := Cartridge.new()
	var row := {"iv": 255, "level": 10, "species": 1, "form": 0, "gender": 2, "ability_slot": 2, "item": 0, "moves": []}
	var party: Array[Dictionary] = Gen5Mon.trainer_party(data, 9,
		{"class": 3, "female": false, "name": "N", "party": [row, row.merged({"gender": 0, "ability_slot": 3}, true)]})
	assert_eq([Gen5Mon.gender(data, party[0]), party[0]["ability"], party[0]["ivs"], party[0]["friendship"]], [1, 2, [31, 31, 31, 31, 31, 31], 255])
	assert_eq([Gen5Mon.gender(data, party[1]), party[1]["ability"]], [1, 3])
	assert_eq(party[0]["nature"], (int(party[0]["personality"]) >> 8) % 25)
	assert_false(Gen5Mon.is_shiny(party[0]))


func test_it_comes_back_from_its_bytes() -> void:
	var data := Cartridge.new()
	var mon: Dictionary = Gen5Mon.create(data, 1, 42, _random(), {"nature": 13, "hidden_ability": true, "nickname": "Émile", "ot_name": "N", "ot_id": 77})
	mon.merge({"status": Gen5Mon.BURN, "of_n": true, "hp": 9, "ball": Gen5Mon.DREAM_BALL}, true)
	var bytes: PackedByteArray = Gen5MonCodec.encode(data, mon)
	var back: Dictionary = Gen5MonCodec.decode(data, bytes)
	assert_eq(bytes.size(), 220)
	for key: String in ["species", "nature", "hidden_ability", "of_n", "nickname", "ot_name", "ot_id", "status", "hp", "stats", "ability", "ability_num",
		"ball", "met_game", "level", "mail"]:
		assert_eq(back[key], mon.get(key, ""), key)
	assert_eq(Gen5MonCodec.encode(data, back), bytes)
	assert_eq(Gen5MonCodec.decode(data, Gen5MonCodec.encode(data, mon, true))["hp"], mon["stats"][0])
	bytes[40] ^= 1
	assert_eq(Gen5MonCodec.decode(data, bytes), {})


func test_a_hatched_one_is_the_hatchers() -> void:
	var data := Cartridge.new()
	var egg: Dictionary = Gen5Mon.create(data, 1, 1, _random(), {"egg": true, "nickname": "Egg", "ot_id": 5, "ot_name": "A", "met_location": 40})
	Gen5Mon.hatch(data, egg, {"ot_id": 6, "ot_name": "B", "ot_gender": 1}, 60, [11, 3, 4])
	assert_eq([egg["egg"], egg["friendship"], egg["nickname"], egg["egg_location"], egg["met_location"], egg["ot_id"]], [false, 120, "MON1", 40, 60, 6])


func test_hidden_power_comes_from_the_lowest_bits() -> void:
	assert_eq([Gen5Mon.hidden_power_type({"ivs": [31, 31, 31, 31, 31, 31]}), Gen5Mon.hidden_power({"ivs": [31, 31, 31, 31, 31, 31]})], [16, 70])
	assert_eq([Gen5Mon.hidden_power_type({"ivs": [0, 0, 0, 0, 0, 0]}), Gen5Mon.hidden_power({"ivs": [0, 0, 0, 0, 0, 0]})], [1, 30])


func test_a_feather_goes_on_where_a_vitamin_stops() -> void:
	var data := Cartridge.new()
	data.uses = {1: _trainer_item(1, true, 0), 2: _trainer_item(10, false, 5), 3: _trainer_item(-10, false, 10)}
	var mon: Dictionary = Gen5Mon.create(data, 1, 50, _random(), {"met_location": 12, "friendship": 50})
	mon.evs[1] = 120
	var use := func(item: int) -> bool: return Gen4MonItems.use(data, mon, item, 0, 0, Gen5Mon.change_friendship.bind(0))
	assert_false(Gen4MonItems.can_use(data, mon, 2))
	assert_true(use.call(1))
	assert_eq([mon.evs[1], mon.friendship], [121, 50])
	assert_true(use.call(3))
	assert_eq([mon.evs[1], mon.friendship], [111, 60], "Unova's berries take ten, whatever there is.")
	mon.evs[1] = 95
	assert_true(use.call(2))
	assert_eq([mon.evs[1], mon.friendship], [100, 65])


func test_what_a_chatot_repeats_decides_what_chatter_does() -> void:
	var state := Gen5State.new()
	assert_eq(Gen5FieldChatot.effect(state), 0)
	var heard := PackedByteArray()
	heard.resize(Gen4ChatotCry.SIZE)
	for row: Array in [[0x63, 1], [0x64, 0], [0x95, 0], [0x96, 2], [0xFF, 2]]:
		heard[100] = row[0] ^ 0x3C
		heard[500] = 0x3C
		state.extra[Gen4ChatotCry.KEY] = Marshalls.raw_to_base64(heard)
		assert_eq(Gen5FieldChatot.effect(state), row[1])
