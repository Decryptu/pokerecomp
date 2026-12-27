class_name Gen5ScriptWords
extends Gen5ScriptCommands
## The commands that put a name or a number into a slot of the text to come.

const CATCH_ALL: int = 9 ## Digits of the counts of the wireless functions.

enum Align { PLAIN, SPACES, ZEROS }


func _name(slot: int, bank: StringName, index: int) -> void:
	host.names[slot] = host.word(bank, index)


func do_word_player_name(values: PackedInt32Array) -> void:
	host.names[values[0]] = state.player_name


func do_word_load_rival_name(values: PackedInt32Array) -> void: ## Hugh, or as the player called them.
	host.names[values[0]] = state.rival_name


func do_word_item_name(values: PackedInt32Array) -> void:
	_name(values[0], &"item_names", values[1])


func do_word_item_name_with_article(values: PackedInt32Array) -> void:
	_name(values[0], &"item_names_with_articles", values[1])


func do_word_item_name_ex(values: PackedInt32Array) -> void:
	_name(values[0], &"item_names_plural" if values[2] > 1 else &"item_names_with_articles" if values[3] != 0 else &"item_names", values[1])


func do_word_item_pocket_name(values: PackedInt32Array) -> void: ## Black and White say the pocket, the sequels the item.
	var first: bool = Gen5Layout.family(field.data.id) == Gen5Layout.FIRST
	_name(values[0], &"pocket_names", values[1] if first else Gen4Bag.pocket_of(field.data, values[1]))


func do_word_tm_move_name(values: PackedInt32Array) -> void:
	_name(values[0], &"move_names", Gen5Machines.move_of(field.data, values[1]))


func do_word_move_name(values: PackedInt32Array) -> void:
	_name(values[0], &"move_names", values[1])


func do_word_mon_type_name(values: PackedInt32Array) -> void:
	_name(values[0], &"type_names", values[1])


func do_word_mon_species(values: PackedInt32Array) -> void:
	_name(values[0], &"species_names", values[1])


func do_word_mon_species_with_article(values: PackedInt32Array) -> void:
	_name(values[0], &"species_names_with_articles", values[1])


func do_word_load_ability(values: PackedInt32Array) -> void:
	_name(values[0], &"ability_names", values[1])


func do_word_load_nature(values: PackedInt32Array) -> void:
	_name(values[0], &"nature_names", values[1])


func do_word_place_name(values: PackedInt32Array) -> void: ## Of a zone.
	_name(values[0], &"locations", field.header_of(values[1]).label)


func do_word_country(values: PackedInt32Array) -> void:
	_name(values[0], &"countries", values[1])


func do_word_hobby_name(values: PackedInt32Array) -> void:
	_name(values[0], &"hobbies", values[1])


func do_word_survey_answer(values: PackedInt32Array) -> void:
	_name(values[0], &"survey_answers", values[1])


func do_word_pass_power_name(values: PackedInt32Array) -> void:
	_name(values[0], &"pass_powers", values[1])


func do_word_trainer_class_name(values: PackedInt32Array) -> void:
	_name(values[0], &"trainer_classes", values[1])


func do_word_trainer_class_name_with_article(values: PackedInt32Array) -> void:
	_name(values[0], &"trainer_classes_with_articles", values[1])


func do_word_medal_name(values: PackedInt32Array) -> void:
	_name(values[0], &"medal_names", values[1])


func do_word_medal_rank(values: PackedInt32Array) -> void:
	_name(values[0], &"medal_ranks", values[1])


func do_word_party_mon_species(values: PackedInt32Array) -> void:
	species_of(values[0], state.party[values[1]] if values[1] < state.party.size() else {})


func do_word_party_mon_name(values: PackedInt32Array) -> void:
	nickname_of(values[0], state.party[values[1]] if values[1] < state.party.size() else {})


func do_word_daycare_mon_species(values: PackedInt32Array) -> void:
	species_of(values[0], field.daycare.mon(values[1]))


func do_word_daycare_mon_name(values: PackedInt32Array) -> void:
	nickname_of(values[0], field.daycare.mon(values[1]))


func species_of(slot: int, mon: Dictionary) -> void:
	if not mon.is_empty():
		_name(slot, &"species_names", mon.species)


func nickname_of(slot: int, mon: Dictionary) -> void:
	if not mon.is_empty():
		host.names[slot] = str(mon.nickname)


func do_word_number(values: PackedInt32Array) -> void:
	host.names[values[0]] = str(values[1]).right(values[2]) if values[2] > 0 else str(values[1])


func do_word_trend_name(values: PackedInt32Array) -> void:
	host.names[values[0]] = Gen5Words.word(field.data, values[1])


func do_word_passerby_count(values: PackedInt32Array) -> void:
	host.names[values[0]] = str(int(state.extra.get("passersby", 0)))


func do_word_thanked_count(values: PackedInt32Array) -> void:
	host.names[values[0]] = str(int(state.extra.get("thanked", 0)))
