class_name Gen3Mon
extends RefCounted # `pokemon.c` over one Pokémon's Dictionary, JSON-safe throughout. `species` is the National number; six-entry arrays run HP, Attack, Defense, Speed, Sp. Atk, Sp. Def.

const MAX_LEVEL: int = 100
const MOVES: int = 4
const PARTY_SIZE: int = 6
const STAT_KEYS: Array[String] = ["hp", "attack", "defense", "speed", "sp_attack", "sp_defense"]
const MAX_TOTAL_EVS: int = 510
const MAX_STAT_EVS: int = 255
const MAX_FRIENDSHIP: int = 255
const EGG_FRIENDSHIP: int = 120 # `ScriptHatchMon`.
const GENDER_MALE: int = 0
const GENDER_FEMALE: int = 1
const GENDERLESS: int = 2
const SHINY_ODDS: int = 8
const NATURES: int = 25
const SHEDINJA: int = 292
const NINCADA: int = 290
const POKE_BALL: int = 4
const LUXURY_BALL: int = 11

const SLEEP_MASK: int = 7 # `STATUS1_*`.
const POISON: int = 0x08
const BURN: int = 0x10
const FREEZE: int = 0x20
const PARALYSIS: int = 0x40
const TOXIC: int = 0x80
const TOXIC_COUNTER: int = 0xF00

const HOLD_MACHO_BRACE: int = 24
const HOLD_FRIENDSHIP_UP: int = 27
const HOLD_PREVENT_EVOLVE: int = 38

enum Friendship { GROW_LEVEL, VITAMIN, BATTLE_ITEM, LEAGUE_BATTLE, LEARN_TMHM, WALKING, FAINT_SMALL, FAINT_FIELD_POISON, FAINT_LARGE, MASSAGE }
const FRIENDSHIP_CHANGES: Array = [[5, 3, 2], [5, 3, 2], [1, 1, 0], [3, 2, 1], [1, 1, 0], [1, 1, 1], [-1, -1, -1], [-5, -5, -10], [-5, -5, -10], [3, 3, 3]]

const STARTER_TUTORS: Array = [[3, 338, 15], [6, 307, 16], [9, 308, 17]] # Cape Brink's: species, move, tutor.

enum Evolve { FRIENDSHIP = 1, FRIENDSHIP_DAY, FRIENDSHIP_NIGHT, LEVEL, TRADE, TRADE_ITEM, ITEM, ATTACK_ABOVE, EQUAL, ATTACK_BELOW, SILCOON, CASCOON, NINJASK, SHEDINJA, BEAUTY }
const EVOLVE_FRIENDSHIP: int = 220
const LEVEL_METHODS: Array[int] = [Evolve.LEVEL, Evolve.ATTACK_ABOVE, Evolve.EQUAL, Evolve.ATTACK_BELOW, Evolve.SILCOON, Evolve.CASCOON, Evolve.NINJASK]


static func create(data: GameData, species: int, level: int, random: Gen3Random, options: Dictionary = {}) -> Dictionary: # `CreateMon`. Options: `iv` fixes all six, `personality`, `ot_id`, `ot_name`, `ot_gender`, `moves`, `item`, `ball`, `met_location`, `nickname`, `egg`.
	var row: Dictionary = data.species(species)
	var personality: int = int(options["personality"]) if options.has("personality") else random_long(random)
	var ot_id: int = int(options["ot_id"]) if options.has("ot_id") else random_long(random)
	var mon: Dictionary = {
		"species": species, "nickname": String(options.get("nickname", row.get("name", ""))), "egg": bool(options.get("egg", false)),
		"personality": personality, "ot_id": ot_id, "ot_name": String(options.get("ot_name", "")), "ot_gender": int(options.get("ot_gender", 0)),
		"exp": exp_for_level(data, species, level), "level": level, "friendship": int(row.get("friendship", 0)), "item": int(options.get("item", 0)),
		"ivs": Array(options["ivs"]).duplicate() if options.has("ivs") else _roll_ivs(random, int(options.get("iv", 32))), "evs": [0, 0, 0, 0, 0, 0], "contest": [0, 0, 0, 0, 0, 0],
		"ability_num": int(options.get("ability_num", personality & 1)) if int(_abilities(row)[1]) != 0 else 0, "ball": int(options.get("ball", POKE_BALL)),
		"met_location": int(options.get("met_location", 0)), "met_level": level, "met_game": String(data.id), "pokerus": 0, "markings": 0, "ribbons": {},
		"status": 0, "hp": 0, "stats": [0, 0, 0, 0, 0, 0], "moves": [], "pp": [], "pp_ups": [],
	}
	var moves: Array = options.get("moves", [])
	for move: Variant in (moves if not moves.is_empty() else initial_moves(data, species, level)):
		if int(move) != 0:
			add_move(data, mon, int(move))
	calculate_stats(data, mon)
	return mon


