class_name Gen5ScriptAlone
extends Gen5ScriptCommands
## What the scripts are told of wireless, Wi-Fi and the servers of the time by a console that nobody answers, and the
## commands that only prepare or put away the memory of another.

const OWN_ENTREE: int = 73 ## Of [Gen5Records]' `intrusion`.
const ANSWERS: Dictionary[StringName, Array] = {
	&"broadcast_game_beacon": [], &"game_comm_try_boot": [], &"game_comm_pause": [], &"game_comm_resume": [], &"set_soft_reset_blocked": [],
	&"rally_get_match_state": [0], &"rally_set_match_in_progress": [], &"rally_clear_match_in_progress": [], &"rally_set_match_state": [],
	&"rally_add_battle_points": [], &"pass_power_beacon": [], &"stadium_load_trainer_table": [], &"stadium_free_trainer_table": [],
	&"elevator_get_mystery_entry_count": [0], &"elevator_register_birthday_entry": [],
	&"game_comm_check_d_si_wifi": [0], &"game_comm_get_status": [0], &"game_comm_disconnect": [0],
	&"wifi_list_has_valid_profile": [0], &"wifi_list_count_friends": [0],
	&"net_connect_wifi_club": [], &"net_connect_gts": [], &"net_connect_wifi_battle": [], &"net_connect_battle_video": [], &"net_connect_gts_negotiation": [],
	&"transfer_get_info": [0], &"transfer_call_multiboot_parent": [],
	&"check_wifi_list_flags": [0], &"wifi_list_operation": [0], &"set_wifi_friend_name_word": [], &"dream_world_items": [0], &"mystery_gifts": [0],
	&"entralink_add_maps": [], &"entralink_add_actors": [], &"entralink_get_model": [0], &"entralink_get_distance": [0], &"entralink_show_mission": [],
	&"memory_link_check_flag": [0], &"memory_link_get_var": [0], &"memory_link_is_player_linked": [0], &"word_memory_link_player_name": [],
	&"memory_link_check_musical": [0], &"memory_link_add_musical_props": [0],
	&"trial_house_work_init": [], &"trial_house_work_delete": [], &"trial_house_set_download_mode": [], &"trial_house_save_data": [],
	&"trial_house_download_examination": [0], &"trial_house_get_examination_type": [0], &"trial_house_set_battle_test_rank": [],
	&"tournament_count_downloads": [0], &"tournament_set_download_slot": [], &"tournament_get_download_slot": [0], &"tournament_show_downloads": [0, 0],
	&"tournament_download": [0], &"tournament_dummy": [], &"tournament_check_entry_parties": [0], &"rt_free_user_heap": [], &"nop_351": [],
}


func more() -> Dictionary:
	var out: Dictionary = {}
	for name: StringName in ANSWERS:
		out[name] = host.answering(ANSWERS[name])
	return out


func cmd_entralink_exit_sync(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## Nobody but the player has an Entree here.
	host.set_variable(values[0], 1)
	return (host.helper(Gen5ScriptTalk) as Gen5ScriptTalk).say(&"system", host.word(&"intrusion", OWN_ENTREE) + "\r")
