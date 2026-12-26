class_name Gen4ScriptAwards
extends Gen4ScriptCommands
## The script commands about what the player has achieved: badges, the Pokédex and its judges, records, Battle Points,
## the villa and Amity Square's presents.

const BADGES: int = 16
const NATIONAL: int = 1
const RATING_SONGS: Array[StringName] = [&"SEQ_ME_HYOUKA1", &"SEQ_ME_HYOUKA6"]
const LETTERS: int = 26
const ETERNA: int = Gen4FieldFlags.FLY_POINTS + 10
## By family: the last count of each verdict but the best, and the message of the first. Between two of
## the national ones the player's gender chooses, which takes one more message.
const REGIONAL_RATINGS: Dictionary[StringName, Array] = {
	&"diamond": [6, 14, 24, 39, 59, 89, 114, 134, 144, 149],
	&"platinum": [6, 15, 30, 45, 60, 80, 100, 120, 140, 160, 180, 200, 209],
	&"heartgold": [28, 9, 19, 34, 49, 64, 79, 94, 109, 124, 139, 154, 169, 184, 199, 214, 229, 244, 253],
}
const NATIONAL_RATINGS: Dictionary[StringName, Array] = {
	&"diamond": [19, 39, 59, 89, 119, 149, 189, 229, 269, 309, 349, 379, 409, 429, 449, 459, 469, 475, 481],
	&"platinum": [22, 39, 59, 89, 119, 149, 189, 229, 269, 309, 349, 379, 409, 429, 449, 459, 469, 475, 481],
	&"heartgold": [46, 100, 150, 200, 250, 300, 350, 400, 435, 465, 475, 483],
}
const GENDERED: int = 429
const REGIONAL_DONE: int = 4
const JOHTO_DONE: Array[int] = [22, 24]
const FINDS: Array[int] = [15, 30, 45, 60, 70, 80, 88, 93, 98]
const FINDERS: Dictionary[StringName, Array] = { ## Whose finds each list holds; the first is everybody else's.
	&"platinum": [[390, 391, 392], [393, 394, 395], [387, 388, 389], [54, 427, 425], [25, 35, 417, 440], [39, 255, 300, 285]],
	&"diamond": [[35, 300], [255, 425], [54, 417], [39, 285], [25], [427, 440]],
}
const BERRY_GIFTS: int = 9
## What the villa's catalogue asks of the player before it sells something: record, least count, by its number.
const FURNITURE: Dictionary[int, Array] = {13: [[29, 1], [60, 1], [61, 1], [62, 1], [63, 1]], 15: [[73, 10]], 16: [[57, 50]], 17: [[4, 50]], 18: [[11, 30]], 20: [[0, 300000]]}
const SILVER_BUST: int = 14
const PRINTS: Array[int] = [0x404F, 0x4054] ## `VAR_BATTLE_*_PRINT_STATE`, five of them.
const SILVER: int = 2


# --- Badges and records ----------------------------------------------------------------------------------------

func cmd_check_badge_acquired(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], state.badges >> values[0] & 1)
	return false


