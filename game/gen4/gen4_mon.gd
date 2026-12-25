class_name Gen4Mon
extends RefCounted

## `pokemon.c` over one Pokémon's Dictionary, with the keys of [Gen3Mon] and those Generation 4 adds: `form`,
## `ability` (the number itself, which the cartridge stores), `egg_location`, `met_date` and `egg_date`
## (`[year, month, day]`, the year from 2000), `met_terrain`, `fateful`, `language`, `capsule`, `seals`,
## `leaves`, `ball_hgss` and `mood`. Six-entry arrays run HP, Attack, Defense, Speed, Sp. Atk, Sp. Def.

const MAX_LEVEL: int = 100
const MOVES: int = 4
const PARTY_SIZE: int = 6
const STAT_KEYS: Array[String] = ["hp", "attack", "defense", "speed", "sp_attack", "sp_defense"]
const MAX_TOTAL_EVS: int = 510
const MAX_STAT_EVS: int = 255
const MAX_FRIENDSHIP: int = 255
const GENDER_MALE: int = 0
const GENDER_FEMALE: int = 1
const GENDERLESS: int = 2
const SHINY_ODDS: int = 8
const NATURES: int = 25
const POKE_BALL: int = 4
const LUXURY_BALL: int = 11
const HEAL_BALL: int = 14
const GRISEOUS_ORB: int = 112
const KADABRA: int = 64
const SHEDINJA: int = 292
const DEOXYS: int = 386
const WORMADAM: int = 413
const ROTOM: int = 479
const GIRATINA: int = 487
const SHAYMIN: int = 492
const ARCEUS: int = 493
const FORM_MEMBERS: Dictionary = {DEOXYS: [496, 3], WORMADAM: [499, 2], GIRATINA: [501, 1], SHAYMIN: [502, 1], ROTOM: [503, 5]} ## `Pokemon_GetFormNarcIndex`: the first form's file, and how many there are.
const ROTOM_MOVES: Array[int] = [0, 315, 56, 59, 403, 437] ## Overheat, Hydro Pump, Blizzard, Air Slash, Leaf Storm.
const THUNDER_SHOCK: int = 84
const FRUSTRATION: int = 218
const CAPSULE_BYTES: int = 24 ## Eight seals.

const SLEEP_MASK: int = 7 ## `MON_CONDITION_*`.
const POISON: int = 0x08
const BURN: int = 0x10
const FREEZE: int = 0x20
const PARALYSIS: int = 0x40
const TOXIC: int = 0x80
const TOXIC_COUNTER: int = 0xF00

const HOLD_EVS_UP: int = 50 ## `HOLD_EFFECT_*`.
const HOLD_FRIENDSHIP_UP: int = 53
const HOLD_NO_EVOLVE: int = 64
const HOLD_POWER_ITEMS: Array[int] = [122, 117, 118, 121, 119, 120] ## The Power items, by the stat they train.
const PLATE_TYPES: Dictionary = {126: 10, 127: 11, 128: 13, 129: 12, 130: 15, 131: 1, 132: 3, 133: 4, 134: 2, 135: 14, 136: 6, 137: 5, 138: 7, 139: 16, 140: 17, 141: 8}

enum Friendship { LEVEL_UP, UNUSED_1, UNUSED_2, BEAT_LEADER, LEARN_TMHM, WALK_CYCLE, BATTLE_FAINT, SURVIVED_POISON, BATTLE_FAINT_STRONG, CONTEST_WIN }
const FRIENDSHIP_CHANGES: Array = [[5, 3, 2], [5, 3, 2], [1, 1, 0], [3, 2, 1], [1, 1, 0], [1, 1, 1], [-1, -1, -1], [-5, -5, -10], [-5, -5, -10], [3, 2, 1]]
const MOOD_CHANGES: Dictionary = {Friendship.LEVEL_UP: 40, Friendship.LEARN_TMHM: 40, Friendship.BATTLE_FAINT: -80, Friendship.SURVIVED_POISON: -50,
	Friendship.BATTLE_FAINT_STRONG: -100} ## `sMoodModifiers`: how the partner that follows feels, in HeartGold and SoulSilver.
const MAX_MOOD: int = 127

enum Evolve { NONE, FRIENDSHIP, FRIENDSHIP_DAY, FRIENDSHIP_NIGHT, LEVEL, TRADE, TRADE_ITEM, ITEM, ATTACK_ABOVE, EQUAL, ATTACK_BELOW, PERSONALITY_LOW, PERSONALITY_HIGH,
	NINJASK, SHEDINJA, BEAUTY, ITEM_MALE, ITEM_FEMALE, HELD_ITEM_DAY, HELD_ITEM_NIGHT, KNOWS_MOVE, SPECIES_IN_PARTY, LEVEL_MALE, LEVEL_FEMALE, MAGNETIC_FIELD,
	MOSS_ROCK, ICE_ROCK }
