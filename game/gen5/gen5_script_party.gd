class_name Gen5ScriptParty
extends Gen5ScriptCommands
## The commands that ask about the party and the boxes, or change them.

const NOBODY: int = 6
const EGG: int = 650
const BOXES: int = 720
const STATS: Array[String] = ["hp", "attack", "defense", "speed", "sp_attack", "sp_defense"]
const FIRST_IV: int = 0x46
const POKE_BALL: int = 4
const HIDDEN: int = 3
const SHININESS: Array[Gen5Mon.Shiny] = [Gen5Mon.Shiny.NEVER, Gen5Mon.Shiny.ALWAYS, Gen5Mon.Shiny.RANDOM]
const HIDDEN_POWER: int = 237

enum Count { ALL, NO_EGGS, READY, EGGS, BAD_EGGS, FREE }
enum Which { FIRST, NO_EGG, READY }
enum Param { SPECIES = 5, ITEM = 6, ABILITY = 10, REGION = 12, FATEFUL = 0x6D, SEX = 0x6E, FORM = 0x6F, NATURE = 0x70, NICKNAMED = 0x75, GAME = 0x77,
	MET_LEVEL = 0x99, OT_SEX = 0x9A, LEVEL = 0x9E, HP = 0xA0, ATTACK = 0xA2, FROM_N = 0xB2 }


func at(slot: int) -> Dictionary: ## Empty when nobody is there.
	return state.party[slot] if slot < state.party.size() else {}


func grown(mon: Dictionary) -> bool:
	return not mon.is_empty() and not mon.get("egg", false)


func ready(mon: Dictionary) -> bool:
	return grown(mon) and int(mon.hp) > 0


func many(is_it: Callable) -> int:
	return state.party.filter(is_it).size()


func first(is_it: Callable, otherwise: int) -> int:
	for slot: int in state.party.size():
		if is_it.call(state.party[slot]):
			return slot
	return otherwise


func get_party_get_count(values: PackedInt32Array) -> int:
	match values[1]:
		Count.ALL:
			return state.party.size()
		Count.NO_EGGS:
			return many(grown)
		Count.READY:
			return many(ready)
		Count.EGGS:
			return state.party.size() - many(grown)
		Count.FREE:
			return Gen4State.MOST_PARTY - state.party.size()
	return 0


func get_party_get_member_by_type(values: PackedInt32Array) -> int:
	match values[1]:
		Which.NO_EGG:
			return first(grown, 0)
		Which.READY:
			return first(ready, 0)
	return 0


func get_party_is_egg(values: PackedInt32Array) -> bool:
	return bool(at(values[1]).get("egg", false))


func get_party_get_species(values: PackedInt32Array) -> int:
	return EGG if at(values[1]).get("egg", false) else int(at(values[1]).get("species", 0))


func get_party_get_form(values: PackedInt32Array) -> int:
	return int(at(values[1]).get("form", 0))


func get_party_get_param(values: PackedInt32Array) -> int:
	var mon: Dictionary = at(values[1])
	return param(mon, values[2]) if not mon.is_empty() else 0


func param(mon: Dictionary, what: int) -> int:
	match what:
		Param.SPECIES, Param.ITEM, Param.ABILITY, Param.LEVEL, Param.HP:
			return int(mon.get({Param.SPECIES: "species", Param.ITEM: "item", Param.ABILITY: "ability", Param.LEVEL: "level", Param.HP: "hp"}[what], 0))
		Param.FORM:
			return int(mon.get("form", 0))
		Param.NATURE:
			return Gen5Mon.nature(mon)
		Param.SEX:
			return Gen5Mon.gender(field.data, mon)
		Param.FATEFUL:
			return int(mon.get("fateful", false))
		Param.NICKNAMED:
			return int(Gen5Mon.has_nickname(field.data, mon))
		Param.GAME:
			return Gen5ScriptProgress.VERSIONS.get(StringName(str(mon.met_game)), 0)
		Param.MET_LEVEL:
			return int(mon.get("met_level", 0))
		Param.OT_SEX:
			return int(mon.get("ot_gender", 0))
		Param.FROM_N:
			return int(mon.get("of_n", false))
	if what >= Param.ATTACK and what < Param.ATTACK + STATS.size() - 1:
		return int(mon.stats[what - Param.ATTACK + 1])
	return 0


