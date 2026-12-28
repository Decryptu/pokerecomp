class_name Gen5Records
extends RefCounted

## The packed files' species, moves, items, abilities, types, trainers and zones as the records
## every generation stores, for [GameData], the save editor and mods.

const BANKS: Dictionary = { ## Message bank numbers: Black and White's, then Black 2 and White 2's.
	&"species_names": [70, 90], &"species_names_with_articles": [281, 483], &"species_names_upper": [284, 486],
	&"move_names": [203, 403], &"move_descriptions": [202, 402], &"move_names_upper": [286, 488],
	&"item_names": [54, 64], &"item_names_with_articles": [279, 481], &"item_names_plural": [280, 482], &"item_descriptions": [53, 63],
	&"pocket_names": [55, 65], &"ability_names": [182, 374], &"ability_descriptions": [183, 375], &"type_names": [199, 398],
	&"nature_names": [24, 27], &"stat_names": [180, 372], &"locations": [89, 109], &"trainer_names": [190, 382],
	&"trainer_messages": [189, 381], &"trainer_classes": [191, 383], &"trainer_classes_with_articles": [283, 485],
	&"trade_names": [35, 37], &"pass_powers": [160, 263], &"countries": [231, 438], &"hobbies": [43, 49], &"survey_answers": [0, 0],
	&"medal_names": [-1, 83], &"medal_ranks": [-1, 84],
	&"battle_moves": [13, 16], &"battle_sided": [14, 18], &"battle_plain": [15, 19], &"battle_shoot": [-1, 17], &"battle_screen": [16, 20], &"battle_learning": [204, 401],
	&"battle_choices": [233, 440], &"battle_demonstration": [20, 23], &"dream_capture": [86, 106], &"facility_messages": [184, 376],
	&"battle_input": [12, 21], &"battle_bag": [17, 1], &"battle_party": [18, 2],
	&"special_places": [92, 112], &"event_places": [90, 110], &"giver_places": [91, 111], &"memo": [188, 380], &"ribbon_names": [170, 361],
	&"facility_trainers": [11, 15], &"credits": [177, 369],
	&"tournament_names": [-1, 405], &"tournament_words": [-1, 407], &"tournament_trainers": [-1, 409], &"tournament_classes": [-1, 410],
	&"tower_trainers": [-1, 53], &"tower_greetings": [-1, 51], &"tower_defeats": [-1, 50], &"intrusion": [45, -1], &"frigate_passwords": [-1, 48],
	&"prop_names": [79, 93], &"prop_names_with_articles": [282, 484], &"musical_words": [75, 96], &"performer_owners": [76, 97],
	&"performer_names": [77, 98], &"film_names": [-1, 180], &"film_titles": [-1, 354], &"funfest_missions": [-1, 36],
	&"dex_entries": [235, 442], &"dex_categories": [260, 464], &"dex_heights": [245, 451], &"dex_weights": [268, 471],
}
const LAST_SPECIES: int = 649
const PROPS: Array[int] = [652, 684] ## The species that only films have.
const EV_STATS: Array[String] = ["hp", "attack", "defense", "speed", "sp_attack", "sp_defense"]
const EVOLUTIONS: int = 7
const LEARNSET_END: int = 0xFFFF
const TMHM_COUNT: int = 101
const FIRST_TMS: int = 92 ## `tmhm_moves` lists the six HMs here and TM93 to TM95 last; a species' bits have them the other way round.
const LATE_TMS: int = 3
const HMS: int = 6
const TYPES: int = 17
const CHART_NEUTRAL: int = 4
const NO_TYPE: int = 31
const TRAINER_MOVES: int = 1
const TRAINER_ITEMS: int = 2
const EYE_SONG: int = 1114 ## Of a class Black and White name nowhere.

static var _props: Dictionary = {}


static func bank_number(id: StringName, name: StringName) -> int:
	return int(BANKS[name][int(Gen5Layout.family(id) == Gen5Layout.SECOND)]) if BANKS.has(name) else -1


static func texts(id: StringName, files: Gen4Files, name: StringName) -> PackedStringArray:
	return Gen5Text.bank(files.member(&"msg", bank_number(id, name)))