const EVOLVE_FRIENDSHIP: int = 220
const BY_LEVEL: Array[int] = [Evolve.LEVEL, Evolve.ATTACK_ABOVE, Evolve.EQUAL, Evolve.ATTACK_BELOW, Evolve.PERSONALITY_LOW, Evolve.PERSONALITY_HIGH, Evolve.NINJASK,
	Evolve.LEVEL_MALE, Evolve.LEVEL_FEMALE]
const FLAVOR_STATS: Array[int] = [1, 4, 3, 5, 2] ## The stat each flavor goes with: spicy, dry, sweet, bitter, sour.
const HELD_ITEM_ODDS: Array = [[45, 95], [20, 80]] ## Below the first nothing, below the second the common one; the second row under Compound Eyes.

static var _forms: Dictionary = {} ## Forms' own records and the experience tables, by the [Gen4Files] they come from.
static var _growth: Dictionary = {}


## `Pokemon_InitWith`. Options: `iv` fixes all six, `ivs`, `personality`, `ot_id`, `no_shiny` draws a trainer
## number until it is not shiny, `ot_name`, `ot_gender`, `moves`, `item`, `ball`, `form`, `met_location`,
## `egg_location`, `met_terrain`, `nickname`, `egg`, `friendship`.
static func create(data: GameData, species: int, level: int, random: Gen3Random, options: Dictionary = {}) -> Dictionary:
	var form: int = int(options.get("form", 0))
	var row: Dictionary = record(data, species, form)
	var personality: int = int(options["personality"]) if options.has("personality") else random_long(random)
	var ot_id: int = int(options.get("ot_id", 0))
	if bool(options.get("no_shiny", false)):
		ot_id = random_long(random)
		while shiny_pair(ot_id, personality):
			ot_id = random_long(random)
	var mon: Dictionary = {
		"species": species, "form": form, "nickname": String(options.get("nickname", row.get("name", ""))), "egg": bool(options.get("egg", false)),
		"personality": personality, "ot_id": ot_id, "ot_name": String(options.get("ot_name", "")), "ot_gender": int(options.get("ot_gender", 0)),
		"exp": exp_for_level(data, species, level), "level": level, "friendship": int(options.get("friendship", row.get("friendship", 0))), "item": int(options.get("item", 0)),
		"ivs": Array(options["ivs"]).duplicate() if options.has("ivs") else _roll_ivs(random, int(options.get("iv", 32))), "evs": [0, 0, 0, 0, 0, 0], "contest": [0, 0, 0, 0, 0, 0],
		"ability_num": 0, "ability": 0, "ball": int(options.get("ball", POKE_BALL)), "met_location": int(options.get("met_location", 0)), "met_level": level,
		"met_game": String(data.id), "egg_location": int(options.get("egg_location", 0)), "met_date": [0, 0, 0], "egg_date": [0, 0, 0],
		"met_terrain": int(options.get("met_terrain", 0)), "fateful": bool(options.get("fateful", false)), "language": 2, "pokerus": 0, "markings": 0, "ribbons": {},
		"capsule": 0, "seals": [], "leaves": 0, "mood": 0, "ball_hgss": 0, "status": 0, "hp": 0, "stats": [0, 0, 0, 0, 0, 0], "moves": [], "pp": [], "pp_ups": [],
	}
	calculate_ability(data, mon)
	if options.has("ability_num"):
		mon["ability_num"] = int(options["ability_num"])
		mon["ability"] = int(_abilities(row)[int(mon["ability_num"])])
	var moves: Array = options.get("moves", [])
	for move: Variant in (moves if not moves.is_empty() else initial_moves(data, species, level, form)):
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


static func form_member(species: int, form: int) -> int: ## `Pokemon_GetFormNarcIndex`: the file a form reads, its species' own unless it has stats of its own.
	var row: Array = FORM_MEMBERS.get(species, [0, 0])
	return int(row[0]) + form - 1 if form > 0 and form <= int(row[1]) else species


static func record(data: GameData, species: int, form: int = 0) -> Dictionary: ## A species' record with what the form changes in it.
	var row: Dictionary = data.species(species)
	var file: int = form_member(species, form)
	if file == species:
		return row
	var files: Gen4Files = data.gen4_files()
	var name := "%d/%d" % [files.get_instance_id(), file]
	if not _forms.has(name):
		var own: PackedByteArray = files.member(&"personal", file)
		var merged: Dictionary = row.duplicate()
		if not own.is_empty():
			merged.merge(Gen4Records.personal(own), true)
			merged["learnset"] = Gen4Records.learnset(files.member(&"wotbl", file))
		_forms[name] = merged
	return _forms[name]