static func random_long(random: Gen3Random) -> int:
	var low: int = random.next()
	return low | random.next() << 16


static func _roll_ivs(random: Gen3Random, fixed: int) -> Array:
	if fixed < 32:
		return [fixed, fixed, fixed, fixed, fixed, fixed]
	var out: Array = []
	for word: int in 2:
		var value: int = random.next()
		out.append_array([value & 31, value >> 5 & 31, value >> 10 & 31])
	return out


static func initial_moves(data: GameData, species: int, level: int) -> Array: # `GiveBoxMonInitialMoveset`: the newest four, the oldest dropped first.
	var out: Array = []
	for row: Dictionary in data.learnset(species):
		if int(row["level"]) > level:
			break
		if int(row["move"]) in out:
			continue
		if out.size() == MOVES:
			out.pop_front()
		out.append(int(row["move"]))
	return out


static func moves_at_level(data: GameData, species: int, level: int) -> Array:
	return data.learnset(species).filter(func(row: Dictionary) -> bool: return int(row["level"]) == level).map(
		func(row: Dictionary) -> int: return int(row["move"]))


static func add_move(data: GameData, mon: Dictionary, move: int) -> bool: # `GiveMoveToMon`; false when four are known.
	if (mon["moves"] as Array).size() >= MOVES:
		return false
	mon["moves"].append(move)
	mon["pp"].append(int(data.move(move).get("pp", 0)))
	mon["pp_ups"].append(0)
	return true


static func replace_move(data: GameData, mon: Dictionary, slot: int, move: int) -> void: # `SetMonMoveSlot` after `RemoveMonPPBonus`.
	mon["moves"][slot] = move
	mon["pp"][slot] = int(data.move(move).get("pp", 0))
	mon["pp_ups"][slot] = 0


static func forget_move(mon: Dictionary, slot: int) -> void:
	for key: String in ["moves", "pp", "pp_ups"]:
		mon[key].remove_at(slot)


static func swap_moves(mon: Dictionary, first: int, second: int) -> void:
	for key: String in ["moves", "pp", "pp_ups"]:
		var kept: Variant = mon[key][first]
		mon[key][first] = mon[key][second]
		mon[key][second] = kept


static func max_pp(data: GameData, move: int, ups: int) -> int: # `CalculatePPWithBonus`.
	var base: int = int(data.move(move).get("pp", 0))
	return base + base * 20 * ups / 100


static func slot_max_pp(data: GameData, mon: Dictionary, slot: int) -> int:
	return max_pp(data, int(mon["moves"][slot]), int(mon["pp_ups"][slot]))


static func exp_for_level(data: GameData, species: int, level: int) -> int:
	var table: PackedByteArray = data.gen3_assets(&"mon").bytes("experience")
	var at: int = (int(data.species(species).get("growth_rate", 0)) * (MAX_LEVEL + 1) + clampi(level, 0, MAX_LEVEL)) * 4
	return table.decode_u32(at) if at + 4 <= table.size() else 0


static func level_for_exp(data: GameData, species: int, experience: int) -> int: # `GetLevelFromMonExp`.
	var level: int = 1
	while level < MAX_LEVEL and exp_for_level(data, species, level + 1) <= experience:
		level += 1
	return level


static func nature(mon: Dictionary) -> int:
	return int(mon["personality"]) % NATURES


static func nature_effect(nature_id: int, stat: int) -> int: # `gNatureStatTable`: 1, -1 or 0 for [param stat] 1 to 5.
	var up: int = nature_id / 5 + 1
	var down: int = nature_id % 5 + 1
	return 0 if stat == 0 or up == down else int(stat == up) - int(stat == down)


static func gender_of(data: GameData, species: int, personality: int) -> int:
	match int(data.species(species).get("gender_ratio", 255)):
		0: return GENDER_MALE
		254: return GENDER_FEMALE
		255: return GENDERLESS
		var ratio: return GENDER_FEMALE if ratio > personality & 0xFF else GENDER_MALE


