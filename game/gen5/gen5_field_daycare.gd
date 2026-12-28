class_name Gen5FieldDaycare
extends RefCounted
## The Day Care of Route 3 and the eggs (`event_day_care.c`). Its record is `{mons, egg, seed, steps}`: up to two `{mon, steps}`, whether an egg waits,
## what everything about that egg comes from, and how far the wait for the next chance is.

const SAME: int = 70 ## The chance for one species of two trainers, then for a likeness less, then for two.
const SOME: int = 50
const LITTLE: int = 20
const CHARMED: Dictionary[int, int] = {0: 0, LITTLE: 40, SOME: 80, SAME: 88}
const OUT_OF: int = 1600
const STRIDE: int = 16 ## Of [constant WAIT], for a step.
const WAIT: int = 0xFF
const OVAL_CHARM: int = 631
const SHINY_CHARM: int = 632
const BASCULIN: int = 550
const FORMS_KEPT: Array[int] = [422, 423, 412, 413, BASCULIN] ## Shellos, Burmy and their kin.
const POWER_ITEMS: Array[int] = [294, 289, 290, 291, 292, 293] ## The Weight, Bracer, Belt, Lens, Band and Anklet.
const STATS: Array[int] = [0, 1, 2, 4, 5, 3] ## The Speed comes last here.
const HIDDEN: int = 2
const INHERITED: int = 3
const FROM_DAY_CARE: int = 60002
const FROM_SOMEBODY: int = 60003
const CALL_STATES: Dictionary[StringName, int] = {Gen5Layout.FIRST: 0x4139, Gen5Layout.SECOND: 0x417F} ## `EVENT_WORK_ROUTE_3_CALL_OUT_STATE`
const EGG_NAME: int = 650

var record: Dictionary
var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field
	record = field.memory.get_or_add("daycare", {"mons": [], "egg": false, "seed": "0", "steps": 0})


func mon(slot: int) -> Dictionary: ## An empty place shows the first guest, as in the games.
	return (record.mons[slot if slot < record.mons.size() else 0] as Dictionary).mon if not (record.mons as Array).is_empty() else {}


func count() -> int:
	return (record.mons as Array).size()


func step() -> bool: ## `DayCare_Update`: whether an egg was just found.
	for kept: Dictionary in record.mons:
		kept.steps = int(kept.steps) + 1
	var waited: int = record.steps
	record.steps = waited + STRIDE
	if waited <= WAIT:
		return false
	record.steps = 0
	if count() < 2 or _field.below(OUT_OF) >= chance():
		return false
	record.egg = true
	if _field.state.party.size() < Gen4State.MOST_PARTY:
		_field.state.set_variable(CALL_STATES[_field.family], 1)
	return true


func chance() -> int: ## Out of [constant OUT_OF].
	if count() < 2:
		return 0
	var out: int = _bond(mon(0), mon(1))
	return CHARMED[out] if Gen4Bag.count(_field.data, _field.state, OVAL_CHARM) > 0 else out


func _bond(one: Dictionary, other: Dictionary) -> int:
	var data: GameData = _field.data
	var groups: Array = [Gen5Mon.record(data, one.species, one.form).egg_groups, Gen5Mon.record(data, other.species, other.form).egg_groups]
	if Gen4FieldDaycare.UNDISCOVERED in groups[0] or Gen4FieldDaycare.UNDISCOVERED in groups[1]:
		return 0
	var dittos: int = int(one.species == Gen4FieldDaycare.DITTO) + int(other.species == Gen4FieldDaycare.DITTO)
	if dittos == 2:
		return 0
	if dittos == 0:
		var sexes: Array[int] = [Gen5Mon.gender(data, one), Gen5Mon.gender(data, other)]
		if sexes[0] == sexes[1] or Gen5Mon.GENDERLESS in sexes or not (groups[0] as Array).any(func(group: int) -> bool: return group in groups[1]):
			return 0
	var alike: int = int(one.species == other.species) + int(one.ot_id != other.ot_id)
	return [LITTLE, SOME, SAME][alike]


func deposit(slot: int) -> void:
	if count() >= 2:
		return
	var guest: Dictionary = _field.state.party[slot]
	Gen5Mon.heal(_field.data, guest)
	if int(guest.species) == Gen4FieldDaycare.SHAYMIN:
		Gen5Mon.set_form(_field.data, guest, 0)
	_field.state.party.remove_at(slot)
	Gen4ChatotCry.forget(_field.state)
	(record.mons as Array).append({"mon": guest, "steps": 0})