static func form_count(species: int) -> int:
	return int((FORM_MEMBERS.get(species, [0, 0]) as Array)[1]) + 1


static func initial_moves(data: GameData, species: int, level: int, form: int = 0) -> Array: ## `BoxPokemon_SetDefaultMoves`: the newest four, the oldest dropped first.
	var out: Array = []
	for row: Dictionary in record(data, species, form).get("learnset", []):
		if int(row["level"]) > level:
			break
		if int(row["move"]) in out:
			continue
		if out.size() == MOVES:
			out.pop_front()
		out.append(int(row["move"]))
	return out


static func moves_at_level(data: GameData, species: int, level: int, form: int = 0) -> Array:
	return (record(data, species, form).get("learnset", []) as Array).filter(func(row: Dictionary) -> bool: return int(row["level"]) == level).map(
		func(row: Dictionary) -> int: return int(row["move"]))


static func add_move(data: GameData, mon: Dictionary, move: int) -> bool: ## False when four are known.
	if (mon["moves"] as Array).size() >= MOVES:
		return false
	mon["moves"].append(move)
	mon["pp"].append(int(data.move(move).get("pp", 0)))
	mon["pp_ups"].append(0)
	return true


static func replace_move(data: GameData, mon: Dictionary, slot: int, move: int) -> void: ## `Pokemon_ResetMoveSlot`.
	mon["moves"][slot] = move
	mon["pp"][slot] = int(data.move(move).get("pp", 0))
	mon["pp_ups"][slot] = 0


static func forget_move(mon: Dictionary, slot: int) -> void: ## `Pokemon_ClearMoveSlot`.
	for key: String in ["moves", "pp", "pp_ups"]:
		mon[key].remove_at(slot)


static func swap_moves(mon: Dictionary, first: int, second: int) -> void:
	for key: String in ["moves", "pp", "pp_ups"]:
		var kept: Variant = mon[key][first]
		mon[key][first] = mon[key][second]
		mon[key][second] = kept


static func max_pp(data: GameData, move: int, ups: int) -> int: ## `MoveTable_CalcMaxPP`.
	var base: int = int(data.move(move).get("pp", 0)) if move != 0 else 0
	return base + base * 20 * mini(ups, 3) / 100


static func slot_max_pp(data: GameData, mon: Dictionary, slot: int) -> int:
	return max_pp(data, int(mon["moves"][slot]), int(mon["pp_ups"][slot]))


static func _growth_table(data: GameData, species: int) -> PackedInt32Array:
	var rate: int = int(data.species(species).get("growth_rate", 0))
	var files: Gen4Files = data.gen4_files()
	var name := "%d/%d" % [files.get_instance_id(), rate]
	if not _growth.has(name):
		_growth[name] = files.member(&"growtbl", rate).to_int32_array()
	return _growth[name]


static func exp_for_level(data: GameData, species: int, level: int) -> int:
	var table: PackedInt32Array = _growth_table(data, species)
	var at: int = clampi(level, 0, MAX_LEVEL)
	return table[at] if at < table.size() else 0


static func level_for_exp(data: GameData, species: int, experience: int) -> int: ## `Pokemon_GetSpeciesLevelAt`.
	var table: PackedInt32Array = _growth_table(data, species)
	var level: int = 1
	while level < MAX_LEVEL and level + 1 < table.size() and table[level + 1] <= experience:
		level += 1
	return level


static func nature(mon: Dictionary) -> int:
	return int(mon["personality"]) % NATURES


static func nature_effect(nature_id: int, stat: int) -> int: ## `sNatureStatAffinities`: 1, -1 or 0 for [param stat] 1 to 5.
	var up: int = nature_id / 5 + 1
	var down: int = nature_id % 5 + 1
	return 0 if stat == 0 or up == down else int(stat == up) - int(stat == down)


static func flavor_affinity(personality: int, flavor: int) -> int: ## `Pokemon_GetFlavorAffinityOf`: -1 for a flavor it dislikes.
	return nature_effect(personality % NATURES, FLAVOR_STATS[flavor])


static func gender_of(data: GameData, species: int, personality: int) -> int:
	match int(data.species(species).get("gender_ratio", 255)):
		0: return GENDER_MALE
		254: return GENDER_FEMALE
		255: return GENDERLESS
		var ratio: return GENDER_FEMALE if ratio > personality & 0xFF else GENDER_MALE


