class_name Gen3Daycare
extends RefCounted # daycare.c over `events.daycare`, a JSON-safe row: two boarders with their steps, the waiting egg, and FireRed's Route 5 boarder.

const SLOTS: int = 2
const INHERITED_IVS: int = 3
const EGG_LEVEL: int = 5
const STEP_CYCLE: int = 255
const FEE_PER_LEVEL: int = 100
const EGG_GENDER_MALE: int = 0x8000
const GROUP_DITTO: int = 13
const GROUP_UNDISCOVERED: int = 15
const DITTO: int = 132
const PICHU: int = 172
const NATURE_TRIES: int = 2401
const ITEM_EVERSTONE: int = 0xC3
const ITEM_LIGHT_BALL: int = 0xCA
const MOVE_VOLT_TACKLE: int = 0x158
const HATCH_ABILITIES: Array[int] = [40, 49] # Magma Armor and Flame Body, which only Emerald reads here.
const INCENSE_BABIES: Dictionary = {360: [0xDD, 202], 298: [0xDC, 183]} # Wynaut and Azurill: the incense, and the parent hatched without it.
const MALE_OFFSPRING: Dictionary = {29: 32, 314: 313} # Nidoran and Illumise.
const PENDING_EGG_FLAG: Dictionary = {&"ruby": 0x86, &"firered": 0x266, &"emerald": 0x86}
const EGG_NAME: String = "EGG"
const MET_SPECIAL_EGG: int = 0xFD
const HATCHED_FRIENDSHIP: int = 120
const STAT_HATCHED_EGGS: int = 13

var _data: GameData
var _events: Gen3EventData
var _engine: StringName


func _init(data: GameData, events: Gen3EventData) -> void:
	_data = data
	_events = events
	_engine = Gen3FieldInput.ENGINES[data.id]


static func empty() -> Dictionary:
	return {"mons": [{}, {}], "personality": 0, "step_counter": 0, "route5": {}}


func boarder(slot: int) -> Dictionary: # {`mon`, `steps`}, or empty.
	return _events.daycare["mons"][slot]


func count() -> int:
	return _events.daycare["mons"].filter(func(row: Dictionary) -> bool: return not row.is_empty()).size()


func state() -> int: # `GetDaycareState`: none 0, an egg waiting 1, one Pokémon 2, two 3.
	if int(_events.daycare["personality"]) != 0:
		return 1
	return count() + 1 if count() > 0 else 0


func store(party_index: int) -> void: # `StoreSelectedPokemonInDaycare`.
	for slot: int in SLOTS:
		if boarder(slot).is_empty():
			_events.daycare["mons"][slot] = _board(party_index)
			return


func store_route5(party_index: int) -> void:
	_events.daycare["route5"] = _board(party_index)


func _board(party_index: int) -> Dictionary:
	var mon: Dictionary = _events.party.pop_at(party_index)
	for slot: int in mon["moves"].size():
		mon["pp"][slot] = Gen3Mon.slot_max_pp(_data, mon, slot)
	return {"mon": mon, "steps": 0}


func take(slot: int) -> Dictionary: # `TakePokemonFromDaycare`: the returned Pokémon, already in the party's last place.
	var row: Dictionary = boarder(slot)
	_events.daycare["mons"][slot] = {}
	if slot == 0:
		_events.daycare["mons"] = [boarder(1), {}]
	return _return_to_party(row)


func take_route5() -> Dictionary:
	var row: Dictionary = _events.daycare["route5"]
	_events.daycare["route5"] = {}
	return _return_to_party(row)


func _return_to_party(row: Dictionary) -> Dictionary: # `ApplyDaycareExperience`: a move learned with four known pushes out the first.
	if row.is_empty():
		return {}
	var mon: Dictionary = row["mon"]
	for level: int in range(int(mon["level"]) + 1, _level_after(row) + 1):
		for move: int in Gen3Mon.moves_at_level(_data, int(mon["species"]), level):
			_teach(mon, move)
	Gen3Mon.gain_exp(_data, mon, int(row["steps"]))
	_events.party.append(mon)
	return mon


func _teach(mon: Dictionary, move: int) -> void: # `GiveMoveToMon`, else `DeleteFirstMoveAndGiveMoveToMon`.
	if move in mon["moves"]:
		return
	if mon["moves"].size() >= Gen3Mon.MOVES:
		Gen3Mon.forget_move(mon, 0)
	Gen3Mon.add_move(_data, mon, move)


func _level_after(row: Dictionary) -> int:
	return Gen3Mon.level_for_exp(_data, int(row["mon"]["species"]), int(row["mon"]["exp"]) + int(row["steps"]))


func levels_gained(row: Dictionary) -> int:
	return _level_after(row) - int(row["mon"]["level"]) if not row.is_empty() else 0


func fee(row: Dictionary) -> int: # `GetDaycareCostForSelectedMon`.
	return FEE_PER_LEVEL * (levels_gained(row) + 1)


