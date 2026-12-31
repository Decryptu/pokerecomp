extends GutTest
## A flash image put together here rather than by [Gen5SramImage], and data no cartridge gave.

const COPY: Dictionary = {RomRegistry.WHITE: 0x24000, RomRegistry.BLACK2: 0x26000}
const FOOTER_AT: Dictionary = {RomRegistry.WHITE: 0x23F8C, RomRegistry.BLACK2: 0x25F94}
const TRAINER_AT: int = 0x19400
const HALL_AT: Dictionary = {RomRegistry.WHITE: 0x7C800, RomRegistry.BLACK2: 0x74000}
const OWNER: int = 0xCAFE1234
const TOWN: int = 1
const POTION: int = 17
const KEY: int = 428
const FOREIGN: int = 0x5A
const UNKNOWN: Array[int] = [31, 34, 35, 36, 44, 46, 47] ## Blocks of which a journey keeps nothing.


class Cartridge:
	extends GameData

	func world_map_header(_group: int, number: int) -> Dictionary:
		return {"events": number, "name": "Place %d" % number, "label": number, "matrix": 0}


	func gen4_text(_bank: int) -> PackedStringArray:
		return PackedStringArray(range(130).map(func(index: int) -> String: return "Word %d" % index))


func before_each() -> void:
	Gen4Mon._growth.clear()


func after_all() -> void:
	Gen4Mon._growth.clear()


func _data(game: StringName) -> GameData:
	var data := Cartridge.new()
	data.id = game
	data.generation = RomRegistry.GEN5
	data.sha1 = RomRegistry.sha1_for(game)
	for number: int in range(1, 650):
		data._species.append({"name": "MON%d" % number, "growth_rate": 0, "gender_ratio": 127, "friendship": 70, "abilities": [65, 66, 67], "learnset": [{"level": 1, "move": 33}],
			"stats": {"hp": 50, "attack": 60, "defense": 70, "speed": 80, "sp_attack": 90, "sp_defense": 100}})
	for number: int in range(1, 60):
		data._moves.append({"name": "MOVE%d" % number, "pp": 35})
	for number: int in range(1, 639):
		data._items.append({"name": "ITEM%d" % number, "pocket": {KEY: Gen5Bag.Pocket.KEY_ITEMS, POTION: Gen5Bag.Pocket.MEDICINE}.get(number, Gen5Bag.Pocket.ITEMS), "importance": int(number == KEY)})
	var growth := PackedInt32Array(range(101).map(func(level: int) -> int: return level ** 3 if level > 1 else 0))
	var answers := PackedByteArray()
	answers.resize(30 * Gen5Survey.ANSWER_ROW)
	for question: int in 30:
		answers[question * Gen5Survey.ANSWER_ROW] = question * 5 + 1
	data._gen4_files = Gen4Files.from_members({
		&"growtbl": [growth.to_byte_array()], &"zone_event": [_nobody(), _nobody(), _nobody()], &"gimmick_table": [PackedInt32Array([TOWN, 3]).to_byte_array()],
		&"table/survey_answers": [answers], &"table/one_time_keys": [PackedInt32Array(range(1000, 1008)).to_byte_array()], &"table/key_words": [PackedInt32Array(range(5000, 5018)).to_byte_array()],
		&"table/boulders": [_shorts([TOWN, 7, 2, 0])], Gen5City.ARCHIVE: range(Gen5City.KINDS).map(func(_id: int) -> PackedByteArray: return _shorts(range(1, 25))),
	})
	return data


