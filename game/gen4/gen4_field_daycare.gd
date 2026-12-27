class_name Gen4FieldDaycare
extends RefCounted
## The Day Care, and what walking does for it and for eggs (`daycare.c`). Its record is `{mons, egg, steps}`: up to
## two `{mon, steps}`, the personality of an egg that waits, and the steps of the cycle eggs hatch by.

enum Bond { MOST, SOME, LITTLE, NONE } ## `Daycare_GetCompatibilityLevel`

const SCORES: Array[int] = [70, 50, 20, 0]
const CYCLE: int = 255
const SHORT_CYCLE: int = 230
const SPECIAL_DATES: Array[int] = [112, 214, 303, 401, 501, 611, 707, 821, 907, 928, 1121, 1214]
const JOHTO_DATES: Array[int] = [1031, 1224, 1225] ## HeartGold's, besides those.
const HOT_ABILITIES: Array[int] = [40, 49] ## Magma Armor and Flame Body.
const DITTO: int = 132
const DITTO_GROUP: int = 13
const UNDISCOVERED: int = 15
const PICHU: int = 172
const NIDORANS: Array[int] = [29, 32]
const FIREFLIES: Array[int] = [314, 313]
const MANAPHY: int = 490
const PHIONE: int = 489
const SHAYMIN: int = 492
const EVERSTONE: int = 229
const LIGHT_BALL: int = 236
const VOLT_TACKLE: int = 344
const FIRST_MACHINE: int = 328
const MACHINES: int = 100
const NATURE_TRIES: int = 2400
const EGG_MOVES_START: int = 20000 ## In the list of egg moves, a species is its number and this.
const FROM_DAY_CARE: int = 2000 ## `SpecialMetLoc_GetId(1, 0)`
const HATCHED_FRIENDSHIP: int = 120
const EGG_NAME: int = 494
## A baby born only when a parent holds its incense, the incense, and who is born otherwise.
const INCENSES: Array[Array] = [
	[360, 255, 202], [298, 254, 183], [439, 314, 122], [438, 315, 185], [446, 316, 143], [458, 317, 226], [406, 318, 315], [440, 319, 113], [433, 320, 358],
]

var record: Dictionary
var _field: Gen4Field


func _init(field: Gen4Field) -> void:
	_field = field
	record = field.memory.get_or_add("daycare", {"mons": [], "egg": 0, "steps": 0})


func step() -> bool: ## `Daycare_Update`: whether an egg of the party hatches.
	var mons: Array = record.mons
	for kept: Dictionary in mons:
		kept.steps = int(kept.steps) + 1
	if not has_egg() and mons.size() == 2 and int(mons[1].steps) & 0xFF == 0xFF:
		if SCORES[bond(mons[0].mon, mons[1].mon)] > _field.state.random.next() * 100 / 0xFFFF:
			record.egg = _personality()
			_field.rings.egg_laid()
	record.steps = int(record.steps) + 1 & 0xFF ## A byte: a cycle that got shorter meanwhile is not missed for good.
	if int(record.steps) != _cycle():
		return false
	record.steps = 0
	return _warm_eggs()


func _cycle() -> int:
	var date: Dictionary = _field.clock.now.call()
	var today: int = int(date.month) * 100 + int(date.day)
	return SHORT_CYCLE if today in SPECIAL_DATES or _field.is_heartgold() and today in JOHTO_DATES else CYCLE


func _warm_eggs() -> bool:
	var party: Array[Dictionary] = _field.state.party
	var warm: bool = party.any(func(mon: Dictionary) -> bool: return not mon.egg and int(mon.ability) in HOT_ABILITIES)
	for mon: Dictionary in party:
		if not mon.egg:
			continue
		var left: int = int(mon.friendship)
		if left == 0:
			return true
		mon.friendship = left - (2 if warm and left >= 2 else 1)
	return false


func has_egg() -> bool:
	return int(record.egg) != 0


func condition() -> int: ## `Daycare_GetState`: 0 empty, 1 an egg, else a Pokémon or two and one more.
	if has_egg():
		return 1
	return 0 if record.mons.is_empty() else record.mons.size() + 1


