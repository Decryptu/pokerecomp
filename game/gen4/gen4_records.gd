class_name Gen4Records
extends RefCounted

## The packed files' personal data, moves, items, abilities, types and trainers as the records
## every generation stores, for [GameData], the save editor and mods.

## Message bank numbers by [method Gen4Layout.family]; a pair's second game reads the same ones.
const BANKS: Dictionary = {
	&"species_names": {&"diamond": 362, &"platinum": 412, &"heartgold": 237},
	&"species_names_with_articles": {&"diamond": 363, &"platinum": 413, &"heartgold": 238},
	&"move_names": {&"diamond": 588, &"platinum": 647, &"heartgold": 750},
	&"move_descriptions": {&"diamond": 587, &"platinum": 646, &"heartgold": 749},
	&"item_names": {&"diamond": 344, &"platinum": 392, &"heartgold": 222},
	&"item_names_with_articles": {&"diamond": 346, &"platinum": 393, &"heartgold": 223},
	&"item_names_plural": {&"diamond": 347, &"platinum": 394, &"heartgold": 224},
	&"pocket_names": {&"diamond": 348, &"platinum": 395, &"heartgold": 226},
	&"pocket_names_in_text": {&"diamond": 349, &"platinum": 396, &"heartgold": 226}, ## With their pictures.
	&"item_descriptions": {&"diamond": 343, &"platinum": 391, &"heartgold": 221},
	&"ability_names": {&"diamond": 552, &"platinum": 610, &"heartgold": 720},
	&"ability_descriptions": {&"diamond": 554, &"platinum": 612, &"heartgold": 722},
	&"type_names": {&"diamond": 565, &"platinum": 624, &"heartgold": 735},
	&"nature_names": {&"diamond": 190, &"platinum": 202, &"heartgold": 34},
	&"trainer_names": {&"diamond": 559, &"platinum": 618, &"heartgold": 729},
	&"trainer_messages": {&"diamond": 558, &"platinum": 617, &"heartgold": 728},
	&"trainer_classes": {&"diamond": 560, &"platinum": 619, &"heartgold": 730},
	&"battle_strings": {&"diamond": 324, &"platinum": 368, &"heartgold": 197},
	&"battle_party": {&"diamond": 3, &"platinum": 3, &"heartgold": 6}, ## The texts of the two screens the battle's bottom screen opens.
	&"battle_bag": {&"diamond": 2, &"platinum": 2, &"heartgold": 5},
	&"attack_messages": {&"diamond": 0, &"platinum": 0, &"heartgold": 3},
	&"stat_names": {&"diamond": 495, &"platinum": 551, &"heartgold": 443},
	&"condition_names": {&"diamond": 205, &"platinum": 219, &"heartgold": 44},
	&"flavor_names": {&"diamond": 548, &"platinum": 606, &"heartgold": 639},
	&"locations": {&"diamond": 382, &"platinum": 433, &"heartgold": 279},
	&"dex_entries": {&"diamond": 615, &"platinum": 706, &"heartgold": 803},
	&"dex_categories": {&"diamond": 621, &"platinum": 711, &"heartgold": 816},
	&"dex_weights": {&"diamond": 619, &"platinum": 707, &"heartgold": 812},
	&"dex_heights": {&"diamond": 620, &"platinum": 709, &"heartgold": 814},
	&"summary": {&"diamond": 404, &"platinum": 455, &"heartgold": 302},
	&"ribbon_names": {&"diamond": 484, &"platinum": 535, &"heartgold": 424}, ## Then what each was given for.
	&"contest_effects": {&"diamond": 197, &"platinum": 210},
	&"special_places": {&"diamond": 384, &"platinum": 435, &"heartgold": 281}, ## Met places from 2000.
	&"gift_places": {&"diamond": 383, &"platinum": 434, &"heartgold": 280}, ## And from 3000.
	&"month_names": {&"diamond": 364, &"platinum": 414, &"heartgold": 239},
	&"seals": {&"diamond": 10, &"platinum": 12, &"heartgold": 15},
	&"seals_plural": {&"diamond": 11, &"platinum": 13, &"heartgold": 16},
	&"seal_descriptions": {&"diamond": 487, &"platinum": 542},
	&"migration": {&"diamond": 403, &"platinum": 454, &"heartgold": 301}, ## Pokémon coming over from the Game Boy Advance.
	&"goods": {&"diamond": 567, &"platinum": 626}, ## The Underground's decorations, then what each is.
}
const PAIRED_BANKS: Dictionary = { ## Where the second game of a pair reads its own bank.
	RomRegistry.PEARL: {&"dex_entries": 616}, RomRegistry.SOULSILVER: {&"dex_entries": 804},
}

