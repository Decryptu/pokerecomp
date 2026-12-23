class_name Gen3SoundNames
extends RefCounted # include/constants/songs.h: a sound's name less its SE_, a MUS_ or PH_ one with it, to its row of `gSongTable`.

const HOENN: Dictionary = { # What Ruby and Emerald share, by the first id of each row.
	0: "mus_dummy use_item pc_login pc_off pc_on select win_open wall_hit door exit ledge bike_bell",
	12: "not_effective effective super_effective ball_open faint flee sliding_door ship bang pin boo ball",
	24: "contest_place a i u e o n success failure exp bike_hop switch",
	36: "click fu_zaku contest_condition_lose lavaridge_fall_warp ice_stairs ice_break ice_crack fall unlock warp_in warp_out repel",
	48: "rotating_gate truck_move truck_stop truck_unload truck_door berry_blender card save ball_bounce_1 ball_bounce_2 ball_bounce_3 ball_bounce_4",
	60: "ball_trade ball_throw note_c note_d note_e note_f note_g note_a note_b note_c_high puddle bridge_walk",
	72: "itemfinder ding_dong balloon_red balloon_blue balloon_yellow breakable_door mud_ball field_poison escalator thunderstorm thunderstorm_stop downpour",
	84: "downpour_stop rain rain_stop thunder thunder2 elevator low_health exp_max roulette_ball roulette_ball2 taillow_wing_flap shop",
	96: "contest_heart contest_curtain_rise contest_curtain_fall contest_icon_change contest_icon_clear contest_mons_turn shiny intro_blast mugshot applause vend orb",
	108: "dex_scroll dex_page pokenav_on pokenav_off dex_search egg_hatch ball_tray_enter ball_tray_ball ball_tray_exit glass_flute m_thunderbolt m_thunderbolt2",
	120: "m_harden m_nightmare m_vital_throw m_vital_throw2 m_bubble m_bubble2 m_bubble3 m_rain_dance m_cut m_string_shot m_string_shot2 m_rock_throw",
	132: "m_gust m_gust2 m_double_slap m_double_team m_razor_wind m_icy_wind m_thunder_wave m_comet_punch m_mega_kick m_mega_kick2 m_crabhammer m_jump_kick",
	144: "m_flame_wheel m_flame_wheel2 m_flamethrower m_fire_punch m_toxic m_sacred_fire m_sacred_fire2 m_ember m_take_down m_blizzard m_blizzard2 m_scratch",
	156: "m_vicegrip m_wing_attack m_fly m_sand_attack m_razor_wind2 m_bite m_headbutt m_surf m_hydro_pump m_whirlpool m_horn_attack m_tail_whip",
	168: "m_mist m_poison_powder m_bind m_dragon_rage m_sing m_perish_song m_pay_day m_dig m_dizzy_punch m_self_destruct m_explosion m_absorb_2",
	180: "m_absorb m_screech m_bubble_beam m_bubble_beam2 m_supersonic m_belly_drum m_metronome m_bonemerang m_lick m_psybeam m_faint_attack m_swords_dance",
	192: "m_leer m_swagger m_swagger2 m_heal_bell m_confuse_ray m_snore m_brick_break m_giga_drain m_psybeam2 m_solar_beam m_petal_dance m_teleport",
	204: "m_minimize m_sketch m_swift m_reflect m_barrier m_detect m_lock_on m_moonlight m_charm m_charge m_strength m_hyper_beam",
	216: "m_waterfall m_reversal m_acid_armor m_sandstorm m_tri_attack m_tri_attack2 m_encore m_encore2 m_baton_pass m_milk_drink m_attract m_attract2",
	228: "m_morning_sun m_flatter m_sand_tomb m_grasswhistle m_spit_up m_dive m_earthquake m_twister m_sweet_scent m_yawn m_sky_uppercut m_stat_increase",
	240: "m_heat_wave m_uproar m_hail m_cosmic_power m_teeter_dance m_stat_decrease m_haze m_hyper_beam2",
	350: "mus_littleroot_test mus_gsc_route38 mus_caught mus_victory_wild mus_victory_gym_leader mus_victory_league mus_c_comm_center mus_gsc_pewter mus_c_vs_legend_beast mus_route101 mus_route110 mus_route120",
	362: "mus_petalburg mus_oldale mus_gym mus_surf mus_petalburg_woods mus_level_up mus_heal mus_obtain_badge mus_obtain_item mus_evolved mus_obtain_tmhm mus_lilycove_museum",
	374: "mus_route122 mus_oceanic_museum mus_evolution_intro mus_evolution mus_move_deleted mus_encounter_girl mus_encounter_male mus_abandoned_ship mus_fortree mus_birch_lab",
	385: "mus_encounter_swimmer mus_cave_of_origin mus_obtain_berry mus_awaken_legend mus_slots_jackpot mus_slots_win mus_too_bad mus_roulette mus_link_contest_p1 mus_link_contest_p2 mus_link_contest_p3 mus_link_contest_p4",
	397: "mus_encounter_rich mus_verdanturf mus_rustboro mus_poke_center mus_route104 mus_route119 mus_cycling mus_poke_mart mus_littleroot mus_mt_chimney mus_encounter_female mus_lilycove",
	410: "mus_help mus_underwater mus_victory_trainer mus_title mus_intro mus_encounter_may mus_encounter_intense mus_encounter_cool mus_route113 mus_encounter_aqua mus_follow_me mus_encounter_brendan",
	422: "mus_ever_grande mus_encounter_suspicious mus_victory_aqua_magma mus_cable_car mus_game_corner mus_dewford mus_safari_zone mus_victory_road mus_aqua_magma_hideout mus_sailing mus_mt_pyre mus_slateport",
	434: "mus_mt_pyre_exterior mus_school mus_hall_of_fame mus_fallarbor mus_sealed_chamber mus_contest_winner mus_contest mus_encounter_magma mus_intro_battle",
	444: "mus_weather_groudon mus_sootopolis mus_contest_results mus_hall_of_fame_room mus_trick_house mus_encounter_twins mus_encounter_elite_four mus_encounter_hiker mus_contest_lobby mus_encounter_interviewer mus_encounter_champion mus_credits",
	456: "mus_end",
}
const RUBY: Dictionary = { # Ruby's own.
	349: "mus_stop",
	384: "mus_b_tower",
	409: "mus_route111",
	443: "mus_weather_kyogre",
	457: "mus_vs_wild mus_vs_aqua_magma mus_vs_trainer mus_vs_gym_leader mus_vs_champion mus_vs_regi mus_vs_kyogre_groudon mus_vs_rival mus_vs_elite_four mus_vs_aqua_magma_leader mus_gsc_radio_tower_takeover",
}
const EMERALD: Dictionary = { # Emerald's own.
	248: "rg_door rg_card_flip rg_card_flipping rg_card_open rg_bag_cursor rg_bag_pocket rg_ball_click rg_shop rg_ss_anne_horn rg_help_open rg_help_close rg_help_error",
	260: "rg_deoxys_move rg_poke_jump_success rg_poke_jump_failure pokenav_call pokenav_hang_up arena_timeup1 arena_timeup2 pike_curtain_close pike_curtain_open sudowoodo_shake",
	384: "mus_b_tower_rs",
	409: "mus_desert",
	443: "mus_abnormal_weather",
	457: "mus_b_frontier mus_b_arena mus_obtain_b_points mus_register_match_call mus_b_pyramid mus_b_pyramid_top mus_b_palace mus_rayquaza_appears mus_b_tower mus_obtain_symbol mus_b_dome mus_b_pike",
	469: "mus_b_factory mus_vs_rayquaza mus_vs_frontier_brain mus_vs_mew mus_b_dome_lobby mus_vs_wild mus_vs_aqua_magma mus_vs_trainer mus_vs_gym_leader mus_vs_champion mus_vs_regi mus_vs_kyogre_groudon",
	481: "mus_vs_rival mus_vs_elite_four mus_vs_aqua_magma_leader mus_rg_follow_me mus_rg_game_corner mus_rg_rocket_hideout mus_rg_gym mus_rg_jigglypuff mus_rg_intro_fight mus_rg_title mus_rg_cinnabar mus_rg_lavender",
	493: "mus_rg_heal mus_rg_cycling mus_rg_encounter_rocket mus_rg_encounter_girl mus_rg_encounter_boy mus_rg_hall_of_fame mus_rg_viridian_forest mus_rg_mt_moon mus_rg_poke_mansion mus_rg_credits mus_rg_route1 mus_rg_route24",
	505: "mus_rg_route3 mus_rg_route11 mus_rg_victory_road mus_rg_vs_gym_leader mus_rg_vs_trainer mus_rg_vs_wild mus_rg_vs_champion mus_rg_pallet mus_rg_oak_lab mus_rg_oak mus_rg_poke_center mus_rg_ss_anne",
	517: "mus_rg_surf mus_rg_poke_tower mus_rg_silph mus_rg_fuchsia mus_rg_celadon mus_rg_victory_trainer mus_rg_victory_wild mus_rg_victory_gym_leader mus_rg_vermillion mus_rg_pewter mus_rg_encounter_rival mus_rg_rival_exit",
	529: "mus_rg_dex_rating mus_rg_obtain_key_item mus_rg_caught_intro mus_rg_photo mus_rg_game_freak mus_rg_caught mus_rg_new_game_instruct mus_rg_new_game_intro mus_rg_new_game_exit mus_rg_poke_jump mus_rg_union_room mus_rg_net_center",
	541: "mus_rg_mystery_gift mus_rg_berry_pick mus_rg_sevii_cave mus_rg_teachy_tv_show mus_rg_sevii_route mus_rg_sevii_dungeon mus_rg_sevii_123 mus_rg_sevii_45 mus_rg_sevii_67 mus_rg_poke_flute mus_rg_vs_deoxys mus_rg_vs_mewtwo",
	553: "mus_rg_vs_legend mus_rg_encounter_gym_leader mus_rg_encounter_deoxys mus_rg_trainer_tower mus_rg_slow_pallet mus_rg_teachy_tv_menu ph_trap_blend ph_trap_held ph_trap_solo ph_face_blend ph_face_held ph_face_solo",
	565: "ph_cloth_blend ph_cloth_held ph_cloth_solo ph_dress_blend ph_dress_held ph_dress_solo ph_fleece_blend ph_fleece_held ph_fleece_solo ph_kit_blend ph_kit_held ph_kit_solo",
	577: "ph_price_blend ph_price_held ph_price_solo ph_lot_blend ph_lot_held ph_lot_solo ph_goat_blend ph_goat_held ph_goat_solo ph_thought_blend ph_thought_held ph_thought_solo",
	589: "ph_choice_blend ph_choice_held ph_choice_solo ph_mouth_blend ph_mouth_held ph_mouth_solo ph_foot_blend ph_foot_held ph_foot_solo ph_goose_blend ph_goose_held ph_goose_solo",
	601: "ph_strut_blend ph_strut_held ph_strut_solo ph_cure_blend ph_cure_held ph_cure_solo ph_nurse_blend ph_nurse_held ph_nurse_solo",
}
const FIRERED: Dictionary = { # FireRed and LeafGreen.
	0: "mus_dummy use_item pc_login pc_off pc_on select win_open wall_hit rs_door exit ledge bike_bell",
	12: "not_effective effective super_effective ball_open faint flee sliding_door ship bang pin boo ball",
	24: "contest_place success failure exp bike_hop switch click fu_zaku contest_condition_lose lavaridge_fall_warp ice_stairs ice_break",
	36: "ice_crack fall unlock warp_in warp_out repel rotating_gate truck_move truck_stop truck_unload truck_door berry_blender",
	48: "save ball_bounce_1 ball_bounce_2 ball_bounce_3 ball_bounce_4 ball_trade ball_throw note_c note_d note_e note_f note_g",
	60: "note_a note_b note_c_high puddle bridge_walk itemfinder ding_dong balloon_red balloon_blue balloon_yellow breakable_door mud_ball",
	72: "field_poison escalator thunderstorm thunderstorm_stop downpour downpour_stop rain rain_stop thunder thunder2 elevator low_health",
	84: "exp_max roulette_ball roulette_ball2 taillow_wing_flap rs_shop contest_heart contest_curtain_rise contest_curtain_fall contest_icon_change contest_icon_clear contest_mons_turn shiny",
	96: "intro_blast mugshot applause vend orb dex_scroll dex_page pokenav_on pokenav_off dex_search egg_hatch ball_tray_enter",
	108: "ball_tray_ball ball_tray_exit glass_flute m_thunderbolt m_thunderbolt2 m_harden m_nightmare m_vital_throw m_vital_throw2 m_bubble m_bubble2 m_bubble3",
	120: "m_rain_dance m_cut m_string_shot m_string_shot2 m_rock_throw m_gust m_gust2 m_double_slap m_double_team m_razor_wind m_icy_wind m_thunder_wave",
	132: "m_comet_punch m_mega_kick m_mega_kick2 m_crabhammer m_jump_kick m_flame_wheel m_flame_wheel2 m_flamethrower m_fire_punch m_toxic m_sacred_fire m_sacred_fire2",
	144: "m_ember m_take_down m_blizzard m_blizzard2 m_scratch m_vicegrip m_wing_attack m_fly m_sand_attack m_razor_wind2 m_bite m_headbutt",
	156: "m_surf m_hydro_pump m_whirlpool m_horn_attack m_tail_whip m_mist m_poison_powder m_bind m_dragon_rage m_sing m_perish_song m_pay_day",
	168: "m_dig m_dizzy_punch m_self_destruct m_explosion m_absorb_2 m_absorb m_screech m_bubble_beam m_bubble_beam2 m_supersonic m_belly_drum m_metronome",
	180: "m_bonemerang m_lick m_psybeam m_faint_attack m_swords_dance m_leer m_swagger m_swagger2 m_heal_bell m_confuse_ray m_snore m_brick_break",
	192: "m_giga_drain m_psybeam2 m_solar_beam m_petal_dance m_teleport m_minimize m_sketch m_swift m_reflect m_barrier m_detect m_lock_on",
	204: "m_moonlight m_charm m_charge m_strength m_hyper_beam m_waterfall m_reversal m_acid_armor m_sandstorm m_tri_attack m_tri_attack2 m_encore",
	216: "m_encore2 m_baton_pass m_milk_drink m_attract m_attract2 m_morning_sun m_flatter m_sand_tomb m_grasswhistle m_spit_up m_dive m_earthquake",
	228: "m_twister m_sweet_scent m_yawn m_sky_uppercut m_stat_increase m_heat_wave m_uproar m_hail m_cosmic_power m_teeter_dance m_stat_decrease m_haze",
	240: "m_hyper_beam2 door card_flip card_flipping card_open bag_cursor bag_pocket ball_click shop ss_anne_horn help_open help_close",
	252: "help_error deoxys_move poke_jump_success poke_jump_failure mus_heal mus_level_up mus_obtain_item mus_evolved mus_obtain_badge mus_obtain_tmhm mus_obtain_berry mus_evolution_intro",
	264: "mus_evolution mus_rs_vs_gym_leader mus_rs_vs_trainer mus_school mus_slots_jackpot mus_slots_win mus_move_deleted mus_too_bad mus_follow_me mus_game_corner mus_rocket_hideout mus_gym",
	276: "mus_jigglypuff mus_intro_fight mus_title mus_cinnabar mus_lavender mus_heal_unused mus_cycling mus_encounter_rocket mus_encounter_girl mus_encounter_boy mus_hall_of_fame mus_viridian_forest",
	288: "mus_mt_moon mus_poke_mansion mus_credits mus_route1 mus_route24 mus_route3 mus_route11 mus_victory_road mus_vs_gym_leader mus_vs_trainer mus_vs_wild mus_vs_champion",
	300: "mus_pallet mus_oak_lab mus_oak mus_poke_center mus_ss_anne mus_surf mus_poke_tower mus_silph mus_fuchsia mus_celadon mus_victory_trainer mus_victory_wild",
	312: "mus_victory_gym_leader mus_vermillion mus_pewter mus_encounter_rival mus_rival_exit mus_dex_rating mus_obtain_key_item mus_caught_intro mus_photo mus_game_freak mus_caught mus_new_game_instruct",
	324: "mus_new_game_intro mus_new_game_exit mus_poke_jump mus_union_room mus_net_center mus_mystery_gift mus_berry_pick mus_sevii_cave mus_teachy_tv_show mus_sevii_route mus_sevii_dungeon mus_sevii_123",
	336: "mus_sevii_45 mus_sevii_67 mus_poke_flute mus_vs_deoxys mus_vs_mewtwo mus_vs_legend mus_encounter_gym_leader mus_encounter_deoxys mus_trainer_tower mus_slow_pallet mus_teachy_tv_menu",
}
const TABLES: Dictionary = {&"ruby": [HOENN, RUBY], &"emerald": [HOENN, EMERALD], &"firered": [FIRERED]} # By [constant Gen3FieldInput.ENGINES].

static var _ids: Dictionary = {}


static func id(engine: StringName, name: String) -> int: # -1 for a name the engine does not have.
	if not _ids.has(engine):
		var ids: Dictionary = {}
		for table: Dictionary in TABLES.get(engine, []):
			for first: int in table:
				var names: PackedStringArray = String(table[first]).split(" ")
				for index: int in names.size():
					ids[names[index]] = first + index
		_ids[engine] = ids
	return int(_ids[engine].get(name.to_lower().trim_prefix("se_"), -1))
