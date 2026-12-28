class_name Gen5ScriptServices
extends Gen5ScriptCommands
## The commands of those who take care of Pokémon, teach them moves or trade one.

enum Tutor { DRACO_METEOR, ULTIMATE, PLEDGE }
enum Lesson { GOOD, CANNOT, NOT_FRIENDLY, KNOWN }
enum Offer { GOOD, EGG, SPECIES, SEX, NEVER }

const TAUGHT: Array[Dictionary] = [{6: 434}, {3: 338, 4: 307, 5: 308}, {0: 520, 1: 519, 2: 518}] ## The move of each bit a tutor looks at.
const OTHERWISE: int = 307
const DEVOTED: int = 255
const KYUREM: int = 646
const ANY: int = 0xFF
const TRADED_FRIENDSHIP: int = 70
const TRADED_PLACE: int = 30002


func get_day_care_check_spawn_flag(_values: PackedInt32Array) -> bool:
	return field.daycare.record.egg


func do_day_care_breed(_values: PackedInt32Array) -> void:
	field.daycare.take_egg()


func do_day_care_reset_seed(_values: PackedInt32Array) -> void:
	field.daycare.forget_egg()


func do_day_care_deposit(values: PackedInt32Array) -> void:
	field.daycare.deposit(values[0])


func do_day_care_withdraw(values: PackedInt32Array) -> void:
	field.daycare.withdraw(values[0])


func get_day_care_get_mon_count(_values: PackedInt32Array) -> int:
	return field.daycare.count()


func get_day_care_compute_egg_spawn_chance(_values: PackedInt32Array) -> int:
	return field.daycare.chance()


func get_day_care_compute_level_gain(values: PackedInt32Array) -> int:
	return field.daycare.gained(values[1])


func get_day_care_compute_new_level(values: PackedInt32Array) -> int:
	return field.daycare.level_of(values[1])


func get_day_care_compute_withdraw_cost(values: PackedInt32Array) -> int:
	return field.daycare.price(values[1])


func get_day_care_get_species(values: PackedInt32Array) -> int:
	return int(field.daycare.mon(values[1]).get("species", 0))


func get_day_care_get_form(values: PackedInt32Array) -> int:
	return int(field.daycare.mon(values[1]).get("form", 0))


func get_day_care_get_sex(values: PackedInt32Array) -> int:
	return Gen5Mon.gender(field.data, field.daycare.mon(values[1]))


func get_day_care_get_sex_for_name_print(values: PackedInt32Array) -> int: ## 1 when the sign may stand beside its name.
	var mon: Dictionary = field.daycare.mon(values[2])
	if values[1] != 0 or mon.is_empty() or int(mon.species) in Gen4FieldDaycare.NIDORANS and not Gen5Mon.has_nickname(field.data, mon):
		return 0
	return Gen5Mon.gender(field.data, mon) + 1