static func word(data: GameData, bank: StringName, index: int) -> String: ## One of a bank of names, with those of mods past its end.
	match bank:
		&"move_names": return Gen4Records.move_name(data, index)
		&"species_names": return Gen4Records.species_name(data, index)
		&"type_names": return Gen4Records.type_name(data, index)
		&"item_names": return Gen4Records.item_text(data, index)
	var names: PackedStringArray = data.gen4_names(bank)
	return names[index] if index < names.size() else ""


static func eye_song(files: Gen4Files, trainer_class: int) -> int: ## Heard when one of the class sees the player.
	var pairs: PackedByteArray = Gen5Tables.of(files, &"trainer_music")
	for at: int in range(0, pairs.size(), 4):
		if pairs.decode_u16(at) == trainer_class:
			return pairs.decode_u16(at + 2)
	return Gen5Tables.of(files, &"trainer_pictures").decode_u16(trainer_class * 4 + 2) if pairs.is_empty() else EYE_SONG


static func species(id: StringName, files: Gen4Files) -> Array:
	var names: PackedStringArray = texts(id, files, &"species_names")
	var entries: PackedStringArray = texts(id, files, &"dex_entries")
	var categories: PackedStringArray = texts(id, files, &"dex_categories")
	var weights: PackedStringArray = texts(id, files, &"dex_weights")
	var heights: PackedStringArray = texts(id, files, &"dex_heights")
	var out: Array = []
	for number: int in range(1, LAST_SPECIES + 1):
		var row: Dictionary = personal(files.member(&"personal", number))
		row.merge({
			"number": number, "index": number, "name": names[number], "learnset": learnset(files.member(&"wotbl", number)),
			"evolutions": evolutions(files.member(&"evo", number)), "baby": files.member(&"baby", number).decode_u16(0),
			"egg_moves": egg_moves(files.member(&"egg_moves", number)),
			"dex": {"category": categories[number], "height": heights[number].strip_edges(), "weight": weights[number].strip_edges(), "pages": [entries[number]]},
		})
		out.append(row)
	return out


static func prop(id: StringName, files: Gen4Files, number: int) -> Dictionary:
	if number < PROPS[0] or number > PROPS[1]:
		return {}
	var key := "%d/%d" % [files.get_instance_id(), number]
	if not _props.has(key):
		var names: PackedStringArray = texts(id, files, &"species_names")
		_props[key] = {} if number >= names.size() else personal(files.member(&"personal", number)).merged({"number": number, "index": number,
			"name": names[number], "learnset": learnset(files.member(&"wotbl", number)), "evolutions": [], "baby": number, "egg_moves": [],
			"dex": {"category": "", "height": "", "weight": "", "pages": [""]}})
	return _props[key]


## The species data; a form past the last species has a member of its own, found from `first_form`.
static func personal(row: PackedByteArray) -> Dictionary:
	var effort: Dictionary = {}
	for stat: int in EV_STATS.size():
		effort[EV_STATS[stat]] = row.decode_u16(10) >> stat * 2 & 3
	var machines: Array[int] = []
	for bit: int in TMHM_COUNT:
		if row[40 + bit / 8] >> bit % 8 & 1 != 0:
			machines.append(bit if bit < FIRST_TMS else bit + HMS if bit < FIRST_TMS + LATE_TMS else bit - LATE_TMS)
	var tutors: Array[int] = []
	for at: int in range(56, row.size() - 3, 4): # The four pledges and ultimate moves, then in the sequels one word for each tutor.
		tutors.append(row.decode_u32(at))
	return {
		"stats": {"hp": row[0], "attack": row[1], "defense": row[2], "speed": row[3], "sp_attack": row[4], "sp_defense": row[5]},
		"types": [row[6], row[7]], "catch_rate": row[8], "stage": row[9], "ev_yield": effort,
		"items": [row.decode_u16(12), row.decode_u16(14), row.decode_u16(16)], "gender_ratio": row[18], "egg_cycles": row[19], "friendship": row[20],
		"growth_rate": row[21], "egg_groups": [row[22], row[23]], "abilities": [row[24], row[25]], "hidden_ability": row[26], "flee_rate": row[27],
		"first_form": row.decode_u16(28), "form_pictures": row.decode_u16(30), "forms": row[32], "body_color": row[33] & 0x3F, "no_flip": row[33] & 0x40 != 0,
		"palette_forms": row[33] & 0x80 != 0, "no_bounce": row.decode_u16(10) & 0x1000 != 0,
		"base_exp": row.decode_u16(34), "height": row.decode_u16(36), "weight": row.decode_u16(38), "tmhm": machines, "tutors": tutors,
	}


