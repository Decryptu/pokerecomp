extends GutTest
## A flash image spelled from `savedata.c` rather than read out of [Gen4SramImage], and data no cartridge gave.

const COPY: int = 0x40000
const SHAPES: Dictionary = { ## The two blocks' first byte and size, and the size of the footer that ends them.
	RomRegistry.DIAMOND: [[0, 0xC100], [0xC100, 0x121E0], 20], RomRegistry.PLATINUM: [[0, 0xCF2C], [0xCF2C, 0x121E4], 20],
	RomRegistry.HEARTGOLD: [[0, 0xF628], [0xF700, 0x12310], 16],
}
const TRAINER_AT: Dictionary = {RomRegistry.DIAMOND: 0x64, RomRegistry.PLATINUM: 0x68, RomRegistry.HEARTGOLD: 0x64} ## `TrainerInfo`, a name first.
const PLACE_AT: Dictionary = {RomRegistry.DIAMOND: 0x1238, RomRegistry.PLATINUM: 0x1280, RomRegistry.HEARTGOLD: 0x1234}
const DEX_AT: Dictionary = {RomRegistry.DIAMOND: 0x12DC, RomRegistry.PLATINUM: 0x1328, RomRegistry.HEARTGOLD: 0x12B8} ## `Pokedex`, its magic first.
const FEATURES_AT: Dictionary = {RomRegistry.DIAMOND: 0x2584, RomRegistry.PLATINUM: 0x27C4, RomRegistry.HEARTGOLD: 0x22B0}
const ATHLETICS_AT: int = 0xD9D4 ## `PokeathlonSave`
const STATUES_AT: int = 0xBA4C ## `PokeathlonSave_FriendshipRecords`
const LIFT: int = 2
const TOWN: int = 1
const POTION: int = 17
const BALL: int = 4
const MACHINE: int = 328
const KEY: int = 428


func before_each() -> void:
	Gen4Mon._growth.clear()


func after_all() -> void:
	Gen4Mon._growth.clear()


func _data(game: StringName) -> GameData:
	var data := GameData.new()
	data.id = game
	data.generation = RomRegistry.GEN4
	data.sha1 = RomRegistry.sha1_for(game)
	for number: int in range(1, 494):
		data._species.append({"name": "MON%d" % number, "growth_rate": 0, "gender_ratio": 127, "friendship": 70, "abilities": [65, 66], "learnset": [{"level": 1, "move": 33}],
			"stats": {"hp": 50, "attack": 60, "defense": 70, "speed": 80, "sp_attack": 90, "sp_defense": 100}})
	for number: int in range(1, 60):
		data._moves.append({"name": "MOVE%d" % number, "pp": 35})
	for number: int in range(1, 468):
		var pocket: int = {BALL: Gen4Bag.Pocket.BALLS, MACHINE: Gen4Bag.Pocket.MACHINES, KEY: Gen4Bag.Pocket.KEY_ITEMS, POTION: Gen4Bag.Pocket.MEDICINE}.get(number, Gen4Bag.Pocket.ITEMS)
		data._items.append({"name": "ITEM%d" % number, "pocket": pocket, "importance": int(number == KEY), "unused": number == 467})
	data._claim_section("headers")
	for map: int in 3:
		data._world_headers["0:%d" % map] = {"matrix": int(map == LIFT), "events": int(map == LIFT), "label": map + 5, "name": "Place %d" % map}
	var growth := PackedInt32Array(range(101).map(func(level: int) -> int: return level ** 3 if level > 1 else 0))
	data._gen4_files = Gen4Files.from_members({
		&"growtbl": [growth.to_byte_array()], &"zone_event": [_events([]), _events([[3, 6, 0xFFF, 0x100]])],
		&"map_matrix": [PackedByteArray([2, 1, 1, 0, 0, 0, 0, TOWN, 0, 1, 0, 1, 0]), PackedByteArray([1, 1, 0, 0, 0, 2, 0])],
		&"table/berry_patches": [_blank(4 * 3)], &"table/honey_trees": [_blank(4 * 21)], &"table/roamer_routes": [PackedInt32Array(range(30)).to_byte_array()],
	})
	data._gen4_texts = {Gen4Records.bank_number(game, &"nature_names"): PackedStringArray(range(25).map(func(nature: int) -> String: return "Nature %d" % nature))}
	return data


func _events(warps: Array) -> PackedByteArray: ## A map with [param warps] alone, `[x, z, map, warp]`.
	var out := PackedByteArray()
	out.resize(16 + warps.size() * 12)
	out.encode_u32(8, warps.size())
	for index: int in warps.size():
		for part: int in 4:
			out.encode_u16(12 + index * 12 + part * 2, warps[index][part])
	return out


func _crc(bytes: PackedByteArray) -> int:
	var out: int = 0xFFFF
	for byte: int in bytes:
		var mix: int = out >> 8 ^ byte
		mix ^= mix >> 4
		out = (out << 8 ^ mix << 12 ^ mix << 5 ^ mix) & 0xFFFF
	return out


func _image(game: StringName, copies: Array) -> PackedByteArray: ## For each copy its two blocks' `[save, block]` counters; an empty one is not there.
	var raw := PackedByteArray()
	raw.resize(COPY * 2)
	var footer: int = SHAPES[game][2]
	for copy: int in copies.size():
		for block: int in 2:
			if (copies[copy][block] as Array).is_empty():
				continue
			var at: int = copy * COPY + int(SHAPES[game][block][0])
			var size: int = SHAPES[game][block][1]
			var end: int = at + size - footer
			raw.encode_u32(end, copies[copy][block][0])
			raw.encode_u32(at + size - 12, size)
			raw.encode_u32(at + size - 8, 0x20060623)
			raw[at + size - 4] = block
			if footer == 20:
				raw.encode_u32(end + 4, copies[copy][block][1])
			raw.encode_u16(at + size - 2, _crc(raw.slice(at, end)))
	return raw


func _whole(count: int) -> Array: ## A copy both of whose blocks one save wrote.
	return [[count, count], [count, count]]