static func gender(data: GameData, mon: Dictionary) -> int:
	return gender_of(data, int(mon["species"]), int(mon["personality"]))


static func personality_with(data: GameData, species: int, wanted_gender: int, wanted_nature: int) -> int: ## `Pokemon_CreatePersonalityWithGenderAndNature`.
	var ratio: int = int(data.species(species).get("gender_ratio", 255))
	return wanted_nature if ratio in [0, 254, 255] or wanted_gender != GENDER_MALE else 25 * (ratio / 25 + 1) + wanted_nature


static func shiny_pair(ot_id: int, personality: int) -> bool:
	return (ot_id >> 16) ^ (ot_id & 0xFFFF) ^ (personality >> 16) ^ (personality & 0xFFFF) < SHINY_ODDS


static func is_shiny(mon: Dictionary) -> bool: ## Never a species alone, with no personality to be so by.
	return mon.has("personality") and shiny_pair(int(mon.get("ot_id", 0)), int(mon["personality"]))


static func shiny_personality(ot_id: int, random: Gen3Random) -> int: ## `Pokemon_FindShinyPersonality`, for the Poké Radar and the red Gyarados.
	var wanted: int = ((ot_id >> 16) ^ (ot_id & 0xFFFF)) >> 3
	var low: int = random.next() & 7
	var high: int = random.next() & 7
	for bit: int in 13:
		if wanted >> bit & 1 != 0:
			if random.next() & 1 != 0:
				low |= 8 << bit
			else:
				high |= 8 << bit
		elif random.next() & 1 != 0:
			low |= 8 << bit
			high |= 8 << bit
	return low | high << 16


static func unown_letter(personality: int) -> int:
	return ((personality >> 18 & 0xC0) | (personality >> 12 & 0x30) | (personality >> 6 & 0x0C) | personality & 3) % 28


static func _abilities(row: Dictionary) -> Array:
	return row.get("abilities", [0, 0])


static func calculate_ability(data: GameData, mon: Dictionary) -> void: ## `Pokemon_CalcAbility`.
	var own: Array = _abilities(record(data, int(mon["species"]), int(mon.get("form", 0))))
	mon["ability_num"] = int(mon["personality"]) & 1 if int(own[1]) != 0 else 0
	mon["ability"] = int(own[int(mon["ability_num"])])


static func ability(data: GameData, mon: Dictionary) -> int:
	if int(mon.get("ability", 0)) != 0:
		return int(mon["ability"])
	return int(_abilities(record(data, int(mon["species"]), int(mon.get("form", 0))))[int(mon.get("ability_num", 0))])


static func types(data: GameData, mon: Dictionary) -> Array:
	if int(mon["species"]) == ARCEUS and int(mon.get("form", 0)) != 0:
		return [int(mon["form"]), int(mon["form"])]
	return record(data, int(mon["species"]), int(mon.get("form", 0))).get("types", [0, 0])


static func hold_effect(data: GameData, mon: Dictionary) -> int:
	return int(data.item(int(mon["item"])).get("hold_effect", 0)) if int(mon.get("item", 0)) != 0 else 0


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


static func calculate_stats(data: GameData, mon: Dictionary) -> void: ## `Pokemon_CalcLevelAndStats`: the level follows the experience.
	mon["level"] = level_for_exp(data, int(mon["species"]), int(mon["exp"]))
	refresh_stats(data, mon)


static func refresh_stats(data: GameData, mon: Dictionary) -> void: ## `Pokemon_CalcStats`: for the level it has, HP moving with its maximum.
	var species: int = int(mon["species"])
	var old_max: int = int(mon["stats"][0])
	mon["stats"] = stats_of(mon, record(data, species, int(mon.get("form", 0))).get("stats", {}), int(mon["level"]))
	var hp: int = int(mon["hp"])
	if hp == 0 and old_max != 0:
		return
	mon["hp"] = 1 if species == SHEDINJA else (max_hp(mon) if hp == 0 else clampi(hp + max_hp(mon) - old_max, 1, max_hp(mon)))


static func heal(data: GameData, mon: Dictionary) -> void: ## `Party_HealAllMembers` for one.
	mon["hp"] = max_hp(mon)
	mon["status"] = 0
	for slot: int in (mon["moves"] as Array).size():
		mon["pp"][slot] = slot_max_pp(data, mon, slot)


