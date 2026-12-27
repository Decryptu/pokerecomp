class_name Gen4ScriptParty
extends Gen4ScriptCommands
## The script commands that look at the party, give Pokémon and change them (`scrcmd_party.c`, `scrcmd_daycare.c`).
## Eggs are passed over wherever the cartridge does.

enum Species { UNOWN = 201, REGIROCK = 377, REGICE = 378, REGISTEEL = 379, DEOXYS = 386, COMBEE = 415, ROTOM = 479, REGIGIGAS = 486, GIRATINA = 487, SHAYMIN = 492 }

const NOBODY: int = 0xFF ## `PARTY_SLOT_NONE`
const NO_KNOWER: int = 6
const POKE_BALL: int = 4
const TERRAIN: int = 24 ## `TERRAIN_MAX`
const GIVER: int = 2000 ## `SpecialMetLoc_GetId(1, ...)`
const STARTERS: Array[int] = [387, 390, 393]
const WEAK_HIDDEN_POWER: Array[int] = [10, 11, 13, 14, 129, 132, 202, 235, 265, 266, 268, 360, 374, 412, 415, 401] ## Never learn the move.


static func starter_against(own: int) -> int: ## The rival's.
	return STARTERS[(STARTERS.find(own) + 1) % STARTERS.size()]


static func starter_beside(own: int) -> int: ## Lucas's or Dawn's.
	return STARTERS[(STARTERS.find(own) + 2) % STARTERS.size()]


func mon(slot: int) -> Dictionary:
	return state.party[slot] if slot >= 0 and slot < state.party.size() else {}


func grown(slot: int) -> bool: ## Somebody is there, and no egg.
	return not mon(slot).is_empty() and not mon(slot).egg


func slot_where(is_it: Callable, otherwise: int = NOBODY) -> int:
	for slot: int in state.party.size():
		if grown(slot) and is_it.call(state.party[slot]):
			return slot
	return otherwise


func how_many(is_it: Callable) -> int:
	var out: int = 0
	for slot: int in state.party.size():
		out += int(grown(slot) and is_it.call(state.party[slot]))
	return out


func cmd_give_pokemon(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `Pokemon_GiveMonFromScript`
	set_result(values[3], give(values[0], values[1], values[2]))
	return false


func give(species: int, level: int, item: int, form: int = 0) -> bool:
	if state.party.size() >= Gen4State.MOST_PARTY:
		return false
	var first: Dictionary = Gen4WorldCatalog.starter(field.data, species) if state.party.is_empty() else {}
	var made: Dictionary = Gen4Mon.create(field.data, first.get("species", species), first.get("level", level), state.random, {"form": form})
	made.item = item
	catch_here(made)
	state.party.append(made)
	field.own(made)
	return true


func catch_here(made: Dictionary) -> void:
	var owner: Dictionary = {"ot_id": state.trainer_id, "ot_name": state.player_name, "ot_gender": state.gender}
	Gen4Mon.set_catch_data(field.data, made, owner, POKE_BALL, int(field.header.label), TERRAIN, field.clock.date())


func cmd_give_egg(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if state.party.size() < Gen4State.MOST_PARTY:
		field.daycare.give_egg(values[0], GIVER + values[1])
	return false


func cmd_get_party_count(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.party.size())
	return false


func cmd_get_party_mon_form(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], mon(values[0]).get("form", 0))
	return false


func cmd_get_party_mon_form2(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_get_party_mon_form(context, values)


func cmd_get_party_mon_species(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], mon(host.value_of(values[0])).species if grown(host.value_of(values[0])) else 0)
	return false


func cmd_check_is_party_mon_outsider(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], int(mon(host.variable(values[0])).get("ot_id", 0)) != state.trainer_id)
	return false


func cmd_get_party_mon_level(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], mon(values[1]).level if grown(values[1]) else 0)
	return false


func cmd_get_party_mon_nature(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], Gen4Mon.nature(mon(values[1])) if grown(values[1]) else 0)
	return false