static func gender(data: GameData, mon: Dictionary) -> int:
	return gender_of(data, int(mon["species"]), int(mon["personality"]))


static func is_shiny(mon: Dictionary) -> bool: # Never a species alone, with no personality to be so by.
	if not mon.has("personality"):
		return false
	var ot_id: int = int(mon.get("ot_id", 0))
	var personality: int = int(mon["personality"])
	return (ot_id >> 16) ^ (ot_id & 0xFFFF) ^ (personality >> 16) ^ (personality & 0xFFFF) < SHINY_ODDS


static func unown_letter(personality: int) -> int: # `GET_UNOWN_LETTER`.
	return ((personality >> 18 & 0xC0) | (personality >> 12 & 0x30) | (personality >> 6 & 0x0C) | personality & 3) % Gen3Layout.UNOWN_FORMS


static func _abilities(row: Dictionary) -> Array:
	return row.get("abilities", [0, 0])


static func ability(data: GameData, mon: Dictionary) -> int:
	return int(_abilities(data.species(int(mon["species"])))[int(mon.get("ability_num", 0))])


static func hold_effect(data: GameData, mon: Dictionary) -> int:
	return int(data.item(int(mon.get("item", 0))).get("hold_effect", 0))


static func max_hp(mon: Dictionary) -> int:
	return int(mon["stats"][0])


static func stats_of(mon: Dictionary, base: Dictionary, level: int) -> Array:
	var stats: Array = []
	for stat: int in 6:
		var value: int = (2 * int(base.get(STAT_KEYS[stat], 0)) + int(mon["ivs"][stat]) + int(mon["evs"][stat]) / 4) * level / 100
		if stat == 0:
			value = 1 if int(mon["species"]) == SHEDINJA else value + level + 10
		else:
			value = (value + 5) * (100 + 10 * nature_effect(nature(mon), stat)) / 100
		stats.append(value)
	return stats


static func calculate_stats(data: GameData, mon: Dictionary) -> void: # `CalculateMonStats`, with `GetDeoxysStat`: the level follows the experience, and HP moves with its maximum.
	var species: int = int(mon["species"])
	var level: int = level_for_exp(data, species, int(mon["exp"]))
	var row: Dictionary = data.species(species)
	var old_max: int = int(mon["stats"][0])
	var stats: Array = stats_of(mon, row.get("form_stats", row.get("stats", {})), level)
	mon["level"] = level
	mon["stats"] = stats
	var hp: int = int(mon["hp"])
	if hp == 0 and old_max == 0:
		mon["hp"] = stats[0]
	elif hp != 0:
		mon["hp"] = clampi(hp + int(stats[0]) - old_max, 1, int(stats[0]))


static func heal(data: GameData, mon: Dictionary) -> void: # `HealPlayerParty` for one row.
	mon["hp"] = max_hp(mon)
	mon["status"] = 0
	for slot: int in (mon["moves"] as Array).size():
		mon["pp"][slot] = slot_max_pp(data, mon, slot)


static func gain_exp(data: GameData, mon: Dictionary, amount: int) -> int: # Adds experience up to level 100's and recomputes; the levels gained.
	var species: int = int(mon["species"])
	var before: int = int(mon["level"])
	mon["exp"] = mini(int(mon["exp"]) + amount, exp_for_level(data, species, MAX_LEVEL))
	if level_for_exp(data, species, int(mon["exp"])) != before:
		calculate_stats(data, mon)
	return int(mon["level"]) - before


static func gain_evs(data: GameData, mon: Dictionary, defeated: int) -> void: # `MonGainEVs`.
	var yields: Dictionary = data.species(defeated).get("ev_yield", {})
	var multiplier: int = (2 if int(mon.get("pokerus", 0)) != 0 else 1) * (2 if hold_effect(data, mon) == HOLD_MACHO_BRACE else 1)
	var total: int = ev_total(mon)
	for stat: int in 6:
		if total >= MAX_TOTAL_EVS:
			break
		var gain: int = mini(int(yields.get(STAT_KEYS[stat], 0)) * multiplier, MAX_TOTAL_EVS - total)
		gain = mini(gain, MAX_STAT_EVS - int(mon["evs"][stat]))
		mon["evs"][stat] = int(mon["evs"][stat]) + gain
		total += gain


static func ev_total(mon: Dictionary) -> int:
	return (mon["evs"] as Array).reduce(func(sum: int, value: Variant) -> int: return sum + int(value), 0)