static func gain_exp(data: GameData, mon: Dictionary, amount: int) -> int: ## Adds experience up to level 100's and recomputes; the levels gained.
	var species: int = int(mon["species"])
	var before: int = int(mon["level"])
	mon["exp"] = mini(int(mon["exp"]) + amount, exp_for_level(data, species, MAX_LEVEL))
	if level_for_exp(data, species, int(mon["exp"])) != before:
		calculate_stats(data, mon)
	return int(mon["level"]) - before


static func gain_evs(data: GameData, mon: Dictionary, defeated: int, form: int = 0) -> void: ## `BattleScript_CalcEffortValues`.
	var yields: Dictionary = record(data, defeated, form).get("ev_yield", {})
	var held: int = hold_effect(data, mon)
	var multiplier: int = (2 if int(mon.get("pokerus", 0)) != 0 else 1) * (2 if held == HOLD_EVS_UP else 1)
	var total: int = ev_total(mon)
	for stat: int in 6:
		if total >= MAX_TOTAL_EVS:
			break
		var gain: int = int(yields.get(STAT_KEYS[stat], 0))
		if held == HOLD_POWER_ITEMS[stat]:
			gain += int(data.item(int(mon["item"])).get("hold_effect_parameter", 0))
		gain = mini(gain * multiplier, mini(MAX_TOTAL_EVS - total, MAX_STAT_EVS - int(mon["evs"][stat])))
		mon["evs"][stat] = int(mon["evs"][stat]) + gain
		total += gain


static func ev_total(mon: Dictionary) -> int:
	return (mon["evs"] as Array).reduce(func(sum: int, value: Variant) -> int: return sum + int(value), 0)


## `Pokemon_UpdateFriendship`; [param location] is the map label an egg's own place is compared with.
static func adjust_friendship(data: GameData, mon: Dictionary, event: Friendship, location: int, random: Gen3Random) -> void:
	if event == Friendship.WALK_CYCLE and random.next() & 1 != 0 or bool(mon["egg"]):
		return
	var now: int = int(mon["friendship"])
	var change: int = int(FRIENDSHIP_CHANGES[event][0 if now < 100 else (1 if now < 200 else 2)])
	if change > 0:
		change += int(int(mon.get("ball", 0)) == LUXURY_BALL) + int(int(mon.get("egg_location", 0)) == location)
		if hold_effect(data, mon) == HOLD_FRIENDSHIP_UP:
			change = change * 150 / 100
	mon["friendship"] = clampi(now + change, 0, MAX_FRIENDSHIP)
	if Gen4Layout.family(data.id) == &"heartgold":
		mon["mood"] = clampi(int(mon.get("mood", 0)) + MOOD_CHANGES.get(event, 0), -MAX_MOOD, MAX_MOOD)


static func change_friendship(data: GameData, mon: Dictionary, change: int, location: int) -> bool: ## `UpdatePokemonFriendship`, an item's; false when it cannot move.
	var now: int = int(mon["friendship"])
	if now == MAX_FRIENDSHIP and change > 0 or now == 0 and change < 0:
		return false
	if change > 0:
		if hold_effect(data, mon) == HOLD_FRIENDSHIP_UP:
			change = change * 150 / 100
		change += int(int(mon.get("ball", 0)) == LUXURY_BALL) + int(int(mon.get("egg_location", 0)) == location)
	mon["friendship"] = clampi(now + change, 0, MAX_FRIENDSHIP)
	return true


## `Pokemon_GetEvolutionTargetSpecies(EVO_CLASS_BY_LEVEL)`: what a level gained makes of it, or 0.
## [param place] is the [enum Evolve] of the location it stands in, 0 for none.
static func level_evolution(data: GameData, mon: Dictionary, day: bool, party: Array = [], place: int = 0) -> int:
	return int(level_evolution_row(data, mon, day, party, place).get("target", 0))


static func level_evolution_row(data: GameData, mon: Dictionary, day: bool, party: Array = [], place: int = 0) -> Dictionary: ## The same, with the method, for Shedinja.
	if bool(mon["egg"]) or int(mon["species"]) != KADABRA and hold_effect(data, mon) == HOLD_NO_EVOLVE:
		return {}
	for row: Dictionary in data.evolutions(int(mon["species"])):
		var method: int = int(row["method"])
		if method in BY_LEVEL:
			if int(row["parameter"]) <= int(mon["level"]) and _level_condition(data, mon, method):
				return row
		elif _other_condition(mon, method, int(row["parameter"]), day, party, place):
			return row
	return {}


