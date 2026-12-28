extends Gen4BattleTest

class Rules:
	extends RefCounted

	func awards_catch_experience() -> bool: return true
	func experience_scale() -> float: return 2.0
	func experience_bystander_share(_context: Dictionary) -> float: return 0.5


class Repels:
	extends RefCounted

	func repel_to_use(context: Dictionary) -> int: return int((context["repels"] as Dictionary).keys()[0])
	func allows_field_move(_move: int) -> bool: return true


class Duels:
	extends RefCounted

	func takes_battle(told: Dictionary) -> bool:
		return told["battle_kind"] == &"trainer"

	func create_battle() -> Node:
		return Duel.new()


class Duel:
	extends Node
	signal finished(answer: Dictionary)
	var context: Dictionary

	func start(given: Dictionary) -> void:
		context = given

	func advance_frame() -> void:
		context["player_party"][0]["hp"] = 7
		context["player_party"][0]["level"] += 1

	func handle_button(_button: int) -> void:
		finished.emit({"outcome": &"won", "seen": [1]})


func before_each() -> void:
	Gen2ModHost.reset()


func after_all() -> void:
	Gen2ModHost.reset()


func _host(rules: Array[StringName]) -> Gen2ModHost:
	var host: Gen2ModHost = Gen2ModHost.instance()
	var manifest := PokeModManifest.new()
	manifest.id = &"rules"
	host._manifests[manifest.id] = manifest
	for rule: StringName in rules:
		assert_true(bool(host.call(rule, manifest, Rules.new())["ok"]), rule)
	return host


func _paid(rows: Array[Dictionary]) -> Array:
	return rows.filter(func(row: Dictionary) -> bool: return row["kind"] == "exp_gained").map(func(row: Dictionary) -> Array: return [row["slot"], row["amount"], row["bystander"]])


func test_experience_is_shared_and_scaled_as_the_mods_say() -> void:
	var fast: Dictionary = {"stats": [100, 100, 100, 110, 100, 100]}
	assert_eq(_paid(turn(started([fighter(fast), fighter()], [foe({"hp": 1})]))), [[0, 500, false]])
	_host([&"register_experience_scale", &"register_experience_bystanders"])
	assert_eq(_paid(turn(started([fighter(fast), fighter(), fighter({"hp": 0})], [foe({"hp": 1})]))), [[0, 1000, false], [1, 500, true]])


func test_a_catch_pays_what_a_victory_would() -> void:
	var given: Gen4Battle = started([fighter()], [foe({"hp": 1})], {"caught": {1: true}})
	_host([&"register_catch_experience"])
	given.answer({"action": "bag"})
	given.run()
	var rows: Array[Dictionary] = answered(given, {"item": POKE_BALL})
	assert_eq(_paid(rows), [[0, 500, false]])
	assert_lt(kinds(rows).find("exp_gained"), kinds(rows).find("caught"))
	assert_eq([given.results["outcome"], given.results["caught_slot"]], [Gen4BattleIds.BATTLE_RESULT_CAPTURED_MON, 1])


func test_a_mods_battle_stands_in_and_the_engine_settles_its_answer() -> void:
	Gen2ModHost.instance().register_battle_takeover(&"mod", Duels.new())
	var own: Dictionary = fighter()
	var setup: Dictionary = battle([own], [foe(), foe({"species": 2})]).setup
	assert_null(Gen4TakeoverPage.of(cartridge(), setup), "The mod left this one.")
	assert_null(Gen4TakeoverPage.of(cartridge(), setup.merged({"type": Gen4BattleSetup.TYPE[&"with_partner"]}, true)))
	var data: Cartridge = cartridge()
	data.members[&"table/trainer_prizes"] = [PackedByteArray([0])]
	var page: Gen4TakeoverPage = Gen4TakeoverPage.of(data, setup.merged({"type": Gen4BattleSetup.TYPE[&"trainer"]}, true))
	page.mount(self)
	page.step(Gen4Pad.new())
	var pressed: Array[int] = [PokeButton.A]
	page.step(Gen4Pad.new().step(pressed, pressed))
	assert_true(page.finished)
	assert_eq([page.result["outcome"], page.result["seen"].size(), page.result["evolutions"].map(func(row: Dictionary) -> int: return row["slot"])], [Gen4BattleIds.BATTLE_RESULT_WIN, 2, [0]])
	assert_eq([own["hp"], own["level"]], [7, 51])
	page.close()