static func adjust_friendship(data: GameData, mon: Dictionary, event: Friendship, map_section: int, random: Gen3Random) -> void: # `AdjustFriendship`; its caller decides whether a league battle counts.
	if bool(mon["egg"]) or event == Friendship.WALKING and random.next() & 1 != 0:
		return
	var now: int = int(mon["friendship"])
	change_friendship(data, mon, int(FRIENDSHIP_CHANGES[event][0 if now < 100 else (1 if now < 200 else 2)]), map_section)


static func change_friendship(data: GameData, mon: Dictionary, change: int, map_section: int) -> void:
	if change > 0:
		if hold_effect(data, mon) == HOLD_FRIENDSHIP_UP:
			change = change * 150 / 100
		change += int(int(mon.get("ball", 0)) == LUXURY_BALL) + int(int(mon.get("met_location", 0)) == map_section)
	mon["friendship"] = clampi(int(mon["friendship"]) + change, 0, MAX_FRIENDSHIP)


static func level_evolution(data: GameData, mon: Dictionary, day: bool) -> int: # `GetEvolutionTargetSpecies(EVO_MODE_NORMAL)`: the last row that holds, or 0.
	var target: int = 0
	if hold_effect(data, mon) == HOLD_PREVENT_EVOLVE or bool(mon["egg"]):
		return 0
	var clockless: bool = data.id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN] # Whose two day-and-night cases are empty.
	for row: Dictionary in data.evolutions(int(mon["species"])):
		if clockless and int(row["method"]) in [Evolve.FRIENDSHIP_DAY, Evolve.FRIENDSHIP_NIGHT]:
			continue
		if _evolves(mon, int(row["method"]), int(row["parameter"]), day):
			target = int(row["target"])
	return target


static func _evolves(mon: Dictionary, method: int, parameter: int, day: bool) -> bool:
	if method in LEVEL_METHODS and parameter > int(mon["level"]):
		return false
	var difference: int = int(mon["stats"][1]) - int(mon["stats"][2])
	var friendly: bool = int(mon["friendship"]) >= EVOLVE_FRIENDSHIP
	match method:
		Evolve.FRIENDSHIP: return friendly
		Evolve.FRIENDSHIP_DAY: return friendly and day
		Evolve.FRIENDSHIP_NIGHT: return friendly and not day
		Evolve.LEVEL, Evolve.NINJASK: return true
		Evolve.ATTACK_ABOVE: return difference > 0
		Evolve.EQUAL: return difference == 0
		Evolve.ATTACK_BELOW: return difference < 0
		Evolve.SILCOON: return (int(mon["personality"]) >> 16) % 10 <= 4
		Evolve.CASCOON: return (int(mon["personality"]) >> 16) % 10 > 4
		Evolve.BEAUTY: return parameter <= int(mon.get("contest", [0, 0])[1])
	return false


static func item_evolution(data: GameData, mon: Dictionary, item: int) -> int: # What [param item] makes of [param mon], or 0; a mod's item may stand for a stone or for a trade.
	var own: Dictionary = data.item(item).get("evolution", {})
	if int(own.get("method", 0)) == Gen2Layout.EVOLVE_TRADE:
		return trade_evolution(data, mon)
	for row: Dictionary in data.evolutions(int(mon["species"])):
		if int(row["method"]) == Evolve.ITEM and int(row["parameter"]) == int(own.get("parameter", item)):
			return int(row["target"])
	return 0


static func trade_evolution(data: GameData, mon: Dictionary) -> int: # `GetEvolutionTargetSpecies(EVO_MODE_TRADE)`, whose caller takes a held item it asked for with [method spend_trade_item].
	if hold_effect(data, mon) == HOLD_PREVENT_EVOLVE:
		return 0
	for row: Dictionary in data.evolutions(int(mon["species"])):
		if int(row["method"]) == Evolve.TRADE or int(row["method"]) == Evolve.TRADE_ITEM and int(row["parameter"]) == int(mon["item"]):
			return int(row["target"])
	return 0


static func spend_trade_item(data: GameData, mon: Dictionary) -> void:
	if data.evolutions(int(mon["species"])).any(func(row: Dictionary) -> bool: return int(row["method"]) == Evolve.TRADE_ITEM and int(row["parameter"]) == int(mon["item"])):
		mon["item"] = 0