const YES_NO: Dictionary = {&"diamond": [321, 41], &"platinum": [361, 41], &"heartgold": [191, 42]} ## The bank and entry of YES; NO is the next.
const LAST_SPECIES: int = 493
const EV_STATS: Array[String] = ["hp", "attack", "defense", "speed", "sp_attack", "sp_defense"] ## `SpeciesEVYields`' two bits each.
const LEARNSET_END: int = 0xFFFF
const EVOLUTIONS: int = 7
const MOVE_ROW: int = 16
const FIRST_TM: int = 328 ## `ITEM_TM01`.
const TMHM_COUNT: int = 100
const TYPE_MYSTERY: int = 9
const CHART_END: int = 0xFF
const CHART_FORESIGHT: int = 0xFE
const TRAINER_MOVES: int = 1 ## `TRDATATYPE_*`'s bits.
const TRAINER_ITEMS: int = 2


static func bank_number(id: StringName, name: StringName) -> int:
	return int((PAIRED_BANKS.get(id, {}) as Dictionary).get(name, (BANKS[name] as Dictionary)[Gen4Layout.family(id)]))


static func item_text(data: GameData, item: int, bank: StringName = &"item_names") -> String: ## One of the item banks' lines, or what a mod calls its own item.
	var lines: PackedStringArray = data.gen4_names(bank)
	return lines[item] if item < lines.size() else String(data.item(item)["description" if bank == &"item_descriptions" else "name"])


static func move_name(data: GameData, move: int) -> String:
	var names: PackedStringArray = data.gen4_names(&"move_names")
	return names[move] if move < names.size() else String(data.move(move)["name"])


static func species_name(data: GameData, species: int) -> String:
	var names: PackedStringArray = data.gen4_names(&"species_names")
	return names[species] if species < names.size() else String(data.species(species)["name"])


static func type_name(data: GameData, type: int) -> String:
	var names: PackedStringArray = data.gen4_names(&"type_names")
	return names[type] if type < names.size() else data.type_name(type)


static func texts(id: StringName, files: Gen4Files, name: StringName) -> PackedStringArray:
	return Gen4Text.bank(files.member(&"msg", bank_number(id, name)))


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
			"number": number, "index": number, "name": names[number],
			"learnset": learnset(files.member(&"wotbl", number)),
			"evolutions": evolutions(files.member(&"evo", number)),
			"dex": {"category": categories[number], "height": heights[number].strip_edges(), "weight": weights[number].strip_edges(), "pages": [entries[number]]},
		})
		out.append(row)
	return out


## `SpeciesData`. A form past the last species has a member of its own.
static func personal(row: PackedByteArray) -> Dictionary:
	var effort: Dictionary = {}
	for stat: int in EV_STATS.size():
		effort[EV_STATS[stat]] = row.decode_u16(10) >> stat * 2 & 3
	var machines: Array[int] = []
	for machine: int in TMHM_COUNT:
		if row[28 + machine / 8] >> machine % 8 & 1 != 0:
			machines.append(machine)
	return {
		"stats": {"hp": row[0], "attack": row[1], "defense": row[2], "speed": row[3], "sp_attack": row[4], "sp_defense": row[5]},
		"types": [row[6], row[7]], "catch_rate": row[8], "base_exp": row[9], "ev_yield": effort,
		"items": [row.decode_u16(12), row.decode_u16(14)], "gender_ratio": row[16], "egg_cycles": row[17], "friendship": row[18],
		"growth_rate": row[19], "egg_groups": [row[20], row[21]], "abilities": [row[22], row[23]], "safari_flee_rate": row[24],
		"body_color": row[25] & 0x7F, "no_flip": row[25] & 0x80 != 0, "tmhm": machines,
	}


static func learnset(bytes: PackedByteArray) -> Array:
	var out: Array = []
	for at: int in range(0, bytes.size() - 1, 2):
		var word: int = bytes.decode_u16(at)
		if word == LEARNSET_END:
			break
		out.append({"level": word >> 9, "move": word & 0x1FF})
	return out


static func evolutions(bytes: PackedByteArray) -> Array:
	var out: Array = []
	for slot: int in EVOLUTIONS:
		if bytes.decode_u16(slot * 6) != 0:
			out.append({"method": bytes.decode_u16(slot * 6), "parameter": bytes.decode_u16(slot * 6 + 2), "target": bytes.decode_u16(slot * 6 + 4)})
	return out


static func moves(id: StringName, files: Gen4Files) -> Array:
	var names: PackedStringArray = texts(id, files, &"move_names")
	var descriptions: PackedStringArray = texts(id, files, &"move_descriptions")
	var out: Array = []
	for number: int in range(1, names.size()):
		var row: PackedByteArray = files.member(&"waza_tbl", number)
		out.append({
			"number": number, "name": names[number], "description": descriptions[number], "effect": row.decode_u16(0), "class": row[2], "power": row[3],
			"type": row[4], "accuracy": row[5], "pp": row[6], "effect_chance": row[7], "target": row.decode_u16(8), "priority": row.decode_s8(10),
			"flags": row[11], "contest_effect": row[12], "contest_type": row[13],
		})
	return out


