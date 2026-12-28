class_name Gen5ScriptTable
extends RefCounted
## The script commands of the two families, in opcode order, as `name:operands` (the letters are [NdsScript]'s; `-` is a number without a command).
## The first games keep most of the sequels' commands under other numbers: their list gives those by the sequels' number, or by a range of them.
## From [constant PLUGIN_FIRST] on come the commands of the sequels that only the zones of a plugin know.

const PLUGIN_FIRST: int = 1000

const SECOND: String = """
nop nop_again end sleep:h call:o return debug_print:v debug_stack:v push:h push_value:v pop:d discard stack_add stack_subtract stack_multiply
stack_divide push_flag:v stack_compare:h var_and:dv var_or:dv register_set:bb register_set_word:bw register_copy:bb register_compare:bb
register_compare_value:bb var_compare_value:dh var_compare:dd start_script:h call_script:h end_script jump:o jump_if:bo call_if:bo reserve_script:h
get_continue_flag:d flag_set:v flag_clear:v flag_get:vd var_add:dv var_subtract:dv var_set_value:dh var_copy:dd var_set:dv var_multiply:dv
var_divide:dv var_modulo:dv actors_pause_all actors_unpause_all finish_all_events wait_button wait_any_button message_set_autoscrolls:h
system_message:vh system_message_async:vh system_message_close message_set_loading_spinner:v info_message:vb info_message_close multi_message:vvvv
message_window_close_number:h actor_message:vvvvv parent_actor_message:vvvv actor_message_close message_window_close_all money_window_display:vv
money_window_close money_window_update message_place_sign:vh message_place_sign_close checker_message:hbbh checker_message_close yes_no_window:d
actor_message_gendered:vvvvvv actor_message_versioned:vvvvvv scream_message:vb message_wait_advance word_player_name:b word_item_name:bv
word_item_name_ex:bvvb word_item_name_with_article:bv word_tm_move_name:bv word_move_name:bv word_item_pocket_name:bv word_party_mon_species:bv
word_party_mon_name:bv word_daycare_mon_species:bv word_mon_type_name:bv word_mon_species:bv word_mon_species_with_article:bv word_place_name:bv
word_trend_name:bv word_daycare_mon_name:bv word_number:bvv word_musical_info:bbv word_country:bv word_hobby_name:bv word_pass_power_name:bv
word_trainer_class_name:bv word_trainer_class_name_with_article:bv word_survey_answer:bv actor_command_exec:vo actor_command_wait
actor_get_move_code:dv actor_get_tile:vdd player_get_tile:dd actor_new:vvvvvv actor_get_spawn_flag:vd actor_add:v actor_delete:v actor_set_tile:vvvvv
player_get_direction:d player_get_actor_in_front:dd actor_find_by_tile:ddvvv player_get_rail_position:ddd actor_get_rail_position:vddd
actor_set_move_code:vv actor_set_eye_to_eye player_set_special_sequence:h player_move_to_y_async:vvvv player_turn_by_trigger player_get_ex_state:d
actor_get_user_param:vvd actor_play_rail_slipdown:v actor_jump_to_tile:vvvv player_set_rail_position:vvv actor_set_rail_position:vvvv
actor_play_teleport_sequence:v trainer_eye_get_trainer_id:vd trainer_eye_event_init:v trainer_eye_event_start trainer_get_actor_id:vd
trainer_eye_get_battle_type:d actor_get_trainer_id:d call_trainer_battle:vvv call_trainer_multi_battle:vvvv trainer_say_message:vvv
trainer_get_message_types:ddd - trainer_get_battle_type:vd trainer_bgm_play_push:v call_trainer_lose trainer_battle_is_victory:d
call_trainer_battle_end trainer_class_bgm_play_push:v trainer_bgm_play:v - trainer_get_field_action:vd trainer_get_prize_item:vd
call_traded_mon_battle:vvvv trainer_flag_set:v trainer_flag_reset:v trainer_flag_get:vd bgm_play:h - - bgm_is_playing:hd - - bgm_change_map
bgm_play_push:v bgm_wait bgm_push:v bgm_pop:vv interactive_sound_switch_enable:v interactive_sound_switch_disable:v interactive_sound_switch_query:dv
se_play:v se_stop se_wait me_play:v me_wait cry_play:vv cry_wait list_menu_init_common:bbvbh list_menu_anchor_top_left:bbvbh list_menu_add:hhv
list_menu_show list_menu_show2 list_menu_anchor_top_right:bbvbh fade_ex:hhhh fade_ex_wait item_add:vvd item_sub:vvd item_check_space:vvd
item_check_amount:vvd item_get_count:vd item_is_machine:vd item_get_pocket:vd phenomenon_get_item_id:d item_get_class:vd map_change_fake:hhhh
map_change_warp_pad:hhhh map_change_warp_rail:hhhhh map_change_quicksand:hhh map_change_warp:hhhh map_change_union_room map_change_core:hhhhh
call_surf call_waterfall:v call_cut call_diving:v config_toggle_kanji config_get_kanji:d random:dv rt_get_text_file:d clock_get_day_part:d
trainer_card_get_stars:d clock_get_week_day:d clock_get_date:dd clock_get_time:dd clock_get_season:d rt_get_zone_id:d trainer_card_get_birth_date:dd
trainer_card_has_badge:dv trainer_card_add_badge:v trainer_card_get_badge_count:d map_replace_is_event_set:vd field_set_teleport_zone:v
map_replace_set_event:vvv field_set_next_zone_here field_set_next_zone:vvvvv dex_get_count:vd dex_regist:vv dex_is_regist:vvd game_get_version:d
trainer_card_get_sex:d save_data_check_required:d give_running_shoes box_unlock_wallpapers:v get_trainer_view_group_and_mark_seen:dd
start_menu_is_item_unlocked:vd start_menu_unlock_item:v start_menu_is_item_selected:vd - hof_check_integrity:d day_care_check_spawn_flag:d
day_care_breed day_care_reset_seed day_care_get_mon_count:d day_care_compute_egg_spawn_chance:d day_care_deposit:v day_care_withdraw:v
day_care_get_species:dv day_care_get_form:dv day_care_compute_new_level:dv day_care_compute_level_gain:dv day_care_compute_withdraw_cost:dv
day_care_call_mon_select:d day_care_get_sex:dv money_add:v money_sub:v money_check:dv party_get_happiness:dv party_adjust_happiness:vvh
party_get_species:dv party_get_form:dv party_check_pokerus:d party_is_full_hp:dv party_is_egg:dv party_get_count:dv party_recover_all
call_mon_name_input:dvv call_egg_hatch:d call_mon_select:hddv party_get_move_count:dv call_mon_move_replace:ddvv party_get_move:dvv
party_learn_move:vvv party_add:dvvv party_get_member_by_type:dv party_add_ex:dvvvvvvvv party_add_egg:dvv party_get_param:dvv party_set_iv:vvv
party_get_ev_total:dv party_is_origin_game:dv party_get_count_by_species:vd party_has_move:dvv party_has_move_any:dv party_set_form:vv
party_find_by_species:vdd party_is_from_white_forest:dvv party_get_met_date:dddv party_get_types:ddv party_change_rotom_form:vvv
trainer_card_set_fave_mon:v trainer_card_save_gym_victory_party:v word_gym_victory_party:vd field_trade_save_mon:vv box_get_count:dv box_add:dvvv
box_add_ex:dvvvvvvvv prop_anim_play:vv prop_play_hof_machine_sequence prop_change_mdl_id:vvvv prop_create_prop_by_tile:dvvv prop_release_prop:v
prop_audio_visual_anim_play:vv prop_anim_wait:v prop_anim_play_inv:vvv prop_anim_pause:v prop_set_visible:vvvv prop_anim_play_loop:vvv
pokecen_play_healing_sequence:v pokecen_pc_open pokecen_pc_idle pokecen_pc_close:v - castelia_rush_init - field_set_weather:vv save_data_write:d
save_data_get_status:ddd game_comm_disconnect:d game_comm_get_status:d game_comm_check_d_si_wifi:d game_comm_try_boot game_comm_pause game_comm_resume
ev_camera_init ev_camera_end ev_camera_unbind ev_camera_rebind ev_camera_move_to:hhwwwwh ev_camera_return:h ev_camera_wait ev_camera_move_to_common:hh
ev_camera_move_to_default:h ev_camera_shake:vvvvvvvv call_friendly_shop_buy:vd field_open field_close rt_free_user_heap call_record_system:vd
call_bag:vdd call_pc:dv call_mailbox:d call_pokedex_diploma:vv call_geonet call_starter_choice:d call_3d_demo:vv call_xtransceiver:vh
call_game_clear:v actor_animation_init:v actor_animation_free actor_animation_play:v actor_animation_wait wifi_list_has_valid_profile:d
wifi_list_count_friends:d net_connect_wifi_club net_connect_gts nop_351 net_connect_wifi_battle:vv net_connect_battle_video:v
net_connect_gts_negotiation musical_call:vb musical_call_dress_up:v musical_get_info:bvd musical_get_audience_gift:vbd musical_comm:vvvd
musical_add_prop:v musical_clear_audience_gift:v musical_select_mon:dd - - - call_monolith - has_pass_power:d - is_funfest_mission_available:d -
call_wild_battle:vvv call_wild_battle_end call_wild_lose wild_battle_is_victory:d wild_battle_get_result:d call_capture_demo gimmick_gate_view_board:v
gimmick_set_nimbasa_flags:vv roller_coaster_call_switch:h roller_coaster_set_car_intro_seen:h - - - - - - - - driftveil_gym_prepare_freight
driftveil_lift_place_at_bottom:h - - - - driftveil_gym_call_elevator:hh driftveil_gym_call_freight:h driftveil_lift_call_move:h
icirrus_gym_call_switch_anim:h icirrus_gym_call_flip_switch:h icirrus_gym_toggle_movement_at_place:h - - - - - c_gear_power_on:v
field_subscreen_change:v field_subscreen_return c_gear_control_warning:h play_field_effect:v play_move_cut_in_effect:v play_alder_fly_effect:v - - -
pleasure_boat_get_room_info:vhvd call_royal_unova_view:d fade_in_black_q fade_out_black_q fade_in_white_q fade_out_white_q fade_wait
fade_in_black_q_01_a8 - call_season_banner fade_in_black fade_out_black fade_in_white fade_out_white register_allowed_species:vd
check_party_regulation:vd call_league_lift_warp spawn_move_mon_if_inactive:v read_save_byte:vd field_trade_start:vv field_trade_check:dvv - - - - - -
- - - - - elevator_set_table_ptr:o elevator_build_list_menu elevator_change_map:v dex_is_complete:dv dex_get_evaluation_params:vddd dex_give_national
dex_have_national:d dex_enable drama_start:hhh drama_end drama_ready_talk_motion elevator_get_mystery_entry_count:d elevator_register_birthday_entry:v
unity_tower_get_trainer_class:hd unity_tower_get_state_param:vd unity_tower_call_floor_select:vddd move_tutor_check_party:vd move_tutor_check_mon:vvd
move_tutor_get_move_id:vvd move_tutor_call_mon_select:vdd move_reminder_check_mon:dv move_reminder_call_move_select:dv obj_init_point_tile:vvvv
obj_init_warp_tile:vvvv obj_init_npc_tile:vvvvv call_phrase_select:vddd mystery_gifts:vd dream_world_items:vd broadcast_game_beacon:vvv
pass_power_pop_depleted_id:dd call_pass_power_flash stadium_setup_actors_double:vvvv stadium_load_trainer_table stadium_free_trainer_table
stadium_setup_actor_single:vvv stadium_setup_actors_triple:vvvvvv stadium_reset_trainer_flags trial_house_work_init trial_house_work_delete
trial_house_prepare_party:v trial_house_call_team_select:vvd trial_house_set_trainer:vd trial_house_message_display:vv trial_house_start_battle
trial_house_set_download_mode:v trial_house_set_battle_test_rank:v trial_house_get_battle_test_rank:d trial_house_download_examination:d
trial_house_compute_points_stars:dd trial_house_get_examination_type:d trial_house_save_data:v trial_house_call_results:vv
trial_house_get_record_mask:d check_wifi_list_flags:vvvd wifi_list_operation:vvvd set_wifi_friend_name_word:vv check_easy_chat_word_pair:vvvd
pep_quiz_generate:vddd item_collector_check_group:vd item_collector_get_price:vvd survey_start:vvvv survey_clear survey_get_current_question_id:d
survey_get_current_answer_id:ddd survey_get_popular_option_message_id:vd survey_get_question_state:vd survey_get_current_remaining:d survey_get_time:d
call_greeting_phrase_input:d call_thanks_phrase_input:d word_passerby_count:b word_thanked_count:b survey_write_own_answer:vv survey_show_rank_message
survey_get_rank:d survey_raise_rank party_find_ex:vvdd special_mon_jump:vvvvvv special_mon_appear:vvvv special_mon_wait_anim_end:v
special_mon_wait_frame:v actor_move_to_height:vvv actor_hold_position:v call_mon_preview:vvvv set_special_transfer_used:vv is_one_shot_dr_obtained:vd
map_change_entree_forest:v entree_forest_get_info:vd entree_forest_toggle_keep_mon:vd word_load_entree_forest_mon_name:vv entree_forest_spawn_all_mon
entree_forest_start_battle:vd entree_forest_remove_mon:v fishing_challenge_get_random_mon:d season_trainer_get_obj_code:vd
season_trainer_get_trainer_id:vd anville_train_get_model_id:vd anville_train_get_daily_index:d party_get_hidden_power_type:dv party_get_iv:vvd
item_get_random_owned_tm_move:d start_count_other_ot_ids_task:d record_add:vv record_get:vd - tv_gen_program_message_id:vd start_swap_npc_event:vv -
field_effect:v set_actor_zone_delete_off:v word_load_past_trade_mon_name:vv message_place_sign_font4:vh call_game_manual:d control_legend_mon:vd
unity_tower_get_visitor_country:d actor_fall_down_to_xz:vvvv bgm_play_ex:hh word_load_item_collector_price:vvvv item_collector_sell:vv
bgm_change_map_ex:h check_player_form_model:d mon_voice_play:vv nuvema_gimmick_set_visible nuvema_gimmick_play nuvema_gimmick_wait_anim
day_care_get_sex_for_name_print:dvv call_place_name_display fade_bgm_volume:vv restore_bgm_volume:v - - - bgm_fade_out:h bgm_fade_out_all:h
map_change_rail:hhhhh player_move_to_y_async_again:vvvv get_random_distinct_six:dddddd field_subscreen_is_enabled:d field_subscreen_disable
bgm_ambience_resume roller_coaster_ambience_start party_is_full_pp:dv actor_walk_route:vvvvvv actor_pair_set:vvvvv actor_pair_end:vv
actor_pair_get_trainer_id:d actor_pair_set_move_enable:b - - - - - - gimmick_set_nimbasa_gym:v gym_elec_reapply_progress gym_elec_set_follower:hhh
gym_elec_set_progress:h - gym_elec_set_stage:h - - hollow_rival_set_value:hh hollow_rival_set_flag:h hollow_rival_check_count:dh
call_xtransceiver_secret:v hollow_rival_get_counter:d hollow_rival_set_met gym_insect_play_object:v gym_insect_show_effect - - word_medal_name:bv
word_medal_rank:bv medal_get_count:bd - - medal_acknowledge:vv medal_get_spin_trade_actor:dd medal_give:v funfest_mission_start
word_funfest_mission:bvv funfest_mission_broadcast:vv funfest_actor_delete funfest_display_salesman_message:vvv funfest_bgm_return
funfest_get_generic_info:vd funfest_get_item_exchange_info:vvdd funfest_get_item_sale_info:dd funfest_get_mon_quiz_info:ddd
funfest_get_mon_quiz_species:vd funfest_get_mon_quiz_bogus_species:vd - - - - call_place_select:dd call_word_mon_name_input:vvd - - - -
map_change_fly_warp:hh call_entralink_warp_out - - mistralton_gym_fire_cannon:h call_rival_name_input:d word_load_rival_name:b
virbank_gym_stop_model_animations:h virbank_gym_set_actor_flag:h hidden_hollow_call_warp_in:v hidden_hollow_get_param:vd hidden_hollow_reset
hidden_hollow_call_warp_out call_wild_battle_ex:vvvv word_empty_file_message:bv word_load_ability:bv word_load_nature:bv word_load_join_avenue_name:b
- - medal_get_field_effect_id:vd medal_discover:v medal_is_obtained:dv medal_get_most_complete_category:d humilau_gym_play_leader_splash
humilau_gym_play_leader_waves gimmick_reset_opelucid opelucid_gym_call_move:h opelucid_gym_refresh_vars opelucid_gym_call_button:h
opelucid_gym_free_heap opelucid_gym_create_heap - - call_leaf_pile_stuck - game_get_my_city:d game_get_difficulty:d call_unova_link_key_unlock:v
key_info_get_chamber_key:d memory_link_check_flag:vd memory_link_get_var:vd memory_link_is_player_linked:vd word_memory_link_player_name:vv
memory_link_check_musical:vd memory_link_add_musical_props:d pedometer_start pedometer_end pedometer_get:d gym0601_fan_ambience_start
tv_check_commercial:vd tv_gen_commercial_message_id:d actor_move_linear:vvvvv - field_trade_get_species:dv - repel_rearm:d hollow_rival_set_species:v
hidden_hollow_set_period join_avenue_record_activity:h join_avenue_store_start join_avenue_store_end - - call_happy_phrase_input:d
pokestar_get_level:d - - - dex_check_habitat_list:vvvd dex_enable_habitat_list key_info_get_my_city_progress:d field_open_restore_lcd
hollow_rival_get_value:hd item_get_tm_count:d world_tournament_is_trainer_beaten:vd - get_wifi_history_country_count:vd mark_partner_candidate:v
unity_tower_get_visitor_param:vd unity_tower_set_rating_level:v unity_tower_set_floor:vv unity_tower_init_visitor_message:vhd
unity_tower_get_visitor_count:d unity_tower_set_hobby:v unity_tower_get_hobby:d - medal_discover_initial - lens_flare_request - hidden_hollow_set:vvvv
hidden_hollow_create_events - call_field_fade_out:vv call_field_fade_in:vv party_add_n_mon:dvvvvv - - set_soft_reset_blocked:vv
musical_is_prop_owned:vd musical_get_owned_prop_count:d - set_one_shot_dr_obtained:v is_one_shot_dr_obtained_02_f2:vd
"""