func compatibility() -> int: # `GetDaycareCompatibilityScore`, a percentage: 0, 20, 50 or 70.
	var mons: Array = _events.daycare["mons"].map(func(row: Dictionary) -> Dictionary: return row.get("mon", {}))
	if mons.any(func(mon: Dictionary) -> bool: return mon.is_empty()):
		return 0
	var groups: Array = mons.map(func(mon: Dictionary) -> Array: return _data.species(int(mon["species"]))["egg_groups"].map(func(id: Variant) -> int: return int(id)))
	var same_trainer: bool = int(mons[0]["ot_id"]) == int(mons[1]["ot_id"])
	var dittos: int = groups.filter(func(row: Array) -> bool: return row[0] == GROUP_DITTO).size()
	if groups.any(func(row: Array) -> bool: return row[0] == GROUP_UNDISCOVERED) or dittos == 2:
		return 0
	if dittos == 1:
		return 20 if same_trainer else 50
	var genders: Array = mons.map(func(mon: Dictionary) -> int: return Gen3Mon.gender(_data, mon))
	if genders[0] == genders[1] or Gen3Mon.GENDERLESS in genders \
			or not groups[0].any(func(id: int) -> bool: return id in groups[1]):
		return 0
	var same_species: bool = int(mons[0]["species"]) == int(mons[1]["species"])
	return (50 if same_trainer else 70) if same_species else (20 if same_trainer else 50)


func compatibility_text() -> int: # `SetDaycareCompatibilityString`'s row.
	return {0: 3, 20: 2, 50: 1, 70: 0}[compatibility()]


func step() -> int: # `TryProduceOrHatchEgg` for one step: the party slot of an egg that hatches now, or -1.
	var row: Dictionary = _events.daycare
	for boarding: Dictionary in row["mons"] + [row["route5"]]:
		if not boarding.is_empty():
			boarding["steps"] = int(boarding["steps"]) + 1
	if int(row["personality"]) == 0 and count() == SLOTS and int(boarder(1)["steps"]) & 0xFF == 0xFF \
			and compatibility() > _events.random.next() * 100 / 0xFFFF:
		_lay_egg()
	row["step_counter"] = (int(row["step_counter"]) + 1) & 0xFF
	return _run_cycle() if int(row["step_counter"]) == STEP_CYCLE else -1


func _run_cycle() -> int:
	var warm: bool = _engine == &"emerald" and _events.party.any(func(mon: Dictionary) -> bool:
		return not bool(mon["egg"]) and Gen3Mon.ability(_data, mon) in HATCH_ABILITIES)
	for index: int in _events.party.size():
		var mon: Dictionary = _events.party[index]
		if not bool(mon["egg"]):
			continue
		if int(mon["friendship"]) == 0:
			return index
		mon["friendship"] = int(mon["friendship"]) - (2 if warm and int(mon["friendship"]) >= 2 else 1)
	return -1


func _lay_egg() -> void: # `TriggerPendingDaycareEgg`; Emerald's Everstone parent hands its nature down half the time, and the others leave the upper half to [method give_egg].
	var random: Gen3Random = _events.random
	var personality: int = (random.next() << 16 if _engine == &"emerald" else 0) | (random.next() % 0xFFFE + 1)
	var parent: int = _nature_parent() if _engine == &"emerald" else -1
	if parent >= 0:
		var wanted: int = Gen3Mon.nature(boarder(parent)["mon"])
		for attempt: int in NATURE_TRIES:
			personality = Gen3Mon.random_long(random)
			if personality % Gen3Mon.NATURES == wanted and personality != 0:
				break
	_events.daycare["personality"] = personality
	_events.flag_set(PENDING_EGG_FLAG[_engine])


func _nature_parent() -> int: # `GetParentToInheritNature`: the mother, else the Ditto.
	var parent: int = -1
	for slot: int in SLOTS:
		if Gen3Mon.gender(_data, boarder(slot)["mon"]) == Gen3Mon.GENDER_FEMALE:
			parent = slot
	for slot: int in SLOTS:
		if int(boarder(slot)["mon"]["species"]) == DITTO:
			parent = slot
	if parent < 0 or int(boarder(parent)["mon"]["item"]) != ITEM_EVERSTONE or _events.random.next() >= 0x7FFF:
		return -1
	return parent


func reject_egg() -> void:
	_events.daycare["personality"] = 0
	_events.daycare["step_counter"] = 0


func give_egg() -> Dictionary: # `_GiveEggFromDaycare`: the egg joins the party.
	var parents: Array = _parents()
	var personality: int = int(_events.daycare["personality"])
	var species: int = base_species(_data, int(parents[0]["species"]))
	if personality & EGG_GENDER_MALE != 0:
		species = MALE_OFFSPRING.get(species, species)
	if INCENSE_BABIES.has(species) and parents.all(func(mon: Dictionary) -> bool: return int(mon["item"]) != INCENSE_BABIES[species][0]):
		species = INCENSE_BABIES[species][1]
	if _engine != &"emerald":
		personality = (personality & 0xFFFF) | (_events.random.next() << 16)
	var egg: Dictionary = make_egg(_data, _events, species, {"personality": personality})
	_inherit_ivs(egg)
	_inherit_moves(egg, parents[1], parents[0])
	if species == PICHU and _engine == &"emerald" and parents.any(func(mon: Dictionary) -> bool: return int(mon["item"]) == ITEM_LIGHT_BALL):
		_teach(egg, MOVE_VOLT_TACKLE)
	Gen3Mon.calculate_stats(_data, egg)
	_events.party.append(egg)
	reject_egg()
	return egg