static func _level_condition(data: GameData, mon: Dictionary, method: int) -> bool:
	var difference: int = int(mon["stats"][1]) - int(mon["stats"][2])
	match method:
		Evolve.ATTACK_ABOVE: return difference > 0
		Evolve.EQUAL: return difference == 0
		Evolve.ATTACK_BELOW: return difference < 0
		Evolve.PERSONALITY_LOW: return (int(mon["personality"]) >> 16) % 10 < 5
		Evolve.PERSONALITY_HIGH: return (int(mon["personality"]) >> 16) % 10 >= 5
		Evolve.LEVEL_MALE: return gender(data, mon) == GENDER_MALE
		Evolve.LEVEL_FEMALE: return gender(data, mon) == GENDER_FEMALE
	return true


static func _other_condition(mon: Dictionary, method: int, parameter: int, day: bool, party: Array, place: int) -> bool:
	var friendly: bool = int(mon["friendship"]) >= EVOLVE_FRIENDSHIP
	match method:
		Evolve.FRIENDSHIP: return friendly
		Evolve.FRIENDSHIP_DAY: return friendly and day
		Evolve.FRIENDSHIP_NIGHT: return friendly and not day
		Evolve.BEAUTY: return parameter <= int(mon.get("contest", [0, 0])[1])
		Evolve.HELD_ITEM_DAY: return day and parameter == int(mon["item"])
		Evolve.HELD_ITEM_NIGHT: return not day and parameter == int(mon["item"])
		Evolve.KNOWS_MOVE: return (mon["moves"] as Array).any(func(move: Variant) -> bool: return int(move) == parameter)
		Evolve.SPECIES_IN_PARTY: return party.any(func(other: Dictionary) -> bool: return int(other["species"]) == parameter)
		Evolve.MAGNETIC_FIELD, Evolve.MOSS_ROCK, Evolve.ICE_ROCK: return place == method
	return false


static func item_evolution(data: GameData, mon: Dictionary, item: int) -> int: ## What [param item] makes of [param mon], or 0; a mod's item may stand for a stone or for a trade.
	var own: Dictionary = data.item(item).get("evolution", {})
	if int(own.get("method", 0)) == Gen2Layout.EVOLVE_TRADE:
		return trade_evolution(data, mon)
	for row: Dictionary in data.evolutions(int(mon["species"])):
		if int(row["parameter"]) != int(own.get("parameter", item)):
			continue
		var method: int = int(row["method"])
		if method == Evolve.ITEM or method == Evolve.ITEM_MALE and gender(data, mon) == GENDER_MALE or method == Evolve.ITEM_FEMALE and gender(data, mon) == GENDER_FEMALE:
			return int(row["target"])
	return 0


static func trade_evolution(data: GameData, mon: Dictionary) -> int: ## Its caller takes a held item it asked for with [method spend_evolution_item].
	if int(mon["species"]) != KADABRA and hold_effect(data, mon) == HOLD_NO_EVOLVE:
		return 0
	for row: Dictionary in data.evolutions(int(mon["species"])):
		if int(row["method"]) == Evolve.TRADE or int(row["method"]) == Evolve.TRADE_ITEM and int(row["parameter"]) == int(mon["item"]):
			return int(row["target"])
	return 0


static func spend_evolution_item(data: GameData, mon: Dictionary, target: int) -> void: ## The Metal Coat of a trade, the Razor Claw of a night: gone with the evolution.
	for row: Dictionary in data.evolutions(int(mon["species"])):
		if int(row["target"]) == target and int(row["method"]) in [Evolve.TRADE_ITEM, Evolve.HELD_ITEM_DAY, Evolve.HELD_ITEM_NIGHT] and int(row["parameter"]) == int(mon["item"]):
			mon["item"] = 0
			return


static func evolve(data: GameData, mon: Dictionary, target: int) -> void: ## A nickname that was the species' own follows it.
	if not has_nickname(data, mon):
		mon["nickname"] = String(data.species(target).get("name", ""))
	mon["species"] = target
	calculate_ability(data, mon)
	calculate_stats(data, mon)


static func shell_of(data: GameData, mon: Dictionary) -> Dictionary: ## The Shedinja that a Nincada, [param mon] by now, leaves behind.
	var out: Dictionary = mon.duplicate(true)
	out.merge({"species": SHEDINJA, "nickname": String(data.species(SHEDINJA).get("name", "")), "ball": POKE_BALL, "ball_hgss": 0, "item": 0, "markings": 0, "ribbons": {},
		"capsule": 0, "seals": [], "leaves": 0, "mood": 0, "status": 0}, true)
	out.erase("mail")
	calculate_ability(data, out)
	calculate_stats(data, out)
	return out


static func has_nickname(data: GameData, mon: Dictionary) -> bool:
	return String(mon["nickname"]) != String(data.species(int(mon["species"])).get("name", ""))