const FIRST: String = """
0-232 ruins_get_step_counter:d 234-262 call_mon_select_first:ddv 264-306 castelia_center_turn_camera:v 308 ruins_start_underwater_effect 310-342 subway_clear_work
subway_create_work:hv subway_free_work subway_tool:hvvh 343-358 359-362 entralink_add_actors entralink_get_distance:d entralink_add_maps 366
entralink_exit_sync:d 368 entralink_get_model:d 370 entralink_show_mission 372-377 rail_board_camera:v 379-381 nacrene_gym_set_progress:v
nacrene_gym_set_open nacrene_gym_is_open:d nacrene_gym_move:h striaton_gym_set_progress:v striaton_gym_press:h striaton_gym_draw_curtain:h
striaton_gym_release:h 390 driftveil_lift_place_at_bottom castelia_gym_press_switch:v castelia_gym_light_plate:v castelia_gym_show_switch:h
castelia_gym_restore:dddddddd driftveil_gym_call_elevator:h driftveil_gym_call_freight:h driftveil_lift_call_move:h icirrus_gym_call_switch_anim:h
icirrus_gym_call_flip_switch:h icirrus_gym_toggle_movement_at_place:h dragon_gym_reset dragon_gym_button:hh dragon_gym_hop:h dragon_gym_rotate:v
dragon_gym_lever:vv 407-413 field_demo:v field_demo_camera:v field_demo_scene:v boat_create boat_free boat_get_info:hd boat_advance_clock:hh
boat_get_room_value:vhvd boat_set_trainer_info:vhhv 418 boat_stop_clock 419-430 431-437 transfer_call_multiboot_parent transfer_get_info:bd
city_mark_person city_check_person city_get_value:vd city_set_person:v city_find_wanted:ddd city_add_points city_talk city_get_message:dv bridge_reset
449-452 dex_get_evaluation:vdd 454-461 geonet_count_countries:vd geonet_mark_partner:v geonet_is_partner_marked:vd geonet_set_rating:v
geonet_fill_partners:vv geonet_get_sync_item:hd geonet_get_sync_header:vd geonet_get_greeting:vhd geonet_start_picker:vddd geonet_count_entries:d
geonet_set_greetings:v geonet_get_greetings:d 465-476 pass_power_beacon:vv 478-552 save_flag_set 554-555 arc_effect_player 557-577
arc_effect_start:vvvvvv arc_effect_show:vvv arc_effect_wait_end arc_effect_wait_peak bgm_fade_out_fixed:h 583-589
"""