func _parents() -> Array: # `DetermineEggSpeciesAndParentSlots`: the mother or Ditto's partner first, the father second.
	var mons: Array = [boarder(0)["mon"], boarder(1)["mon"]]
	var mother: int = 0
	for slot: int in SLOTS:
		if int(mons[slot]["species"]) == DITTO:
			mother = slot ^ 1
		elif Gen3Mon.gender(_data, mons[slot]) == Gen3Mon.GENDER_FEMALE:
			mother = slot
	var father: Dictionary = mons[mother ^ 1]
	if int(father["species"]) == DITTO and Gen3Mon.gender(_data, mons[mother]) != Gen3Mon.GENDER_FEMALE:
		return [mons[mother], mons[mother], father]
	return [mons[mother], father]


static func base_species(data: GameData, species: int) -> int: # `GetEggSpecies`: down the evolution table to its first form.
	for depth: int in 5:
		var before: int = 0
		for candidate: int in range(1, data.species_count() + 1) + data.mod_species_numbers():
			if data.evolutions(candidate).any(func(row: Dictionary) -> bool: return int(row["target"]) == species):
				before = candidate
				break
		if before == 0:
			break
		species = before
	return species


static func make_egg(data: GameData, events: Gen3EventData, species: int, options: Dictionary = {}) -> Dictionary: # `CreateEgg`.
	var fixed: Dictionary = {"egg": true, "nickname": EGG_NAME, "ot_id": events.trainer_id, "ot_name": events.player_name, "ot_gender": events.gender}
	fixed.merge(options)
	var egg: Dictionary = Gen3Mon.create(data, species, EGG_LEVEL, events.random, fixed)
	egg["friendship"] = int(data.species(species)["egg_cycles"])
	egg["met_level"] = 0
	return egg


func _inherit_ivs(egg: Dictionary) -> void: # `InheritIVs`, whose removal takes out a wrong row: Emerald the turn's, the others the stat's own, so a stat can be named twice.
	var random: Gen3Random = _events.random
	var available: Array = [0, 1, 2, 3, 4, 5]
	var chosen: Array[int] = []
	for index: int in INHERITED_IVS:
		chosen.append(available[random.next() % (6 - index)])
		_strike(available, index if _engine == &"emerald" else chosen[index])
	var from: Array[int] = []
	for index: int in INHERITED_IVS:
		from.append(random.next() % SLOTS)
	for index: int in INHERITED_IVS:
		egg["ivs"][chosen[index]] = int(boarder(from[index])["mon"]["ivs"][chosen[index]])


static func _strike(stats: Array, row: int) -> void: # `RemoveIVIndexFromList`: what stood past the shortened list stays there.
	stats[row] = 0xFF
	var kept: Array = stats.filter(func(stat: int) -> bool: return stat != 0xFF)
	for index: int in kept.size():
		stats[index] = kept[index]


func _inherit_moves(egg: Dictionary, father: Dictionary, mother: Dictionary) -> void: # `BuildEggMoveset`: the father's egg moves, his machines, then the level-up moves both parents know.
	var species: int = int(egg["species"])
	var hatchable: Array = Gen3Mon.egg_moves(_data, species)
	for move: int in father["moves"].map(func(id: Variant) -> int: return int(id)):
		if move in hatchable:
			_teach(egg, move)
	for move: int in father["moves"].map(func(id: Variant) -> int: return int(id)):
		for machine: int in Gen3Bag.HM08 - Gen3Bag.TM01 + 1:
			if _data.tmhm_move(machine + 1) == move and Gen3Mon.can_learn_machine(_data, species, machine):
				_teach(egg, move)
	var level_up: Array = _data.species(species)["learnset"].map(func(row: Dictionary) -> int: return int(row["move"]))
	for move: int in father["moves"].map(func(id: Variant) -> int: return int(id)):
		if move in mother["moves"] and move in level_up:
			_teach(egg, move)


static func hatch(data: GameData, events: Gen3EventData, mon: Dictionary, map_section: int) -> void: # `AddHatchedMonToParty`.
	mon["egg"] = false
	mon["nickname"] = String(data.species(int(mon["species"]))["name"])
	mon["friendship"] = HATCHED_FRIENDSHIP
	mon["met_level"] = 0
	mon["met_location"] = map_section
	events.increment_stat(STAT_HATCHED_EGGS)
	Gen3Mon.calculate_stats(data, mon)
	Gen3Mon.heal(data, mon)
