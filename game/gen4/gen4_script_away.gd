class_name Gen4ScriptAway
extends Gen4ScriptCommands
## The script commands for other consoles, the Battle Frontier and the contests: they do nothing but answer, so
## that whoever offers them says that nobody was found, that nothing is recorded, or that the talk is over.
## Those that only play a scene hand it to the page.

const CANCELLED: int = 1 ## `COMM_CLUB_RET_CANCEL`
const NOBODY: int = 0xFF
const LAST: int = 3 ## A contest's place.
## By command, what its result variables are set to in turn; with too few, the last goes on.
const ANSWERS: Dictionary[String, Array] = {
	"open_union_room_trainer_case": [], "start_wireless_trade": [], "try_start_gts_app": [0], "cmd_0b3": [0], "start_link_battle": [], "start_contest_comm_sync": [],
	"wait_for_comm_sync_state": [], "cmd_135": [], "clear_received_temp_data_all_players": [], "get_union_room_teala_message": [0], "cmd_139": [], "cmd_13a": [], "cmd_13b": [],
	"do_union_room_greeting": [], "init_comm_field_cmd": [], "cmd_13e": [], "get_union_room_message": [0], "cmd_140": [0], "cmd_141": [], "cmd_142": [], "cmd_143": [],
	"cmd_144": [], "cmd_145": [], "cmd_146": [0], "end_communication": [], "field_comm_enter_battle_room": [], "set_comm_player_dir": [], "cmd_153": [],
	"warp_to_colosseum": [], "leave_colosseum": [], "open_geonet": [], "get_cur_net_id": [0], "do_group_connection_action": [0], "open_battle_regulation_menu": [0],
	"mystery_gift_give": [0], "check_has_wifi_list_valid_login": [0], "get_wifi_list_valid_friends_count": [0], "check_is_mystery_gift_phrase": [0], "get_trainer_case_player_message": [0],
	"set_sub_scene63": [], "cmd_0a2": [], "cmd_0a3": [], "cmd_0ac": [], "cmd_0af": [], "cmd_27c": [], "cmd_2b0": [], "destroy_network_icon": [], "cmd_2b8": [], "cmd_2ba": [0], "cmd_2bb": [], "is_comm_game_code_platinum": [0], "cmd_2f6": [0], "cmd_2f7": [0], "cmd_2fb": [],
	"check_no_wifi_plaza_cooldown": [1], "log_link_info_in_wifi_history": [], "check_heap_memory": [], "open_frontier_wifi": [], "check_has_link_ruleset": [0],
	"new_contest": [], "end_contest": [], "buffer_contestant_trainer_name": [], "buffer_contestant_mon_name": [], "buffer_contest_registration_entry_number": [],
	"wait_for_link_contest_setup": [], "run_contest_application": [], "buffer_contest_rank": [], "buffer_contest_type": [], "buffer_winning_contestant_trainer_name": [],
	"buffer_winning_contestant_mon_name": [], "get_player_contest_placement": [LAST], "get_winning_contestant_entry_num": [0], "get_contest_registration_entry_num": [0],
	"get_contestant_obj_event_gfx": [0], "get_contestant_mon_contest_fame": [0], "get_contest_mode": [0], "check_player_mon_has_ribbon": [0], "set_ribbon_name": [],
	"get_first_time_victory_accessory": [0], "get_contest_info": [0], "start_contest_camera_flash_task": [], "wait_for_contest_camera_flash_task": [], "stop_h_blank": [],
	"start_h_blank": [], "get_should_skip_award_ceremony": [1], "show_link_contest_records": [], "lock_auto_scroll_for_link_contests": [], "lock_text_speed": [],
	"open_battle_tower_records_app": [], "set_battle_tower_null": [], "init_battle_tower": [], "free_battle_tower": [], "call_battle_tower_function": [0],
	"get_battle_tower_partner_species_and_move": [0], "cmd_1df": [0], "cmd_1e0": [0], "battle_tower_send_comm_message": [0], "cmd_1e2": [], "get_battle_tower_match_indices": [0],
	"battle_tower_check_has_match_list_data": [0], "print_battle_tower_intro_message": [], "message_seen_banlist_species": [], "launch_battle_frontier_scene": [],
	"delete_active_battle_factory_streak": [], "open_frontier_records_app": [], "call_battle_hall_lobby_function": [0], "check_battle_hall_partner_uses_different_species": [0],
	"get_battle_hall_selected_slots": [NOBODY], "delete_active_battle_hall_streak": [], "call_battle_castle_lobby_function": [0], "check_battle_castle_partner_uses_different_species": [0],
	"get_battle_castle_selected_slots": [NOBODY], "delete_active_battle_castle_streak": [], "call_battle_arcade_lobby_function": [0],
	"check_battle_arcade_partner_uses_different_species": [0], "get_battle_arcade_selected_slots": [NOBODY], "delete_active_battle_arcade_streak": [], "save_extra_data": [],
	"check_is_misc_save_init": [1], "show_battle_hall_record_mon_selection_menu": [], "get_battle_hall_record_keeper_stats": [0], "get_num_species_with_battle_hall_records": [0],
	"get_battle_hall_total_singles_record": [0], "check_if_battle_hall_streak_is50": [0], "battle_tower_set_up_multi_battle": [],
	"save_tv_segment_hidden_item": [], "save_tv_segment_pokemon_storage_bulletin": [], "save_tv_segment_home_and_manor_no_furniture": [], "save_tv_segment_home_and_manor": [],
	"call_tv_broadcast": [0], "call_tv_interview": [], "check_tv_interview_eligible": [0],
	"underground_npc_message": [], "close_underground_npc_message": [], "get_captured_flag_count": [0], "get_underground_items_given_away": [0], "get_underground_fossils_unearthed": [0],
	"get_underground_traps_set": [0], "get_underground_talk_counter": [0], "try_set_unused_collected_orb_flag": [], "get_wallpaper_from_custom_message_words": [NOBODY],
	"unused_14f": [], "unused_19e": [], "unused_1f9": [], "unused_316": [], "unused_03f": [], "unused_06e": [], "unused_2c3": [], "unused_122": [], "loto_id_set": [], "hg_1cb": [], "hg_255": [], "hg_256": [], "hg_257": [], "hg_2d8": [], "hg_2db": [], "hg_2dd": [0], "hg_2de": [], "hg_32f": [],
	"hg_33d": [0], "hg_33e": [0], "hg_33f": [0], "hg_340": [0], "hg_341": [0], "process_soundplate": [], "set_bgm_fixed": [],
	"reset_party_mon_move_slot_unused": [], "casino_game": [], "hg_1e6": [], "hg_1eb": [], "hg_100": [],
	"hg_0e6": [], "hg_0e8": [], "hg_0e9": [], "hg_0ea": [], "hg_0eb": [], "hg_0a0": [], "hg_2a9": [0], "hg_2c4": [], "hg_2c5": [], "hg_2c6": [], "hg_31f": [], "hg_320": [], "hg_323": [0],
	"hg_325": [], "hg_326": [], "hg_336": [], "buffer_ruleset_name": [], "set_trainer_house_sprite": [0], "hg_328": [], "show_trainer_house_intro_message": [],
	"pokeathlon": [0], "open_pokeathlon_records": [], "hg_2d4": [0], "hg_2d5": [], "hg_2e7": [], "create_pokeathlon_friendship_room_statues": [], "buffer_pokeathlon_course_name": [],
	"check_pokeathlon_prizes_sold_out": [1], "cameron_photo": [], "count_saved_photos": [0], "open_photo_album": [], "photo_album_is_full": [0],
	"open_safari_customizer": [], "hg_2cd": [0], "buffer_safari_object_name": [], "hg_2cf": [0], "hg_2d0": [], "hg_2d1": [0], "hg_2d2": [], "hg_2d3": [], "check_safari_linked": [0],
	"buffer_safari_leader_name": [], "update_safari_zone_igt": [], "bug_contest_action": [], "buffer_bug_contest_winner": [], "judge_bug_contest": [LAST, 0], "buffer_bug_contest_mon_nick": [0],
	"bug_contest_get_time_left": [], "is_bug_contestant_registered": [0], "get_kurt_offer": [0], "follower_poke_is_event_trigger": [0], "check_kyogre_groudon_in_party": [0],
	"buffer_union_room_avatar_choices": [], "union_room_avatar_idx_to_trainer_class": [0], "buffer_trainer_class_name_from_appearance": [], "get_party_mon_gender_unused": [0],
	"primo_password_check1": [NOBODY], "primo_password_check2": [NOBODY], "get_battle_frontier_reporter_position": [47, 21, 0, 14],
}