func withdraw(slot: int) -> void:
	if slot >= count():
		return
	var kept: Dictionary = record.mons[slot]
	var guest: Dictionary = kept.mon
	var before: int = guest.level
	Gen5Mon.gain_exp(_field.data, guest, kept.steps)
	for level: int in range(before + 1, int(guest.level) + 1):
		for move: int in Gen5Mon.moves_at_level(_field.data, guest.species, level, guest.form):
			_learn(guest, move)
	_field.dex.take(guest)
	_field.state.party.append(guest)
	(record.mons as Array).remove_at(slot)


func level_of(slot: int) -> int:
	return Gen5Mon.level_for_exp(_field.data, mon(slot).species, int(mon(slot).exp) + int(record.mons[slot].steps)) if slot < count() else 1


func gained(slot: int) -> int:
	return level_of(slot) - int(mon(slot).level) if slot < count() else 0


func price(slot: int) -> int:
	return (gained(slot) + 1) * 100


func forget_egg() -> void: ## Taken or refused: the next one is another.
	if not record.egg:
		return
	record.egg = false
	record.seed = str((_field.state.random as Gen5Random).draw() << 32 | (_field.state.random as Gen5Random).draw())
	_field.state.set_variable(CALL_STATES[_field.family], 0)


func take_egg() -> void:
	if record.egg and _field.state.party.size() < Gen4State.MOST_PARTY:
		_field.state.party.append(_breed())
		forget_egg()
		for each: Dictionary in _field.state.party:
			Gen5Mon.update_season(_field.data, each, _field.season())


func new_egg(species: int, form: int) -> Dictionary: ## One that somebody gives.
	return _egg({"species": species, "form": form}, _field.state.random, {}, FROM_SOMEBODY)


func _egg(kind: Dictionary, random: Gen3Random, options: Dictionary, origin: int) -> Dictionary:
	var state: Gen4State = _field.state
	var out: Dictionary = Gen5Mon.create(_field.data, kind.species, 1, random, options.merged({"form": kind.form, "ot_id": state.trainer_id}))
	var today: Dictionary = _field.clock.now.call()
	Gen5Mon.set_catch_data(_field.data, out, (_field.state as Gen5State).owner(), Gen5Mon.POKE_BALL, 0, 0)
	out.merge({
		"egg": true, "nickname": _field.data.gen4_names(&"species_names")[EGG_NAME], "egg_location": origin, "egg_date": [today.year, today.month, today.day],
		"met_level": 0, "friendship": int(Gen5Mon.record(_field.data, kind.species, kind.form).egg_cycles),
	}, true)
	return out


func _breed() -> Dictionary: ## The draws come from the egg's own seed, in the games' order.
	var random := Gen5Random.new()
	random.value = String(record.seed).to_int()
	var parents: Array[Dictionary] = _parents()
	var mother: Dictionary = parents[0] if int(parents[1].species) == Gen4FieldDaycare.DITTO else parents[1]
	var kind: Dictionary = {"species": _child(mother, parents, random), "form": mother.form if int(mother.species) in FORMS_KEPT else 0}
	var nature: int = _nature(parents, random)
	var slot: int = _ability(parents, random)
	var ivs: Array = _ivs(parents, random)
	var personality: int = _personality(parents, kind, slot)
	var given: Dictionary = {"personality": personality, "nature": nature, "ivs": ivs, "hidden_ability": slot == HIDDEN}
	var out: Dictionary = _egg(kind, _field.state.random, given, FROM_DAY_CARE)
	_inherit_moves(out, parents[0], parents[1])
	Gen5Mon.calculate_stats(_field.data, out)
	Gen5Mon.heal(_field.data, out)
	return out


func _parents() -> Array[Dictionary]: ## The father first; Ditto where the other's sex leaves it.
	var out: Array[Dictionary] = [mon(0), mon(1)]
	if Gen5Mon.gender(_field.data, out[0]) == Gen5Mon.GENDER_FEMALE:
		out.reverse()
	if Gen5Mon.gender(_field.data, out[1]) == Gen5Mon.GENDER_MALE:
		out.reverse()
	if int(out[0].species) == Gen4FieldDaycare.DITTO and Gen5Mon.gender(_field.data, out[1]) == Gen5Mon.GENDERLESS:
		out.reverse()
	return out


func _child(mother: Dictionary, parents: Array[Dictionary], random: Gen5Random) -> int:
	var out: int = _field.files.member(&"baby", mother.species).decode_u16(0)
	for pair: Array[int] in [Gen4FieldDaycare.NIDORANS, [313, 314] as Array[int]]:
		if out in pair:
			out = pair[random.below(2)]
	if int(mother.species) == Gen4FieldDaycare.MANAPHY:
		out = Gen4FieldDaycare.PHIONE
	for row: Array in Gen4FieldDaycare.INCENSES:
		if row[0] == out and row[1] not in [int(parents[0].item), int(parents[1].item)]:
			return row[2]
	return out


