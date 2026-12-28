class_name Gen5Regulation
extends RefCounted
## One rule sheet of the battle facilities (`poke_regulation.c`): how many may enter, at which level, and what is barred.

enum Levels { ANY, AT_LEAST, AT_MOST, LOWERED, ALL_AT, RAISED }
enum Fault { NONE, LEVEL_TOTAL, SAME_SPECIES, SAME_ITEM, MON, REQUIRED, COUNT }
enum Bar { NONE, LEVEL, EGG, SPECIES, ITEM }
const SPECIES_AT: int = 10
const ITEMS_AT: int = 92
const REQUIRED_AT: int = 168
const KIND_AT: int = 186
const SPECIES: int = 650
const MOST_LISTED: int = 32

var fewest: int
var most: int
var level: int
var levels: Levels
var level_total: int ## 0 for no limit.
var twins: bool ## Two of a species may enter.
var twin_items: bool
var required: int
var required_form: int
var kind: int ## Single, double, triple, rotation or multi.
var _bytes: PackedByteArray


func _init(files: Gen4Files, number: int) -> void:
	_bytes = files.member(&"regulation", number)
	fewest = _bytes[2]
	most = _bytes[3]
	level = _bytes[4]
	levels = _bytes[5] as Levels
	level_total = _bytes.decode_u16(6)
	twins = _bytes[8] != 0
	twin_items = _bytes[9] != 0
	required = _bytes.decode_u16(REQUIRED_AT)
	required_form = _bytes[REQUIRED_AT + 2]
	kind = _bytes[KIND_AT]


func bars_species(species: int) -> bool:
	return _bytes[SPECIES_AT + species / 8] >> species % 8 & 1 != 0


func bars_item(item: int) -> bool:
	return _bytes[ITEMS_AT + item / 8] >> item % 8 & 1 != 0


func listed(dex: Gen5Dex) -> Array[int]: ## The barred species the player has caught, to be read out.
	var out: Array[int] = []
	for species: int in range(1, SPECIES):
		if bars_species(species) and dex.has(species, true) and out.size() < MOST_LISTED:
			out.append(species)
	return out


func bar(mon: Dictionary) -> Bar: ## Why one may not enter.
	if levels == Levels.AT_LEAST and mon.level < level or levels == Levels.AT_MOST and mon.level > level:
		return Bar.LEVEL
	if mon.get("egg", false):
		return Bar.EGG
	if bars_species(mon.species):
		return Bar.SPECIES
	return Bar.ITEM if bars_item(mon.item) else Bar.NONE


func level_of(own: int) -> int: ## In battle.
	match levels:
		Levels.LOWERED: return mini(own, level)
		Levels.ALL_AT: return level
		Levels.RAISED: return maxi(own, level)
	return own


func fault(team: Array) -> Fault: ## Of the Pokémon picked.
	if team.any(func(mon: Dictionary) -> bool: return bar(mon) != Bar.NONE):
		return Fault.MON
	var total: int = 0
	for index: int in team.size():
		total += level_of(team[index].level)
		for other: int in index:
			if not twins and team[index].species == team[other].species:
				return Fault.SAME_SPECIES
			if not twin_items and team[index].item != 0 and team[index].item == team[other].item:
				return Fault.SAME_ITEM
	if level_total != 0 and total > level_total:
		return Fault.LEVEL_TOTAL
	if required != 0 and not team.any(func(mon: Dictionary) -> bool: return mon.species == required and mon.form == required_form):
		return Fault.REQUIRED
	return Fault.COUNT if team.size() < fewest or team.size() > most else Fault.NONE


func can_pick(party: Array) -> bool: ## Whether some of them make a team.
	var able: Array = party.filter(func(mon: Dictionary) -> bool: return bar(mon) == Bar.NONE)
	for chosen: int in 1 << able.size():
		var team: Array = []
		for index: int in able.size():
			if chosen >> index & 1:
				team.append(able[index])
		if fault(team) == Fault.NONE:
			return true
	return false


func party_fault(party: Array) -> Fault: ## Of a whole party that enters as it is.
	var grown: Array = party.filter(func(mon: Dictionary) -> bool: return not mon.get("egg", false))
	var able: Array = grown.filter(func(mon: Dictionary) -> bool: return int(mon.hp) > 0)
	if able.size() < fewest:
		return Fault.COUNT
	var out: Fault = fault(grown)
	return Fault.LEVEL_TOTAL if out in [Fault.NONE, Fault.COUNT, Fault.LEVEL_TOTAL] and not can_pick(party) else Fault.NONE if out in [Fault.COUNT, Fault.LEVEL_TOTAL] else out


func levelled(data: GameData, mon: Dictionary) -> Dictionary: ## A copy at the level it fights at.
	var out: Dictionary = mon.duplicate(true)
	if level_of(mon.level) != int(mon.level):
		out.exp = Gen5Mon.exp_for_level(data, mon.species, level_of(mon.level))
		Gen5Mon.calculate_stats(data, out)
	return out
