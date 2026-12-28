class_name Gen5ScriptProgress
extends Gen5ScriptCommands
## The commands about the journey itself: badges, the Pokédex, the clock, the menu, records and saving.

const RUNNING_SHOES: int = 0x963
const HALL_OF_FAME: int = 0x960
const VERSIONS: Dictionary[StringName, int] = {
	RomRegistry.WHITE: 20, RomRegistry.BLACK: 21, RomRegistry.WHITE2: 22, RomRegistry.BLACK2: 23,
}
const FIRST_MEDAL_PICTURE: int = 78 ## The pictures flying in on the field, one for each type of medal.
const MENU: String = "menu_items"

enum Dex { SEEN, CAUGHT }


func get_game_get_version(_values: PackedInt32Array) -> int:
	return VERSIONS[field.data.id]


func get_random(values: PackedInt32Array) -> int:
	return field.below(values[1])


func get_clock_get_day_part(_values: PackedInt32Array) -> int:
	return field.day_part()


func get_clock_get_week_day(_values: PackedInt32Array) -> int:
	return today().weekday


func get_clock_get_date(_values: PackedInt32Array) -> Array:
	return [today().month, today().day]


func get_clock_get_time(_values: PackedInt32Array) -> Array:
	return [today().hour, today().minute]


func get_clock_get_season(_values: PackedInt32Array) -> int:
	return field.season()


func get_trainer_card_get_birth_date(_values: PackedInt32Array) -> Array: ## What the console knows of its owner: nothing here.
	return state.extra.get("birthday", [1, 1])


func get_trainer_card_get_sex(_values: PackedInt32Array) -> int:
	return state.gender


func get_trainer_card_get_stars(_values: PackedInt32Array) -> int:
	return Gen5TrainerCard.stars(field.dex, state)


func get_trainer_card_has_badge(values: PackedInt32Array) -> bool:
	return state.badges >> values[1] & 1 != 0


func do_trainer_card_add_badge(values: PackedInt32Array) -> void:
	state.badges |= 1 << values[0]
	var date: Dictionary = today()
	var dates: Dictionary = state.extra.get_or_add("badge_dates", {})
	dates[str(values[0])] = [date.year, date.month, date.day]


func get_trainer_card_get_badge_count(_values: PackedInt32Array) -> int:
	return state.badge_count()


func do_trainer_card_save_gym_victory_party(values: PackedInt32Array) -> void:
	var party: Array = state.party.filter(func(mon: Dictionary) -> bool: return not mon.get("egg", false)).map(func(mon: Dictionary) -> int: return mon.species)
	(state.extra.get_or_add("gym_parties", {}) as Dictionary)[str(values[0])] = party


func get_word_gym_victory_party(values: PackedInt32Array) -> int: ## Who won it, into the first names, and how many.
	var party: Array = (state.extra.get("gym_parties", {}) as Dictionary).get(str(values[0]), [])
	for index: int in party.size():
		host.names[index] = host.word(&"species_names", int(party[index]))
	return party.size()


func do_dex_regist(values: PackedInt32Array) -> void: ## The cartridge does nothing for one caught.
	if values[0] == Dex.SEEN:
		field.dex.see(values[1])


func get_dex_is_regist(values: PackedInt32Array) -> bool:
	return field.dex.has(values[1], values[0] == Dex.CAUGHT)


func get_dex_get_count(values: PackedInt32Array) -> int:
	return field.dex.count(values[0] == Dex.CAUGHT)


func get_dex_is_complete(values: PackedInt32Array) -> bool:
	return Gen5Rating.complete(field.dex, values[1])


func get_dex_get_evaluation(values: PackedInt32Array) -> Array:
	return Gen5Rating.of(field.data.id, field.dex, values[0]).slice(0, 2)


func get_dex_get_evaluation_params(values: PackedInt32Array) -> Array: ## The words, how many, and the jingle for it.
	return Gen5Rating.of(field.data.id, field.dex, values[0])


func _dex() -> Dictionary:
	return state.extra.get_or_add("dex", {})


func do_dex_enable(_values: PackedInt32Array) -> void:
	_dex()["obtained"] = true


func do_dex_give_national(_values: PackedInt32Array) -> void:
	_dex()["habitats"] = true
	_dex()["national"] = true


func get_dex_have_national(_values: PackedInt32Array) -> bool:
	return state.has_national_dex()


func do_dex_enable_habitat_list(_values: PackedInt32Array) -> void:
	_dex()["habitats"] = true


