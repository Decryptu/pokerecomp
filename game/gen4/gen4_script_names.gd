class_name Gen4ScriptNames
extends Gen4ScriptCommands
## The script commands that put a name or a number into the texts to come (`scrcmd_strings.c`, `string_template.c`).

const BANKS: Dictionary[StringName, Dictionary] = { ## The texts [constant Gen4Records.BANKS] does not have.
	&"classes": {&"diamond": 561, &"platinum": 620, &"heartgold": 731}, ## With their articles.
	&"counterpart": {&"diamond": 497, &"platinum": 553, &"heartgold": 445},
	&"berries": {&"diamond": 373, &"platinum": 424, &"heartgold": 251}, ## Without the word "Berry".
	&"poketch": {&"diamond": 406, &"platinum": 457},
	&"accessories": {&"diamond": 338, &"platinum": 386, &"heartgold": 216},
	&"accessories_with_articles": {&"diamond": 339, &"platinum": 387, &"heartgold": 217},
	&"backdrops": {&"diamond": 340, &"platinum": 388, &"heartgold": 218},
	&"seals": {&"diamond": 10, &"platinum": 12, &"heartgold": 15},
	&"seals_plural": {&"diamond": 11, &"platinum": 13, &"heartgold": 16},
	&"goods": {&"diamond": 567, &"platinum": 626},
	&"goods_with_articles": {&"diamond": 568, &"platinum": 627},
	&"underground_items": {&"diamond": 569, &"platinum": 628},
	&"traps": {&"diamond": 571, &"platinum": 630},
	&"tough_words": {&"diamond": 393, &"platinum": 444, &"heartgold": 290},
	&"pockets": {&"diamond": 349, &"platinum": 396, &"heartgold": 226}, ## With their pictures.
}
const WORD_BANKS: Dictionary[StringName, Array] = { ## Whose lines, one after the other, are the words to choose from (`easy_chat_words.c`).
	&"diamond": [362, 588, 565, 552, 388, 389, 390, 391, 392, 393, 394], &"platinum": [412, 648, 624, 611, 439, 440, 441, 442, 443, 444, 445],
	&"heartgold": [237, 750, 735, 720, 285, 286, 287, 288, 289, 290, 291],
}
const NO_WORD: int = 0xFFFF
const FLOORS: Dictionary[StringName, Array] = {&"diamond": [121, 115], &"platinum": [121, 115], &"heartgold": [122, 115]} ## The menu entries of the basement, and the one before the first floor.
const FIRST_BERRY: int = 149
const ZEROES: int = 2 ## `PADDING_MODE_ZEROES`
const SPACES: int = 1
const LOOKS: Array[Array] = [[3, 5, 11, 31, 50, 51, 62, 70], [6, 7, 13, 14, 35, 37, 42, 63]] ## `sTrainerAppearances`: the Union Room's pictures, boys' and girls'.
const LOOK_ORDER: Array[Array] = [[0, 1, 2, 3], [1, 6, 7, 0], [2, 3, 4, 5], [3, 0, 5, 6], [4, 1, 2, 7], [5, 2, 7, 0], [6, 3, 4, 1], [7, 4, 5, 6]]
const LOOK_CLASSES: Dictionary[int, int] = { ## `TRAINER_CLASS_*` of each.
	3: 0x3C, 5: 6, 11: 0x18, 31: 0x39, 50: 0x30, 51: 0xE, 62: 0x20, 70: 0x31, 6: 3, 7: 0xA, 13: 0x24, 14: 0x19, 35: 0x55, 37: 0x23, 42: 0x12, 63: 0x21,
}


func write(slot: int, text: String) -> bool:
	host.names[slot] = text
	return false


func of(names: StringName, index: int) -> String: ## A name of one of the banks, "" outside of it.
	if names.begins_with("item_names") and index > 0:
		return Gen4Records.item_text(field.data, index, names)
	if BANKS.has(names):
		return field.line(BANKS[names].get(field.family, -1), index)
	var rows: PackedStringArray = field.data.gen4_names(names)
	return rows[index] if index >= 0 and index < rows.size() else ""


func word(number: int) -> String: ## `EasyChatWord_ToString`
	if number == NO_WORD:
		return ""
	for bank: int in WORD_BANKS[field.family]:
		var lines: PackedStringArray = field.data.gen4_text(bank)
		if number < lines.size():
			return lines[number]
		number -= lines.size()
	return ""


func cmd_buffer_custom_message_word(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], word(values[1]))


func mon_in(slot: int) -> Dictionary:
	return state.party[slot] if slot >= 0 and slot < state.party.size() else {}


func species_name(species: int) -> String:
	return of(&"species_names", species)


func cmd_buffer_player_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], state.player_name)


func cmd_buffer_rival_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], state.rival_name)


func cmd_buffer_counterpart_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"counterpart", 1 if state.gender == 0 else 0))


func cmd_buffer_party_mon_species(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], species_name(int(mon_in(values[1]).get("species", 0))))


func cmd_buffer_party_mon_nickname(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], String(mon_in(values[1]).get("nickname", "")))


