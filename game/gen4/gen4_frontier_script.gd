class_name Gen4FrontierScript
extends RefCounted
## The scripts of the Battle Frontier's rooms, `fr_script` (`frontier_script_context.c`, `frscrcmd.c`): sixteen bit
## commands, jumps relative to the end of their own operand, 32 bit entry points at the start. Each command is a method
## `_do_<command>`, here or in the page's [member Gen4FrontierPage.facility].

## Every command with its operands: b a byte, h two, w four, v a number or the content of a variable, d a variable.
const COMMANDS: String = """
noop halt exit_frontier change_scene_within_script:v change_script:vv wait_time:hh set_var_from_value:dh set_var_from_var:dd add_var:dv sub_var:dv go_to:w
go_to_if:bw call:w go_back call_if:bw message_instant:h message_no_skip:h message:h close_message fade_screen:hhhh wait_fade_screen init_global_text_menu:bbbbh
init_local_text_menu:bbbbh add_menu_entry:hh add_menu_entry_with_desc:hhh show_menu init_global_text_list_menu:bbbbh init_local_text_list_menu:bbbbh
add_list_menu_entry:hhh show_list_menu free_list_menu show_yes_no_menu:hb compare_var_to_value:vh compare_var_to_var:dd load_people:w drop_people:v add_people:w
remove_person:v cmd_26:vb dummy27 apply_movement:vw wait_movement load_objects:w drop_objects:v add_objects:w remove_object:v show_object:vb flip_object:v
cmd_30:vv play_object:vv hold_object:v wait_object:v cmd_34 sync_connected_players:v clear_received_temp_data_all_players end_communication get_random:dv
heal_party wait_button wait_button_time:v dummy_3c:d set_system_var:hv get_system_var:hd flash:v get_player_obj_event_gfx:d init_particle_system:vvv
free_particle_system:v create_particle_system_emitter:vv wait_for_particle_system_emitters cmd_45:vvvhhh cmd_46:h play_frontier_brain_encounter_effect:h
increment_record_value:h add_to_record_value:hv increment_trainer_score:h cmd_4b:d cmd_4c:vvvv cmd_4d cmd_4e:vvvvvv cmd_4f show_castle_points_windows
clear_castle_points_windows reprint_castle_points_info cmd_53:v cmd_54 play_sound_effect:v stop_sound_effect:v wait_sound_effect:v play_fanfare:h wait_fanfare
play_bgm:h stop_bgm:h init_battle_factory:vvv battle_factory_load_trainers_for_round:v free_battle_factory open_battle_factory_app_initial
battle_factory_cleanup_battle battle_factory_start_battle open_battle_factory_app_for_trade add_selected_rentals_to_party battle_factory_setup_next_opponent
battle_factory_apply_trade battle_factory_setup_next_opponents_party call_battle_factory_function:bbbd battle_factory_check_won_battle:d
battle_factory_send_comm_message:vvd battle_factory_wait_for_comm_responses:h battle_factory_print_trainer_intro:b init_new_battle_recording save_recording:hvvd
cmd_6e free_battle_recording has_recording:d recordings_open:d save:d save_part:d save_data_extra_init get_misc_save_block_init_flag:d
battle_hall_update_win_record:d show_saving_icon hide_saving_icon buffer_item_name:bv buffer_number:bv buffer_player_name:b buffer_partner_name:b
buffer_move_name:bv buffer_species_name:bvhb buffer_type_name:bv buffer_rival_name:b get_num_battle_points:d give_battle_points:v remote_battle_points:v
call_battle_tower_function:hvd battle_tower_print_trainer_intro:b free_tower_struct battle_tower_start_battle battle_tower_check_won_battle:d
battle_tower_send_retire_message:vvd battle_tower_wait_for_retire_message:hh init_battle_hall:vvvv battle_hall_setup_next_opponent:v free_battle_hall
open_battle_hall_app battle_hall_cleanup_battle battle_hall_start_battle call_battle_hall_function:bbbd battle_hall_check_won_battle:d
battle_hall_send_comm_message:vvd cmd_94:h battle_hall_print_trainer_intro:b dummy96:h init_battle_castle:vvvvvd load_trainers_for_round:v free_battle_castle
open_battle_castle_self_app battle_castle_cleanup_battle battle_castle_start_battle open_battle_castle_opponent_app battle_castle_setup_first_opponent
battle_castle_setup_next_opponent call_battle_castle_function:bbbd battle_castle_check_won_battle:d battle_castle_send_comm_message:vvd
battle_castle_wait_for_comm_responses:h dummy_open_battle_castle_app cmd_a5:h get_current_castle_points:vd spend_castle_points:vv receive_castle_points:vv
battle_castle_print_trainer_intro:b init_wfc_facility_selector free_wfc_facility_selector wfc_facility_selector_send_comm_message:vvvd
wfc_facility_selector_wait_for_comm_responses:h check_if_same_facility_chosen:vd manage_facility_selector_sub_app:vvd get_selected_party_menu_slots:dd
check_if_partner_dropped_out:d call_wfc_facility_selector_function:bbbd init_battle_tower send_tower_trainer_id_list:d wait_for_tower_trainer_id_list_responses
free_battle_tower set_wifi_list_host_friend_current_date init_battle_arcade:vvvvvd battle_arcade_load_trainers_for_round:v free_battle_arcade
battle_arcade_cleanup_battle battle_arcade_start_battle battle_arcade_setup_first_opponent battle_arcade_setup_next_opponent call_battle_arcade_function:bvvd
battle_arcade_check_won_battle:d battle_arcade_send_comm_message:vvd battle_arcade_wait_for_comm_responses:h open_battle_arcade_app
battle_arcade_print_trainer_intro:b apply_arcade_effect set_item_draw_flag:vvv cmd_c7 note_partner:v cmd_c9:v set_menu_right:b set_menu_bottom:b
"""
const LAST_TWO: String = " set_menu_right:b" ## HeartGold and SoulSilver have four about linked consoles before them.
const LINKED: String = " wait_for_answers:h wait_for_partner:v get_link_broken:d clear_link_broken"
const FIRST_VAR: int = 0x8000 ## [constant VARS] of them, which nothing saves.
const VARS: int = 0x40
const ENTRIES: StringName = &"fr_script"
const TABLE_END: int = 0xFD13
const NOTHING: int = 0xFF ## A menu row without a help text.
const RUN_LIMIT: int = 2000 ## Commands in one step; the cartridge has none, and hangs.
enum Compared { LESS, EQUAL, GREATER }
const CONDITIONS: Array[Array] = [[1, 0, 0], [0, 1, 0], [0, 0, 1], [1, 1, 0], [0, 1, 1], [1, 0, 1]]