const PLUGINS: Array[Dictionary] = [
	{"zones": [66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76], "commands": """
subway_clear_work subway_create_work:hv subway_free_work subway_tool:hvvh
"""},
	{"zones": [52], "commands": """
boat_create:v boat_free boat_get_info:hd boat_advance_clock:hh boat_set_trainer_info:vhhv boat_stop_clock
"""},
	{"zones": [140, 141, 142, 143, 144], "commands": """
league_disable_rail_lines:v league_set_camera:v league_play_grimsley_group:h league_play_grimsley_model0_animation:h league_play_caitlin_ambience
league_play_caitlin_models34_or5:h league_call_caitlin_model1_event league_play_caitlin_model0 league_drop_caitlin_actor:hh
league_call_shauntal_model8_event league_play_shauntal_model:h league_call_shauntal_room_change_event:h league_call_shauntal_models6_and9_event
league_play_marshal_model0 league_play_marshal_model3_animation:h league_play_marshal_model1 league_call_marshal_platform_event
league_call_champion_change_event league_call_champion_open_event league_hide_champion_actor_shadow:h league_show_champion_actor_shadow:h
league_set_champion_room_open
"""},
	{"zones": [381], "commands": """
transfer_call_multiboot_parent transfer_get_info:bd
"""},
	{"zones": [241, 242, 243, 244, 245], "commands": """
ruins_start_underwater_effect ruins_get_step_counter:d
"""},
	{"zones": [192], "commands": """
tournament_create tournament_free tournament_is_created:d tournament_set_round:v tournament_get_round:d tournament_make_match
tournament_is_tournament_available:vd tournament_would_open_tournament:vd tournament_check_regulation:d tournament_set_style:v tournament_get_style:d
tournament_set_tournament:v tournament_get_tournament:d tournament_set_type:v tournament_get_type:d tournament_set_category:v
tournament_get_category:d tournament_record_win tournament_get_win_count:vvd - tournament_award_battle_points:d - tournament_get_slot:vd
tournament_get_slot_trainer_obj_codes:ddd tournament_get_entry_count:d tournament_count_downloads:d tournament_set_download_slot:v
tournament_get_download_slot:d tournament_set_use_battle_box:v - - tournament_get_slot_trainer_obj_codes_31:ddd - - - - - -
tournament_make_rental_party:v - - - - - tournament_set_tournament_name_word:bv - tournament_call_entry_party_select:d tournament_show_trainer_list:v
tournament_call_mon_select:d tournament_show_downloads:dd tournament_show_win_record:d tournament_download:vd - - - - - tournament_get_regulation_id:d
tournament_get_cant_enter_message:d tournament_check_entry_parties:d
"""},
	{"zones": [193], "commands": """
tournament_create tournament_free tournament_is_created:d tournament_set_round:v tournament_get_round:d tournament_make_match - - -
tournament_set_style:v tournament_get_style:d tournament_set_tournament:v tournament_get_tournament:d tournament_set_type:v tournament_get_type:d
tournament_set_category:v tournament_get_category:d tournament_record_win tournament_get_win_count:vvd tournament_get_round_remaining:d - - -
tournament_reset_picks tournament_get_entry_count:d - - - - tournament_show_party_list tournament_close_party_list tournament_reset_picks_31
tournament_random_pick:v tournament_set_pick:vv tournament_word_pick_species:bv tournament_list_party_mon tournament_dummy tournament_swap_picked_mon
- tournament_make_opponent_party tournament_get_opponent_obj_code:d tournament_show_opponent_line:vv tournament_call_battle:d
tournament_show_opponent_line7:v tournament_set_tournament_name_word:bv tournament_word_opponent_name:b - tournament_show_trainer_list:v - - - -
tournament_show_portraits:v tournament_load_portrait_scene:vv tournament_play_stadium_intro tournament_switch_lights:vv tournament_play_crowd:v - - -
tournament_set_name_plates:v
"""},
	{"zones": [490, 491], "commands": """
avenue_start_talk avenue_end_talk avenue_get_value:vd avenue_get_script_value:vd avenue_show_records:vd avenue_make_data:hd avenue_recreate_people:v
avenue_set_word:hvvh avenue_remove_person:vvv avenue_add_shop_experience:vvdd avenue_add_popularity:vdd avenue_open_shop:vvvddddd avenue_save_shop_id
avenue_set_occupants_locked:v avenue_hide_actors:v avenue_raffle_shop_item:vdd avenue_set_friendship:vvd avenue_raise_level:vvd
avenue_change_effort_value:vhvd avenue_shorten_egg_steps:vvd avenue_set_shop_flag avenue_pay_and_set_shop_flag:vv avenue_get_person_visit:vdddd
avenue_name_entry:hh avenue_visit:vvdd avenue_check_rank100_unlock:d avenue_mark_raffled avenue_add_record_person:vd avenue_add_entry_or_record:vv
avenue_get_npc_value:vvd avenue_set_own_value:vv avenue_get_own_value:vd avenue_set_occupant_words:vvd avenue_set_npc_word:vvh
avenue_get_goods_value:vvd avenue_describe_occupant:vvd avenue_show_medal_info avenue_start_scene_anim:v avenue_is_scene_anim_done:vd
avenue_end_scene_anim:v
"""},
	{"zones": [478, 479, 480, 481, 482, 483, 484, 485, 486, 487, 492, 493], "commands": """
tower_create_walls tower_change_room:vvv - tower_start_run tower_get_floor_in_area:d tower_change_floor:v tower_get_area:d tower_call_battle_event
tower_get_area_trainer_code:d tower_set_trainer_defeated:vv tower_get_area_value:d tower_is_trainer_defeated:vd tower_get_npc_script:d
tower_get_npc_kind:d tower_get_special_trainer_flag:vd tower_set_special_trainer_flag:vv tower_call_door_event:vv tower_get_goal_floor:d
tower_get_trainer_class:vd tower_set_progress:v tower_is_in_challenge:d tower_set_in_challenge:v tower_get_trainer_id:vd tower_get_version:d
tower_get_info:vvd tower_call_machine_event tower_is_target_slot:vd tower_get_npc_script_by_result:vd tower_get_room_npc_count:d
tower_has_earned_money:d tower_call_lift_event tower_take_earned_money:v
"""},
	{"zones": [566, 567, 568, 574], "commands": """
studio_film:vvd studio_watch_slot:vd studio_pick_movie:d studio_open_menu:vd studio_set_save_slot:v studio_set_message_word:bv
studio_get_movie_flag:vvd studio_set_movie_flag:vv studio_count_downloaded_movies:d studio_check_downloaded_movie:vd
studio_get_downloaded_movie_result:vd studio_create studio_free studio_select_cast:d studio_set_use_player_cast:v studio_get_new_unlock_kind:vdd
studio_test_and_set_level_bit:d studio_get_slot_flag:vd studio_get_downloaded_movie_studio_cast:vd studio_get_movie_actor_obj_codes:vdd
studio_get_movie_director:vd studio_has_all_hit_endings:d studio_set_slot_flag:v studio_open_record_monitor:d studio_get_fan_gift:vvdd
studio_count_movie_flags:vd studio_watch_block
"""},
	{"zones": [573], "commands": """
gate_play_check:v gate_play_last_gate
"""},
	{"zones": [561, 564, 553, 563, 558, 579, 580, 581, 582, 583], "commands": """
frigate_press_switch:h frigate_set_lights_state:hv frigate_play_group_a_second:h frigate_play_group_b_second:h frigate_enter_password:d
frigate_get_password_index:d frigate_set_switch_light_state:hv frigate_play_switch_anim:h frigate_play_switch_light_anim:h
"""},
	{"zones": [1, 8, 20, 41, 65, 99, 109, 115, 122, 398, 407, 413, 425, 435, 443, 454, 460, 472, 602, 146], "commands": """
rally_medal:h rally_find_earned_medal:dd - - - rally_get_match_state:vd rally_set_match_in_progress rally_clear_match_in_progress
rally_set_match_state:vv rally_add_battle_points:v
"""},
	{"zones": [604, 427, 139, 213], "commands": """
plugin14_start_aspertia_season_animations plugin14_show_gc6_model:h plugin14_play_gc6_model:h plugin14_start_actor_hover:h plugin14_play_gc6_model23:v
plugin14_hide_gc6_model3 plugin14_shift_actor:vvv plugin14_reset_lcd_to_black - plugin14_start_league_center_animations plugin14_fade_out_sequence:v
plugin14_load_aspertia_bg3_picture plugin14_call_dt9_release_event plugin14_call_dt9_throw_event:vvvvvv plugin14_play_dt9_thrown:vvv
plugin14_call_dt9_wait_thrown_done_event plugin14_call_dt9_wait_fifth_frame_event
"""},
	{"zones": [465, 463, 474], "commands": """
plugin15_show_splash:vvv plugin15_jump_actor_out:vvvv
"""},
	{"zones": [565, 614, 53], "commands": """
plugin16_show_ruins_model:v plugin16_set_ruins_anim_frame:v plugin16_play_ruins_anim:v plugin16_call_form_event plugin16_hide_actor2
plugin16_start_chase:v plugin16_wait_chase plugin16_drop_actor
"""},
]


static func commands(family: StringName, plugin: int) -> PackedStringArray: ## [param plugin] counts from one, zero for none.
	var second: PackedStringArray = _words(SECOND)
	var out := PackedStringArray()
	if family == Gen5Layout.FIRST:
		for word: String in _words(FIRST):
			if word[0] < "0" or word[0] > "9":
				out.append(word)
				continue
			for number: int in range(int(word.get_slice("-", 0)), int(word.get_slice("-", word.count("-"))) + 1):
				out.append(second[number])
		return out
	out = second
	if plugin > 0:
		while out.size() < PLUGIN_FIRST:
			out.append("-")
		out.append_array(_words(PLUGINS[plugin - 1].commands))
	return out


static func plugin(family: StringName, zone: int) -> int:
	if family == Gen5Layout.SECOND:
		for index: int in PLUGINS.size():
			if (PLUGINS[index].zones as Array).has(zone):
				return index + 1
	return 0


static func _words(text: String) -> PackedStringArray:
	return text.strip_edges().replace("\n", " ").split(" ", false)