func do_party_recover_all(_values: PackedInt32Array) -> void:
	field.heal_party()


func get_party_is_full_hp(values: PackedInt32Array) -> bool:
	var mon: Dictionary = at(values[1])
	return not mon.is_empty() and (not grown(mon) or int(mon.hp) == Gen5Mon.max_hp(mon))


func get_party_is_full_pp(values: PackedInt32Array) -> bool:
	var mon: Dictionary = at(values[1])
	return not mon.is_empty() and (not grown(mon) or range((mon.moves as Array).size()).all(func(slot: int) -> bool:
		return int(mon.pp[slot]) == Gen5Mon.slot_max_pp(field.data, mon, slot)))


func knows(mon: Dictionary, move: int) -> bool:
	return grown(mon) and (mon.moves as Array).has(move)


func get_party_has_move_any(values: PackedInt32Array) -> int:
	var slot: int = field.uses.doer(values[1])
	return slot if slot >= 0 else NOBODY


func get_party_has_move(values: PackedInt32Array) -> bool:
	return knows(at(values[2]), values[1])


func get_party_get_move(values: PackedInt32Array) -> int:
	var moves: Array = at(values[1]).get("moves", [])
	return moves[values[2]] if values[2] < moves.size() else 0


func get_party_get_move_count(values: PackedInt32Array) -> int:
	return (at(values[1]).get("moves", []) as Array).size()


func do_party_learn_move(values: PackedInt32Array) -> void:
	var mon: Dictionary = at(values[0])
	if mon.is_empty():
		return
	if values[2] == 0:
		Gen5Mon.forget_move(mon, values[1])
	elif values[1] < (mon.moves as Array).size():
		Gen5Mon.replace_move(field.data, mon, values[1], values[2])
	elif not Gen5Mon.add_move(field.data, mon, values[2]):
		Gen5Mon.forget_move(mon, 0)
		Gen5Mon.add_move(field.data, mon, values[2])
	Gen5Mon.update_moves_form(field.data, mon)


func get_party_get_happiness(values: PackedInt32Array) -> int:
	return int(at(values[1]).get("friendship", 0)) if grown(at(values[1])) else 0


func do_party_adjust_happiness(values: PackedInt32Array) -> void: ## 0 sets it, 1 adds, 2 takes away.
	var mon: Dictionary = at(values[0])
	if grown(mon):
		mon["friendship"] = clampi([values[1], int(mon.friendship) + values[1], int(mon.friendship) - values[1]][values[2]], 0, 255)


func get_party_find_by_species(values: PackedInt32Array) -> Array:
	var slot: int = first(func(mon: Dictionary) -> bool: return grown(mon) and mon.species == values[0], -1)
	return [1, slot] if slot >= 0 else [0]


func get_party_get_count_by_species(values: PackedInt32Array) -> int:
	return many(func(mon: Dictionary) -> bool: return grown(mon) and mon.species == values[0])


func get_party_get_types(values: PackedInt32Array) -> Array:
	var types: Array = Gen5Mon.types(field.data, at(values[2])) if not at(values[2]).is_empty() else [0]
	return [types[0], types[-1]]


func get_party_is_origin_game(values: PackedInt32Array) -> bool: ## The player's own, from this very game.
	var mon: Dictionary = at(values[1])
	return not mon.is_empty() and mon.ot_id == state.trainer_id and mon.ot_name == state.player_name and int(mon.get("ot_gender", 0)) == state.gender \
			and mon.met_game == String(field.data.id)


func do_party_set_form(values: PackedInt32Array) -> void:
	var mon: Dictionary = at(values[0])
	if not mon.is_empty():
		Gen5Mon.set_form(field.data, mon, values[1])
		field.dex.meet(mon)


func do_party_change_rotom_form(values: PackedInt32Array) -> void: ## With the move of the appliance in a slot.
	Gen5Mon.set_rotom_form(field.data, at(values[0]), values[1], values[2])


func ivs(mon: Dictionary) -> Array:
	return mon.get("ivs", [0, 0, 0, 0, 0, 0])


