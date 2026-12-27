class_name Gen5CallAdvice
extends RefCounted

## Which message on the sequels' Xtransceiver tells about a Pokémon: how it evolves (`local_tvt_person_doctor.c`), what its types are
## weak to (`local_tvt_person_chelen.c`), its friendship and its effort (`local_tvt_person_support.c`).

const TYPES: int = 17
const OWN_WAYS: Dictionary[int, int] = { ## Species with more than one way to evolve.
	44: 54, 61: 55, 79: 56, 133: 57, 236: 58, 265: 59, 281: 60, 290: 61, 361: 62, 366: 63, 412: 64,
}
const BY_THING: Dictionary = { ## By the way, and the item or the move that it takes.
	6: {252: 29, 221: 30, 226: 31, 227: 32, 233: 33, 235: 34, 321: 35, 322: 36, 323: 37, 324: 38, 325: 39},
	8: {83: 42, 80: 43, 81: 44, 82: 45, 84: 46, 85: 47, 107: 48, 108: 49}, 20: {327: 40, 326: 41}, 21: {102: 50, 458: 51, 205: 52, 246: 53},
}
const FRIENDSHIP: int = 31
const FRIENDLY: Array[int] = [0, 49, 99, 149, 199, 254] ## Up to where each message goes.
enum Effort { UNFINISHED = 39, FINISHED, ONE_FULL, TWO_FULL, STATS, ONE_SO_FAR = 49, TWO_SO_FAR }
const MOST: int = 510
const MOST_OF_ONE: int = 252


static func evolution(data: GameData, species: int) -> int:
	if OWN_WAYS.has(species):
		return OWN_WAYS[species]
	var ways: Array = data.evolutions(species)
	if ways.is_empty():
		return 0
	var way: int = int(ways[0]["method"])
	return int((BY_THING[way] as Dictionary).get(int(ways[0]["parameter"]), 0)) if BY_THING.has(way) else way


static func types(one: int, other: int) -> int: ## The pairs are in order, the smaller type first.
	var low: int = mini(one, other)
	return low * TYPES - low * (low - 1) / 2 + maxi(one, other) - low


static func friendship(value: int) -> int:
	return FRIENDSHIP + FRIENDLY.bsearch(value)


static func effort(evs: Array) -> int:
	return Effort.FINISHED if _sum(evs) == MOST else Effort.UNFINISHED


static func full_stats(evs: Array) -> Array[int]: ## Their names' messages.
	var out: Array[int] = []
	out.assign(range(evs.size()).filter(func(stat: int) -> bool: return int(evs[stat]) >= MOST_OF_ONE).map(func(stat: int) -> int: return Effort.STATS + stat))
	return out


static func about_full(evs: Array) -> int: ## 0 when none of them is.
	var full: int = full_stats(evs).size()
	return 0 if full == 0 else (Effort.ONE_FULL if _sum(evs) == MOST else Effort.ONE_SO_FAR) + full - 1


static func _sum(evs: Array) -> int:
	return evs.reduce(func(total: int, value: int) -> int: return total + value, 0)