func guests() -> Array[Dictionary]: ## The two places, empty ones as `{}`.
	var out: Array[Dictionary] = [{}, {}]
	for slot: int in record.mons.size():
		out[slot] = record.mons[slot].mon
	return out


func bond_level() -> int:
	var both: Array[Dictionary] = guests()
	return Bond.NONE if both[0].is_empty() or both[1].is_empty() else bond(both[0], both[1])


func bond(one: Dictionary, other: Dictionary) -> int: ## `BoxMon_GetPairDaycareCompatibilityScore`
	var groups: Array = [_field.data.species(int(one.species)).egg_groups, _field.data.species(int(other.species)).egg_groups]
	var same_trainer: bool = int(one.ot_id) == int(other.ot_id)
	var dittos: int = int(int(groups[0][0]) == DITTO_GROUP) + int(int(groups[1][0]) == DITTO_GROUP)
	if int(groups[0][0]) == UNDISCOVERED or int(groups[1][0]) == UNDISCOVERED or dittos == 2:
		return Bond.NONE
	if dittos == 1:
		return Bond.LITTLE if same_trainer else Bond.SOME
	var genders: Array[int] = [Gen4Mon.gender(_field.data, one), Gen4Mon.gender(_field.data, other)]
	if genders[0] == genders[1] or Gen4Mon.GENDERLESS in genders:
		return Bond.NONE
	if not groups[0].any(func(group: Variant) -> bool: return group in groups[1]):
		return Bond.NONE
	if int(one.species) == int(other.species):
		return Bond.SOME if same_trainer else Bond.MOST
	return Bond.LITTLE if same_trainer else Bond.SOME


func _personality() -> int: ## `Daycare_SetInheritedNature`
	var random: Gen3Random = _field.state.random
	var parent: int = _nature_parent()
	if parent < 0:
		return Gen4Mon.random_long(random)
	var nature: int = Gen4Mon.nature(record.mons[parent].mon)
	var out: int = 0
	for attempt: int in NATURE_TRIES + 1:
		out = Gen4Mon.random_long(random)
		if out % Gen4Mon.NATURES == nature and out != 0:
			break
	return out


func _nature_parent() -> int: ## `Daycare_GetParentToInheritNature`: -1 when nobody passes a nature on.
	var random: Gen3Random = _field.state.random
	var slot: int = -1
	var dittos: int = 0
	for index: int in 2:
		if Gen4Mon.gender(_field.data, record.mons[index].mon) == Gen4Mon.GENDER_FEMALE:
			slot = index
	for index: int in 2:
		if int(record.mons[index].mon.species) == DITTO:
			dittos += 1
			slot = index
	if dittos == 2:
		slot = 0 if random.next() >= 0x7FFF else 1
	if slot < 0 or int(record.mons[slot].mon.item) != EVERSTONE or random.next() >= 0x7FFF:
		return -1
	return slot


func deposit(slot: int) -> void: ## `Daycare_MoveToEmptySlotFromParty`
	var mon: Dictionary = _field.state.party[slot]
	if int(mon.species) == SHAYMIN:
		Gen4Mon.set_form(_field.data, mon, 0)
	mon["mood"] = 0
	_field.state.party.remove_at(slot)
	Gen4ChatotCry.forget(_field.state)
	record.mons.append({"mon": mon, "steps": 0})
	Gen4FieldDeeds.did(_field.state, _field.family, Gen4FieldDeeds.Deed.DAY_CARE)


func withdraw(slot: int) -> int: ## `Daycare_MoveToPartyFromDaycareSlot`: the species taken back.
	var kept: Dictionary = record.mons[slot]
	var mon: Dictionary = kept.mon
	if int(mon.level) < Gen4Mon.MAX_LEVEL:
		var before: int = int(mon.level)
		Gen4Mon.gain_exp(_field.data, mon, int(kept.steps))
		for level: int in range(before + 1, int(mon.level) + 1):
			for move: int in Gen4Mon.moves_at_level(_field.data, int(mon.species), level, int(mon.form)):
				_learn(mon, move)
	Gen4Mon.refresh_stats(_field.data, mon)
	mon.erase("aprijuice")
	_field.state.party.append(mon)
	record.mons.remove_at(slot)
	return int(mon.species)