func cmd_get_party_mon_friendship(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], mon(values[1]).get("friendship", 0))
	return false


func cmd_increase_party_mon_friendship(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if not mon(values[1]).is_empty():
		Gen4Mon.change_friendship(field.data, mon(values[1]), values[0], int(field.header.label))
	return false


func cmd_get_party_mon_type(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var types: Array = Gen4Mon.types(field.data, mon(values[2])) if not mon(values[2]).is_empty() else [0, 0]
	set_result(values[0], types[0])
	set_result(values[1], types[-1])
	return false


func cmd_get_party_mon_ev_total(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], Gen4Mon.ev_total(mon(values[1])) if not mon(values[1]).is_empty() else 0)
	return false


func cmd_get_party_mon_contest_stat(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[2], mon(values[0]).get("contest", [0, 0, 0, 0, 0, 0])[values[1]])
	return false


func cmd_count_party_non_eggs(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], how_many(func(_who: Dictionary) -> bool: return true))
	return false


func cmd_count_party_eggs(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.party.size() - how_many(func(_who: Dictionary) -> bool: return true))
	return false


func cmd_count_alive_mons_except(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var but: Dictionary = mon(values[1])
	set_result(values[0], how_many(func(who: Dictionary) -> bool: return int(who.hp) > 0 and not is_same(who, but)))
	return false


func cmd_count_alive_mons_and_box_mons(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var out: int = how_many(func(who: Dictionary) -> bool: return int(who.hp) > 0)
	for box: Array in state.boxes:
		for who: Dictionary in box:
			out += int(not who.is_empty() and not who.egg)
	set_result(values[0], out)
	return false


func cmd_count_party_mons_below_level_threshold(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], how_many(func(who: Dictionary) -> bool: return int(who.level) <= values[1]))
	return false


func cmd_check_has_two_alive_mons(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.able_mons() >= 2)
	return false


func cmd_get_first_non_egg_in_party(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], slot_where(func(_who: Dictionary) -> bool: return true, 0))
	return false


func has(species: int) -> bool:
	return slot_where(func(who: Dictionary) -> bool: return int(who.species) == species) != NOBODY


func cmd_check_party_has_species(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], has(values[1]))
	return false


func cmd_check_party_has_species2(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], has(values[0]))
	return true


func cmd_find_party_slot_with_species(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], slot_where(func(who: Dictionary) -> bool: return int(who.species) == values[1]))
	return false


func cmd_find_party_slot_with_nature(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], slot_where(func(who: Dictionary) -> bool: return Gen4Mon.nature(who) == values[1]))
	return false


func cmd_find_party_slot_with_fateful_encounter_species(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], slot_where(func(who: Dictionary) -> bool: return int(who.species) == values[1] and who.fateful))
	return false


func cmd_check_party_has_fateful_encounter_regigigas(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], slot_where(func(who: Dictionary) -> bool: return int(who.species) == Species.REGIGIGAS and who.fateful) != NOBODY)
	return false


func cmd_check_has_all_legendary_titans_in_party(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], has(Species.REGIROCK) and has(Species.REGICE) and has(Species.REGISTEEL))
	return false


func cmd_check_party_has_held_item(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Eggs count here.
	set_result(values[1], state.party.any(func(who: Dictionary) -> bool: return int(who.item) == values[0]))
	return false


func cmd_check_party_pokerus(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.party.any(func(who: Dictionary) -> bool: return int(who.pokerus) & 0xF != 0))
	return false


func cmd_check_party_has_bad_egg(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], false)
	return false


func cmd_check_party_combee_gender_count(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## How many of the two.
	var genders: Dictionary = {}
	for slot: int in state.party.size():
		if grown(slot) and int(mon(slot).species) == Species.COMBEE:
			genders[Gen4Mon.gender(field.data, mon(slot))] = true
	set_result(values[0], genders.size())
	return true


func cmd_count_repeated_species_in_party(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], how_many(func(who: Dictionary) -> bool: return int(who.species) == values[1]))
	return false


