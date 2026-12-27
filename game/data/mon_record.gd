class_name MonRecord
extends RefCounted
## What [Gen3Mon] and [Gen4Mon] do alike over one Pokémon's Dictionary, JSON-safe throughout: `species` is the
## National number, and six-entry arrays run HP, Attack, Defense, Speed, Sp. Atk, Sp. Def.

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
const SHEDINJA: int = 292
const SLEEP_MASK: int = 7 ## `MON_CONDITION_*`.
const POISON: int = 0x08
const BURN: int = 0x10
const FREEZE: int = 0x20
const PARALYSIS: int = 0x40
const TOXIC: int = 0x80
const TOXIC_COUNTER: int = 0xF00
const EVOLVE_FRIENDSHIP: int = 220
const UNOWN_FORMS: int = 28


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


static func _keeps(data: GameData, mon: Dictionary) -> bool: ## What it had stays as it was while its mod is gone.
	return int(mon["species"]) >= Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER and int(mon["stats"][0]) != 0 and not data.has_species(int(mon["species"]))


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


static func nature(mon: Dictionary) -> int: ## A value of its own from Generation 5 on.
	return int(mon["nature"]) if mon.has("nature") else int(mon["personality"]) % NATURES


static func nature_effect(nature_id: int, stat: int) -> int: ## `sNatureStatAffinities`: 1, -1 or 0 for [param stat] 1 to 5.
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


static func shiny_pair(ot_id: int, personality: int) -> bool:
	return (ot_id >> 16) ^ (ot_id & 0xFFFF) ^ (personality >> 16) ^ (personality & 0xFFFF) < SHINY_ODDS


static func is_shiny(mon: Dictionary) -> bool: ## Never a species alone, with no personality to be so by.
	return mon.has("personality") and shiny_pair(int(mon.get("ot_id", 0)), int(mon["personality"]))


static func unown_letter(personality: int) -> int:
	return ((personality >> 18 & 0xC0) | (personality >> 12 & 0x30) | (personality >> 6 & 0x0C) | personality & 3) % UNOWN_FORMS


static func _abilities(row: Dictionary) -> Array:
	return row.get("abilities", [0, 0])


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


static func heal(data: GameData, mon: Dictionary) -> void: ## `Party_HealAllMembers` for one.
	mon["hp"] = max_hp(mon)
	mon["status"] = 0
	for slot: int in (mon["moves"] as Array).size():
		mon["pp"][slot] = slot_max_pp(data, mon, slot)


static func ev_total(mon: Dictionary) -> int:
	return (mon["evs"] as Array).reduce(func(sum: int, value: Variant) -> int: return sum + int(value), 0)