func cmd_day_care_call_mon_select(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## To leave there: a slot, 7 for nobody.
	return ask({"kind": "screen", "screen": "daycare"}, [values[0]])


func _lessons(mon: Dictionary, tutor: int) -> int: ## The move, or 0.
	for bit: int in TAUGHT[tutor]:
		if Gen5Mon.is_taught(field.data, mon, 0, bit, TAUGHT[tutor][bit]):
			return TAUGHT[tutor][bit]
	return 0


func _party_lesson(tutor: int, friendly: bool) -> Lesson:
	var able: Array = state.party.filter(func(mon: Dictionary) -> bool: return not mon.egg and _lessons(mon, tutor) != 0)
	if able.is_empty():
		return Lesson.CANNOT
	return Lesson.GOOD if not friendly or able.any(func(mon: Dictionary) -> bool: return int(mon.friendship) >= DEVOTED) else Lesson.NOT_FRIENDLY


func get_move_tutor_check_party(values: PackedInt32Array) -> int:
	return _party_lesson(values[0], true)


func get_move_tutor_check_mon(values: PackedInt32Array) -> int:
	if values[1] >= state.party.size() or _lessons(state.party[values[1]], values[0]) == 0:
		return Lesson.CANNOT
	var mon: Dictionary = state.party[values[1]]
	if _lessons(mon, values[0]) in mon.moves:
		return Lesson.KNOWN
	return Lesson.GOOD if int(mon.friendship) >= DEVOTED else Lesson.NOT_FRIENDLY


func get_move_tutor_get_move_id(values: PackedInt32Array) -> int:
	if values[1] >= state.party.size():
		return 0
	var move: int = _lessons(state.party[values[1]], values[0])
	return move if move != 0 else OTHERWISE


func cmd_move_tutor_call_mon_select(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	if _party_lesson(values[0], false) != Lesson.GOOD:
		host.set_variable(values[1], 0)
		return false
	var moves: Array = state.party.map(func(mon: Dictionary) -> int: return 0 if mon.egg else _lessons(mon, values[0]))
	return ask({"kind": "screen", "screen": "party", "mode": "tutor", "moves": moves}, [values[1], values[2]])


func get_move_reminder_check_mon(values: PackedInt32Array) -> Variant:
	return not Gen5Mon.relearner_moves(field.data, state.party[values[1]]).is_empty() if values[1] < state.party.size() else []


func cmd_move_reminder_call_move_select(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## Whether it was given up.
	return ask({"kind": "screen", "screen": "remember", "slot": values[1]}, [values[0]])


func _offer(index: int) -> PackedInt32Array:
	var site: Dictionary = field.data.gen4_site(Gen2WorldCatalog.KIND_TRADE, index)
	return Gen4WorldCatalog.traded(site, field.files.member(&"fld_trade", index), Gen5WorldCatalog.OFFER).to_int32_array()


func get_field_trade_get_species(values: PackedInt32Array) -> int:
	return _offer(values[1])[1]


func get_field_trade_check(values: PackedInt32Array) -> int:
	var offer: PackedInt32Array = _offer(values[1])
	var mon: Dictionary = state.party[values[2]]
	if mon.egg:
		return Offer.NEVER if field.family == Gen5Layout.SECOND else Offer.EGG
	if int(mon.species) == KYUREM and int(mon.form) != 0:
		return Offer.NEVER
	if int(mon.species) != offer[23]:
		return Offer.SPECIES
	return Offer.GOOD if offer[24] == Gen5Mon.GENDERLESS or Gen5Mon.gender(field.data, mon) == offer[24] else Offer.SEX


func cmd_field_trade_start(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	var offer: PackedInt32Array = _offer(values[0])
	var slot: int = values[1]
	var given: Dictionary = state.party[slot]
	var got: Dictionary = traded(offer)
	state.party[slot] = got
	field.dex.take(got)
	return ask({"kind": "screen", "screen": "trade", "given": given, "got": got, "trainer": got.ot_name, "gender": got.ot_gender})


func traded(offer: PackedInt32Array) -> Dictionary:
	var wanted: Dictionary = {"shiny": Gen5Mon.Shiny.NEVER, "ability_num": offer[10] % 2}
	if offer[12] != ANY:
		wanted["gender"] = offer[12]
	var options: Dictionary = {
		"form": offer[2], "ot_id": offer[13] & 0xFFFFFFFF, "nickname": host.word(&"trade_names", offer[25]), "ot_name": host.word(&"trade_names", offer[26]),
		"ot_gender": offer[20], "item": offer[19], "hidden_ability": offer[10] == Gen5FieldDaycare.HIDDEN, "friendship": TRADED_FRIENDSHIP,
	}.merged(wanted)
	if offer[11] != ANY:
		options["nature"] = offer[11]
	var out: Dictionary = Gen5Mon.create(field.data, offer[1], offer[3], state.random, options)
	for stat: int in 6:
		if offer[4 + stat] != ANY:
			out.ivs[stat] = offer[4 + stat]
	for kind: int in 5:
		out.contest[kind] = offer[14 + kind]
	out.merge({"met_location": TRADED_PLACE, "met_date": [today().year, today().month, today().day], "language": offer[22]}, true)
	Gen5Mon.calculate_stats(field.data, out)
	Gen5Mon.heal(field.data, out)
	return out


func do_field_trade_save_mon(values: PackedInt32Array) -> void: ## Its new trainer fights with it one day.
	(state.extra.get_or_add("given_away", {}) as Dictionary)[str(values[1])] = (state.party[values[0]] as Dictionary).duplicate(true)


func do_word_load_past_trade_mon_name(values: PackedInt32Array) -> void:
	var mon: Dictionary = (state.extra.get("given_away", {}) as Dictionary).get(str(values[0]), {})
	host.names[values[1]] = str(mon.get("nickname", ""))


func cmd_call_egg_hatch(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	var slot: int = field.daycare.hatching()
	if slot < 0:
		return false
	host.set_variable(values[0], slot)
	var egg: Dictionary = (state.party[slot] as Dictionary).duplicate(true)
	field.daycare.hatch(slot)
	return ask({"kind": "screen", "screen": "hatch", "egg": egg, "mon": state.party[slot]})