func _nature(parents: Array[Dictionary], random: Gen5Random) -> int:
	var out: int = random.below(Gen5Mon.NATURES)
	var holders: Array[Dictionary] = parents.filter(func(parent: Dictionary) -> bool: return int(parent.item) == Gen4FieldDaycare.EVERSTONE)
	if holders.is_empty():
		return out
	return holders[random.below(2) if holders.size() == 2 else 0].nature


func _ability(parents: Array[Dictionary], random: Gen5Random) -> int: ## The second parent's four times in five; Ditto's child any.
	var roll: int = random.below(100)
	var slot: int = HIDDEN if parents[1].hidden_ability else int(parents[1].ability_num)
	if parents.any(func(parent: Dictionary) -> bool: return int(parent.species) == Gen4FieldDaycare.DITTO):
		return random.below(2)
	match slot:
		HIDDEN:
			return 0 if roll < 20 else 1 if roll < 40 else HIDDEN
		1:
			return 0 if roll < 20 else 1
	return 0 if roll < 80 else 1


func _ivs(parents: Array[Dictionary], random: Gen5Random) -> Array: ## Three from the parents, one of them where a Power item says.
	var from: Array[int] = [-1, -1, -1, -1, -1, -1]
	var chosen: Array[int] = [POWER_ITEMS.find(int(parents[0].item)), POWER_ITEMS.find(int(parents[1].item))]
	var left: int = INHERITED
	if chosen[0] >= 0 or chosen[1] >= 0:
		var giver: int = random.below(2) if chosen[0] >= 0 and chosen[1] >= 0 else 0 if chosen[0] >= 0 else 1
		from[chosen[giver]] = giver
		left -= 1
	while left > 0:
		var place: int = random.below(STATS.size())
		var giver: int = random.below(2)
		if from[place] < 0:
			from[place] = giver
			left -= 1
	var out: Array = [0, 0, 0, 0, 0, 0]
	for place: int in STATS.size():
		out[STATS[place]] = int(parents[from[place]].ivs[STATS[place]]) if from[place] >= 0 else random.below(32)
	return out


func _personality(parents: Array[Dictionary], kind: Dictionary, slot: int) -> int: ## More tries for a shiny one with the Charm, or between two countries.
	var tries: int = 1 + (2 if Gen4Bag.count(_field.data, _field.state, SHINY_CHARM) > 0 else 0) + (5 if parents[0].language != parents[1].language else 0)
	var out: int = 0
	for attempt: int in tries:
		out = Gen5Mon.make_personality(_field.data, kind.species, kind.form, _field.state.trainer_id, _field.state.random, {"ability_num": slot % HIDDEN})
		if Gen5Mon.shiny_pair(_field.state.trainer_id, out):
			break
	return out


func _inherit_moves(egg: Dictionary, father: Dictionary, mother: Dictionary) -> void:
	var data: GameData = _field.data
	var row: PackedByteArray = _field.files.member(&"egg_moves", egg.species)
	var own: Array[int] = []
	for index: int in row.decode_u16(0):
		own.append(row.decode_u16(2 + index * 2))
	for move: int in father.moves:
		if move in own:
			_learn(egg, move)
	for level: int in range(1, Gen5Mon.MAX_LEVEL + 1):
		for move: int in Gen5Mon.moves_at_level(data, egg.species, level, egg.form):
			if move in father.moves and move in mother.moves:
				_learn(egg, move)
	for move: int in father.moves:
		if Gen5Machines.teach(data, egg.species, egg.form, move):
			_learn(egg, move)
	if int(egg.species) == Gen4FieldDaycare.PICHU and Gen4FieldDaycare.LIGHT_BALL in [int(father.item), int(mother.item)]:
		_learn(egg, Gen4FieldDaycare.VOLT_TACKLE)


func _learn(who: Dictionary, move: int) -> void: ## The oldest move makes room.
	if move in who.moves or Gen5Mon.add_move(_field.data, who, move):
		return
	Gen5Mon.forget_move(who, 0)
	Gen5Mon.add_move(_field.data, who, move)


func hatching() -> int: ## The party's slot of the egg that is ready, or -1.
	var party: Array[Dictionary] = _field.state.party
	for slot: int in party.size():
		if party[slot].egg and int(party[slot].friendship) == 0:
			return slot
	return -1


func hatch(slot: int) -> void:
	var today: Dictionary = _field.clock.now.call()
	var born: Dictionary = _field.state.party[slot]
	Gen5Mon.hatch(_field.data, born, (_field.state as Gen5State).owner(), _field.header.label, [today.year, today.month, today.day])
	_field.dex.take(born)
	_field.funfest.tell(Gen5Funfest.Event.HATCHED, born.species)