static var _known: Dictionary[bool, Array] = {} ## The names and the operands, for HeartGold and for Platinum.

var page: Gen4FrontierPage
var running: bool = false
var vars := PackedInt32Array()
var lacking: Dictionary[String, bool] = {} ## Commands nothing answers, met so far.
var _names: PackedStringArray
var _layouts: PackedStringArray
var _bytes := PackedByteArray()
var _at: int = 0
var _calls: Array[int] = []
var _compared: Compared = Compared.EQUAL
var _until := Callable() ## Whether what the script waits for is over.
var _yields: bool = false
var _menu: Array = []
var _choice: Dictionary = {}


func _init(over: Gen4FrontierPage) -> void:
	page = over
	vars.resize(VARS)
	var gold: bool = Gen4Layout.family(over.data.id) == &"heartgold"
	if not _known.has(gold):
		_known[gold] = [PackedStringArray(), PackedStringArray()]
		var words: String = COMMANDS.replace("\n", " ")
		for word: String in (words.replace(LAST_TWO, LINKED + LAST_TWO) if gold else words).split(" ", false):
			_known[gold][0].append(word.get_slice(":", 0))
			_known[gold][1].append(word.get_slice(":", 1) if word.contains(":") else "")
	_names = _known[gold][0]
	_layouts = _known[gold][1]