static func evolve(data: GameData, mon: Dictionary, target: int) -> void: # `Task_EvolutionScene`'s species change; a nickname that was the species' own follows it.
	if String(mon["nickname"]) == String(data.species(int(mon["species"])).get("name", "")):
		mon["nickname"] = String(data.species(target).get("name", ""))
	mon["species"] = target
	calculate_stats(data, mon)


static func can_learn_machine(data: GameData, species: int, machine: int) -> bool: # `CanSpeciesLearnTMHM`, [param machine] 0 to 57.
	var table: PackedByteArray = data.gen3_assets(&"mon").bytes("tmhm_learnsets")
	var at: int = data.gen3_species_id(species) * 8 + (machine >> 3)
	return at < table.size() and table[at] >> (machine & 7) & 1 != 0


static func tutor_count(data: GameData) -> int:
	return data.gen3_assets(&"mon").bytes("tutor_moves").size() / 2


static func tutor_move(data: GameData, tutor: int) -> int: # `GetTutorMove`.
	var table: PackedByteArray = data.gen3_assets(&"mon").bytes("tutor_moves")
	if tutor * 2 < table.size():
		return table.decode_u16(tutor * 2)
	for row: Array in STARTER_TUTORS:
		if row[2] == tutor:
			return row[1]
	return 0


static func relearner_moves(data: GameData, mon: Dictionary) -> Array: # `GetMoveRelearnerMoves`: what its level has offered and it no longer knows.
	var out: Array = []
	for row: Dictionary in data.learnset(int(mon["species"])):
		var move: int = int(row["move"])
		if int(row["level"]) <= int(mon["level"]) and move not in out and move not in (mon["moves"] as Array).map(func(known: Variant) -> int: return int(known)):
			out.append(move)
	return out


static func can_learn_tutor(data: GameData, species: int, tutor: int) -> bool:
	if STARTER_TUTORS.any(func(row: Array) -> bool: return row[0] == species and row[2] == tutor):
		return true
	var table: PackedByteArray = data.gen3_assets(&"mon").bytes("tutor_learnsets")
	var row: int = table.size() / Gen3Layout.SPECIES_COUNT
	var at: int = data.gen3_species_id(species) * row + (tutor >> 3)
	return row > tutor >> 3 and at < table.size() and table[at] >> (tutor & 7) & 1 != 0


static func egg_moves(data: GameData, species: int) -> Array: # `GetEggMoves`: `gEggMoves` marks a species as its id over 20000.
	var table: PackedByteArray = data.gen3_assets(&"mon").bytes("egg_moves")
	var out: Array = []
	var found: bool = false
	for at: int in range(0, table.size() - 1, 2):
		var word: int = table.decode_u16(at)
		if word > 20000:
			if found:
				break
			found = word - 20000 == data.gen3_species_id(species)
		elif found:
			out.append(word)
	return out


static func trainer_party(data: GameData, number: int, random: Gen3Random) -> Array[Dictionary]: # `CreateNPCTrainerParty`: a personality from the names' letters, so a trainer's Pokémon never change.
	var trainer: Dictionary = data.trainer_party(number)
	var out: Array[Dictionary] = []
	var name_hash: int = 0
	for row: Dictionary in trainer.get("party", []):
		for code: int in Gen3Text.encode(String(trainer["name"])) + Gen3Text.encode(String(data.species(int(row["species"])).get("name", ""))):
			name_hash += code if code != Gen3Text.EOS else 0
		var low: int = 0x80 if bool(trainer["double_battle"]) else (0x78 if bool(trainer["female"]) else 0x88)
		var personality: int = (low + (name_hash << 8)) & 0xFFFFFFFF
		var options: Dictionary = {"personality": personality, "iv": int(row["iv"]) * 31 / 255, "item": int(row["item"]), "moves": row["moves"],
			"ot_id": random_long(random), "ot_name": String(trainer["name"])}
		while is_shiny(options): # OT_ID_RANDOM_NO_SHINY.
			options["ot_id"] = random_long(random)
		out.append(create(data, int(row["species"]), int(row["level"]), random, options))
	return out


static func integers(value: Variant) -> Variant: # A saved row back from JSON, whose numbers are floats and whose keys are text.
	if value is float:
		return int(value)
	if value is Array:
		return (value as Array).map(integers)
	if value is Dictionary:
		var out: Dictionary = {}
		for key: Variant in value:
			out[int(key) if key is String and (key as String).is_valid_int() else key] = integers(value[key])
		return out
	return value
