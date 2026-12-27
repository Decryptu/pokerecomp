class_name Gen5Layout
extends RefCounted

## Which numbered archive holds what on the four Generation 5 games. An archive that holds what a
## Generation 4 one does has its name, so [Gen4Files] and the readers above it serve both.

const HEADERS: Dictionary = { ## Game code and revision, as aletheia's `docs/ROMS.md` and pokebw2's `README.md` build them.
	RomRegistry.BLACK: ["IRBO", 0],
	RomRegistry.WHITE: ["IRAO", 0],
	RomRegistry.BLACK2: ["IREO", 0],
	RomRegistry.WHITE2: ["IRDO", 0],
}
const FIRST: StringName = &"black" ## Black and White.
const SECOND: StringName = &"black2" ## Black 2 and White 2.
const FAMILIES: Dictionary = {
	RomRegistry.BLACK: FIRST, RomRegistry.WHITE: FIRST, RomRegistry.BLACK2: SECOND, RomRegistry.WHITE2: SECOND,
}
const SOUND: Dictionary = {FIRST: "wb_sound_data.sdat", SECOND: "swan_sound_data.sdat"}

## Black 2's `a/x/y/z` in order.
const NAMES: Array[StringName] = [
	&"wm_icon", &"title", &"msg", &"scr_msg", &"pokegra", &"winframe", &"battle_particles", &"poke_icon", &"land_data", &"map_matrix", &"map_replace",
	&"batt_obj", &"zone_data", &"area_data", &"map_tex_set", &"edge_colors", &"personal", &"growtbl", &"wotbl", &"evo", &"baby", &"waza_tbl", &"error_window",
	&"font", &"item_data", &"item_icon", &"titledemo", &"config_gra", &"wifi_battle", &"gsync_menu", &"wifi_2dchar", &"wifi_unionchar", &"wifip2pmatch",
	&"mystery", &"startmenu", &"wifi_login", &"easy_chat_words", &"pass_powers", &"monolith", &"trainer_case", &"trainer_card_union_gra", &"easy_chat_order",
	&"pmsi", &"musical_info", &"musical_item", &"musical_shot", &"musical", &"mm_list", &"mmodel", &"infowin", &"fontoam", &"musical_poke", &"geonet_place",
	&"scrcmd_shop", &"musical_icons", &"weather", &"scr_seq", &"actor_config", &"codein", &"field_camera_default", &"lights_field", &"lights_battle",
	&"weather_sys", &"trbgra_battle", &"battle_window", &"waza_seq", &"be_seq", &"battle_screen", &"area_srt", &"area_pat", &"field_menu", &"trfgra", &"trbgra",
	&"field_wipe_3dobj", &"fldeff", &"plist_gra", &"irc_ranking", &"pst_gra", &"rail_headers", &"scene_areas", &"zone_fog", &"zone_light", &"app_menu",
	&"place_name", &"tmap_gra", &"tmap_data", &"bgm_info", &"bag_gra", &"union_subdisp", &"trtbl", &"trtblofs", &"trdata", &"trpoke", &"irc_compat", &"batt_bg",
	&"worldtrade", &"weather_calendar", &"zukan_data", &"b_bag_gra", &"b_plist_gra", &"pkwd", &"b_choice", &"gimmick_table", &"pokemontrade",
	&"pokemontrade_demo", &"pokemontrade_2d", &"regulation", &"mic_test", &"gym_elec", &"field_camera_map_boundary", &"rail_data", &"gym_model",
	&"musical_program", &"musical_program_1", &"musical_program_2", &"musical_program_3", &"fld3d_ci_resources", &"box", &"cutin_files", &"namein",
	&"namein_data", &"namein_board", &"gym_mistralton", &"gym_model_2", &"egg_moves", &"waza_oshie_gra", &"zone_event", &"enc_data", &"tubeline_bridge",
	&"shortcut_menu", &"encounter_effect", &"field_gimmick_gate", &"local_tvt", &"iss_city", &"wifibattlematch", &"gym_insect", &"iss_zone", &"br_res",
	&"gym_driftveil", &"data_convert", &"intrusion_gra", &"mailbox_2", &"mb_parent_sys", &"gsync", &"gtsnego_disp", &"pdwacc", &"iss_dungeon", &"iss_switch",
	&"skyarrow_bridge", &"mapeff_skill", &"season_banner", &"battle_bg_data", &"gym_icirrus", &"mail_gra", &"land_patches", &"gimmick_league_statue",
	&"camera_areas", &"zukan_gra", &"demo3d_resource", &"field_camera_script_param", &"gym_opelucid", &"scrcmd_camera", &"copyright", &"fld_trade",
	&"gate_boards", &"pokefoot", &"subway_trainers_old", &"subway_mons_old", &"intro", &"tr_ai", &"tvt", &"beacon", &"field_gimmick_gate_zone_data",
	&"field_bbd_color", &"prop_tex_out", &"prop_tex_in", &"zukan_area", &"entrance_camera", &"comm_btl_demo", &"evolution_demo", &"spin_trade",
	&"spin_trade_obj", &"iss_3d_sound", &"castelia_rush", &"fld_faceup", &"btl_rec_sel", &"egg_demo", &"underwater_effect", &"drawing", &"research_radar",
	&"un_select", &"cry_volume", &"dowsing", &"report", &"geonet", &"time_icon", &"bsubway_records", &"field_saveanime", &"th_award", &"pokedex_award",
	&"field_actor_animation", &"sp_poke_actors", &"psel", &"subway_map", &"item_collector_model", &"item_collector", &"scrcmd_stadium",
	&"gimmick_funfest_levels_parts", &"walking_mons", &"camera_sound", &"hall_of_fame_pc", &"subway_mons", &"subway_trainers", &"hall_of_fame_demo",
	&"sp_poke_scene_c", &"the_end", &"prof_word", &"gimmick_passing_vehicles", &"manual", &"field_palace_sys", &"cdemo_gflogo", &"cdemo_openingwb",
	&"cdemo_openingsw", &"entree_forest", &"gimmick_nuvema", &"prop_out", &"prop_in", &"manual_image", &"item_pocket", &"footprints", &"assert_window_gra",
	&"battle_pal_anim", &"field_goout_effect", &"ctvt_game", &"local_tvt_script", &"medal_def", &"medalbox", &"medal_info_viewer", &"medal",
	&"medal_type_species", &"local_tvt_call_data", &"field_goout_effect_data", &"ctvt_game_cam", &"field_fmission_info", &"resort_binary", &"wbt_subscreen",
	&"ending_gra", &"wbt_tool", &"pwt_rental_trainers", &"a_249", &"a_250", &"a_251", &"a_252", &"a_253", &"a_254", &"a_255", &"a_256", &"a_257",
	&"pwt_bonuses", &"fmission_view", &"infinity_dungeon", &"tower_mons", &"tower_trainers", &"wbt_stadium_gimmick_models", &"gym_virbank", &"win_record",
	&"t_download", &"fld3d_ci", &"fld3d_ci_bitmap", &"pokewood_movie", &"fmission_app", &"pkwd_count", &"pokewood_cast", &"scrcmd_hidden_hollow",
	&"pokewood_cutin_gra", &"pokewood_cutin_script", &"gym_humilau", &"key_system", &"gimmick_league_grimsley", &"gimmick_league_caitlin",
	&"gimmick_league_shauntal", &"gimmick_league_marshal", &"shop_items", &"shop_item_counts", &"gimmick_badge_gate", &"gpower_app", &"gimmick_plasma_frigate",
	&"c_gear", &"gimmick_plasma_frigate_deck", &"fmission_data", &"gimmick_league_champion", &"wbt_stadium_gimmick", &"roller_coaster",
	&"gimmick_pokewood_poster_model", &"gimmick_pokewood_poster", &"gimmick_expobj_marinetube", &"pokedex_habitat", &"marine_tube_board", &"resort_field",
	&"gimmick_giant_chasm_6", &"gimmick_aspertia_city", &"gimmick_underground_ruins", &"personal_bw1", &"gimmick", &"sp_poke_scene_d", &"sp_poke_curve",
	&"gimmick_dragonspiral_tower_9",
]
## What to add to Black's number for Black 2's, from the first number of each run; members the two share give it.
const SHIFTS: Array = [[0, 0], [31, -1], [101, 1], [135, 0], [150, -1], [154, -2], [180, -3], [217, -4], [220, -5], [226, -4]]
const FIRST_ONLY: Dictionary = { ## Black's archives that Black 2 dropped or moved.
	30: &"wifi_window", 107: &"roller_coaster", 134: &"opening_frames", 150: &"gym_shift_model", 154: &"camera_scripts_first",
	180: &"research_sheet", 217: &"bridge_model", 219: &"gimmick_dragonspiral_tower_9",
}
const UNUSED: Array[StringName] = [&"error_window", &"wifi_window"] ## Shown only by a broken cartridge or a lost connection.


static func family(id: StringName) -> StringName:
	return FAMILIES.get(id, &"")


static func archive_name(id: StringName, path: String) -> StringName: ## Empty for a file the pack leaves out.
	if not path.begins_with("a/"):
		return &""
	var number: int = int(path.substr(2).replace("/", ""))
	if family(id) == FIRST:
		if FIRST_ONLY.has(number):
			return FIRST_ONLY[number]
		var shift: int = 0
		for run: Array in SHIFTS:
			if number >= int(run[0]):
				shift = run[1]
		number += shift
	return NAMES[number] if number < NAMES.size() else &""