func _blank(size: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(size)
	return out


func _state(game: StringName, data: GameData) -> Gen4State:
	var state := Gen4State.new(game)
	state.player_name = "Zoé"
	state.rival_name = "Rémi"
	state.gender = 1
	state.trainer_id = 0xCAFE1234
	state.money = 54321
	state.coins = 50000
	state.badges = 0x8105 if game == RomRegistry.HEARTGOLD else 0x05
	state.play_seconds = 999 * 3600 + 59
	state.options = {"text_speed": 2, "battle_scene": 1, "battle_style": 1, "sound": 1, "button_mode": 2, "frame": 19}
	state.set_flag(2400)
	state.set_variable(0x4030, 393)
	var owner: Dictionary = {"ot_id": 0xCAFE1234, "ot_name": "Zoé", "ot_gender": 1}
	state.party.assign([Gen4Mon.create(data, 25, 42, state.random, owner.merged({"nickname": "Éclair", "item": POTION})), Gen4Mon.create(data, 386, 7, state.random, owner)])
	for box: int in 18:
		state.boxes.append(range(30).map(func(_slot: int) -> Dictionary: return {}))
	state.boxes[17][29] = Gen4Mon.create(data, 201, 9, state.random, owner)
	state.bag[Gen4Bag.Pocket.MEDICINE] = [[POTION, 999]]
	state.bag[Gen4Bag.Pocket.BALLS] = [[BALL, 3]]
	state.registered = [KEY, 0]
	var dex: Dictionary = _dex(game)
	for species: int in dex["genders"]:
		state.dex_seen[species] = true
	state.dex_caught = {25: true}
	state.place = {"map": TOWN, "x": 40, "z": 9, "y": 0, "facing": 2}
	state.extra = {
		"dex": dex, "records": {0: 77, 5: 4321, 90: 12}, "started": [26, 12, 25], "completed": [27, 1, 2, 3, 4],
		"trainer_case": {"polish": [0, 199, 1, 2, 3, 4, 5, 6]}, "storage": {"current": 17, "names": ["Été"] + range(2, 19).map(func(box: int) -> String: return "BOX %d" % box)},
		"apricorns": {2: 99, 6: 1}, "kurt": [3, 12], "battle_points": 1234, "groups": _noise(6 * 44), "chatot_cry": _noise(1000),
	}
	state.extra["frontier"] = { # Asleep in the fourth battle beside a partner.
		"stats": [55, 7, 9999], "rooms": [1, 0, 3, 0, 0, 0], "flags": 0x500, "trophies": 3, "trophies_tried": 4, "seed": 0xCAFEBABE,
		"tower": {"mode": 2, "next": 4, "seed": 0x89ABCDEF, "partner": 3, "slots": [1, 0], "trainers": range(100, 114), "kept": true, "partners": [{}, {}, {}, {
			"sets": [350, 949], "spares": true, "party": [{"ot_id": 0xFEDCBA98, "personality": 5}, {"ot_id": 0xFEDCBA98, "personality": 0xFFFFFFFE}]}]},
	}
	state.extra["field"] = _field(game, state.boxes[17][29])
	if game == RomRegistry.HEARTGOLD:
		state.extra.merge(_johto())
		state.party[1]["aprijuice"] = [104, -127, 0, 33, -1]
	if game == RomRegistry.HEARTGOLD:
		state.extra.merge(_athletics())
	else:
		state.extra["underground"] = _underground()
		state.extra["tablet"] = "GRACIDEA"
		state.extra["television"] = _noise(0xB88 if game == RomRegistry.DIAMOND else 0xBC8)
	return state


func _noise(count: int) -> String: ## What is kept as the cartridge has it.
	return Marshalls.raw_to_base64(PackedByteArray(range(count).map(func(index: int) -> int: return index * 7 & 0xFF)))


func _underground() -> Dictionary: ## What [Gen4SramUnderground] moves.
	var goods: Array = range(Gen4SecretBase.MOST_GOODS).map(func(index: int) -> Variant: return [7 + index, 10 + index % 12, 20, 199 - index] if index != 3 else null)
	var boulders: Array = range(Gen4SecretBase.MOST_BOULDERS).map(func(index: int) -> Variant: return [20, 12 + index % 6 * 2] if index % 5 != 0 else null)
	return {
		"goods": range(1, 1 + Gen4Underground.PC_SLOTS).map(func(slot: int) -> int: return slot % 138 + 1), "bag": [7, 20], "traps": range(1, 1 + Gen4Underground.SLOTS), "treasures": [11, 59],
		"spheres": [[1, 99], [5, 3]], "spots": range(Gen4Underground.MOST_SPOTS).map(func(index: int) -> Array: return [33 + index, 478 - index]), "spawned": [[31, 478, 65], [1, 256, 255]],
		"laid": range(Gen4Underground.MOST_LAID).map(func(index: int) -> Array: return [33 - index, 255 + index, 256 - index]), "buried": [[5, 300, 100, 99, 0], [1, 33, 478, 1, 99]],
		"flag_owners": [{"name": "Rémi", "id": 0xFEDCBA98, "language": 3, "game": 12}, {"name": "Zoé", "id": 1, "language": 2, "game": 10}], "plates": 0x8001, "steps": 99, "seed": 0xCAFEBABE, "spawn": false, "mined": true,
		"record": {
			"score": 0, "people_met": 1, "gifts_given": 2, "flags_stolen": 3, "spheres_dug": 999999, "fossils_dug": 5, "others_dug": 6, "traps_hit": 7, "traps_triggered": 8, "helped": 9,
			"gifts_received": 10, "flags_lost": 11, "flags_recovered": 12, "base_moved": 13, "flags_captured": 50,
		},
		"base": {"active": true, "x": 300, "z": 261, "way": 3, "goods": goods, "boulders": boulders},
	}


func _athletics() -> Dictionary: ## What [Gen4SramAthletics] moves.
	var kept: Dictionary = Gen4Athletics.fresh()
	kept["courses"][4] = {"scores": [150, 120, 185], "total": 455, "mons": [
		{"species": 493, "form": 17, "gender": 2, "shiny": 1, "personality": 0xFEDCBA98}, {"species": 25, "form": 0, "gender": 1, "shiny": 0, "personality": 5},
		{"species": 201, "form": 27, "gender": 2, "shiny": 0, "personality": 0},
	]}
	kept["medals"] = {1: 1, 25: 0x1F, 493: 0x12}
	kept["solo"][9] = {"rows": [{"score": 9, "mons": [[25, 0], [201, 27], [493, 17]]}, {"score": 3, "mons": [[25, 0], [201, 27], [1, 0]]}], "times": 1234567}
	kept["link"][0] = {"rows": [{"score": 2200, "mons": [[1, 0], [2, 0], [3, 0]], "trainer_id": 0xFFFF0001, "name": "Rémi", "language": 3}], "times": 1}
	kept["firsts"] = range(990, 1000)
	kept["counters"] = range(100000, 100000 + Gen4Athletics.COUNTERS)
	kept["statues"] = [{"species": 25, "gender": 1, "form": 0}, {"species": 201, "gender": 2, "form": 27}]
	return {Gen4Athletics.KEY: kept, "athlete_points": 98765, "data_cards": [0, 9, 26], "athlete_prizes": [2, 11]}


func _johto() -> Dictionary: ## What [Gen4SramJohto] moves.
	var pot: Dictionary = {"berry": 62, "stage": 3, "stage_left": 5000, "dry_left": 59, "turns": 9, "yield": 300, "moisture": 100, "rating": 5, "mulch": 4}
	return {
		"gear": {
			"app": 2, "near": true, "dial": [17, 240], "skin": 5, "cards": 4, "maps": 2, "numbers": [0, 74, 16], "triggers": {0: 1, 12: 1}, "rematches": {16: true, 74: true},
			"gifts": {3: 535}, "presents": [[POTION, 1], [150, 5]], "savings": 999999, "bought": [0, 8], "kenji_days": 6, "kenji_ready": true, "recent": [[9, 8, 7, 6], [], [74]],
			"memos": {60: {"signs": [7, -1, 0, -1], "words": [-1, 0, 1200, -1]}, 500: {"signs": [-1, -1, -1, -1], "words": [5, -1, -1, -1]}},
		},
		"juice": {
			"servings": 2, "blend": [6, 0, 3], "start": 70000, "last": 69950, "since": 99, "told": 3, "value": 540, "mild": 255, "flavours": [63, 0, 28, 9, 0],
			"received": [{"trainer_id": 0xFEDCBA98, "gender": 1, "language": 2, "version": 8, "name": "Zoé", "value": 10, "mild": 1, "flavours": [1, 2, 3, 4, 5]}],
		},
		"pots": {"pots": range(4).map(func(number: int) -> Dictionary: return pot if number == 3 else Gen4BerryGrowth.bare()), "since": 1798325999},
		"picked_trees": [0, 30],
		"togepi": 0x9ABCDEF0, "togepi_gender": 1,
		"battle_greeting": "0400050034120000",
		"safari": {
			"waiting": 3, "since": 60000, "unlocked": 4, "levels": range(244, 256), "news": [11, 0],
			"areas": range(6).map(func(place: int) -> Dictionary: return {"area": 11 - place, "objects": range(place * 6).map(func(index: int) -> Array: return [index % 24, index, 16, 31 - index])}),
		},
	}


func _field(game: StringName, mon: Dictionary) -> Dictionary: ## What [Gen4SramField] moves.
	var wild: Dictionary = {"species": 144, "level": 60, "personality": 0x89ABCDEF, "hp": 77, "status": 8, "ivs": [31, 0, 1, 2, 3, 30], "route": 12}
	var slots: int = Gen4SramField.WANDERERS[Gen4Layout.family(game)][1]
	var out: Dictionary = {
		"daily": 0xFEDCBA98, "repel": 250, "radar_charge": 50, "flute": 2, "swarms": true, "daycare": {"mons": [{"mon": mon, "steps": 70000}], "egg": 0xDEADBEEF, "steps": 254},
		"roamers": {"list": range(slots).map(func(slot: int) -> Dictionary: return wild if slot == slots - 1 else {}), "now": 5, "before": 342},
	}
	if game != RomRegistry.HEARTGOLD:
		out["patches"] = range(3).map(func(patch: int) -> Dictionary: return {"berry": patch + 62, "stage": 3, "stage_left": 5000, "dry_left": 59, "turns": 9, "yield": 300, "moisture": 100, "rating": 5, "mulch": patch, "grows": patch == 1})
		out["honey"] = {"trees": range(21).map(func(tree: int) -> Dictionary: return {"minutes": 1440 - tree, "group": tree % 4, "slot": 5, "shakes": 3}), "last": 20}
		out.merge({"garden": [15], "chains": [[25, 40], [133, 12]]})
	return out


func _dex(game: StringName) -> Dictionary: ## How each species was met, as [Gen4PokedexRecords] keeps it.
	var forms: Dictionary = {201: [3, 27, 0], 386: [2, 0, 3], 422: [1, 0], 423: [1], 412: [2, 0, 1]}
	if game != RomRegistry.DIAMOND:
		forms.merge({479: [5, 0, 2, 1, 4, 3], 492: [0, 1], 487: [1]})
	if game == RomRegistry.HEARTGOLD:
		forms[172] = [2, 0]
	var genders: Dictionary = {25: 1, 327: 2}
	for species: int in forms:
		genders[species] = species & 3
	return {
		"obtained": true, "national": false, "forms": true, "languages": false, "genders": genders, "met_forms": forms, "spinda": 0xCAFE1234, "met_languages": {25: 0x22},
		"letters": [27] if game == RomRegistry.HEARTGOLD else [3, 27, 0],
	}


func _slot(state: Gen4State, data: GameData) -> Gen2SaveData: ## As the slot's file gives it back.
	var save := Gen2SaveData.new()
	save.game_id = data.id
	save.rom_sha1 = data.sha1
	save.slot = 0
	state.store_in(save)
	save.gen4 = JSON.parse_string(JSON.stringify(save.gen4))
	return save


func test_the_footers_say_which_copy_of_each_block_is_the_game() -> void:
	var torn: Array = [[8, 8], []]
	for game: StringName in SHAPES:
		var family: StringName = Gen4Layout.family(game)
		var rows: Array = [[[_whole(6), _whole(7)], [1, 1]], [[_whole(8), _whole(7)], [0, 0]], [[_whole(0), _whole(0xFFFFFFFF)], [0, 0]], [[[[], []], _whole(7)], [1, 1]], [[_whole(7), torn], [0, 0]]]
		if game != RomRegistry.HEARTGOLD:
			rows.append([[_whole(7), [[7, 8], [6, 6]]], [1, 0]]) # A save that found the boxes unchanged.
		for row: Array in rows:
			var image := Gen4SramImage.new(_image(game, row[0]), family)
			assert_eq([image.refusal, image.copies], ["", row[1]], "%s %s" % [game, row[0]])
		assert_ne(Gen4SramImage.new(_image(game, [torn, [[], [7, 7]]]), family).refusal if game == RomRegistry.HEARTGOLD else "none", "")
		assert_ne(Gen4SramImage.new(_image(game, []), family).refusal, "")
		assert_ne(Gen4SramImage.new(_image(game, [_whole(1)]).slice(0, COPY), family).refusal, "")


func test_another_games_save_is_named() -> void:
	for of: StringName in SHAPES:
		for on: StringName in SHAPES:
			var refusal: String = Gen4SramImage.new(_image(of, [_whole(6), _whole(7)]), Gen4Layout.family(on)).refusal
			assert_eq(refusal, "" if of == on else "it is a save from %s" % Gen4SramImage.OWNERS[Gen4Layout.family(of)], "%s on %s" % [of, on])


func test_a_game_exported_over_an_image_comes_back_and_the_save_it_followed_stays() -> void:
	for game: StringName in SHAPES:
		var data: GameData = _data(game)
		var state: Gen4State = _state(game, data)
		state.bag[Gen4Bag.Pocket.ITEMS] = [[Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER, 1]]
		var base: PackedByteArray = _image(game, [_whole(7), _whole(6)])
		var out: Dictionary = Gen2SramAdapter.export_bytes(_slot(state, data), base, data)
		assert_true(out["ok"], out["message"])
		var raw: PackedByteArray = out.get("raw", base)
		assert_eq(raw.slice(0, COPY), base.slice(0, COPY), "The save it followed is untouched.")
		var trainer: int = COPY + int(TRAINER_AT[game])
		assert_eq([Gen4Text.decode(raw.slice(trainer, trainer + 16)), raw.decode_u32(trainer + 20)], ["Zoé", 54321], game)
		if game == RomRegistry.HEARTGOLD:
			assert_eq(raw.decode_u32(COPY + 0xF700 + 0x12004), 0x3FFFF, "Its next save writes every box, the other copy having none of these.")
		var back: Dictionary = Gen2SramAdapter.import_bytes(game, data.sha1, 0, raw, data)
		assert_true(back["ok"], back["message"])
		if not back["ok"]:
			continue
		var played := Gen4State.from_dict(back["save"].gen4)
		state.bag[Gen4Bag.Pocket.ITEMS] = []
		for key: String in ["player_name", "rival_name", "gender", "trainer_id", "money", "coins", "badges", "play_seconds", "options", "bag", "registered", "dex_seen", "dex_caught", "place", "flags", "vars"]:
			assert_eq_deep(played.get(key), state.get(key))
		for key: String in ["dex", "records", "started", "completed", "battle_points", "groups", "chatot_cry"]:
			assert_eq_deep(played.extra[key], state.extra[key])
		if game == RomRegistry.HEARTGOLD:
			assert_eq([played.extra["apricorns"], played.extra["kurt"], played.party[1]["aprijuice"], played.party[0].has("aprijuice")], [{2: 99, 6: 1}, [3, 12], [104, -127, 0, 33, -1], false])
			for key: String in _johto():
				assert_eq_deep(played.extra[key], state.extra[key])
			for key: String in _athletics():
				assert_eq_deep(played.extra[key], state.extra[key])
		else:
			assert_eq([played.extra["television"], played.extra["tablet"]], [state.extra["television"], "GRACIDEA"])
			for key: String in _underground():
				assert_eq_deep(played.extra["underground"][key], _underground()[key])
		var frontier: Dictionary = played.extra["frontier"]
		for key: String in ["rooms", "flags", "trophies", "trophies_tried", "seed"]:
			assert_eq_deep(frontier[key], state.extra["frontier"][key])
		if game != RomRegistry.DIAMOND:
			assert_eq(frontier["stats"].slice(0, 4), [55, 7, 9999, 0], game)
		for key: String in ["mode", "next", "seed", "partner", "slots", "trainers", "kept"]:
			assert_eq_deep(frontier["tower"][key], state.extra["frontier"]["tower"][key])
		assert_eq_deep(frontier["tower"]["met"], {"trainer_id": 0xFEDCBA98, "sets": [350, 949], "spares": true, "personalities": [5, 0xFFFFFFFE]})
		var place: Dictionary = played.extra["field"]
		assert_eq(place["daycare"]["mons"][0]["mon"]["personality"], state.boxes[17][29]["personality"])
		place["daycare"]["mons"][0]["mon"] = state.boxes[17][29]
		for key: String in state.extra["field"]:
			assert_eq_deep(place[key], state.extra["field"][key])
		assert_eq([played.extra.trainer_case.polish, played.extra.storage.current, played.extra.storage.names], [[0, 199, 1, 2, 3, 4, 5, 6], 17, state.extra.storage.names])
		for pair: Array in [[played.party[0], state.party[0]], [played.party[1], state.party[1]], [played.boxes[17][29], state.boxes[17][29]]]:
			for field: String in ["species", "nickname", "personality", "ot_id", "ot_name", "item", "ivs", "moves", "pp", "exp", "level", "ability", "stats", "hp"]:
				assert_eq(pair[0][field], pair[1][field], "%s's %s" % [game, field])


func _victory(number: int) -> Dictionary: ## As the machine keeps it, with its youngest member's nickname given.
	var first: Dictionary = {"egg": false, "species": number, "level": 60, "form": 0, "personality": 0xFEDCBA98, "ot_id": 0xCAFE1234, "nickname": "MON%d" % number, "ot_name": "Zoé", "moves": [1, 2, 3, 4]}
	return {"number": number, "date": [26, 12, number % 28 + 1], "team": [first, first.merged({"species": 201, "form": 27, "nickname": "Éclair", "moves": [5, 0, 0, 0]}, true)]}


func _exported(game: StringName, data: GameData, state: Gen4State, over: PackedByteArray) -> PackedByteArray:
	var out: Dictionary = Gen2SramAdapter.export_bytes(_slot(state, data), over, data)
	assert_true(out["ok"], "%s: %s" % [game, out["message"]])
	return out.get("raw", over)


func _imported(game: StringName, data: GameData, raw: PackedByteArray) -> Dictionary:
	return Gen4State.from_dict(Gen2SramAdapter.import_bytes(game, data.sha1, 0, raw, data)["save"].gen4).extra


func _holds(raw: PackedByteArray, at: int, size: int, number: int) -> bool: ## `SaveCheckFooter`
	var end: int = at + size
	return [raw.decode_u32(end), raw.decode_u32(end + 8), raw.decode_u16(end + 12), raw.decode_u16(end + 14)] == [0x20060623, size, number, _crc(raw.slice(at, end + 14))]


func test_the_hall_of_fame_lies_behind_the_blocks_in_both_copies() -> void:
	for game: StringName in SHAPES:
		var data: GameData = _data(game)
		var state: Gen4State = _state(game, data)
		state.extra["hall_of_fame"] = range(2, 32).map(_victory)
		state.set_flag(0x964)
		var raw: PackedByteArray = _exported(game, data, state, _image(game, [_whole(7)]))
		var at: int = 0x23000 if game == RomRegistry.HEARTGOLD else 0x20000
		for copy: int in 2:
			var here: int = at + copy * COPY
			assert_true(_holds(raw, here, 0x2AB0, 0), "%s's footer" % game)
			assert_eq([raw.decode_u32(here + 0x2AB4), raw.decode_u32(here + 0x2AA8), raw.decode_u32(here + 0x2AAC)], [1, 1, 31], "Written once; the next goes behind the 31st, which took the first place.")
			assert_eq([raw.decode_u16(here), raw.decode_u16(here + 0x16C), raw[here + 0x3C + 3], raw.decode_u16(here + 0x168)], [31, 2, 27, 26])
		assert_eq_deep(_imported(game, data, raw)["hall_of_fame"], state.extra["hall_of_fame"])
		assert_eq(_exported(game, data, state, raw).slice(at, at + 0x3000), raw.slice(at, at + 0x3000), "Nothing new is not written again.")
		state.extra["hall_of_fame"] = range(3, 33).map(_victory)
		raw = _exported(game, data, state, raw)
		raw[at + 5] ^= 0xFF
		assert_eq([raw.decode_u32(at + COPY + 0x2AB4), _imported(game, data, raw)["hall_of_fame"][-1]["number"]], [2, 32], "One good copy is enough.")
		state.set_flag(0x964, false)
		assert_false(_imported(game, data, _exported(game, data, state, raw)).has("hall_of_fame"), "What is left there is another game's.")


func test_the_battle_halls_streaks_change_copies_and_keys() -> void:
	for game: StringName in [RomRegistry.PLATINUM, RomRegistry.HEARTGOLD]:
		var data: GameData = _data(game)
		var state: Gen4State = _state(game, data)
		var first: Dictionary = {0: {25: 170, 493: 9999}, 2: {1: 3}}
		state.extra["frontier"]["hall_records"] = first
		var raw: PackedByteArray = _exported(game, data, state, _image(game, [_whole(7)]))
		var at: int = 0x26000 if game == RomRegistry.HEARTGOLD else 0x23000
		var misc: int = COPY + (0x2064 if game == RomRegistry.HEARTGOLD else 0x20C4)
		var keys: int = misc + (0x2A8 if game == RomRegistry.HEARTGOLD else 0x75C)
		assert_eq(raw[misc + (0x29B if game == RomRegistry.HEARTGOLD else 0x74D)] & 1, 1, "The chunks are there now.")
		assert_eq([raw.decode_u32(at + COPY), raw.decode_u32(keys + 20), raw[keys + 40]], [raw.decode_u32(keys), 0, 1])
		assert_eq([raw.decode_u16(at + COPY + 4 + 50), raw.decode_u16(at + COPY + 4 + 986), raw.decode_u16(at + COPY + 4 + 1982)], [170, 9999, 3])
		for chunk: Array in [[at, 0xBA0, 1], [at + COPY, 0xBA0, 1], [at + 0x1000, 0x1D50, 2], [at + COPY + 0x7000, 0x1D50, 5]]:
			assert_true(_holds(raw, chunk[0], chunk[1], chunk[2]), "%s's chunk %d" % [game, chunk[2]])
		assert_eq_deep(_imported(game, data, raw)["frontier"]["hall_records"], first)
		var second: Dictionary = first.merged({1: {150: 1}})
		state.extra["frontier"]["hall_records"] = second
		var after: PackedByteArray = _exported(game, data, state, raw)
		assert_eq_deep(_imported(game, data, after)["frontier"]["hall_records"], second)
		assert_false(_imported(game, data, _exported(game, data, _state(game, data), after))["frontier"].has("hall_records"), "Nor does a game without streaks take over these.")
		after[at + COPY + 6] ^= 1
		assert_eq_deep(_imported(game, data, after)["frontier"]["hall_records"], second)
		after[at + 6] ^= 1
		assert_false(_imported(game, data, after)["frontier"].has("hall_records"), "Neither copy holds.")


func _recording(slot: int) -> PackedByteArray: ## As much of a battle of the Vs. Recorder as is read here, under the key 5000 + [param slot].
	var out := PackedByteArray()
	out.resize(0x1D50)
	out.encode_u32(0, 5000 + slot)
	for index: int in 3:
		out.encode_u16(4 + index * 2, [0x12C, 0x139, 0xFFFF][index])
	for field: Array in [[0x18, 1], [0x19, 3], [0x1A, 6], [0x1B, 103], [0x1F, 5 << 1]]:
		out[field[0]] = field[1]
	out.encode_u16(0x20, 201)
	out.encode_u16(0x84, 25)
	out.encode_u16(0x84 + 12, 201)
	out[0x9C + 6] = 27
	out.encode_u16(0xA8, 7)
	out[0xAA] = 15
	out.encode_u16(0xCC, 0xE281)
	out.encode_u64(0xDC, 123456789012)
	out.encode_u16(0xE4, _crc(out.slice(0x84, 0xDC)))
	return out


func _put_recording(raw: PackedByteArray, game: StringName, slot: int) -> void: ## In the second copy of the four chunks, whose keys are in the game's block.
	var at: int = COPY + (0x27000 if game == RomRegistry.HEARTGOLD else 0x24000) + slot * 0x2000
	var made: PackedByteArray = _recording(slot)
	for index: int in made.size():
		raw[at + index] = made[index]
	raw.encode_u16(at + 0x1D5E, _crc(raw.slice(at, at + 0x1D5E)))
	var keys: int = _recording_keys(game) + slot * 4
	raw.encode_u32(keys, 5000 + slot)
	raw[_recording_keys(game) + 37 + slot] = 1
	var size: int = SHAPES[game][0][1]
	raw.encode_u16(COPY + size - 2, _crc(raw.slice(COPY, COPY + size - int(SHAPES[game][2]))))


func _recording_keys(game: StringName) -> int:
	return COPY + (0x2064 + 0x2AC if game == RomRegistry.HEARTGOLD else 0x20C4 + 0x760)


func test_the_vs_recorders_battles_stay_on_the_cartridge_until_they_are_deleted() -> void:
	for game: StringName in [RomRegistry.PLATINUM, RomRegistry.HEARTGOLD]:
		var data: GameData = _data(game)
		var state: Gen4State = _state(game, data)
		state.extra["frontier"]["hall_records"] = {0: {25: 170}}
		state.extra["recorder"] = {"colour": 5, "videos": {}}
		state.extra["favorite"] = {"species": 201, "form": 27, "egg": true}
		var raw: PackedByteArray = _exported(game, data, state, _image(game, [_whole(7)]))
		for slot: int in 3:
			_put_recording(raw, game, slot)
		var extra: Dictionary = _imported(game, data, raw)
		var videos: Dictionary = extra["recorder"]["videos"]
		assert_eq([extra["recorder"]["colour"], extra["favorite"], videos.keys()], [5, state.extra["favorite"], [0, 1, 2]], game)
		assert_eq([videos[0]["kind"], videos[0]["streak"], videos[0]["number"], videos[0]["team"][0], videos[0]["team"][6]], [15, 7, 123456789012, [25, 0], [201, 27]])
		assert_false(videos[0].has("name"), "One's own is not signed.")
		assert_eq([videos[1]["gender"], videos[1]["month"], videos[1]["appearance"], videos[1]["country"], videos[1]["species"], videos[1]["form"], videos[1]["egg"]], [1, 3, 6, 103, 201, 5, false])
		state.extra["recorder"] = extra["recorder"]
		var after: PackedByteArray = _exported(game, data, state, raw)
		assert_eq(_imported(game, data, after)["recorder"]["videos"].keys(), [0, 1, 2])
		videos.erase(1)
		videos[0]["battle"] = "one that was fought here"
		after = _exported(game, data, state, after)
		assert_eq(_imported(game, data, after)["recorder"]["videos"].keys(), [2])
		var keys: int = _recording_keys(game) - (0 if _newer_is_second(game, after) else COPY)
		assert_eq(range(4).map(func(slot: int) -> int: return after.decode_u32(keys + slot * 4)), [0xFFFFFFFF, 0xFFFFFFFF, 5002, 0])


func _newer_is_second(game: StringName, raw: PackedByteArray) -> bool:
	var footer: int = int(SHAPES[game][0][1]) - int(SHAPES[game][2])
	return raw.decode_u32(COPY + footer) > raw.decode_u32(footer)


func test_time_goes_on_from_where_the_other_game_left_it() -> void: ## 1 March 2026 was a Sunday, day 9556 of the console.
	for game: StringName in SHAPES:
		var data: GameData = _data(game)
		var state: Gen4State = _state(game, data)
		var image: PackedByteArray = _image(game, [_whole(7)])
		assert_false(_imported(game, data, _exported(game, data, state, image))["field"].has("minute"), "A clock that never ran.")
		for at: int in [0x10, 0x18, 0x1C]: # It runs, from the first day of the year 2000.
			image[at] = 1
		var size: int = SHAPES[game][0][1]
		image.encode_u16(size - 2, _crc(image.slice(0, size - int(SHAPES[game][2]))))
		var minute: int = Time.get_unix_time_from_datetime_string("2026-03-01T21:07:00") / 60
		state.extra.get_or_add("field", {}).merge({"minute": minute, "day": minute / 1440}, true)
		var raw: PackedByteArray = _exported(game, data, state, image)
		assert_eq(range(8).map(func(word: int) -> int: return raw.decode_u32(COPY + 0x14 + word * 4)), [26, 3, 1, 0, 21, 7, 0, 9556], game)
		var field: Dictionary = _imported(game, data, raw)["field"]
		assert_eq([field["minute"], field["day"]], [minute, minute / 1440])


func test_the_pal_pad_keeps_the_cartridges_own_account() -> void:
	for game: StringName in SHAPES:
		var data: GameData = _data(game)
		var family: StringName = Gen4Layout.family(game)
		var state: Gen4State = _state(game, data)
		var at: int = {&"diamond": 0x8F10, &"platinum": 0x9BF8, &"heartgold": 0x847C}[family]
		var image: PackedByteArray = _image(game, [_whole(7)])
		var blank: PackedByteArray = image.slice(at, at + Gen4Friends.USER)
		Gen4Friends.new(state, family).register(Gen4Friends.code_of(77), "BOB")
		var raw: PackedByteArray = _exported(game, data, state, image)
		var here: int = at + COPY
		assert_eq([raw.decode_u32(here + 0x40), raw.decode_u32(here + 0x44), raw.decode_u16(here + 0x1C0), raw[here + 0x1EE]], [2 << 11, 77, 0xFFFF, 2], "%s's first friend" % game)
		assert_eq(raw.slice(here, here + Gen4Friends.USER), blank, "The account is not the game's to write.")
		var back := Gen4State.new(game)
		back.extra = _imported(game, data, raw)
		assert_eq([Gen4Friends.new(back, family).given(0), back.extra["friends"]], ["BOB", state.extra["friends"]])
		assert_false(_imported(game, data, _exported(game, data, _state(game, data), image)).has("friends"), "Nobody is not kept.")


func test_where_the_player_lives_on_the_globe_goes_to_the_cartridge_and_back() -> void: # The map is two bits a region, sixteen bytes a country.
	for game: StringName in SHAPES:
		var data: GameData = _data(game)
		var state: Gen4State = _state(game, data)
		var image: PackedByteArray = _image(game, [_whole(7)])
		Gen4Geonet.register(state, Gen4Geonet.JAPAN, 13)
		assert_false(state.extra["geonet"]["abroad"])
		Gen4Geonet.register(state, 2, 0)
		(state.extra["geonet"]["seen"] as Array).push_front([1, 63, Gen4Geonet.Met.TODAY])
		var raw: PackedByteArray = _exported(game, data, state, image)
		var at: int = COPY + {RomRegistry.DIAMOND: 0x96D4, RomRegistry.PLATINUM: 0xA4C0, RomRegistry.HEARTGOLD: 0x8D40}[game]
		assert_eq(raw.slice(at + 4, at + 7), PackedByteArray([1, 2, 0]))
		assert_eq([raw[at + 7 + 15], raw[at + 7 + 16], raw[at + 7 + 102 * 16 + 3]], [1 << 6, 3, 3 << 2], "%s's map" % game)
		assert_eq(raw.decode_u16(at + 0xFF8), 0 if game == RomRegistry.DIAMOND else _crc(raw.slice(at, at + 0xFF8)))
		assert_eq_deep(_imported(game, data, raw)["geonet"], {"country": 2, "region": 0, "abroad": true, "seen": [[1, 63, 1], [2, 0, 3], [103, 13, 3]]})
		assert_false(_imported(game, data, _exported(game, data, _state(game, data), image)).has("geonet"), "Nowhere is not kept.")


func test_a_letter_waits_in_the_day_care_beside_its_reader() -> void:
	for game: StringName in SHAPES:
		var data: GameData = _data(game)
		var state: Gen4State = _state(game, data)
		var guest: Dictionary = Gen4Mon.create(data, 25, 20, state.random, {"ot_id": 0xCAFE1234, "ot_name": "Zoé", "ot_gender": 1})
		Gen4Mail.give(guest, Gen4Mail.create(data, state, 139, 0))
		state.extra["field"]["daycare"]["mons"] = [{"mon": guest, "steps": 1}]
		state.extra["special_ribbons"] = range(50, 64)
		var raw: PackedByteArray = _exported(game, data, state, _image(game, [_whole(7)]))
		var ribbons: int = COPY + int({RomRegistry.DIAMOND: 0x72C0, RomRegistry.PLATINUM: 0x7F10, RomRegistry.HEARTGOLD: 0x6890}[game])
		assert_eq(raw.slice(ribbons, ribbons + 14), PackedByteArray(range(50, 64)))
		var extra: Dictionary = _imported(game, data, raw)
		var back: Dictionary = extra["field"]["daycare"]["mons"][0]["mon"]
		assert_eq([back["mail"], back["item"], extra["special_ribbons"]], [guest["mail"], 139, state.extra["special_ribbons"]], game)
		assert_ne(String(back["mail"]), "")


func test_how_each_species_was_met_lies_where_the_cartridge_looks_for_it() -> void:
	for game: StringName in SHAPES:
		var data: GameData = _data(game)
		var raw: PackedByteArray = Gen2SramAdapter.export_bytes(_slot(_state(game, data), data), _image(game, [_whole(7)]), data)["raw"]
		var at: int = COPY + int(DEX_AT[game])
		assert_eq(raw.slice(at + 0x10C, at + 0x110), PackedByteArray([3, 27, 0, 0xFF]), "%s's Unown" % game)
		assert_eq([raw[at + 0x43], raw[at + 0x83]], [0x02, 0xF3], "Deoxys, behind the last species caught and seen.")
		assert_eq([raw[at + 0x108] & 3, raw[at + 0x109] & 3, raw[at + 0x10A] & 0x3F], [1, 3, 0x12], "Shellos, Gastrodon and Burmy")
		assert_eq(raw.decode_u32(at + 0x104), 0xCAFE1234)
		assert_eq([raw[at + 0x84 + 3] & 1, raw[at + 0xC4 + 3] & 1], [1, 0], "Pikachu's females came first.")
		assert_eq(raw[at + int({RomRegistry.DIAMOND: 0x12A, RomRegistry.PLATINUM: 0x141, RomRegistry.HEARTGOLD: 0x15D}[game])], 0x22)
		assert_eq(raw[at + int({RomRegistry.DIAMOND: 0x128, RomRegistry.PLATINUM: 0x318, RomRegistry.HEARTGOLD: 0x334}[game])], 1)
		if game != RomRegistry.DIAMOND:
			assert_eq(raw.decode_u32(at + (0x31C if game == RomRegistry.PLATINUM else 0x338)) & 0x3FFFF, 5 | 2 << 6 | 1 << 9 | 4 << 12 | 3 << 15, "Rotom")
		if game == RomRegistry.HEARTGOLD:
			assert_eq([raw[at + 0x128], raw[at + 0x129], raw[at + 0x33E] & 0x3F], [27, 0xFF, 0x32], "The letters caught, and Pichu")


func test_the_pokeathlon_lies_where_the_cartridge_looks_for_it() -> void:
	var data: GameData = _data(RomRegistry.HEARTGOLD)
	var raw: PackedByteArray = Gen2SramAdapter.export_bytes(_slot(_state(RomRegistry.HEARTGOLD, data), data), _image(RomRegistry.HEARTGOLD, [_whole(7)]), data)["raw"]
	var at: int = COPY + ATHLETICS_AT
	assert_eq([raw.decode_u16(at + 4 * 0x2C + 6), raw.decode_u32(at + 4 * 0x2C + 8), raw.decode_u32(at + 4 * 0x2C + 12)], [455, 493 | 17 << 9 | 2 << 14 | 1 << 16, 0xFEDCBA98], "The Jump Course")
	assert_eq([raw[at + 0xDC + 24], raw[at + 0xDC + 492]], [0x1F, 0x12], "Medals")
	assert_eq([raw.decode_u16(at + 0x2CC + 9 * 0x2C), raw.decode_u16(at + 0x2CC + 9 * 0x2C + 16), raw.decode_u16(at + 0x2CC)], [9, 0xFFFF, 0xFFFF], "Scores, and none")
	assert_eq([raw.decode_u32(at + 0x484 + 0x2C), raw.decode_u32(at + 0xB00 + 28 * 4), raw.decode_u32(at + 0xB74)], [0xFFFF0001, 100028, 98765])
	assert_eq([raw.decode_u32(at + 0xB78), raw.decode_u16(at + 0xB7C)], [1 | 1 << 9 | 1 << 26, 1 << 2 | 1 << 11])
	assert_eq([raw.decode_u32(COPY + STATUES_AT), raw.decode_u32(COPY + STATUES_AT + 8)], [25 | 1 << 16, 0])


func test_a_gym_stands_as_it_was_left() -> void: ## `PersistedMapFeatures`, before the rival's name.
	var halls: Dictionary = {
		RomRegistry.PLATINUM: [["pastoria", {"pressed": 2}, 1], ["canalave", {"there": 0xA5A5A5}, 3], ["lift", {"floor": 1, "lift": 4, "unused": 0, "league": 1}, 7]],
		RomRegistry.DIAMOND: [["hearthome", {"up": 1}, 2], ["veilstone", {"moved": 0x812}, 4]],
		RomRegistry.HEARTGOLD: [["vermilion", {"switches": [3, 8], "open": [1, 0]}, 3], ["blackthorn", {"at": [[13, 75, 0], [9, 58, 1], [14, 32, 3]]}, 6]],
	}
	for game: StringName in halls:
		var data: GameData = _data(game)
		var at: int = COPY + int(FEATURES_AT[game])
		for hall: Array in halls[game]:
			var state := Gen4State.new(game)
			state.place = {"map": 0, "x": 0, "z": 0, "y": 0, "facing": 0}
			var record: Dictionary = {"what": hall[0], "kept": hall[1]}
			state.extra["field"] = {"features": record.duplicate(true)}
			var raw: PackedByteArray = _exported(game, data, state, _image(game, [_whole(7)]))
			assert_eq(raw.decode_u32(at), hall[2], "%s %s" % [game, hall[0]])
			assert_eq(_imported(game, data, raw)["field"]["features"], record, "%s %s" % [game, hall[0]])


func test_a_species_without_records_was_met_as_the_one_the_player_has() -> void:
	for game: StringName in SHAPES:
		var data: GameData = _data(game)
		var state: Gen4State = _state(game, data)
		state.extra["dex"] = {"obtained": true}
		state.party[1].merge({"form": 2, "personality": 0}, true)
		var met: Callable = func(from: PackedByteArray) -> Array:
			var dex: Dictionary = Gen2SramAdapter.import_bytes(game, data.sha1, 0, from, data)["save"].gen4["extra"]["dex"]
			return [386, 423].map(func(species: int) -> Array: return [dex["met_forms"].get(species), dex["genders"].get(species)])
		var raw: PackedByteArray = Gen2SramAdapter.export_bytes(_slot(state, data), _image(game, [_whole(7)]), data)["raw"]
		assert_eq(met.call(raw), [[[2], 3], [[0], 0]], game)
		state.party.remove_at(1)
		raw = Gen2SramAdapter.export_bytes(_slot(state, data), raw, data)["raw"]
		assert_eq(met.call(raw), [[[2], 3], [[0], 0]], "What the save has of it stays once that one is gone.")
		state.dex_seen.erase(386)
		raw = Gen2SramAdapter.export_bytes(_slot(state, data), raw, data)["raw"]
		assert_eq([met.call(raw)[0], raw[COPY + int(DEX_AT[game]) + 0x43]], [[null, null], 0xFF], "One that was never seen has no forms.")


func test_people_saved_with_a_map_stay_only_for_the_very_game_they_were_saved_with() -> void:
	for game: StringName in SHAPES:
		var data: GameData = _data(game)
		var state := Gen4State.new(game)
		var base: PackedByteArray = _image(game, [_whole(7)])
		var vars: int = 0xD9C + 0x120 * 2 if game == RomRegistry.DIAMOND else 0xDAC + 0x120 * 2 if game == RomRegistry.PLATINUM else 0xDE4 + 0x170 * 2
		var club: int = COPY + vars + (2406 >> 3)
		var special: int = COPY + int(PLACE_AT[game]) + 0x3C
		state.place = {"map": 0, "x": 0, "z": 0, "y": 0, "facing": 0}
		var same: PackedByteArray = Gen2SramAdapter.export_bytes(_slot(state, data), base, data)["raw"]
		assert_eq(same[club] >> 6 & 1, 0, game)
		state.set_flag(30)
		var stirred: PackedByteArray = Gen2SramAdapter.export_bytes(_slot(state, data), base, data)["raw"]
		assert_eq(stirred[club] >> 6 & 1, 1, game)
		state.place = {"map": LIFT, "x": 3, "z": 4, "y": 0, "facing": 1}
		state.extra["field"] = {"places": {"special": Gen4FieldPlaces.place(TOWN, 5, 40, 9)}}
		var lift: PackedByteArray = Gen2SramAdapter.export_bytes(_slot(state, data), base, data)["raw"]
		assert_eq([lift.decode_s32(special), lift.decode_s32(special + 4)], [LIFT, 0], "In the way out of the lift,")
		assert_eq([lift.decode_s32(special - 0x28), lift.decode_s32(special - 0x24)], [TOWN, 5], "which leads where it did.")
		state.set_flag(Gen4FieldFlags.CLUB)
		var rests: PackedByteArray = Gen2SramAdapter.export_bytes(_slot(state, data), base, data)["raw"]
		assert_eq([rests.decode_s32(special), rests.decode_s32(special + 4)], [TOWN, 5], "A challenge goes on where it said.")


func test_who_surfs_or_has_company_goes_on_among_the_people_of_the_map() -> void:
	for game: StringName in SHAPES:
		var data: GameData = _data(game)
		var state := Gen4State.new(game)
		var base: PackedByteArray = _image(game, [_whole(7)])
		var walker := Gen4Object.new()
		walker.id = 3
		walker.map = TOWN
		walker.gfx = 99
		walker.movement = 24
		walker.range_x = 5
		walker.mind[1] = 2
		walker.put(Vector3i(41, 2, 9), Gen4Object.Way.WEST)
		state.set_flag(30)
		state.place = {"map": TOWN, "x": 40, "z": 10, "y": 2, "facing": 3}
		state.extra["field"] = {"player": {"ride": Gen4FieldPlayer.Ride.SURF}, "people": [walker.to_dict()], "weather": 8, "camera": 11}
		var raw: PackedByteArray = _exported(game, data, state, base)
		var place: int = COPY + int(PLACE_AT[game])
		var people: int = COPY + int(Gen4SramWorld.ENTRIES[Gen4Layout.family(game)]["objects"])
		assert_eq([raw.decode_s32(place), raw.decode_s32(place + 8), raw.decode_s32(place + 12), raw.decode_u16(place + 0x66), raw[place + 0x6A]], [TOWN, 40, 10, 8, 11], game)
		assert_eq([raw[people + 8], raw[people + 9], raw.decode_s16(people + 0x26), raw.decode_s16(people + 0x28), raw.decode_s16(people + 0x2A)], [0xFF, 1, 40, 2, 10], "The player comes first.")
		people += Gen4SramPeople.SIZE
		assert_eq([raw[people + 8], raw.decode_u16(people + 0x10), raw.decode_u16(people + 0x12), raw[people + 0x0A], raw[people + 0x0D]], [3, TOWN, 99, 5, Gen4Object.Way.WEST])
		assert_eq(Array(raw.slice(people + 0x30, people + 0x36)), [0, 2, 2, 1, 17, 0], "On the third side of its round.")
		assert_eq(raw.decode_u32(people + Gen4SramPeople.SIZE), 0)
		var back: Dictionary = Gen2SramAdapter.import_bytes(game, data.sha1, 0, raw, data)["save"].gen4
		assert_eq([back["place"], back["extra"]["field"]["player"]["ride"]], [state.place, Gen4FieldPlayer.Ride.SURF])


func test_friends_records_and_the_players_own_sentences_go_to_the_cartridge_and_back() -> void:
	var caught := Gen4Rankings.Record.CAUGHT
	for game: StringName in SHAPES:
		var data: GameData = _data(game)
		var state: Gen4State = _state(game, data)
		var image: PackedByteArray = _image(game, [_whole(7)])
		assert_false(_imported(game, data, _exported(game, data, state, image)).has("rankings"), "Nobody is not kept.")
		var block: PackedByteArray = _blank(Gen4Rankings.SIZE)
		for row: Array in [[0, 2000000, "Dawn"], [1, 456, "Lucas"], [2, 3, "Buck"]]:
			var entry: int = (caught * Gen4Rankings.PLACES + int(row[0])) * Gen4Rankings.ENTRY
			block.encode_u32(entry + 4, row[1])
			for index: int in 8:
				block.encode_u16(entry + 8 + index * 2, Gen4Text.code(String(row[2])[index]) if index < String(row[2]).length() else 0xFFFF)
		state.extra["rankings"] = Marshalls.raw_to_base64(block)
		state.extra["tower_sayings"] = _blank(32).hex_encode().replace("00000000", "0102ABCD")
		state.extra["records"][10 if game == RomRegistry.HEARTGOLD else 9] = 456
		var raw: PackedByteArray = _exported(game, data, state, image)
		var at: int = COPY + {RomRegistry.DIAMOND: 0x806C, RomRegistry.PLATINUM: 0x8D50, RomRegistry.HEARTGOLD: 0x75D8}[game]
		assert_eq(raw.slice(at, at + block.size()), block)
		var length: int = block.size() + {RomRegistry.DIAMOND: 0, RomRegistry.PLATINUM: 4, RomRegistry.HEARTGOLD: 0}[game]
		assert_eq(raw.decode_u16(at + length), 0 if game == RomRegistry.DIAMOND else _crc(raw.slice(at, at + length)), game)
		state.extra = _imported(game, data, raw)
		assert_eq(state.extra["tower_sayings"], "0102abcd".repeat(8))
		var family: StringName = Gen4Layout.family(game)
		var shown: Callable = func() -> Array: return Gen4Rankings.board(state, family, caught, false).map(func(row: Dictionary) -> Array: return [row["rank"], row["name"], row["value"]])
		assert_eq_deep(shown.call(), [[1, "Dawn", 999999], [2, "Zoé", 456], [2, "Lucas", 456], [3, "Buck", 3]])
		Gen4Rankings.remove(state, caught, false, 1)
		assert_eq_deep(shown.call(), [[1, "Dawn", 999999], [2, "Zoé", 456], [3, "Buck", 3]])
		assert_eq(Gen4Rankings.board(state, family, caught, true).size(), 1, "Nobody of the player's group.")


func test_a_floor_of_the_distortion_world_is_entered_from_the_top() -> void:
	var data: GameData = _data(RomRegistry.PLATINUM)
	var state := Gen4State.new(RomRegistry.PLATINUM)
	data._world_headers["0:581"] = data._world_headers["0:0"]
	state.place = {"map": 581, "x": 85, "y": 130, "z": 86, "facing": 0}
	var written: PackedByteArray = Gen2SramAdapter.export_bytes(_slot(state, data), _image(RomRegistry.PLATINUM, [_whole(7)]), data)["raw"]
	var special: int = COPY + int(PLACE_AT[RomRegistry.PLATINUM]) + 0x3C
	assert_eq(range(5).map(func(index: int) -> int: return written.decode_s32(special + index * 4)), [573, -1, 55, 40, Gen4Object.Way.SOUTH])


func test_what_only_a_mod_has_cannot_go_to_a_cartridge() -> void:
	var data: GameData = _data(RomRegistry.PLATINUM)
	var state: Gen4State = _state(data.id, data)
	state.party[0]["item"] = Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER
	assert_false(Gen2SramAdapter.export_bytes(_slot(state, data), _image(data.id, [_whole(7)]), data)["ok"])
	state.extra["field"]["daycare"] = {"mons": [{"mon": state.party[0].duplicate(true), "steps": 3}], "egg": 0, "steps": 0}
	state.party[0]["item"] = 0
	assert_string_contains(Gen2SramAdapter.export_bytes(_slot(state, data), _image(data.id, [_whole(7)]), data)["message"], "mod's item", "nor with a Pokémon at the Day Care")


func test_what_a_game_in_johto_does_not_know_of_stays_on_the_cartridge() -> void:
	var data: GameData = _data(RomRegistry.HEARTGOLD)
	var state: Gen4State = _state(data.id, data)
	var full: PackedByteArray = Gen2SramAdapter.export_bytes(_slot(state, data), _image(data.id, [_whole(7)]), data)["raw"]
	for key: String in ["juice", "pots", "picked_trees", "battle_greeting", "safari"]:
		state.extra.erase(key)
	state.extra["gear"] = {"cards": 6, "maps": 1, "numbers": [0], "triggers": {}}
	var raw: PackedByteArray = Gen2SramAdapter.export_bytes(_slot(state, data), full, data)["raw"]
	var extra: Dictionary = Gen2SramAdapter.import_bytes(data.id, data.sha1, 0, raw, data)["save"].gen4["extra"]
	var wanted: Dictionary = _johto()
	wanted["gear"].merge(state.extra["gear"], true)
	for key: String in wanted:
		assert_eq_deep(extra[key], wanted[key])


func test_the_editor_edits_a_slot_the_cartridge_takes() -> void:
	for game: StringName in SHAPES:
		var data: GameData = _data(game)
		var editor: Gen4SaveEditor = Gen2SaveEditor.open(_slot(_state(game, data), data), data) as Gen4SaveEditor
		assert_eq([editor.box_count(), editor.box_name(0), editor.badge_flags().size(), editor.place_name()], [18, "Été", 16 if game == RomRegistry.HEARTGOLD else 8, "Place 1"])
		editor.state.extra.erase("storage")
		assert_eq(editor.box_name(17), "", "A PC never opened has no names of its own.")
		var results: Array = [
			editor.add_party_member(133, 12), editor.add_box_member(0, 133, 5), editor.remove_box_member(17, 29), editor.set_item_quantity(KEY, 9), editor.set_item_quantity(MACHINE, 500),
			editor.set_item_quantity(POTION, 2), editor.set_coins(60000), editor.set_engine_flag(7, true), editor.set_engine_flag(0, false), editor.set_player_position(Vector2i(0, 0), Vector2i(3, 30)),
		]
		assert_eq(results.filter(func(result: Dictionary) -> bool: return not result["ok"]), [], game)
		var mon: Dictionary = editor.party()[-1]
		for wanted: Array in [[&"male", 3, 1], [&"female", 20, 0]]:
			assert_true(editor.set_gender(mon, wanted[0])["ok"])
			for row: Dictionary in editor.choice_rows(mon):
				if row["title"] in ["Nature", "Shiny"]:
					assert_true(row["apply"].call(wanted[1] if row["title"] == "Nature" else wanted[2])["ok"])
			assert_eq([editor.gender_of(mon), Gen4Mon.nature(mon), Gen4Mon.is_shiny(mon), mon["ability"]], [wanted[0], wanted[1], wanted[2] == 1, 65 + (int(mon["personality"]) & 1)])
		assert_false(editor.set_item_quantity(467, 1)["ok"], "No cartridge has a name for it.")
		assert_false(editor.set_player_position(Vector2i(0, 0), Vector2i(40, 3))["ok"], "The next town's part of the same land.")
		assert_false(editor.set_player_position(Vector2i(0, 9), Vector2i.ZERO)["ok"])
		assert_true(editor.validate()["ok"])
		var out: Dictionary = Gen2SramAdapter.export_bytes(editor.save, _image(game, [_whole(7)]), data)
		var played := Gen4State.from_dict(Gen2SramAdapter.import_bytes(game, data.sha1, 0, out["raw"], data)["save"].gen4)
		assert_eq([played.party.size(), int(played.boxes[0][0]["species"]), played.boxes[17][29], played.coins, played.badges & 0x81, played.place["map"]], [3, 133, {}, 50000, 0x80, 0], game)
		assert_eq([played.bag[Gen4Bag.Pocket.KEY_ITEMS], played.bag[Gen4Bag.Pocket.MACHINES], played.bag[Gen4Bag.Pocket.MEDICINE]], [[[KEY, 1]], [[MACHINE, 99]], [[POTION, 2]]], game)
		assert_true(played.dex_caught.has(133))


func test_the_underground_lies_where_the_cartridge_looks_for_it() -> void:
	var bytes: PackedByteArray = _blank(0x1000)
	bytes.fill(0x5A)
	bytes[Gen4SramUnderground.NEXT_OWNER_AT] = 1
	var block := Gen4SramBlock.new(_data(RomRegistry.PLATINUM), bytes, true)
	Gen4SramUnderground.new(block, 0).run({"underground": _underground()})
	assert_eq(block.bytes.slice(0, 3), PackedByteArray([10, 20, 7]), "a good is its square, then what it is")
	assert_eq([block.bytes.decode_u16(140), block.bytes.decode_u16(142), block.bytes[144], block.bytes[145]], [300, 261, 3, 0x5B], "only the lowest bit says so")
	assert_eq(block.bytes.decode_u32(80 + 4 * 4) & 0xFFFFF, 999999)
	assert_eq(block.bytes.slice(335, 338), PackedByteArray([478 & 0xFF, 1, 65]), "a place's high bits share a byte")
	assert_eq(block.bytes.decode_u32(160), 0xFEDCBA98, "the last flag is before the next one's place")
	assert_eq(block.bytes.decode_u32(160 + 4 * 4), 1, "all the way round")
	assert_eq(block.bytes.slice(2064, 2066), PackedByteArray([2, 3]))
	assert_eq(block.bytes[2464], 200, "counted from 1")
	assert_eq([block.bytes[2479], block.bytes[2480]], [99, 0x5A & 0xEE | 0x10])
	assert_eq([block.bytes[152], block.bytes[1356], block.bytes[1972], block.bytes[2484]], [0x5A, 0x5A, 0x5A, 0x5A], "the gifts, the unused bytes and what comes after")


func test_what_a_slot_never_knew_of_the_underground_stays_on_the_cartridge() -> void:
	var bytes: PackedByteArray = _blank(0x1000)
	bytes.fill(0x5A)
	var block := Gen4SramBlock.new(_data(RomRegistry.DIAMOND), bytes.duplicate(), true)
	Gen4SramUnderground.new(block, 0).run({})
	assert_eq(block.bytes, bytes)
	Gen4SramUnderground.new(block, 0).run({"underground": {"goods": [7]}})
	assert_eq(block.bytes.slice(2064, 2064 + Gen4Underground.PC_SLOTS).count(0), Gen4Underground.PC_SLOTS - 1)
	assert_eq(block.bytes.slice(0, 2064), bytes.slice(0, 2064))


func test_a_game_begun_here_takes_nothing_from_the_one_it_is_exported_over() -> void: # Until 0.1.86 its trainer card showed the other's day at the Pokémon League.
	for game: StringName in [RomRegistry.DIAMOND, RomRegistry.PLATINUM, RomRegistry.HEARTGOLD]:
		var data: GameData = _data(game)
		var begun := Gen4State.new(game)
		begun.player_name = "Ana"
		begun.trainer_id = 1
		begun.place = {"map": TOWN, "x": 40, "z": 9, "y": 0, "facing": 2}
		begun.extra["started"] = [26, 1, 2]
		var over: PackedByteArray = _image(game, [_whole(7)])
		var others: PackedByteArray = _exported(game, data, _state(game, data), over)
		var extra: Dictionary = _imported(game, data, _exported(game, data, begun, others))
		var wanted: Dictionary = _imported(game, data, _exported(game, data, begun, over))
		for kept: Dictionary in [extra, wanted]:
			for drawn_or_wireless: String in [Gen4RecordGroups.KEY, Gen4TrainerHouse.KEY, "pots", "juice"]:
				kept.erase(drawn_or_wireless)
		assert_false(extra.has("completed"))
		assert_eq_deep(extra, wanted)


func test_write_advances_wrapped_counter_past_zero() -> void:
	var family: StringName = Gen4Layout.family(RomRegistry.PLATINUM)
	var image := Gen4SramImage.new(_image(RomRegistry.PLATINUM, [[[0, 0], [0xFFFFFFFF, 0xFFFFFFFF]], [[], []]]), family)
	assert_eq(image.refusal, "")
	image.write()
	var normal_footer: int = COPY + int(SHAPES[RomRegistry.PLATINUM][0][0]) + int(SHAPES[RomRegistry.PLATINUM][0][1]) - int(SHAPES[RomRegistry.PLATINUM][2])
	assert_eq(image.raw.decode_u32(normal_footer), 1)