func level_of(slot: int) -> int:
	var kept: Dictionary = record.mons[slot]
	return Gen4Mon.level_for_exp(_field.data, int(kept.mon.species), int(kept.mon.exp) + int(kept.steps))


func gained(slot: int) -> int: ## Levels since it was left.
	return level_of(slot) - int(record.mons[slot].mon.level) if slot < record.mons.size() else 0


func price(slot: int) -> int:
	return gained(slot) * 100 + 100


func refuse_egg() -> void: ## `Daycare_ResetPersonalityAndStepCounter`
	record.egg = 0
	record.steps = 0


func take_egg() -> void: ## `Daycare_GiveEggFromDaycare`
	var parents: Array[int] = [0, 1]
	var species: int = _egg_species(parents)
	var mother: Dictionary = record.mons[parents[0]].mon
	var father: Dictionary = record.mons[parents[1]].mon
	var state: Gen4State = _field.state
	var egg: Dictionary = Gen4Mon.create(_field.data, species, 1, state.random, {"personality": _reroll(mother, father), "ot_id": state.trainer_id, "form": int(mother.form)})
	_become_egg(egg, FROM_DAY_CARE)
	_inherit_ivs(egg)
	_inherit_moves(egg, father, mother)
	if species == PICHU and LIGHT_BALL in [int(mother.item), int(father.item)]:
		_learn(egg, VOLT_TACKLE)
	Gen4Mon.calculate_stats(_field.data, egg)
	state.party.append(egg)
	refuse_egg()


func give_egg(species: int, origin: int) -> void: ## `Egg_CreateEgg`: one received from somebody.
	var state: Gen4State = _field.state
	var egg: Dictionary = Gen4Mon.create(_field.data, species, 1, state.random, {"ot_id": state.trainer_id})
	_become_egg(egg, origin)
	state.party.append(egg)


func _become_egg(mon: Dictionary, origin: int) -> void:
	var state: Gen4State = _field.state
	var trainer: Dictionary = {"ot_name": state.player_name, "ot_id": state.trainer_id, "ot_gender": state.gender}
	Gen4Mon.set_catch_data(_field.data, mon, trainer, Gen4Mon.POKE_BALL, 0, 0)
	mon.egg = true
	mon.nickname = _field.data.gen4_names(&"species_names")[EGG_NAME]
	mon.egg_location = origin
	mon.egg_date = _field.clock.date()
	mon.met_level = 0
	mon.friendship = int(_field.data.species(int(mon.species)).egg_cycles)


func _egg_species(parents: Array[int]) -> int: ## `Egg_DetermineEggSpeciesAndParentSlots`; [param parents] gets the mother's place, then the father's.
	var species: Array[int] = [int(record.mons[0].mon.species), int(record.mons[1].mon.species)]
	for index: int in 2:
		if species[index] == DITTO:
			parents.assign([index ^ 1, index])
		elif Gen4Mon.gender(_field.data, record.mons[index].mon) == Gen4Mon.GENDER_FEMALE:
			parents.assign([index, index ^ 1])
	var bases: PackedByteArray = _field.files.member(&"pms")
	var out: int = bases.decode_u16(species[parents[0]] * 2)
	var other_one: bool = int(record.egg) & 0x8000 != 0
	for pair: Array[int] in [NIDORANS, FIREFLIES]:
		if out == pair[0] and other_one:
			out = pair[1]
	if out == MANAPHY:
		out = PHIONE
	if species[parents[1]] == DITTO and Gen4Mon.gender(_field.data, record.mons[parents[0]].mon) != Gen4Mon.GENDER_FEMALE:
		parents.reverse()
	return _without_incense(out)


func _without_incense(species: int) -> int: ## `Daycare_AlterEggSpeciesWithIncenseItem`
	for row: Array in INCENSES:
		if row[0] == species and row[1] not in [int(record.mons[0].mon.item), int(record.mons[1].mon.item)]:
			return row[2]
	return species