static func learnset(bytes: PackedByteArray) -> Array:
	var out: Array = []
	for at: int in range(0, bytes.size() - 3, 4):
		if bytes.decode_u16(at) == LEARNSET_END:
			break
		out.append({"level": bytes.decode_u16(at + 2), "move": bytes.decode_u16(at)})
	return out


static func evolutions(bytes: PackedByteArray) -> Array:
	return Gen4Records.evolutions(bytes) if bytes.size() >= EVOLUTIONS * 6 else []


static func egg_moves(bytes: PackedByteArray) -> Array:
	var out: Array = []
	if bytes.size() >= 2:
		for index: int in bytes.decode_u16(0):
			out.append(bytes.decode_u16(2 + index * 2))
	return out


static func moves(id: StringName, files: Gen4Files) -> Array:
	var names: PackedStringArray = texts(id, files, &"move_names")
	var descriptions: PackedStringArray = texts(id, files, &"move_descriptions")
	var out: Array = []
	for number: int in range(1, names.size()):
		var row: PackedByteArray = files.member(&"waza_tbl", number)
		var changes: Array = []
		for slot: int in 3:
			if row[21 + slot] != 0:
				changes.append({"stat": row[21 + slot], "stages": row.decode_s8(24 + slot), "chance": row[27 + slot]})
		out.append({
			"number": number, "name": names[number], "description": descriptions[number], "type": row[0], "quality": row[1], "class": row[2],
			"power": row[3], "accuracy": row[4], "pp": row[5], "priority": row.decode_s8(6), "hits": [row[7] & 0xF, row[7] >> 4],
			"condition": row.decode_u16(8), "effect_chance": row[10], "duration": row[11], "turns": [row[12], row[13]], "critical": row[14], "flinch": row[15],
			"effect": row.decode_u16(16), "drain": row.decode_s8(18), "heal": row.decode_s8(19), "target": row[20], "stat_changes": changes,
			"flags": row.decode_u32(32),
		})
	return out


static func items(id: StringName, files: Gen4Files) -> Array:
	var names: PackedStringArray = texts(id, files, &"item_names")
	var descriptions: PackedStringArray = texts(id, files, &"item_descriptions")
	var icons: PackedByteArray = Gen5Tables.of(files, &"item_icons")
	var out: Array = []
	for number: int in range(1, mini(names.size(), files.count(&"item_data"))):
		var row: PackedByteArray = files.member(&"item_data", number)
		var word: int = row.decode_u16(8)
		var icon: int = number * 4 if number * 4 + 4 <= icons.size() else 0
		out.append({
			"number": number, "name": names[number], "description": descriptions[number], "unused": names[number] == "???", "price": row.decode_u16(0) * 10,
			"hold_effect": row[2], "hold_effect_parameter": row[3], "pluck_effect": row[4], "fling_effect": row[5], "fling_power": row[6],
			"natural_gift_power": row[7], "natural_gift_type": word & 0x1F, "importance": word >> 5 & 1, "registrability": word >> 6 & 1,
			"pocket": word >> 7 & 0xF, "battle_pocket": word >> 11 & 0x1F, "field_use": row[10], "battle_usage": row[11], "party_use": row[12],
			"type": row[13], "consumable": row[14], "sort": row[15], "use": row.slice(16, 36).hex_encode(),
			"icon": icons.decode_u16(icon), "icon_palette": icons.decode_u16(icon + 2),
		})
	return out