func _shorts(numbers: Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(numbers.size() * 2)
	for index: int in numbers.size():
		out.encode_u16(index * 2, numbers[index])
	return out


func _nobody() -> PackedByteArray:
	var out := PackedByteArray([8, 0, 0, 0])
	out.resize(16)
	return out


func _crc(bytes: PackedByteArray) -> int:
	var out: int = 0xFFFF
	for byte: int in bytes:
		var mix: int = out >> 8 ^ byte
		mix ^= mix >> 4
		out = (out << 8 ^ mix << 12 ^ mix << 5 ^ mix) & 0xFFFF
	return out


func _image(game: StringName, counts: Array, trainer: int = OWNER, filled: int = 0) -> PackedByteArray: ## `backup_system.c`: a copy for each count.
	var sizes: Array = Gen5SramImage.sizes(Gen5Layout.family(game))
	var copy := PackedByteArray()
	var sums: Array = []
	for size: int in sizes:
		var block := PackedByteArray()
		block.resize(size)
		block.fill(filled)
		if copy.size() == TRAINER_AT:
			block.encode_u32(0x14, trainer)
		sums.append(_crc(block) if filled != 0 or copy.size() == TRAINER_AT else _empty_crc(size))
		block.append_array(_shorts([1, sums[-1]]))
		block.resize((block.size() + 0xFF) / 0x100 * 0x100)
		copy.append_array(block)
	var table: PackedByteArray = _shorts(sums + [0].slice(0, sums.size() % 2))
	assert_eq(copy.size() + table.size(), FOOTER_AT[game], "The footer's place")
	var out := PackedByteArray()
	for count: int in counts:
		out.append_array(copy + table)
		out.append_array(PackedInt32Array([count, FOOTER_AT[game] + 16, 0x31053527]).to_byte_array() + _shorts([0, _crc(table)]))
		out.resize(COPY[game] * (1 if out.size() < COPY[game] else 2))
	out.resize(0x80000)
	return out


static var _of_nothing: Dictionary[int, int] = {}


func _empty_crc(size: int) -> int:
	if not _of_nothing.has(size):
		var bytes := PackedByteArray()
		bytes.resize(size)
		_of_nothing[size] = _crc(bytes)
	return _of_nothing[size]


func _state(game: StringName, data: GameData) -> Gen5State:
	var state := Gen5State.new(game)
	var owner: Dictionary = {"ot_id": OWNER, "ot_name": "Zoé", "ot_gender": 1}
	state.player_name = "Zoé"
	state.rival_name = "Rémi" if game == RomRegistry.BLACK2 else ""
	state.gender = 1
	state.trainer_id = OWNER
	state.money = 54321
	state.badges = 0x85
	state.play_seconds = 999 * 3600 + 59
	state.set_flag(2401)
	state.set_variable(0x4030, 393)
	state.party.assign([Gen5Mon.create(data, 25, 42, state.random, owner.merged({"nickname": "Éclair", "item": POTION})), Gen5Mon.create(data, 646, 70, state.random, owner)])
	state.boxes.assign(range(24).map(func(_box: int) -> Array: return range(30).map(func(_place: int) -> Dictionary: return {})))
	state.boxes[23][29] = Gen5Mon.create(data, 643, 9, state.random, owner)
	state.bag[Gen5Bag.Pocket.MEDICINE] = [[POTION, 999]]
	state.bag[Gen5Bag.Pocket.ITEMS] = [[4, 3], [2, 1]]
	state.dex_seen = {25: true, 201: true, 646: true}
	state.dex_caught = {25: true}
	state.place = {"map": TOWN, "x": 40, "y": 1, "z": 9, "facing": 2}
	state.extra.merge(_everywhere(state.boxes[23][29]), true)
	state.extra.merge(_sequel(state.boxes[23][29]) if game == RomRegistry.BLACK2 else _first(), true)
	state.extra["mailbox"] = range(Gen4Mail.SLOTS).map(func(slot: int) -> String: return _letter(game) if slot == 19 else "")
	state.extra["field"].merge({"repel_item": 77, "n_caught": [0, 15]} if game == RomRegistry.BLACK2 else {"roamers": {"0": {"mood": Gen5FieldRoamers.Mood.AWAKE, "at": 1,
		"ivs": [31, 0, 5, 6, 7, 30], "nature": 24, "personality": 0xFEDCBA98, "hp": 99, "status": 4}}}, true)
	return state


func _letter(game: StringName) -> String:
	var letter := Gen5Mail.new(game)
	letter.type = 11
	letter.writer = "Zoé"
	letter.trainer_id = OWNER
	letter.forms = 25
	return letter.kept()


func _everywhere(mon: Dictionary) -> Dictionary: ## What both pairs keep.
	return {
		"c_gear": true, "last_saved": [2026, 12, 28, 23, 59], "thanked": 3, "passersby": 70000, "keyboards": {"2": 1}, "menu_items": {"1": 2}, "birthday": [2, 29],
		"favourite": {"species": 201, "form": 27, "egg": true, "gender": 1}, "gym_parties": {"7": [25, 646]}, "summary_backs": {"0": true, "1": false}, "battle_box": [mon],
		"storage": {"current": 23, "unlocked": 5, "open": 24, "wallpapers": range(24), "names": range(24).map(func(box: int) -> String: return "Été %d" % box)},
		"shortcuts": [2, 5], "gear_phrases": {"0": {"kind": 1, "line": 2, "words": [1490, 0xFFFF]}},
		"registered_phrases": [{"kind": 0, "line": 1, "words": [0x801, 0xFFFF]}, {"kind": 4, "line": 3, "words": [1490, 1491]}], "greetings": [1, 3],
		"dex": {"national": true, "obtained": true, "mode": 1, "last": 646, "spinda": 0xCAFEBABE, "met": {"25": [3, 1, 0, 1, 0, 5], "201": [4, 0, 1 << 27, 2, 27, 0], "646": [1, 1, 0, 0, 0, 0]}},
		"records": {"0": 77, "70": 123456, "166": 65535}, "badge_dates": {"0": [2026, 12, 25]}, "started": [2026, 12, 25], "completed": [2027, 1, 2, 23, 59],
		"trainer_case": {"signature": Marshalls.raw_to_base64(_shorts(range(0x300))), "nature": 24, "blinks": true}, "look_seen": true, "look": 6, "one_time": {"3": true},
		"unity": {"hobby": 4, "rating": 2, "country": 77, "region": 9, "countries": [0, 255]},
		"survey": {"rank": 2, "question": 9, "answers": [1, 2, 255], "counts": [300, 2, 3], "since": 1798000000, "own": {"0": 3, "28": 5}},
		"entree": {"mons": {"0": [25, 33, 1, 0, 2], "529": [646, 5, 0, 1000, 7]}, "depth": 3, "clearing": 1, "area": Gen5Forest.FIRST},
		"battle_points": 1234, "trial_house": {"last": {"doubles": true, "points": 5000, "team": [{"species": 25, "form": 0, "sex": 1}]}},
		"subway": {"flags": 0x500, "streaks": range(9), "best": range(10, 19), "stages": range(20, 29), "play": {
			"kept": true, "mode": Gen5Subway.Line.SUPER_MULTI, "box": true, "round": 4, "slots": [1, 0], "trainers": range(300, 314),
			"partner": {"index": 3, "spares": true, "trainer_id": 0xFEDCBA98, "sets": [350, 949], "personalities": [5, 0xFFFFFFFE]}}},
		"musical": {"shows": 9, "wins": 3, "total": 500, "last": 4, "program": 2, "props": [0, 99], "fresh": [99], "kinds": [1, 2, 3, 4], "worn": [[3, 12, -90]],
			"gifts": range(10).map(func(seat: int) -> Array: return [seat % 5, seat - 1]), "photo": {"program": 2, "tops": [0, 3], "own": 1, "date": [2026, 12, 25], "title": "Été", "performers":
				range(4).map(func(place: int) -> Dictionary: return {"species": 25 + place, "personality": 0xFEDCBA98, "sex": 1, "shiny": place == 2, "form": place, "name": "Ann", "worn": [[place, 9, -5]]})}},
		"hall_of_fame": [_victory(1), _victory(2)],
		"field": {"daycare": {"mons": [{"mon": mon, "steps": 300}], "egg": true, "seed": "0", "steps": 0}, "refuge": 18, "egg_warmth": 12800, "friendship_steps": 50, "ruins_steps": 7,
			"lit": true, "outbound": {"zone": 2, "facing": 1, "warp": 3, "at": [47, 1, 761], "height": 65536}, "back": {"zone": TOWN, "facing": 2, "rail": [4, 9, -2]},
			"player": {"form": 1, "look": -1, "rail": []}, "people": [_somebody(), _on_rails()], "swarm": 5, "repel": 200, "boulders": {"1:7": [40 * 65536 + 32768, 8192, 9 * 65536 + 32768]}},
	}


func _first() -> Dictionary:
	return {"gear": {"owned": true, "shown": true, "skin": 3, "board": Gen5Gear.new_board()}, "city": {"people": [{"id": 22, "mood": 70, "marks": 7, "host": true}, {"id": 3, "mood": 1, "marks": 0, "host": false}], "gone": [{"id": 9, "mood": 0, "marks": 2, "host": true}],
		"counter": 12, "goal": 30, "gifts": [[1, 50]]}, "first_team": _debut()}


func _sequel(mon: Dictionary) -> Dictionary:
	var keeper: Dictionary = {"version": 0, "gender": 1, "job": Gen5Avenue.Job.NONE, "wish": 5, "shop": 10, "blocked": true, "name": "Ann", "greeting": "Hé!", "message1": "One", "message2": "Two",
		"trainer": 77, "look": 12, "raffled": true, "year": 26, "month": 12, "day": 25, "seed": 0xFEDCBA98, "store": {"level": 3, "points": 900, "sold": 70000, "id": 6}}
	return {
		"gear": {"owned": true, "shown": true, "skin": 3, "panels": [5, 4, 3, 2, 1, 0], "marks": [1, 2, 3]}, "free_space": [2], Gen5PartyItems.PARTNER: mon, "powers": [3, 9], "difficulty": Gen5Keys.Difficulty.CHALLENGE, "medal_rank": 2,
		"phrases": {"greeting": "Salut", "thanks_phrase": "Merci", "happy_phrase": "Super"},
		"funfest": {"levels": [30, 12], "hosted": 4, "completed": 9, "points": [80, 7], "missions": {"54": {"count": 3, "best": 200, "level": 2, "seen": true}}},
		"medals": {"254": [3, [2026, 12, 25], 1]}, "favorite_medal": 7, "medal_manual": 1,
		"habitats": {"zone": 437, "season": 3, "kind": 2, "seen_told": true, "caught_told": false, "stamps": {"1": [2, 1, 0, 0], "56": [2, 2, 2, 1]}}, "keys": {"won": [0, 4], "usable": [2], "city": 1, "chamber": 2},
		"tournament": {"wins": {"3": 4}, "met": [0, 63], "last": [1, 2, 3]}, "tower": {"seed": 0xFEDCBA98, "healed": 3, "done": 1, "floor": 4, "room": 2, "money": 900, "beaten": range(5), "progress": [2, 5]},
		"hollow_rival": {"values": {"4": 9}, "flags": {"4": true}, "meeting": 2, "species": 197, "today": true, "met": true},
		"given_away": {"1": {"species": 548, "personality": 5, "ability": 34, "ot_id": 0xFEDCBA98, "nickname": "Éclair", "level": 100}},
		"studio": {"lists": range(7).map(func(list: int) -> Array: return [list, 39]), "points": 900, "greeted": [0, 4], "posters": [1, 2, 3, 4],
			"best": {"39": {"score": -500, "new": true, "cast": [{"species": 25, "form": 0, "gender": 1, "famous": true}, {"species": 646, "form": 2, "gender": 2, "famous": false}]}}},
		"memory_link": {"players": [{"id": 0xFEDCBA98, "name": "Éva", "gender": 1, "game": "black"}, {}, {"id": 5, "name": "Bob", "gender": 0, "game": "white"}], "flags": 0xFF03, "vars": [1, 2, 0], "props": [0, 99], "total": 900, "shows": 5, "team": _debut()["team"]},
		"avenue": {"keepers": _places(8, 7, keeper), "customers": _places(12, 0, _customer(keeper)), "assistants": _places(4, 3, _assistant(keeper)), "own": {"shop": 9, "answers": range(16), "message1": "A", "message2": "B"},
			"name": "Allée", "title": "Reine", "points": 90000, "rank": 100, "ceiling": 3, "seed": 0xFEDCBA98, "filled": true, "star_checked": true, "mark": 1, "open": true, "unlocked": [1, 8], "pending": [2], "promotion": 0},
	}


func _customer(keeper: Dictionary) -> Dictionary:
	var out: Dictionary = keeper.merged({"job": 2, "wish": 700, "blocked": false}, true)
	out.erase("store")
	return out


func _assistant(keeper: Dictionary) -> Dictionary:
	var out: Dictionary = keeper.merged({"role": 1, "wish": 0, "shop": 0, "blocked": false}, true)
	out.erase("store")
	return out


func _places(many: int, at: int, who: Dictionary) -> Array:
	return range(many).map(func(index: int) -> Variant: return who if index == at else null)


func _victory(number: int) -> Dictionary:
	return {"number": number, "date": [2026, 12, number], "team": [{"species": 25, "level": 60, "form": 0, "personality": 0xFEDCBA98, "ot_id": OWNER, "nickname": "Éclair", "ot_name": "Zoé", "moves": [1, 2, 3, 4]}]}


func _debut() -> Dictionary:
	var team: Dictionary = _victory(5)
	team.erase("number")
	return team


func _somebody() -> Dictionary:
	return {"solid": false, "on_bridge": false, "gilt": false, "disguise": -1, "id": 7, "movement": 0, "first_way": 2, "facing": 3, "map": TOWN, "gfx": 291, "trainer": 5, "flag": 745, "script_id": 9,
		"range_x": -1, "range_z": 2, "data": [1, 2, 3], "hidden": false, "way_locked": true, "persistent": true, "flies": false, "first": [43, 2, 751], "tile": [48, 2, 740], "height": 65551,
		"mind": [0, 0, 0, 0, 0, 0, 0, 0], "watch": [0, 0, 0, 0, 0, 0, 0], "rail": []}


func _on_rails() -> Dictionary: ## One who walks about there.
	return _somebody().merged({"id": 8, "movement": 3, "trainer": 0, "rail": [4, 9, -2], "first": [4, 7, -1], "tile": [0, 0, 0]}, true)


func _slot(state: Gen5State, data: GameData) -> Gen2SaveData: ## As the slot's file gives it back.
	var save := Gen2SaveData.new()
	save.game_id = data.id
	save.rom_sha1 = data.sha1
	save.slot = 0
	state.store_in(save)
	save.gen4 = JSON.parse_string(JSON.stringify(save.gen4))
	return save


func _exported(state: Gen5State, over: PackedByteArray, data: GameData) -> PackedByteArray:
	var out: Dictionary = Gen2SramAdapter.export_bytes(_slot(state, data), over, data)
	assert_true(out["ok"], "%s: %s" % [data.id, out["message"]])
	return out.get("raw", over)


func _imported(raw: PackedByteArray, data: GameData) -> Gen5State:
	var back: Dictionary = Gen2SramAdapter.import_bytes(data.id, data.sha1, 0, raw, data)
	assert_true(back["ok"], "%s: %s" % [data.id, back["message"]])
	return Gen5State.from_dict(back["save"].gen4)


func _holds(kept: Variant, wanted: Variant, path: String) -> void: ## All of [param wanted], whatever else there is.
	if wanted is Dictionary and kept is Dictionary:
		for key: Variant in wanted:
			_holds(kept.get(key), wanted[key], "%s/%s" % [path, key])
	elif wanted is Array and kept is Array and kept.size() == wanted.size():
		for index: int in wanted.size():
			_holds(kept[index], wanted[index], "%s/%d" % [path, index])
	elif str(kept) != str(wanted):
		fail_test("%s: %s instead of %s" % [path, str(kept).left(200), str(wanted).left(200)])


func test_the_latest_sound_save_is_the_game() -> void:
	for game: StringName in COPY:
		var family: StringName = Gen5Layout.family(game)
		var raw: PackedByteArray = _image(game, [6, 7])
		assert_eq([Gen5SramImage.new(raw, family).refusal, Gen5SramImage.new(raw, family).copies[0]], ["", 1])
		raw[COPY[game] + 9] ^= 1
		assert_eq(Gen5SramImage.new(raw, family).copies.slice(0, 2), [0, 1], "A torn block comes from the other copy.")
		raw[9] ^= 1
		assert_ne(Gen5SramImage.new(raw, family).refusal, "")
		assert_ne(Gen5SramImage.new(raw.slice(0, COPY[game]), family).refusal, "")
	assert_eq(Gen5SramImage.new(_image(RomRegistry.WHITE, [1, 1]), Gen5Layout.SECOND).refusal, "it is a save from Black or White")
	assert_eq(Gen5SramImage.new(_image(RomRegistry.BLACK2, [1, 1]), Gen5Layout.FIRST).refusal, "it is a save from Black 2 or White 2")


func test_a_journey_comes_back_from_the_cartridge() -> void:
	for game: StringName in COPY:
		var data: GameData = _data(game)
		var state: Gen5State = _state(game, data)
		var raw: PackedByteArray = _exported(state, _image(game, [7, 7]), data)
		assert_eq(raw.slice(0, FOOTER_AT[game] + 16), raw.slice(COPY[game], COPY[game] + FOOTER_AT[game] + 16), "Both copies are written.")
		assert_eq([raw.decode_u32(FOOTER_AT[game]), raw.decode_u32(TRAINER_AT + 0x14)], [8, OWNER])
		assert_eq(raw.decode_u32(HALL_AT[game] + 0x1600 + 12), 0x31053527, "The Hall of Fame has a footer of its own.")
		var played: Gen5State = _imported(raw, data)
		for key: String in ["player_name", "rival_name", "gender", "trainer_id", "money", "badges", "play_seconds", "bag", "dex_seen", "dex_caught", "place", "flags", "vars"]:
			assert_eq_deep(played.get(key), state.get(key))
		for pair: Array in [[played.party[0], state.party[0]], [played.party[1], state.party[1]], [played.boxes[23][29], state.boxes[23][29]]]:
			for field: String in ["species", "nickname", "personality", "ot_id", "ot_name", "item", "ivs", "moves", "pp", "exp", "level", "ability", "stats", "hp"]:
				assert_eq(pair[0][field], pair[1][field], "%s's %s" % [game, field])
		_holds(played.extra, state.extra, String(game))


func test_what_no_journey_knows_of_stays_on_the_cartridge() -> void:
	for game: StringName in COPY:
		var data: GameData = _data(game)
		var state: Gen5State = _state(game, data)
		var image := Gen5SramImage.new(_exported(state, _image(game, [7]), data), Gen5Layout.family(game))
		for number: int in UNKNOWN:
			image.blocks[number].fill(FOREIGN)
		image.write()
		var before := Gen5SramImage.new(image.raw, Gen5Layout.family(game))
		var after := Gen5SramImage.new(_exported(_imported(image.raw, data), image.raw, data), Gen5Layout.family(game))
		assert_eq(range(before.blocks.size()).filter(func(number: int) -> bool: return before.blocks[number] != after.blocks[number]), [], "A journey nobody went on with changes nothing.")
		state.money = 1
		after = Gen5SramImage.new(_exported(state, image.raw, data), Gen5Layout.family(game))
		assert_eq(UNKNOWN.filter(func(number: int) -> bool: return before.blocks[number] != after.blocks[number]), [])


func test_a_game_begun_here_takes_nothing_from_the_one_it_is_exported_over() -> void:
	for game: StringName in COPY:
		var data: GameData = _data(game)
		var theirs: PackedByteArray = _exported(_state(game, data), _image(game, [7, 7]), data)
		var state := Gen5State.new(game)
		state.player_name = "Ann"
		state.trainer_id = 77
		state.place = {"map": TOWN, "x": 4, "y": 0, "z": 5, "facing": 0}
		var played: Gen5State = _imported(_exported(state, theirs, data), data)
		assert_eq([played.player_name, played.trainer_id, played.party, played.money, played.badges, played.dex_seen], ["Ann", 77, [], 3000, 0, {}])
		_holds(played.extra, {"records": {}, "badge_dates": {}, "hall_of_fame": [], "mailbox": range(Gen4Mail.SLOTS).map(func(_slot: int) -> String: return ""), "one_time": {}, "battle_box": [], "battle_points": 0, "shortcuts": [], "gym_parties": {},
			"dex": {"national": false, "met": {}}, "survey": {"answers": [255, 255, 255], "own": {}}, "entree": {"mons": {}}, "unity": {"country": 0, "countries": []}, "subway": {"play": {"kept": false}},
			"musical": {"shows": 0, "worn": [], "photo": {}}, "field": {"daycare": {"mons": [], "egg": false}, "swarm": 0, "people": []}, "storage": {"current": 0, "unlocked": 0, "open": 8}}, game)
		for name: String in ["started", "completed", "first_team", "trial_house", "memory_link", Gen5PartyItems.PARTNER, "favourite"]:
			assert_false(played.extra.has(name), "%s: %s" % [game, name])
		if game == RomRegistry.BLACK2:
			_holds(played.extra, {"medals": {}, "habitats": {"zone": 0, "stamps": {}}, "medal_rank": 0, "powers": [], "keys": {"won": [], "usable": [], "city": 0}, "tournament": {"wins": {}, "met": []}, "given_away": {}, "difficulty": 1,
				"avenue": {"name": "Word %d" % Gen5Avenue.NAME, "title": "", "rank": 1, "open": false, "keepers": _places(8, -1, {}), "customers": _places(12, -1, {})}, "funfest": {"missions": {}},
				"studio": {"points": 0, "greeted": [0], "best": {}}, "hollow_rival": {"values": {}, "meeting": 0}}, game)


func test_the_editor_edits_a_slot_the_cartridge_takes() -> void:
	for game: StringName in COPY:
		var data: GameData = _data(game)
		var editor: Gen4SaveEditor = Gen2SaveEditor.open(_slot(_state(game, data), data), data) as Gen4SaveEditor
		assert_eq([editor.box_count(), editor.box_name(0), editor.badge_flags().size(), editor.place_name()], [24, "Été 0", 8, "Place 1"])
		var results: Array = [editor.add_party_member(133, 12), editor.add_box_member(0, 133, 5), editor.remove_box_member(23, 29), editor.set_item_quantity(KEY, 9), editor.set_item_quantity(POTION, 2)]
		assert_eq(results.filter(func(result: Dictionary) -> bool: return not result["ok"]), [], game)
		assert_true(editor.validate()["ok"])
		var out: Dictionary = Gen2SramAdapter.export_bytes(editor.save, _image(game, [7]), data)
		assert_true(out["ok"], out["message"])
		var played: Gen5State = _imported(out.get("raw", PackedByteArray()), data)
		assert_eq([played.party.size(), int(played.boxes[0][0]["species"]), played.boxes[23][29]], [3, 133, {}])
		assert_eq([played.bag[Gen5Bag.Pocket.KEY_ITEMS], played.bag[Gen5Bag.Pocket.MEDICINE]], [[[KEY, 1]], [[POTION, 2]]])