const SCENES: Array[String] = [
	"alph_puzzle", "open_alph_hidden_room", "legend_cutscene_clear_bell_anim_begin", "legend_cutscene_clear_bell_anim_end", "legend_cutscene_clear_bell_rise_from_bag",
	"legend_cutscene_clear_bell_shimmer", "legend_cutscene_lugia_eye_glimmer_effect", "legend_cutscene_move_camera_to", "legend_cutscene_pan_camera_to",
	"legend_cutscene_wait_camera_pan", "legend_cutscene_bird_final_approach", "legend_cutscene_waves_or_leaves_effect_begin", "legend_cutscene_waves_or_leaves_effect_end",
	"legend_cutscene_lugia_arrives_effect_begin", "legend_cutscene_lugia_arrives_effect_end", "legend_cutscene_lugia_arrives_effect_camera_pan", "cinematic",
	"show_legendary_wing", "start_celebi_time_travel", "unown_circle", "start_sinjoh_egg_cutscene", "mystri_stage_gymmick_init", "sinjoh_freeze_all_models", "sinjoh_set_chosen_legend",
	"start_distortion_world_giratina_shadow_event", "finish_distortion_world_giratina_shadow_event",
]


func show_scene(context: Gen4ScriptContext, values: PackedInt32Array, what: String) -> bool:
	return ask(context, {"kind": "cinematic", "what": what, "part": values[0] if not values.is_empty() else 0})


func answer(_context: Gen4ScriptContext, values: PackedInt32Array, results: PackedInt32Array, told: Array) -> bool:
	for index: int in results.size():
		if results[index] < values.size() and not told.is_empty():
			set_result(values[results[index]], told[mini(index, told.size() - 1)])
	return false


func cmd_start_battle_client(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[3], CANCELLED)
	return false


func cmd_start_battle_server(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_start_battle_client(context, values)


func cmd_hg_0e2(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_start_battle_client(context, values)


func cmd_hg_0e3(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_start_battle_client(context, values)