func cmd_give_badge(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if values[0] < BADGES: # A mod may leave a leader without one.
		state.badges |= 1 << values[0]
	return false


func cmd_count_badges_acquired(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.badge_count())
	return false


func cmd_increment_game_record(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	Gen4FieldRecords.add(state, values[0])
	return false


func cmd_add_to_game_record(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	Gen4FieldRecords.add(state, values[0], values[1])
	return false


func cmd_add_to_game_record_big_value(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_add_to_game_record(context, values)


func cmd_increment_trainer_score(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	Gen4FieldRecords.score(state, field.family, values[0])
	return false


func cmd_increment_trainer_score2(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_increment_trainer_score(context, values)


func cmd_get_trainer_card_level(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `TrainerCase_CalculateTrainerCardLevel`
	var stars: int = int(state.extra.has("completed")) + int(Gen4FieldRecords.national_done(field.files, state, field.family))
	set_result(values[0], stars + mini(int(state.extra.get("card_feats", 0)), 3))
	return false


func _earn_points(amount: int) -> void:
	state.extra["battle_points"] = clampi(int(state.extra.get("battle_points", 0)) + amount, 0, 9999)
	var records: Dictionary[StringName, int] = Gen4FieldRecords.POINTS_WON if amount > 0 else Gen4FieldRecords.POINTS_SPENT
	if records.has(field.family):
		Gen4FieldRecords.add(state, records[field.family], absi(amount))


func cmd_give_battle_points(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	_earn_points(values[0])
	return false


func cmd_remove_battle_points(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	_earn_points(-values[0])
	return false


func cmd_check_battle_points(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], int(state.extra.get("battle_points", 0)) >= values[0])
	return false


func cmd_get_exchange_service_corner_item_and_cost(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Two lists of Diamond's, each item with its price.
	var table: PackedByteArray = field.files.member(&"table/mart_battle_points")
	var at: int = (values[0] * 26 + values[1]) * 4
	set_result(values[2], table.decode_u16(at) if at + 3 < table.size() else 0)
	set_result(values[3], table.decode_u16(at + 2) if at + 3 < table.size() else 0)
	return false


# --- The Pokédex -----------------------------------------------------------------------------------------------

func cmd_give_pokedex(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.dex()["obtained"] = true
	return false


func cmd_check_pokedex_acquired(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.dex().obtained)
	return false


func cmd_get_set_national_dex_enabled(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if values[0] == NATIONAL:
		field.dex()["national"] = true
		set_result(values[1], 0)
	else:
		set_result(values[1], field.national_dex())
	return false


func cmd_turn_on_pokedex_language_detection(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.dex()["languages"] = true
	return false


func cmd_turn_on_pokedex_form_detection(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.dex()["forms"] = true
	return false


func _count(found: Dictionary, regional: bool, without: Array = []) -> int:
	return Gen4FieldRecords.count(field.files, found, regional, without)


func cmd_get_local_dex_seen_count(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _count(state.dex_seen, true))
	return false


func cmd_get_local_dex_caught_count_unused(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _count(state.dex_caught, true))
	return false


func cmd_get_national_dex_seen_count(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _count(state.dex_seen, false))
	return false


func cmd_get_national_dex_caught_count(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _count(state.dex_caught, false))
	return false


func cmd_check_local_dex_completed(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], Gen4FieldRecords.regional_done(field.files, state, field.family))
	return false


func cmd_check_national_dex_completed(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], Gen4FieldRecords.national_done(field.files, state, field.family))
	return false


func cmd_check_has_seen_species(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], state.dex_seen.has(values[0]))
	return false


func cmd_set_species_seen(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.see(values[0])
	return false


func cmd_get_random_seen_species(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var seen: Array = state.dex_seen.keys().filter(func(species: int) -> bool: return Gen4FieldRecords.nearby(field.files, species))
	seen.sort()
	set_result(values[0], seen[state.random.next() % seen.size()] if not seen.is_empty() else 25)
	return false


func cmd_get_unown_forms_seen_count(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.dex().get("letters", []).size())
	return false


func cmd_check_seen_all_letter_unown(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], range(LETTERS).all(field.knows_letter))
	return false


func _verdict(national: bool) -> int: ## The message, or -1 when the best is due.
	var table: Array = (NATIONAL_RATINGS if national else REGIONAL_RATINGS)[field.family]
	var without: Array = (Gen4FieldRecords.RARE if national else Gen4FieldRecords.RARE_NEARBY)[field.family]
	var found: Dictionary = state.dex_caught if national or field.is_heartgold() else state.dex_seen
	var many: int = _count(found, not national, without)
	var message: int = int(table[0])
	for index: int in range(1, table.size()):
		var gendered: bool = table[index] == GENDERED and national
		if many <= int(table[index]):
			return message + (state.gender if gendered else 0)
		message += 2 if gendered else 1
	return -1


func cmd_load_pokedex_rating(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `Pokedex_GetRatingMessageID_Local`, `..._National`
	var message: int = _verdict(values[0] != 0)
	if message < 0 and values[0] == 0:
		message = REGIONAL_DONE + int(not state.flag(ETERNA))
	elif message < 0:
		message = (38 if field.family == &"diamond" else 41) + state.gender
	set_result(values[1], message)
	return false


func cmd_get_dex_eval_result(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `GetOakJohtoDexRating`, with the fanfare to play.
	var message: int = _verdict(values[0] != 0)
	set_result(values[1], message if message >= 0 else JOHTO_DONE[mini(values[0], 1)] + state.gender)
	set_result(values[2], field.music.number_of(RATING_SONGS[int(message < 0)]))
	return false


# --- Amity Square, and the villa -------------------------------------------------------------------------------

func cmd_calc_amity_square_found_accessory(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var roll: int = state.random.next() % 100
	var place: int = FINDS.filter(func(most: int) -> bool: return roll >= most).size()
	var list: int = maxi(FINDERS[field.family].find_custom(func(species: Array) -> bool: return values[1] in species), 0)
	set_result(values[0], field.files.member(&"table/amity_finds").decode_u16((list * (FINDS.size() + 1) + place) * 2))
	return false


func cmd_clear_amity_square_step_count(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	state.set_variable(Gen4FieldFlags.VAR_AMITY_STEPS, 0)
	return false


func cmd_get_amity_square_step_count(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.variable(Gen4FieldFlags.VAR_AMITY_STEPS))
	return false


func cmd_calc_amity_square_berry_and_accessory_man_option_id(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.random.next() % (field.files.member(&"table/amity_gifts").size() / 2))
	return false


func cmd_check_amity_square_man_gift_is_accessory(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], values[0] >= BERRY_GIFTS)
	return false


func cmd_get_amity_square_berry_or_accessory_id_from_man(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], field.files.member(&"table/amity_gifts").decode_u16(values[0] * 2))
	return false


func cmd_check_met_furniture_requirements(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var met: bool = FURNITURE.get(values[0], []).all(func(wanted: Array) -> bool: return Gen4FieldRecords.value(state, wanted[0]) >= wanted[1])
	if values[0] == SILVER_BUST:
		met = range(PRINTS[0], PRINTS[1]).any(func(print_state: int) -> bool: return state.variable(print_state) >= SILVER)
	set_result(values[1], met)
	return false