static func can_learn_machine(data: GameData, species: int, machine: int, form: int = 0) -> bool: ## `CanPokemonFormLearnTM`, [param machine] 0 to 99.
	return (record(data, species, form).get("tmhm", []) as Array).any(func(known: Variant) -> bool: return int(known) == machine)


static func relearner_moves(data: GameData, mon: Dictionary) -> Array: ## What its level has offered and it no longer knows.
	var out: Array = []
	var known: Array = (mon["moves"] as Array).map(func(move: Variant) -> int: return int(move))
	for row: Dictionary in record(data, int(mon["species"]), int(mon.get("form", 0))).get("learnset", []):
		var move: int = int(row["move"])
		if int(row["level"]) <= int(mon["level"]) and move not in out and move not in known:
			out.append(move)
	return out


static func set_form(data: GameData, mon: Dictionary, form: int) -> void: ## Shaymin, Giratina, Deoxys: the ability and the stats follow.
	mon["form"] = form
	calculate_ability(data, mon)
	calculate_stats(data, mon)


static func update_held_form(data: GameData, mon: Dictionary) -> void: ## `Pokemon_SetArceusForm` and `Pokemon_SetGiratinaFormByHeldItem`: called when a held item changes hands.
	if int(mon["species"]) == ARCEUS:
		mon["form"] = int(PLATE_TYPES.get(hold_effect(data, mon), 0))
	elif int(mon["species"]) == GIRATINA and Gen4Layout.family(data.id) != &"diamond":
		set_form(data, mon, int(int(mon["item"]) == GRISEOUS_ORB))


static func can_take_sky_form(mon: Dictionary, hour: int) -> bool: ## `Pokemon_CanShayminSkyForm`, for the Gracidea.
	return int(mon["species"]) == SHAYMIN and int(mon.get("form", 0)) == 0 and int(mon["hp"]) > 0 and bool(mon.get("fateful", false)) \
			and int(mon["status"]) & FREEZE == 0 and hour >= 4 and hour < 20


static func set_rotom_form(data: GameData, mon: Dictionary, form: int, slot: int = 0) -> void: ## `Pokemon_SetRotomForm`: its appliance's move takes the last one's place, else a free slot, else [param slot].
	var wanted: int = ROTOM_MOVES[form]
	var at: int = 0
	while at < (mon["moves"] as Array).size():
		if int(mon["moves"][at]) in ROTOM_MOVES:
			if wanted == 0:
				forget_move(mon, at)
				continue
			replace_move(data, mon, at, wanted)
			wanted = 0
		at += 1
	if wanted != 0 and not add_move(data, mon, wanted):
		replace_move(data, mon, slot, wanted)
	if (mon["moves"] as Array).is_empty():
		add_move(data, mon, THUNDER_SHOCK)
	set_form(data, mon, form)


static func give_held_item(data: GameData, mon: Dictionary, compound_eyes: bool, random: Gen3Random) -> void: ## `Pokemon_GiveHeldItem`, for a wild Pokémon.
	var roll: int = random.next() % 100
	var items: Array = record(data, int(mon["species"]), int(mon.get("form", 0))).get("items", [0, 0])
	var odds: Array = HELD_ITEM_ODDS[int(compound_eyes)]
	if int(items[0]) == int(items[1]) and int(items[0]) != 0:
		mon["item"] = int(items[0])
	elif roll >= int(odds[0]):
		mon["item"] = int(items[0 if roll < int(odds[1]) else 1])


## `Pokemon_SetCatchData`: whose it is and where it was met. [param trainer] has `ot_id`, `ot_name` and `ot_gender`.
static func set_catch_data(data: GameData, mon: Dictionary, trainer: Dictionary, ball: int, location: int, terrain: int, date: Array = [0, 0, 0]) -> void:
	for key: String in ["ot_id", "ot_name", "ot_gender"]:
		mon[key] = trainer.get(key, mon.get(key))
	mon.merge({"met_location": location, "met_level": int(mon["level"]), "met_date": date.duplicate(), "met_game": String(data.id), "ball": ball, "met_terrain": terrain}, true)
	if ball == HEAL_BALL:
		mon["hp"] = max_hp(mon)
		mon["status"] = 0


static func apply_pokerus(party: Array, random: Gen3Random) -> bool: ## `Pokemon_ApplyPokerus`, after a battle: three chances in 65536.
	if random.next() not in [0x4000, 0x8000, 0xC000] or not party.any(func(mon: Dictionary) -> bool: return not bool(mon["egg"])):
		return false
	var slot: int = random.next() % party.size()
	while bool(party[slot]["egg"]):
		slot = random.next() % party.size()
	if int(party[slot].get("pokerus", 0)) != 0:
		return false
	var strain: int = random.next() & 0xFF
	while strain & 7 == 0:
		strain = random.next() & 0xFF
	if strain & 0xF0 != 0:
		strain &= 7
	party[slot]["pokerus"] = ((strain | strain << 4) & 0xF3) + 1
	return true