func test_the_field_asks_the_mods_before_the_cartridge() -> void:
	var on: Gen4Field = Gen4FieldTest.field(Gen4FieldTest.cartridge(RomRegistry.PLATINUM, [[["end"]]]))
	var host: Gen2ModHost = Gen2ModHost.instance()
	host.register_repel_renewal(&"mod", Repels.new())
	host.register_field_move_source(&"mod", Repels.new())
	on.state.bag[Gen4Bag.Pocket.ITEMS] = [[Gen4BagRules.REPELS[0], 2]]
	on.state.party = [fighter({"moves": [TACKLE]})]
	assert_eq(NdsMods.renewal(on.state, on.data, Gen4BagRules.REPELS), Gen4BagRules.REPELS[0])
	assert_eq([on.moves.item_for(Gen4FieldMoves.Id.CUT), on.moves.doer(Gen4FieldMoves.Id.CUT)], [0, -1], "no machine in the bag")
	on.close()


func test_a_patched_encounter_reaches_the_table_the_field_draws_from() -> void:
	var from: Gen4FieldTest.Cartridge = Gen4FieldTest.cartridge(RomRegistry.PLATINUM, [[["end"]]])
	var member := PackedByteArray()
	member.resize(0x1A8)
	member.encode_u32(0, 30)
	for slot: int in 12:
		member.encode_u8(4 + slot * 8, 5)
		member.encode_u32(8 + slot * 8, 10 + slot)
	member.encode_u32(Gen4FieldWild.NIGHT, 90)
	from.members[&"enc_data"] = [member]
	from.homes = 0
	from._overlay = Gen2ContentOverlay.shared()
	assert_eq(from.world_encounter_sites().map(func(site: Dictionary) -> Array: return [site["method"], site["number"]]), [[&"grass", 0], [&"grass", 1], [&"grass", 2], [&"grass", 3]])
	var slots: Array = from.world_encounter(&"grass", 0, 1)["slots"]
	assert_eq([slots.size(), slots[12]["species"], slots[12]["when"], slots[12]["chance"]], [13, 90, &"night", 10])
	slots = slots.duplicate(true)
	slots[1].merge({"species": 151, "min_level": 9, "max_level": 9}, true)
	slots[12]["species"] = 150
	var host: Gen2ModHost = Gen2ModHost.instance()
	host.set_target_game(from.id)
	assert_true(bool(host.patch_encounter(&"mod", &"grass", 0, 1, {"slots": slots})["ok"]))
	var bytes: PackedByteArray = Gen4EncounterTables.table(from, 1)
	assert_eq([bytes.decode_u32(16), bytes[12], bytes.decode_u32(Gen4FieldWild.NIGHT), bytes[4]], [151, 9, 150, 5])
	assert_eq(Gen4EncounterTables.table(from, 2), member, "the map beside it keeps its own")
	host.clear_patches(&"mod")
	assert_eq(Gen4EncounterTables.table(from, 1), member)


class Shelf:
	extends GameData

	var files: Gen4Files

	func gen4_files() -> Gen4Files:
		return files

	func evolutions(number: int) -> Array:
		return [{"method": Gen4Mon.Evolve.TRADE, "parameter": 0, "target": 65}] if number == 64 else []

	func gen4_names(_bank: StringName) -> PackedStringArray:
		return ["None", "Ball"]