func get_dex_check_habitat_list(values: PackedInt32Array) -> bool:
	return Gen5Habitats.complete(field.dex, values[0], values[1], values[2] != 0)


func do_give_running_shoes(_values: PackedInt32Array) -> void:
	state.set_flag(RUNNING_SHOES)
	field.player.shoes = true


func do_box_unlock_wallpapers(values: PackedInt32Array) -> void:
	var storage: Dictionary = state.extra.get_or_add("storage", {})
	storage["unlocked"] = int(storage.get("unlocked", 0)) | values[0]


func do_start_menu_unlock_item(values: PackedInt32Array) -> void:
	(state.extra.get_or_add(MENU, {}) as Dictionary)[str(values[0])] = 1


func get_start_menu_is_item_unlocked(values: PackedInt32Array) -> bool:
	return (state.extra.get(MENU, {}) as Dictionary).has(str(values[0]))


func get_start_menu_is_item_selected(values: PackedInt32Array) -> bool: ## Looked at since.
	return int((state.extra.get(MENU, {}) as Dictionary).get(str(values[0]), 0)) == 3


func get_hof_check_integrity(_values: PackedInt32Array) -> int: ## 0 before the League was won, 1 without a team kept, 2 with one.
	if not state.flag(HALL_OF_FAME):
		return 0
	return 1 if (state.extra.get("hall_of_fame", []) as Array).is_empty() else 2


func get_get_trainer_view_group_and_mark_seen(_values: PackedInt32Array) -> Array:
	var fresh: bool = not state.extra.get("look_seen", false)
	state.extra["look_seen"] = true
	return [int(fresh), int(state.extra.get("look", 0))]


func get_save_data_check_required(_values: PackedInt32Array) -> bool: ## Before the wireless functions, as the options say.
	return bool(state.options.get("save_before_wireless", true))


func get_save_data_get_status(_values: PackedInt32Array) -> Array: ## A save is there, it is this journey's, and there is much to write.
	return [int(field.saved), 0, 1]


func cmd_save_data_write(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	(host.helper(Gen5ScriptStudio) as Gen5ScriptStudio).keep()
	return ask({"kind": "save"}, [values[0]])


func do_record_add(values: PackedInt32Array) -> void:
	Gen5Counts.add(field.family, state, values[0], values[1])


func get_record_get(values: PackedInt32Array) -> int:
	return Gen5Counts.of(state, values[0])


func do_set_one_shot_dr_obtained(values: PackedInt32Array) -> void:
	(state.extra.get_or_add("one_time", {}) as Dictionary)[str(values[0])] = true


func get_is_one_shot_dr_obtained(values: PackedInt32Array) -> bool:
	return (state.extra.get("one_time", {}) as Dictionary).has(str(values[0]))


func get_is_one_shot_dr_obtained_02_f2(values: PackedInt32Array) -> bool:
	return get_is_one_shot_dr_obtained(values)


func cmd_c_gear_power_on(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	Gen5Gear.new(state).give(values[0] != 0)
	return ask({"kind": "c_gear"})


func get_game_get_difficulty(_values: PackedInt32Array) -> int: ## Easy, normal and hard.
	return int(state.extra.get("difficulty", 1))


func do_medal_discover(values: PackedInt32Array) -> void:
	Gen5Medals.discover(state, values[0])


func do_medal_give(values: PackedInt32Array) -> void:
	Gen5Medals.give(state, values[0])


func get_medal_get_count(values: PackedInt32Array) -> int:
	return Gen5Medals.count(state, values[0], Gen5Medals.hintable(field.files))


func get_medal_is_obtained(values: PackedInt32Array) -> bool:
	return Gen5Medals.status(state, values[1]) == Gen5Medals.Status.OBTAINED


func do_medal_acknowledge(values: PackedInt32Array) -> void: ## Handed over, or only its hint.
	var date: Dictionary = today()
	Gen5Medals.set_status(state, values[0], Gen5Medals.Status.OBTAINED if values[1] != 0 else Gen5Medals.Status.HINTED, [date.year, date.month, date.day])


func do_medal_discover_initial(_values: PackedInt32Array) -> void:
	Gen5Medals.begin(state, field.files, today())


func get_medal_get_field_effect_id(values: PackedInt32Array) -> int:
	return FIRST_MEDAL_PICTURE + field.files.member(&"medal_def", values[0])[Gen5Medals.TYPE]


func get_medal_get_most_complete_category(_values: PackedInt32Array) -> int:
	return Gen5Medals.best_kind(state, field.files)