func start(member: int, entry: int) -> void:
	_bytes = page.files.member(ENTRIES, member)
	_at = entry * 4 + 4 + _bytes.decode_s32(entry * 4)
	_calls.clear()
	_until = Callable()
	running = true


func wait(until: Callable) -> void: ## The script goes on in the step that [param until] answers true.
	_until = until
	_yields = true


func step() -> void:
	_yields = false
	if _until.is_valid():
		if not _until.call():
			return
		_until = Callable()
	for count: int in RUN_LIMIT:
		if not running or _yields:
			return
		_run()
	push_error("Frontier script: no end at 0x%X" % _at)
	running = false


func _run() -> void:
	var code: int = _half()
	if code >= _names.size():
		push_error("Frontier script: command 0x%X at 0x%X" % [code, _at - 2])
		running = false
		return
	var values: Array[int] = []
	for kind: String in _layouts[code]:
		values.append(_operand(kind))
	page.enter_hall(_names[code])
	var method := StringName("_do_" + _names[code])
	if has_method(method):
		call(method, values)
	elif page.facility.has_method(method):
		page.facility.call(method, values)
	else:
		lacking[_names[code]] = true


func _operand(kind: String) -> int:
	match kind:
		"b":
			_at += 1
			return _bytes[_at - 1]
		"w":
			_at += 4
			return _bytes.decode_s32(_at - 4)
		"v":
			return _value()
	return _half()


func _half() -> int:
	_at += 2
	return _bytes.decode_u16(_at - 2)


func _value() -> int:
	var out: int = _half()
	return variable(out) if _named(out) else out


static func _named(number: int) -> bool:
	return number >= FIRST_VAR and number < FIRST_VAR + VARS


func variable(number: int) -> int:
	return vars[number - FIRST_VAR] if _named(number) else number


func put(number: int, value: int) -> void:
	if _named(number):
		vars[number - FIRST_VAR] = value & 0xFFFF


## The rows of a table elsewhere in the script, each read as [param layout] says.
func table(offset: int, layout: String) -> Array[Array]:
	var back: int = _at
	_at += offset
	var out: Array[Array] = []
	while true:
		var first: int = _value()
		if first == TABLE_END:
			break
		var row: Array[int] = [first]
		for kind: String in layout:
			row.append(_operand(kind))
		out.append(row)
	_at = back
	return out