static func spread_pokerus(party: Array, random: Gen3Random) -> void: ## `Pokemon_ValidatePokerus`: one time in three, to the neighbours that never had it.
	if random.next() % 3 != 0:
		return
	var slot: int = 0
	while slot < party.size():
		var strain: int = int(party[slot].get("pokerus", 0))
		if strain & 0xF != 0:
			if slot != 0 and int(party[slot - 1].get("pokerus", 0)) & 0xF0 == 0:
				party[slot - 1]["pokerus"] = strain
			if slot < party.size() - 1 and int(party[slot + 1].get("pokerus", 0)) & 0xF0 == 0:
				party[slot + 1]["pokerus"] = strain
				slot += 1
		slot += 1


static func age_pokerus(party: Array, days: int) -> void: ## `Party_UpdatePokerusStatus`.
	for mon: Dictionary in party:
		var strain: int = int(mon.get("pokerus", 0))
		if strain & 0xF == 0:
			continue
		strain = strain & 0xF0 if strain & 0xF < days or days > 4 else strain - days
		mon["pokerus"] = strain if strain != 0 else 0x10


## `TrainerData_BuildParty`: personalities drawn from the trainer's own numbers, so its Pokémon never change.
static func trainer_party(data: GameData, number: int) -> Array[Dictionary]:
	var trainer: Dictionary = data.trainer(number)
	var johto: bool = Gen4Layout.family(data.id) == &"heartgold"
	var out: Array[Dictionary] = []
	var low: int = 120 if bool(trainer.get("female", false)) else 136
	for row: Dictionary in trainer.get("party", []):
		var species: int = int(row["species"])
		if johto:
			low = _trainer_low_byte(data, row, low)
		var own := Gen3Random.new()
		own.value = int(row["iv"]) + int(row["level"]) + species + number
		var drawn: int = own.value
		for turn: int in int(trainer["class"]):
			drawn = own.next()
		var options: Dictionary = {"personality": (drawn << 8) + low & 0xFFFFFFFF, "no_shiny": true, "iv": int(row["iv"]) * 31 / 255, "item": int(row.get("item", 0)),
			"moves": row.get("moves", []), "ot_name": String(trainer.get("name", ""))}
		var mon: Dictionary = create(data, species, int(row["level"]), own, options)
		mon["form"] = int(row.get("form", 0))
		mon["capsule"] = int(row.get("seal", 0))
		mon["seals"] = _capsule(data, mon["capsule"])
		if johto:
			mon["friendship"] = 0 if FRUSTRATION in mon["moves"] else MAX_FRIENDSHIP
		out.append(mon)
	return out


static func seals_of(mon: Dictionary) -> Array: ## As [method _capsule] has them: a saved Pokémon's are the bytes themselves.
	var seals: Array = mon.get("seals", [])
	if seals.is_empty() or seals[0] is Array:
		return seals
	return range(0, seals.size() - 2, 3).filter(func(at: int) -> bool: return int(seals[at]) != 0).map(func(at: int) -> Array: return seals.slice(at, at + 3))


static func _capsule(data: GameData, number: int) -> Array: ## Its seals as `[seal, x, y]`; Diamond and Pearl's trainers have none.
	var files: Gen4Files = data.gen4_files()
	var out: Array = []
	if number == 0 or files.count(&"capsules") == 0:
		return out
	var bytes: PackedByteArray = files.member(&"capsules", 0)
	for at: int in range((number - 1) * CAPSULE_BYTES, mini(number * CAPSULE_BYTES, bytes.size() - 2), 3):
		if bytes[at] != 0:
			out.append([bytes[at], bytes[at + 1], bytes[at + 2]])
	return out


static func _trainer_low_byte(data: GameData, row: Dictionary, low: int) -> int: ## `TrMon_OverridePidGender`: carried over to the Pokémon after it.
	var asked: int = int(row.get("ability_slot", 0))
	if asked & 0xF != 0:
		var ratio: int = int(record(data, int(row["species"]), int(row.get("form", 0))).get("gender_ratio", 255))
		low = ratio + 2 if asked & 0xF == 1 else ratio - 2
	if asked >> 4 == 1:
		low &= ~1
	elif asked >> 4 == 2:
		low |= 1
	return low