## `ItemData`, through `sItemArchiveIDs`' member number for each item.
static func items(id: StringName, files: Gen4Files) -> Array:
	var names: PackedStringArray = texts(id, files, &"item_names")
	var descriptions: PackedStringArray = texts(id, files, &"item_descriptions")
	var archive: PackedByteArray = files.member(&"table/item_archives")
	var added: int = int(Gen4Layout.family(id) == &"diamond") # Platinum put `HOLD_EFFECT_GIRATINA_BOOST` second and moved the rest up: its numbers serve all five.
	var out: Array = []
	for number: int in range(1, mini(names.size(), archive.size() / 8)):
		var data: int = archive.decode_u16(number * 8)
		var row: PackedByteArray = files.member(&"item_data", data)
		if row.size() < 34:
			row.resize(36)
		var word: int = row.decode_u16(8)
		out.append({
			"number": number, "name": names[number], "description": descriptions[number], "unused": data == 0, "price": row.decode_u16(0),
			"hold_effect": row[2] + (added if row[2] > 1 else 0), "hold_effect_parameter": row[3], "pluck_effect": row[4], "fling_effect": row[5], "fling_power": row[6],
			"natural_gift_power": row[7], "natural_gift_type": word & 0x1F, "importance": word >> 5 & 1, "registrability": word >> 6 & 1,
			"pocket": word >> 7 & 0xF, "battle_pocket": word >> 11 & 0x1F, "type": row[10], "battle_usage": row[11], "party_use": row[12],
			"use": row.slice(14, 34).hex_encode(), "icon": archive.decode_u16(number * 8 + 2), "icon_palette": archive.decode_u16(number * 8 + 4),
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


static func matchups(files: Gen4Files) -> Array:
	var chart: PackedByteArray = files.member(&"table/type_chart")
	var out: Array = []
	var foresight: bool = false
	for at: int in range(0, chart.size() - 2, 3):
		if chart[at] == CHART_END:
			break
		if chart[at] == CHART_FORESIGHT:
			foresight = true
			continue
		out.append({"attacker": chart[at], "defender": chart[at + 1], "multiplier": chart[at + 2], "negated_by_foresight": foresight})
	return out


static func trainers(id: StringName, files: Gen4Files) -> Array:
	var names: PackedStringArray = texts(id, files, &"trainer_names")
	var classes: PackedStringArray = texts(id, files, &"trainer_classes")
	var genders: PackedByteArray = files.member(&"table/trainer_class_genders")
	var out: Array = []
	for number: int in range(1, files.count(&"trdata")):
		var row: PackedByteArray = files.member(&"trdata", number)
		var kind: int = row[1]
		var held: Array = []
		for slot: int in 4:
			held.append(row.decode_u16(4 + slot * 2))
		out.append({
			"number": number, "name": names[number] if number < names.size() else "", "class": kind, "class_name": classes[kind] if kind < classes.size() else "",
			"type": row[0], "female": kind < genders.size() and genders[kind] == 1, "picture": kind, "items": held, "ai_flags": row.decode_u32(12),
			"battle_type": row.decode_u32(16), "double_battle": row.decode_u32(16) & 2 != 0,
			"party": party(files.member(&"trpoke", number), row[0], row[3], Gen4Layout.family(id) != &"diamond"),
		})
	return out


## `TrainerMon*`: [param kind]'s bits add the held item and the moves, and [param sealed] a ball capsule after them.
static func party(bytes: PackedByteArray, kind: int, count: int, sealed: bool) -> Array:
	var out: Array = []
	var at: int = 0
	for index: int in count:
		if at + 6 > bytes.size():
			break
		var species_word: int = bytes.decode_u16(at + 4)
		var mon: Dictionary = {
			"iv": bytes[at], "ability_slot": bytes[at + 1], "level": bytes.decode_u16(at + 2), "species": species_word & 0x3FF, "form": species_word >> 10, "item": 0, "moves": [],
		}
		at += 6
		if kind & TRAINER_ITEMS != 0:
			mon["item"] = bytes.decode_u16(at)
			at += 2
		if kind & TRAINER_MOVES != 0:
			for slot: int in 4:
				(mon["moves"] as Array).append(bytes.decode_u16(at + slot * 2))
			at += 8
		if sealed:
			mon["seal"] = bytes.decode_u16(at)
			at += 2
		out.append(mon)
	return out


static func tmhm_moves(files: Gen4Files) -> Array:
	var bytes: PackedByteArray = files.member(&"table/tmhm_moves")
	var out: Array = []
	for index: int in bytes.size() / 2:
		out.append(bytes.decode_u16(index * 2))
	return out


## `MapHeader`, 24 bytes a map; the record keeps the archive numbers the other tables go by.
static func map_headers(id: StringName, files: Gen4Files) -> Dictionary:
	var bytes: PackedByteArray = files.member(&"table/map_headers")
	var names: PackedStringArray = texts(id, files, &"locations")
	var out: Dictionary = {}
	for number: int in bytes.size() / Gen4MapHeader.SIZE:
		var header: Dictionary = Gen4MapHeader.parse(id, bytes, number)
		header["name"] = names[int(header["label"])] if int(header["label"]) < names.size() else ""
		out["0:%d" % number] = header
	return out