func cmd_calc_hidden_power_type(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var who: Dictionary = mon(values[0])
	if who.is_empty() or not who.egg and int(who.species) in WEAK_HIDDEN_POWER:
		set_result(values[1], 0xFFFF)
		return false
	var bits: int = 0
	for stat: int in 6:
		bits |= (int(who.ivs[stat]) & 1) << stat
	var type: int = bits * 15 / 63 + 1
	set_result(values[1], type + 1 if type >= 9 else type)
	return false


func cmd_heal_party(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	for who: Dictionary in state.party:
		Gen4Mon.heal(field.data, who)
	return false


func cmd_survive_poison(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.steps.survive(values[1]))
	return false


func cmd_count_party_ribbons(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var out: int = 0
	for ribbon: int in Gen4SummaryRules.RIBBONS:
		out += int(slot_where(func(who: Dictionary) -> bool: return _wears(who, ribbon)) != NOBODY)
	set_result(values[0], out)
	return false


func _wears(who: Dictionary, ribbon: int) -> bool:
	return Gen4SummaryRules.has_ribbon(who, Gen4SummaryRules.ribbon(field.files, ribbon).data)


func cmd_get_party_mon_ribbon(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _wears(mon(values[1]), values[2]))
	return false


func cmd_set_party_mon_ribbon(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	award(values[0], values[1])
	return false


func award(slot: int, ribbon: int) -> void:
	var bit: int = Gen4SummaryRules.ribbon(field.files, ribbon).data
	for index: int in range(Gen4SummaryRules.RIBBON_WORDS.size() - 1, -1, -1):
		var word: Array = Gen4SummaryRules.RIBBON_WORDS[index]
		if bit >= int(word[0]) and not mon(slot).is_empty():
			var ribbons: Dictionary = mon(slot).get_or_add("ribbons", {})
			ribbons[String(word[1])] = int(ribbons.get(String(word[1]), 0)) | 1 << (bit - int(word[0]))
			break
	Gen4TelevisionNews.decorated(state, field.data, mon(slot), bit)


# --- Forms -----------------------------------------------------------------------------------------------------

func cmd_change_deoxys_form(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _set_forms(Species.DEOXYS, values[0], true)


func cmd_set_party_giratina_form(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _set_forms(Species.GIRATINA, values[0], false)


func _set_forms(species: int, form: int, ends_frame: bool) -> bool:
	for who: Dictionary in state.party:
		if int(who.species) == species:
			Gen4Mon.set_form(field.data, who, form)
			field.own(who)
	return ends_frame


func cmd_set_rotom_form(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if not mon(values[0]).is_empty():
		Gen4Mon.set_rotom_form(field.data, mon(values[0]), values[3], values[1])
		_note_rotom(values[3])
	return false


func _note_rotom(form: int) -> void:
	var forms: Array = field.dex().get_or_add("rotom", [])
	if form not in forms:
		forms.append(form)


func cmd_get_rotom_forms_in_save(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## In the party, the boxes and the daycare.
	var found: Dictionary = {}
	for group: Array in [state.party, field.daycare.guests()] + state.boxes:
		for who: Dictionary in group:
			if not who.is_empty() and int(who.species) == Species.ROTOM and not who.egg:
				found[int(who.form)] = true
	for form: int in values.size():
		set_result(values[form], found.has(form + 1))
	return true


func cmd_get_party_rotom_count_and_first(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var changed: Callable = func(who: Dictionary) -> bool: return int(who.species) == Species.ROTOM and int(who.form) != 0
	set_result(values[0], how_many(changed))
	set_result(values[1], slot_where(changed))
	return false


func cmd_try_revert_party_pokemon_forms(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], 0 if give_back_orbs(field.data, state, state.party) else NOBODY)
	return false


func cmd_try_revert_pokemon_form(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], 0 if mon(values[0]).is_empty() or give_back_orbs(field.data, state, [mon(values[0])]) else NOBODY)
	return false


static func give_back_orbs(data: GameData, state: Gen4State, whose: Array) -> bool: ## Everybody as they were before the journey: false when the bag has no room for the orbs.
	var holders: Array = whose.filter(func(who: Dictionary) -> bool: return int(who.item) == Gen4Mon.GRISEOUS_ORB)
	if not holders.is_empty() and not Gen4Bag.add(data, state, Gen4Mon.GRISEOUS_ORB, holders.size()):
		return false
	for who: Dictionary in holders:
		who.item = 0
	for who: Dictionary in whose:
		if int(who.form) == 0:
			continue
		match int(who.species):
			Species.GIRATINA:
				Gen4Mon.update_held_form(data, who)
			Species.ROTOM:
				Gen4Mon.set_rotom_form(data, who, 0, 0)
			Species.SHAYMIN:
				Gen4Mon.set_form(data, who, 0)
	return true


# --- Starters --------------------------------------------------------------------------------------------------

func cmd_get_player_starter_species(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.variable(Gen4FieldFlags.VAR_STARTER))
	return false


func cmd_set_favorite_mon(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	var first: Dictionary = mon(0)
	state.extra["favorite"] = {"species": int(first.get("species", 0)), "form": int(first.get("form", 0)), "egg": bool(first.get("egg", false))}
	return false


func cmd_get_unown_forms_seen_count(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.dex().get("letters", []).size())
	return false


# --- The Day Care ----------------------------------------------------------------------------------------------

func cmd_buffer_daycare_mon_nicknames(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	var guests: Array = field.daycare.guests()
	for slot: int in guests.size():
		if not guests[slot].is_empty():
			host.names[slot] = String(guests[slot].nickname)
	if not guests[0].is_empty():
		host.names[2] = String(guests[0].ot_name)
	return false


func cmd_get_daycare_state(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.daycare.condition())
	return false


func cmd_store_party_mon_into_daycare(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.daycare.deposit(values[0])
	return false


func cmd_move_mon_to_party_from_daycare_slot(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	host.names[0] = String(field.daycare.guests()[values[1]].get("nickname", ""))
	set_result(values[0], field.daycare.withdraw(values[1]))
	return false


func cmd_reset_daycare_personality_and_step_counter(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.daycare.refuse_egg()
	return false


func cmd_give_egg_from_daycare(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.daycare.take_egg()
	return false


func cmd_buffer_daycare_price_by_slot(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var price: int = field.daycare.price(values[1])
	host.names[0] = String(field.daycare.guests()[values[1]].get("nickname", ""))
	host.names[1] = str(price)
	set_result(values[0], price)
	return false


func cmd_buffer_daycare_gained_levels_by_slot(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var gained: int = field.daycare.gained(values[1])
	host.names[0] = String(field.daycare.guests()[values[1]].get("nickname", ""))
	host.names[1] = str(gained)
	set_result(values[0], gained)
	return false


func cmd_buffer_daycare_nickname_level_gender(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var who: Dictionary = field.daycare.guests()[values[3]]
	if who.is_empty():
		return false
	var gender: int = Gen4Mon.gender(field.data, who)
	host.names[values[0]] = String(who.nickname)
	host.names[values[1]] = str(field.daycare.level_of(values[3]))
	host.names[values[2]] = "" if gender > 1 or not Gen4Mon.has_nickname(field.data, who) and int(who.species) in [29, 32] else ("♂" if gender == 0 else "♀")
	return false


func cmd_get_daycare_compatibility_level(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.daycare.bond_level())
	return false


func cmd_check_daycare_has_egg(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.daycare.has_egg())
	return false


func cmd_hatch_egg(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	var slot: int = field.daycare.hatching()
	if slot >= 0:
		field.run_task(_hatch.bind(slot))
	return true


func _hatch(slot: int) -> void: ## `FieldTask_HatchEgg`: the page asks for a name and gives it, or null.
	Gen4TelevisionNews.hatched(state, field.data, state.party[slot], int(field.header.label))
	field.daycare.hatch(slot)
	var name: Variant = await field.ask({"kind": "screen", "screen": "hatch", "slot": slot})
	if name is String and name != "":
		state.party[slot].nickname = name