func _reroll(mother: Dictionary, father: Dictionary) -> int: ## Parents from different countries: four more draws for a shiny one.
	var out: int = int(record.egg)
	if int(mother.language) == int(father.language):
		return out
	for attempt: int in 4:
		if Gen4Mon.shiny_pair(_field.state.trainer_id, out):
			break
		out = (out * 0x6C078965 + 1) & 0xFFFFFFFF
	return out


func _inherit_ivs(egg: Dictionary) -> void: ## `Egg_InheritIVs`, with its slip: the place drawn is not the one crossed out.
	var random: Gen3Random = _field.state.random
	var left: Array[int] = [0, 1, 2, 3, 4, 5]
	var chosen: Array[int] = []
	for index: int in 3:
		chosen.append(left[random.next() % (6 - index)])
		left[index] = -1
		var kept: Array[int] = left.filter(func(stat: int) -> bool: return stat >= 0)
		for place: int in kept.size():
			left[place] = kept[place]
	var from: Array[int] = []
	for index: int in 3:
		from.append(random.next() % 2)
	for index: int in 3:
		egg.ivs[chosen[index]] = int(record.mons[from[index]].mon.ivs[chosen[index]])


func _inherit_moves(egg: Dictionary, father: Dictionary, mother: Dictionary) -> void: ## `Egg_BuildMoveset`
	var data: GameData = _field.data
	var species: int = int(egg.species)
	var own: Array[int] = egg_moves(species)
	for move: Variant in father.moves:
		if int(move) in own:
			_learn(egg, int(move))
	for move: Variant in father.moves:
		for machine: int in MACHINES:
			if Gen4BagRules.machine_move(data, FIRST_MACHINE + machine) == int(move) and Gen4Mon.can_learn_machine(data, species, machine, int(egg.form)):
				_learn(egg, int(move))
	for move: Variant in father.moves:
		if move in mother.moves and _by_level(species, int(egg.form), int(move)):
			_learn(egg, int(move))


func _by_level(species: int, form: int, move: int) -> bool:
	for level: int in range(1, Gen4Mon.MAX_LEVEL + 1):
		if move in Gen4Mon.moves_at_level(_field.data, species, level, form):
			return true
	return false


func egg_moves(species: int) -> Array[int]: ## `LoadSpeciesEggMoves`
	var bytes: PackedByteArray = _field.files.member(&"egg_move_list", 0) if _field.is_heartgold() else _field.files.member(&"table/egg_moves")
	var out: Array[int] = []
	var found: bool = false
	for at: int in range(0, bytes.size() - 1, 2):
		var word: int = bytes.decode_u16(at)
		if word > EGG_MOVES_START:
			if found:
				break
			found = word == EGG_MOVES_START + species
		elif found:
			out.append(word)
	return out


func _learn(mon: Dictionary, move: int) -> void: ## The oldest move makes room.
	if move in mon.moves or Gen4Mon.add_move(_field.data, mon, move):
		return
	Gen4Mon.forget_move(mon, 0)
	Gen4Mon.add_move(_field.data, mon, move)


func hatching() -> int: ## `Party_GetFirstEgg` that is ready: its party slot, or -1.
	var party: Array[Dictionary] = _field.state.party
	for slot: int in party.size():
		if party[slot].egg and int(party[slot].friendship) == 0:
			return slot
	return -1


func hatch(slot: int) -> void: ## `Egg_CreateHatchedMon`
	var mon: Dictionary = _field.state.party[slot]
	mon.egg = false
	mon.nickname = _field.data.species(int(mon.species)).name
	mon.friendship = HATCHED_FRIENDSHIP
	mon.ball = Gen4Mon.POKE_BALL
	mon.met_level = 0
	mon.met_location = int(_field.header.label)
	mon.met_date = _field.clock.date()
	Gen4Mon.calculate_stats(_field.data, mon)
	Gen4Mon.heal(_field.data, mon)
	_field.own(mon)
	_field.rings.hatched(mon)