func movements(offset: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var from: int = _at + offset
	while _bytes.decode_u16(from) != TABLE_END:
		out.append(Vector2i(_bytes.decode_u16(from), _bytes.decode_u16(from + 2)))
		from += 4
	return out


func _do_noop(_values: Array[int]) -> void:
	pass


func _do_halt(_values: Array[int]) -> void:
	running = false


func _do_exit_frontier(_values: Array[int]) -> void:
	running = false
	page.leave_rooms()


func _do_change_script(values: Array[int]) -> void:
	page.enter(values[0], values[1])


func _do_change_scene_within_script(values: Array[int]) -> void:
	page.redraw(values[0])


func _do_wait_time(values: Array[int]) -> void:
	put(values[1], values[0])
	wait(func() -> bool:
		put(values[1], variable(values[1]) - 1)
		return variable(values[1]) == 0)


func _do_set_var_from_value(values: Array[int]) -> void:
	put(values[0], variable(values[1]))


func _do_set_var_from_var(values: Array[int]) -> void:
	put(values[0], variable(values[1]))


func _do_add_var(values: Array[int]) -> void:
	put(values[0], variable(values[0]) + values[1])


func _do_sub_var(values: Array[int]) -> void:
	put(values[0], variable(values[0]) - values[1])


func _do_go_to(values: Array[int]) -> void:
	_at += values[0]


func _do_go_to_if(values: Array[int]) -> void:
	if CONDITIONS[values[0]][_compared]:
		_at += values[1]


func _do_call(values: Array[int]) -> void:
	_calls.append(_at)
	_at += values[0]


func _do_call_if(values: Array[int]) -> void:
	if CONDITIONS[values[0]][_compared]:
		_do_call([values[1]])


func _do_go_back(_values: Array[int]) -> void:
	_at = _calls.pop_back()


func _do_compare_var_to_value(values: Array[int]) -> void:
	_compared = (signi(values[0] - values[1]) + 1) as Compared


func _do_compare_var_to_var(values: Array[int]) -> void:
	_do_compare_var_to_value([variable(values[0]), variable(values[1])])


func _do_get_random(values: Array[int]) -> void:
	put(values[0], page.state.random.next() % maxi(values[1], 1))


func _do_set_system_var(values: Array[int]) -> void:
	page.state.set_variable(values[0], values[1])


func _do_get_system_var(values: Array[int]) -> void:
	put(values[1], page.state.variable(values[0]))


func _do_message(values: Array[int]) -> void:
	_say(values[0], {})


func _do_message_no_skip(values: Array[int]) -> void:
	_say(values[0], {"fixed": true})


func _do_message_instant(values: Array[int]) -> void:
	page.say(page.text(values[0]), {"instant": true})


func _say(entry: int, how: Dictionary) -> void:
	page.say(page.text(entry), how)
	wait(func() -> bool: return not page.talk.printing())


func _do_close_message(_values: Array[int]) -> void:
	page.talk.close_box()


func _do_wait_button(_values: Array[int]) -> void:
	wait(func() -> bool: return page.pad.hit(PokeButton.A) or page.pad.hit(PokeButton.B))


func _do_wait_button_time(values: Array[int]) -> void:
	var left: Array[int] = [values[0]]
	wait(func() -> bool:
		left[0] -= 1
		return left[0] <= 0 or page.pad.hit(PokeButton.A) or page.pad.hit(PokeButton.B))


func _do_fade_screen(values: Array[int]) -> void: ## Steps, frames a step, a [Gen4Wipe] kind and a colour.
	page.wipe(values[2] & 1 == 0, values[2], values[0], maxi(values[1], 1), values[3] != 0)


func _do_wait_fade_screen(_values: Array[int]) -> void:
	wait(func() -> bool: return not page.fading())


func _do_show_yes_no_menu(values: Array[int]) -> void:
	page.talk.yes_no(Vector2i(25, 13), 6, values[1])
	_answer(values[0], 1)


func _do_init_global_text_menu(values: Array[int]) -> void:
	_open_menu(values, true, false)


func _do_init_local_text_menu(values: Array[int]) -> void:
	_open_menu(values, false, false)


func _do_init_global_text_list_menu(values: Array[int]) -> void:
	_open_menu(values, true, true)


func _do_init_local_text_list_menu(values: Array[int]) -> void:
	_open_menu(values, false, true)


func _open_menu(values: Array[int], shared: bool, listed: bool) -> void:
	_menu = []
	_choice = {"x": values[0], "y": values[1], "at": values[2], "cancel": values[3] != 0, "list": listed, "helps": [], "to": values[4], "shared": shared}


func _do_set_menu_right(values: Array[int]) -> void:
	_choice["right"] = values[0] != 0


func _do_set_menu_bottom(values: Array[int]) -> void:
	_choice["bottom"] = values[0] != 0


func _do_add_menu_entry(values: Array[int]) -> void:
	_do_add_list_menu_entry([values[0], NOTHING, values[1]])


func _do_add_menu_entry_with_desc(values: Array[int]) -> void:
	_do_add_list_menu_entry(values)


func _do_add_list_menu_entry(values: Array[int]) -> void:
	_menu.append([page.menu_text(values[0]) if _choice["shared"] else page.text(values[0]), values[2]])
	(_choice["helps"] as Array).append("" if values[1] == NOTHING else page.menu_text(values[1]) if _choice["shared"] else page.text(values[1]))


func _do_show_menu(_values: Array[int]) -> void:
	page.talk.choose(_menu, _choice)
	_answer(_choice["to"])


func _do_show_list_menu(values: Array[int]) -> void:
	_do_show_menu(values)


func _do_free_list_menu(_values: Array[int]) -> void:
	page.talk.close_choice()


func _answer(to: int, less: int = 0) -> void: ## With [param less] a yes is 0 and a no 1.
	wait(func() -> bool:
		if page.talk.answer == Gen4List.NOTHING:
			return false
		put(to, page.talk.answer if less == 0 else int(page.talk.answer != 1))
		return true)


func _do_load_people(_values: Array[int]) -> void: ## Their pictures load with them.
	pass


func _do_drop_people(_values: Array[int]) -> void:
	pass


func _do_add_people(values: Array[int]) -> void:
	for row: Array in table(values[0], "vbhhbb"):
		var leads: bool = row[1] == Gen4FrontierRoom.LEADER
		page.room.add_person(row[0], page.own_looks() if leads else row[1], row[2], Vector2i(row[3], row[4]), row[5] != 0, leads)


func _do_remove_person(values: Array[int]) -> void:
	page.room.remove_person(values[0])


func _do_apply_movement(values: Array[int]) -> void:
	if page.room.people.has(values[0]):
		page.room.people[values[0]].order(movements(values[1]))


func _do_wait_movement(_values: Array[int]) -> void:
	wait(func() -> bool: return not page.room.moving())


func _do_load_objects(_values: Array[int]) -> void:
	pass


func _do_drop_objects(_values: Array[int]) -> void:
	pass


func _do_add_objects(values: Array[int]) -> void:
	for row: Array in table(values[0], "vvvbb"):
		page.room.add_object(row[0], row[5], Vector2i(row[1], row[2]), row[3] != 0, row[4] != 0)


func _do_remove_object(values: Array[int]) -> void:
	page.room.remove_object(values[0])


func _do_flip_object(values: Array[int]) -> void:
	if page.room.objects.has(values[0]):
		page.room.objects[values[0]].flip_x = true


func _do_play_object(values: Array[int]) -> void:
	page.room.play_object(values[0], values[1])


func _do_hold_object(values: Array[int]) -> void:
	page.room.hold_object(values[0])


func _do_wait_object(values: Array[int]) -> void:
	wait(func() -> bool: return page.room.object_done(values[0]))


func _do_play_sound_effect(values: Array[int]) -> void:
	page.sound(values[0])


func _do_stop_sound_effect(values: Array[int]) -> void:
	page.sounds.append({"kind": "stop_sound", "id": values[0]})


func _do_wait_sound_effect(_values: Array[int]) -> void:
	wait(func() -> bool: return not page.playing(&"effect"))


func _do_play_fanfare(values: Array[int]) -> void:
	page.sounds.append({"kind": "fanfare", "id": values[0]})


func _do_wait_fanfare(_values: Array[int]) -> void:
	wait(func() -> bool: return not page.playing(&"fanfare"))


func _do_play_bgm(values: Array[int]) -> void:
	page.music(values[0])


func _do_buffer_number(values: Array[int]) -> void:
	page.words[values[0]] = str(values[1])


func _do_buffer_player_name(values: Array[int]) -> void:
	page.words[values[0]] = page.state.player_name


func _do_buffer_rival_name(values: Array[int]) -> void:
	page.words[values[0]] = page.state.rival_name


func _do_buffer_item_name(values: Array[int]) -> void:
	page.words[values[0]] = page.data.gen4_names(&"item_names")[values[1]]


func _do_buffer_move_name(values: Array[int]) -> void:
	page.words[values[0]] = page.data.gen4_names(&"move_names")[values[1]]


func _do_buffer_type_name(values: Array[int]) -> void:
	page.words[values[0]] = page.data.gen4_names(&"type_names")[values[1]]


func _do_buffer_species_name(values: Array[int]) -> void:
	page.words[values[0]] = page.data.gen4_names(&"species_names")[values[1]]


func _do_get_link_broken(values: Array[int]) -> void:
	put(values[0], 0)
