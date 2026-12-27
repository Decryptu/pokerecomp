class_name Gen4LinkRules
extends RefCounted
## The Colosseum's cups (`battle_regulation.c`, `battle_regulation_validation.c`): which Pokémon and teams they take.

enum Rule { TEAM, LEVEL, TOTAL, HEIGHT, WEIGHT, EVOLVED, SPECIAL, SAME_POKEMON, SAME_ITEMS } ## In the order they are read out.
const CUPS: Array[Array] = [ ## A height or weight below 0 is the most there may be, in the Pokédex' units, and kilograms.
	[3, 50, 0, 0, 0, 1, 0, 0, 0], [3, 30, 80, -20, -20, 0, 0, 0, 0], [3, 5, 0, 0, 0, 0, 0, 0, 0], [3, 50, 0, 0, -99, 0, 0, 0, 0], [4, 50, 0, 0, 0, 1, 0, 0, 0],
	[], [], [3, 100, 0, 0, 0, 1, 0, 0, 0], [3, 100, 0, 0, -99, 0, 0, 0, 0], [4, 100, 0, 0, 0, 1, 0, 0, 0], [], [4, 100, 0, 0, 0, 1, LEGENDS, 0, 0], # HeartGold's, for Flat Battles.
]
const SINNOH: int = 5 ## The cups every game has.
const FREE: int = -1 ## No cup.
const LEGENDS: int = 2 ## As many special Pokémon as the GS Cup takes, though no mythical one and no Soul Dew.
const MYTHICAL: Array[int] = [151, 251, 385, 386, 489, 490, 491, 492, 493]
const SOUL_DEW: int = 225
const LITTLE: int = 2
const LATE_BABIES: Array[int] = [202, 183, 122, 185, 143, 226, 315, 113, 358] ## `Pokemon_GetBaseSpeciesForBattle`: what a baby was found for later stays the first.
const HEIGHTS: int = 0
const WEIGHTS: int = 1

enum Fault { NONE, TOO_FEW, TOO_HIGH, BANNED, SAME_POKEMON, SAME_ITEMS, LEGENDS, SOUL_DEW }

var data: GameData
var cup: int = FREE
var size: int = Gen4State.MOST_PARTY ## Of a team; less with a cup.


func _init(game_data: GameData, number: int, team_size: int = Gen4State.MOST_PARTY) -> void:
	data = game_data
	cup = number if number >= 0 and number < CUPS.size() and not CUPS[number].is_empty() else FREE
	size = team_size if cup == FREE else int(CUPS[cup][Rule.TEAM])


static func is_special(mon: Dictionary) -> bool:
	return int(mon["species"]) in Gen4FrontierHall.BANNED


func value(rule: Rule) -> int:
	return int(CUPS[cup][rule])


func fits(mon: Dictionary) -> bool:
	if bool(mon.get("egg", false)):
		return false
	if cup == FREE:
		return true
	var species: int = int(mon["species"])
	if int(mon["level"]) > value(Rule.LEVEL) or (species in MYTHICAL if value(Rule.SPECIAL) == LEGENDS else value(Rule.SPECIAL) == 0 and is_special(mon)):
		return false
	if value(Rule.EVOLVED) == 0 and species not in LATE_BABIES and data.gen4_files().member(&"pms").decode_u16(species * 2) != species:
		return false
	return _within(value(Rule.HEIGHT), _measure(species, HEIGHTS)) and _within(value(Rule.WEIGHT) * 10, _measure(species, WEIGHTS))


func _measure(species: int, which: int) -> int:
	var bytes: PackedByteArray = data.gen4_files().member(Gen4PokedexMeasures.ARCHIVE, which)
	return bytes.decode_s32(species * 4) if species * 4 + 3 < bytes.size() else 0


static func _within(limit: int, measure: int) -> bool:
	return limit == 0 or (measure >= limit if limit > 0 else measure <= -limit)


func fault(team: Array) -> Fault: ## `BattleRegulation_ValidatePartySelection`
	if cup == FREE:
		return Fault.NONE
	if team.size() != size:
		return Fault.TOO_FEW
	if not team.all(fits):
		return Fault.BANNED
	if value(Rule.TOTAL) != 0 and team.reduce(func(sum: int, mon: Dictionary) -> int: return sum + int(mon["level"]), 0) > value(Rule.TOTAL):
		return Fault.TOO_HIGH
	if value(Rule.SPECIAL) == LEGENDS and team.filter(is_special).size() > LEGENDS:
		return Fault.LEGENDS
	if _twice(team.map(func(mon: Dictionary) -> int: return int(mon["species"]))):
		return Fault.SAME_POKEMON
	if value(Rule.SPECIAL) == LEGENDS and team.any(func(mon: Dictionary) -> bool: return int(mon["item"]) == SOUL_DEW):
		return Fault.SOUL_DEW
	return Fault.SAME_ITEMS if _twice(team.map(func(mon: Dictionary) -> int: return int(mon["item"])).filter(func(item: int) -> bool: return item != 0)) else Fault.NONE


static func _twice(numbers: Array) -> bool:
	return range(numbers.size()).any(func(at: int) -> bool: return numbers.find(numbers[at]) != at)


func team_of(party: Array) -> Array: ## The first team a party can form in its own order, or nothing.
	return _filled([], party.filter(fits))


func _filled(team: Array, left: Array) -> Array:
	if team.size() == size:
		return team if fault(team) == Fault.NONE else []
	for at: int in left.size():
		var out: Array = _filled(team + [left[at]], left.slice(at + 1))
		if not out.is_empty():
			return out
	return []


func why_not(party: Array) -> Fault: ## `BattleRegulation_SelectValidPokemon`, which knows two answers.
	if not team_of(party).is_empty():
		return Fault.NONE
	var species: Dictionary = {}
	for mon: Dictionary in party.filter(fits):
		species[int(mon["species"])] = true
	return Fault.TOO_FEW if species.size() < size or value(Rule.TOTAL) == 0 else Fault.TOO_HIGH