func cmd_buffer_party_mon_nickname_return_species(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var mon: Dictionary = mon_in(values[1])
	set_result(values[2], int(mon.get("species", 0)))
	return write(0, String(mon.get("nickname", "")))


func cmd_buffer_mon_nickname_from_pc(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var box: int = values[1] / Gen4State.BOX_SLOTS
	var slot: int = values[1] % Gen4State.BOX_SLOTS
	if box < state.boxes.size() and slot < state.boxes[box].size():
		write(values[0], String(state.boxes[box][slot].get("nickname", "")))
	return false


func cmd_buffer_item_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"item_names", values[1]))


func cmd_buffer_item_name_with_article(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"item_names_with_articles", values[1]))


func cmd_buffer_item_name_plural(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"item_names_plural", values[1]))


func cmd_buffer_pocket_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"pockets", values[1]))


func cmd_buffer_tmhm_move_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"move_names", Gen4BagRules.machine_move(field.data, values[1])))


func cmd_buffer_move_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"move_names", values[1]))


func cmd_buffer_party_move_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var moves: Array = mon_in(values[1]).get("moves", [])
	return write(values[0], of(&"move_names", int(moves[values[2]]) if values[2] < moves.size() else 0))


func cmd_buffer_number(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], str(values[1]))


func cmd_buffer_var_padding_digits(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], padded(values[1], values[2], values[3]))


func cmd_buffer_value_padding_digits(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_buffer_var_padding_digits(context, values)


static func padded(number: int, padding: int, digits: int) -> String: ## `StringTemplate_SetNumber`
	if padding == ZEROES:
		return str(number).lpad(digits, "0")
	return str(number).lpad(digits, " ") if padding == SPACES else str(number)


func cmd_buffer_poketch_app_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"poketch", values[1]))


func cmd_buffer_trainer_class_from_appearance(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"classes", LOOK_CLASSES.get(int(state.extra.get("appearance", 0)), LOOK_CLASSES[look(0)])))


func look(variant: int) -> int: ## `Appearance_CalculateFromTrainerInfo`
	return LOOKS[mini(state.gender, 1)][LOOK_ORDER[(state.trainer_id & 0xFFFFFFFF) % 8][variant]]


func cmd_load_trainer_appearances(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	for variant: int in 4:
		write(variant, of(&"trainer_classes", LOOK_CLASSES[look(variant)]))
	return false


func cmd_get_trainer_info_trainer_class(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], LOOK_CLASSES[look(values[0])])
	return false


func cmd_calculate_trainer_info_appearance(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], look(values[0]))
	return false


func cmd_set_trainer_info_appearance(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	state.extra["appearance"] = values[0]
	return false


func cmd_buffer_trainer_class_name_with_article(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"classes", values[1]))


func cmd_buffer_trainer_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"trainer_names", values[1]))


func cmd_buffer_species_name_from_var(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], species_name(values[1]))


func cmd_buffer_species_name_with_article(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"species_names_with_articles", values[1]))


func cmd_buffer_player_starter_species_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], species_name(state.variable(Gen4FieldFlags.VAR_STARTER)))


func cmd_buffer_rival_starter_species_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], species_name(Gen4ScriptParty.starter_against(state.variable(Gen4FieldFlags.VAR_STARTER))))


func cmd_buffer_player_counterpart_starter_species_name_with_article(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"species_names_with_articles", Gen4ScriptParty.starter_beside(state.variable(Gen4FieldFlags.VAR_STARTER))))


func cmd_buffer_underground_goods_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"goods", values[1]))


func cmd_buffer_underground_goods_name_with_article(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"goods_with_articles", values[1]))


func cmd_buffer_underground_trap_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"traps", values[1]))


func cmd_buffer_underground_item_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"underground_items", values[1]))


func cmd_buffer_map_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"locations", int(field.header_of(values[1]).get("label", 0))))


func cmd_buffer_berry_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"berries", values[1] - FIRST_BERRY))


func cmd_buffer_nature_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"nature_names", values[1]))


func cmd_buffer_type_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"type_names", values[1]))


func cmd_buffer_accessory_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"accessories", values[1]))


func cmd_buffer_accessory_name_with_article(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"accessories_with_articles", values[1]))


func cmd_buffer_contest_backdrop_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	write(values[0], of(&"backdrops", values[1]))
	return true


func cmd_buffer_ball_seal_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"seals", values[1] - 1))


func cmd_buffer_ball_seal_name_plural(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"seals_plural", values[1] - 1))


func cmd_buffer_ribbon_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], of(&"ribbon_names", field.files.member(&"table/ribbons").decode_u16(values[1] * 12 + 8)))


func cmd_buffer_floor_number(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var rows: Array = FLOORS[field.family]
	return write(values[0], field.line(Gen4ScriptTalk.MENU_TEXTS[field.family], rows[1] + values[1] if values[1] > 0 else rows[0]))


func cmd_buffer_tablet_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return write(values[0], String(state.extra.get("tablet", "")))


func cmd_capitalize_first_letter(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var text: String = host.names.get(values[0], "")
	return write(values[0], text.left(1).to_upper() + text.substr(1))