static func abilities(id: StringName, files: Gen4Files) -> Array:
	var names: PackedStringArray = texts(id, files, &"ability_names")
	var descriptions: PackedStringArray = texts(id, files, &"ability_descriptions")
	var out: Array = []
	for number: int in names.size():
		out.append({"number": number, "name": names[number], "description": descriptions[number]})
	return out


static func types(id: StringName, files: Gen4Files) -> Array: ## Moves say themselves whether they are special here.
	var out: Array = []
	for name: String in texts(id, files, &"type_names"):
		out.append({"number": out.size(), "name": name, "special": false})
	return out


static func matchups(files: Gen4Files) -> Array: ## In tenths, as the older generations have them.
	var chart: PackedByteArray = Gen5Tables.of(files, &"type_chart")
	var out: Array = []
	for at: int in chart.size():
		if chart[at] != CHART_NEUTRAL:
			out.append({"attacker": at / TYPES, "defender": at % TYPES, "multiplier": chart[at] * 10 / CHART_NEUTRAL, "negated_by_foresight": false})
	return out


static func trainers(id: StringName, files: Gen4Files) -> Array:
	var names: PackedStringArray = texts(id, files, &"trainer_names")
	var classes: PackedStringArray = texts(id, files, &"trainer_classes")
	var looks: PackedByteArray = Gen5Tables.of(files, &"trainer_pictures") # In the sequels with the sex.
	var sexes: PackedByteArray = Gen5Tables.of(files, &"trainer_sexes")
	var out: Array = []
	for number: int in range(1, files.count(&"trdata")):
		var row: PackedByteArray = files.member(&"trdata", number)
		var kind: int = row[1]
		var held: Array = []
		for slot: int in 4:
			held.append(row.decode_u16(4 + slot * 2))
		out.append({
			"number": number, "name": names[number] if number < names.size() else "", "class": kind, "class_name": classes[kind] if kind < classes.size() else "",
			"type": row[0], "female": (looks[kind * 4 + 1] if sexes.is_empty() else sexes[kind]) == 1, "picture": looks[kind * 4 if sexes.is_empty() else kind],
			"battle_type": row[2], "double_battle": row[2] != 0, "items": held, "ai_flags": row.decode_u32(12),
			"heals": row[16] != 0, "money": row[17], "reward": row.decode_u16(18), "party": party(files.member(&"trpoke", number), row[0], row[3]),
		})
	return out


static func party(bytes: PackedByteArray, kind: int, count: int) -> Array: ## [param kind]'s bits add the held item and the moves.
	var out: Array = []
	var at: int = 0
	for index: int in count:
		if at + 8 > bytes.size():
			break
		var mon: Dictionary = {
			"iv": bytes[at], "gender": bytes[at + 1] & 0xF, "ability_slot": bytes[at + 1] >> 4, "level": bytes[at + 2],
			"species": bytes.decode_u16(at + 4), "form": bytes.decode_u16(at + 6), "item": 0, "moves": [],
		}
		at += 8
		if kind & TRAINER_ITEMS != 0:
			mon["item"] = bytes.decode_u16(at)
			at += 2
		if kind & TRAINER_MOVES != 0:
			for slot: int in 4:
				(mon["moves"] as Array).append(bytes.decode_u16(at + slot * 2))
			at += 8
		out.append(mon)
	return out


static func tmhm_moves(files: Gen4Files) -> Array:
	return _words(Gen5Tables.of(files, &"tmhm_moves"))


static func _words(bytes: PackedByteArray) -> Array:
	var out: Array = []
	for index: int in bytes.size() / 2:
		out.append(bytes.decode_u16(index * 2))
	return out


static func zones(id: StringName, files: Gen4Files) -> Dictionary:
	var bytes: PackedByteArray = files.member(&"zone_data")
	var names: PackedStringArray = texts(id, files, &"locations")
	var out: Dictionary = {}
	for number: int in bytes.size() / Gen5ZoneHeader.SIZE:
		var header: Dictionary = Gen5ZoneHeader.parse(bytes, number)
		header["name"] = names[int(header["label"])] if int(header["label"]) < names.size() else ""
		out["0:%d" % number] = header
	return out