func test_a_mods_item_is_named_pictured_sold_and_stands_for_a_trade() -> void:
	var data := Shelf.new()
	data.id = RomRegistry.PLATINUM
	data.generation = RomRegistry.GEN4
	data._items = [{"name": "Ball", "price": 200, "icon": 7, "icon_palette": 9, "pocket": Gen4Bag.Pocket.BALLS}]
	data._overlay = Gen2ContentOverlay.shared()
	var host: Gen2ModHost = Gen2ModHost.instance()
	host.set_target_game(data.id)
	var cord: int = host.first_content_number()
	var row: Dictionary = {"name": "Cord", "description": "Trades.", "price": 2100, "pocket": &"items", "evolution": {"method": Gen2Layout.EVOLVE_TRADE}, "icon": 1}
	assert_true(bool(host.register_content(Gen2ContentOverlay.KIND_ITEM, &"mod", cord, row)["ok"]))
	host.register_menu_entry(Gen2ModHost.MENU_MART, &"mod", {"label": "Cord", "item": cord, "available": func(mart: Dictionary) -> bool: return int(mart["map_number"]) == 139})
	var state := Gen4State.new(data.id)
	assert_eq(Gen4MartGoods.new(data, state, "items", [1] as Array[int]).items, [1], "another map's counter")
	state.place = {"map": 139}
	assert_eq(Gen4MartGoods.new(data, state, "items", [1] as Array[int]).items, [1, cord])
	assert_eq([data.item(cord)["icon"], data.item(cord)["icon_palette"], Gen4Records.item_text(data, cord), Gen4Records.item_text(data, 1)], [7, 9, "Cord", "Ball"])
	assert_eq(Gen4Mon.item_evolution(data, {"species": 64, "item": 0}, cord), 65)
	assert_eq(Gen4Mon.item_evolution(data, {"species": 1, "item": 0}, cord), 0)
	Gen2ModHost.reset()
	assert_eq(Gen4Records.item_text(data, cord), "????????", "its mod is gone")


func test_a_mods_trainer_type_and_species_stand_among_the_cartridges() -> void:
	var data := Shelf.new()
	data.id = RomRegistry.PLATINUM
	data.generation = RomRegistry.GEN4
	data._trainers = [{"name": "Tia", "class": 2, "class_name": "Lass", "party": [{"species": 1, "level": 5}]}]
	data._overlay = Gen2ContentOverlay.shared()
	var host: Gen2ModHost = Gen2ModHost.instance()
	host.set_target_game(data.id)
	var own: int = host.first_content_number()
	assert_eq(host.register_content(Gen2ContentOverlay.KIND_TRAINER, &"mod", own, {"name": "Tamer"})["reason"], &"invalid_content_trainer", "without a party")
	assert_true(host.register_content(Gen2ContentOverlay.KIND_TRAINER, &"mod", own, {"name": "Tamer", "trainers": [{"name": "Mira", "party": [{"species": own, "level": 9}]}, {"name": "Otto", "party": [{"species": 16, "level": 4}]}]})["ok"])
	assert_true(host.register_content(Gen2ContentOverlay.KIND_TYPE, &"mod", own, {"name": "Plasma", "like": &"electric"})["ok"])
	assert_true(host.register_content(Gen2ContentOverlay.KIND_SPECIES, &"mod", own, {"name": "Emberkit", "like": 37})["ok"])
	assert_eq([data.trainer(own)["class_name"], data.trainer_party(own)["party"][0]["species"], data.trainer_party(own, 1)["name"], data.trainer_party(own, 2)], ["Tamer", own, "Otto", {}])
	assert_eq([data.type_like(own), data.type_like(5), data.species_like(own), Gen4Records.species_name(data, own)], [13, 5, 37, "Emberkit"])
	assert_true(host.patch_content(Gen2ContentOverlay.KIND_TRAINER, &"mod", 1, {"class": own})["ok"])
	assert_eq([data.trainer(1)["name"], data.trainer(1)["class_name"]], ["Tia", "Tamer"], "a map's trainer in the mod's class")
	Gen2ModHost.reset()
	assert_eq([data.has_species(own), Gen4Records.species_name(data, own), data.trainer(1)["class_name"]], [false, "????????", "Lass"], "its mod is gone")