func get_party_get_iv(values: PackedInt32Array) -> int: ## All, the highest, then one by one.
	var row: Array = ivs(at(values[0]))
	match values[1]:
		0:
			return row.reduce(func(sum: int, one: int) -> int: return sum + one, 0)
		1:
			return row.max()
	return int(row[values[1] - 2]) if values[1] < 8 else 0


func do_party_set_iv(values: PackedInt32Array) -> void:
	var mon: Dictionary = at(values[0])
	var stat: int = values[1] - FIRST_IV
	if not mon.is_empty() and stat >= 0 and stat < STATS.size() and values[2] <= 31:
		mon.ivs[stat] = values[2]
		Gen5Mon.calculate_stats(field.data, mon)


func get_party_get_ev_total(values: PackedInt32Array) -> int:
	return Gen5Mon.ev_total(at(values[1])) if not at(values[1]).is_empty() else 0


func get_party_get_met_date(values: PackedInt32Array) -> Array:
	return at(values[3]).get("met_date", [0, 0, 0])


func get_party_get_hidden_power_type(values: PackedInt32Array) -> int:
	var mon: Dictionary = at(values[1])
	return Gen5Mon.hidden_power_type(mon) if grown(mon) and Gen5Machines.teach(field.data, mon.species, mon.form, HIDDEN_POWER) else 0xFFFF


func get_party_check_pokerus(_values: PackedInt32Array) -> bool:
	return state.party.any(func(mon: Dictionary) -> bool: return int(mon.get("pokerus", 0)) != 0)


func get_party_add(values: PackedInt32Array) -> bool:
	return give(values[1], values[2], values[3], {})


func get_party_add_ex(values: PackedInt32Array) -> bool:
	return give(values[1], values[2], values[3], made_to(values))


func made_to(values: PackedInt32Array) -> Dictionary: ## The last operands of [method get_party_add_ex].
	var out: Dictionary = {"hidden_ability": values[4] == HIDDEN, "item": values[7], "ball": values[8], "ability_num": values[4] if values[4] < 2 else field.below(2),
			"shiny": SHININESS[mini(values[6], 2)]}
	if values[5] < Gen5Mon.GENDERLESS:
		out["gender"] = values[5]
	return out


func get_box_add(values: PackedInt32Array) -> bool:
	return give(values[1], values[2], values[3], {}, true)


func get_box_add_ex(values: PackedInt32Array) -> bool:
	return give(values[1], values[2], values[3], made_to(values), true)


func give(species: int, form: int, level: int, how: Dictionary, boxed: bool = false) -> bool:
	if state.free_box() < 0 if boxed else state.party.size() >= Gen4State.MOST_PARTY:
		return false
	var mon: Dictionary = Gen5Mon.create(field.data, species, level, state.random, how.merged({"form": form, "ot_id": state.trainer_id}))
	receive(mon, int(how.get("ball", POKE_BALL)), boxed)
	return true


func receive(mon: Dictionary, ball: int, boxed: bool = false) -> void:
	var date: Dictionary = today()
	Gen5Mon.set_catch_data(field.data, mon, state.owner(), ball, field.header.label, 0, [date.year, date.month, date.day])
	if boxed:
		state.store(mon)
	else:
		state.keep(mon)
	field.dex.take(mon)


func get_party_add_egg(values: PackedInt32Array) -> bool:
	if state.party.size() >= Gen4State.MOST_PARTY:
		return false
	state.party.append(field.daycare.new_egg(values[1], values[2]))
	return true


func get_party_add_n_mon(values: PackedInt32Array) -> bool: ## One that was N's.
	if state.party.size() >= Gen4State.MOST_PARTY:
		return false
	receive(Gen5Mon.of_n(field.data, values[1], values[2], values[3], values[5], values[4], state.random), POKE_BALL)
	return true


func get_box_get_count(values: PackedInt32Array) -> int:
	var all: int = 0
	var eggs: int = 0
	for box: Array in state.boxes:
		for mon: Variant in box:
			if mon is Dictionary and not (mon as Dictionary).is_empty():
				all += 1
				eggs += int((mon as Dictionary).get("egg", false))
	return [all, all - eggs, all - eggs, eggs, 0, BOXES - all][values[1]]