func test_a_mods_effect_is_a_battle_script_and_its_move_has_what_it_leaves_out() -> void:
	var host: Gen2ModHost = Gen2ModHost.instance()
	host.set_target_game(RomRegistry.PLATINUM)
	assert_true(host.register_effect_command(&"mod", &"boast", func(battle: Gen4Battle) -> void: battle.say("MOVE%d!" % battle.move_cur))["ok"])
	assert_eq(host.register_effect_command(&"mod", &"calc_damage", func(_battle: Gen4Battle) -> void: pass)["reason"], &"reserved_effect_command")
	assert_eq(host.register_move_effect(&"mod", 0, [["go_to", "nowhere"], "calc_crit", ["print_message", 5, "TAG_NICKNAME"]])["detail"], "0: go_to nowhere, print_message 5 TAG_NICKNAME")
	assert_true(host.register_move_effect(&"mod", 0, ["boast", ["go_to", "hit"], "boast", "hit:", ["print_message", BURN_NOTE, "TAG_NICKNAME", "BTLSCR_ATTACKER"], "effect:0"])["ok"])
	assert_eq(host.register_move_effect(&"other", 0, ["calc_crit"])["reason"], &"duplicate_move_effect")
	var rows: Array[Dictionary] = turn(started([fighter()], [foe({"stats": [100, 100, 100, 90, 100, 100]})]))
	assert_eq(rows.filter(func(row: Dictionary) -> bool: return row.get("text", "") == "MOVE1!").size(), 2, "once for each side, over what the label leaves out")
	assert_eq(losses(rows).size(), 2, "and the cartridge's own script goes on from there")
	var data := Shelf.new()
	data.id = RomRegistry.PLATINUM
	data.generation = RomRegistry.GEN4
	data._overlay = Gen2ContentOverlay.shared()
	var number: int = host.first_content_number()
	assert_true(host.register_content(Gen2ContentOverlay.KIND_MOVE, &"mod", number, {"name": "Boast", "effect": 300, "power": 20, "pp": 5, "animation": 33})["ok"])
	assert_eq([data.move(number)["class"], data.move(number)["accuracy"], Gen4Records.move_name(data, number), Gen4Records.move_name(data, 1)], [0, 100, "Boast", "Ball"])
	Gen2ModHost.reset()
	assert_eq([Gen4Records.move_name(data, number), data.move(number)["animation"]], ["????????", 1], "its mod is gone")


func test_trees_the_contest_and_roamers_of_johto_take_patches() -> void:
	var data := Shelf.new()
	data.id = RomRegistry.HEARTGOLD
	data.generation = RomRegistry.GEN4
	data._overlay = Gen2ContentOverlay.shared()
	var trees := PackedByteArray()
	trees.resize(Gen4FieldGoldWild.TREE_SQUARES)
	trees.encode_u32(28, 190 | 5 << 16 | 7 << 24)
	var bugs := PackedByteArray()
	for slot: int in Gen4FieldBugContest.WILD:
		bugs.append_array([10 + slot, 0, 7, 18, 90 - slot * 10, 50, 0, 0])
	data.files = Gen4Files.from_members({&"headbutt": [PackedByteArray([0]), trees], &"mushi_encount.bin": [bugs]})
	assert_eq([data.treemon_set_for_map(0, 0), data.treemon_set_for_map(0, 1), data.treemon_set(1)["rare"][0]], [0, 1, {"species": 190, "min_level": 5, "max_level": 7, "percent": 50}])
	assert_eq([data.bug_contest_mons().size(), data.bug_contest_mons()[9]], [10, {"species": 19, "min_level": 7, "max_level": 18, "percent": 10, "score": 50}])
	var host: Gen2ModHost = Gen2ModHost.instance()
	host.set_target_game(data.id)
	assert_true(host.patch_treemon_set(&"mod", 1, {"rare": [{"species": 151, "min_level": 9, "max_level": 9, "percent": 100}]})["ok"])
	assert_true(host.patch_bug_contest_mon(&"mod", 9, {"species": 251})["ok"])
	assert_true(host.patch_roaming_mon(&"mod", 0, {"species": 16})["ok"])
	assert_eq([data.treemon_set(1)["rare"][0]["species"], data.treemon_set(1)["common"].size(), data.bug_contest_mons()[9]["species"]], [151, 6, 251])
	assert_eq(data.world_roaming_mons().slice(0, 2), [{"species": 16, "level": 40}, {"species": 244, "level": 40}])
