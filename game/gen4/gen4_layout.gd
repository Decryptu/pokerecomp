class_name Gen4Layout
extends RefCounted

## Which cartridge file holds what on the five Nintendo DS games. Diamond, Pearl and Platinum
## name their files, HeartGold and SoulSilver number them, and [method archive_name] calls
## each one by Platinum's name so one reader serves all five.

const HEADERS: Dictionary = { ## The game code and revision each pret build stamps.
	RomRegistry.DIAMOND: ["ADAE", 5],
	RomRegistry.PEARL: ["APAE", 5],
	RomRegistry.PLATINUM: ["CPUE", 1],
	RomRegistry.HEARTGOLD: ["IPKE", 0],
	RomRegistry.SOULSILVER: ["IPGE", 0],
}
const FAMILIES: Dictionary = {
	RomRegistry.DIAMOND: &"diamond", RomRegistry.PEARL: &"diamond", RomRegistry.PLATINUM: &"platinum",
	RomRegistry.HEARTGOLD: &"heartgold", RomRegistry.SOULSILVER: &"heartgold",
}

## HeartGold's `a/x/y/z`, from pret's `filesystem_files_def.h` and from members it shares with Platinum.
const NUMBERED: Dictionary = {
	"0/0/0": &"waza_seq", "0/0/1": &"sub_seq", "0/0/2": &"personal", "0/0/3": &"growtbl", "0/0/4": &"pokegra", "0/0/5": &"height", "0/0/6": &"trbgra",
	"0/0/7": &"batt_bg", "0/0/8": &"batt_obj", "0/1/0": &"we", "0/1/1": &"waza_tbl", "0/1/2": &"scr_seq", "0/1/3": &"scr_msg", "0/1/5": &"bag_gra",
	"0/1/6": &"font", "0/1/7": &"item_data", "0/1/8": &"item_icon", "0/1/9": &"box", "0/2/0": &"poke_icon", "0/2/1": &"plist_gra", "0/2/2": &"wechar",
	"0/2/3": &"wepltt", "0/2/4": &"wecell", "0/2/5": &"wecellanm", "0/2/6": &"imageclip", "0/2/7": &"msg", "0/2/9": &"waza_particle",
	"0/3/0": &"be_seq", "0/3/1": &"namein", "0/3/2": &"zone_event", "0/3/3": &"wotbl", "0/3/4": &"evo", "0/3/5": &"fontoam", "0/3/6": &"field_board",
	"0/3/8": &"winframe", "0/3/9": &"pst_gra", "0/4/0": &"build_model", "0/4/1": &"map_matrix", "0/4/2": &"area_data", "0/4/3": &"area_build",
	"0/4/4": &"map_tex_set", "0/4/6": &"titledemo", "0/4/9": &"trainer_case", "0/5/1": &"ntag_gra", "0/5/2": &"tradelist", "0/5/4": &"opening",
	"0/5/5": &"trdata", "0/5/6": &"trpoke", "0/5/7": &"trtbl", "0/5/8": &"trfgra", "0/5/9": &"particledata", "0/6/0": &"shop_gra", "0/6/1": &"we_sub",
	"0/6/3": &"weather_sys", "0/6/4": &"menu_gra", "0/6/5": &"land_data", "0/6/6": &"nuts_data", "0/6/7": &"zukan", "0/6/8": &"zukan_gra",
	"0/6/9": &"pokefoot", "0/7/0": &"areabm_texset", "0/7/1": &"b_plist_gra", "0/7/3": &"unionroom", "0/7/4": &"zukan_data", "0/7/7": &"b_bag_gra", "0/7/8": &"oekaki",
	"0/7/9": &"mail_gra", "0/8/1": &"mmodel", "0/8/2": &"ev_pokeselect", "0/8/3": &"fld_comact", "0/8/4": &"record", "0/8/6": &"contest_data",
	"0/8/7": &"cb_data", "0/8/9": &"demo_trade", "0/9/0": &"poke_anm", "0/9/1": &"mysign", "0/9/2": &"mm_list", "0/9/4": &"demo_climax",
	"0/9/5": &"ball_particle", "0/9/8": &"wifi_earth_place", "1/0/0": &"worldtrade", "1/0/2": &"encdata_ex", "1/0/3": &"fldeff", "1/0/4": &"vs_demo_gra", "1/0/5": &"pokezukan",
	"1/0/6": &"bm_anime", "1/0/7": &"bm_anime_list", "1/0/8": &"room_anime_list", "1/0/9": &"field_encounteffect", "1/1/0": &"waza_oshie_gra", "1/1/1": &"pokeanm", "1/1/3": &"mystery", "1/1/4": &"otherpoke",
	"1/1/5": &"egg_data", "1/1/6": &"egg_demo_particle", "1/1/7": &"height_o", "1/1/9": &"shinka_demo_particle", "1/2/0": &"intro", "1/2/3": &"wifi_earth", "1/2/4": &"ranking",
	"1/2/5": &"ppark", "1/2/6": &"syoujyou", "1/3/1": &"trtblofs", "1/3/2": &"poke_yofs", "1/3/3": &"zukan_enc", "1/3/4": &"hiden_effect", "1/3/5": &"poke_shadow",
	"1/3/7": &"poke_shadow_ofx", "1/3/8": &"johtozukan", "1/4/0": &"land_anime", "1/4/1": &"tp_param", "1/4/2": &"tmap_gra", "1/4/3": &"pgear_gra", "1/4/4": &"pgmap_gra",
	"1/4/5": &"pgconf_gra", "1/4/6": &"pgphone_gra", "1/4/7": &"pgradio_gra", "1/4/8": &"room_model", "1/5/2": &"touch_subwindow",
	"1/6/3": &"area_win_gra", "1/6/5": &"sbox_gra", "1/6/9": &"performance", "1/7/2": &"annon_puzzle_gra", "1/7/4": &"demo_legend", "1/7/5": &"resdat",
	"1/7/9": &"wifi2dchar", "1/8/2": &"fr_script", "1/8/3": &"frontier_bg", "1/8/4": &"frontier_obj", "1/8/5": &"capsules", "1/8/6": &"wifi_unionobj", "1/8/7": &"guru2",
	"1/8/8": &"frontier_particle", "1/8/9": &"bucket", "1/9/0": &"codein_gra", "1/9/1": &"batt_rec_gra", "1/9/3": &"manene", "1/9/4": &"dp_height", "1/9/5": &"dp_height_o", "1/9/7": &"email_gra",
	"1/9/9": &"balloon_gra", "2/0/2": &"btdtr", "2/0/3": &"btdpm", "2/0/4": &"bsdpm", "2/0/5": &"scratch", "2/0/6": &"pokelist_particle",
	"2/0/8": &"footprint_board", "2/1/1": &"pl_etc_particle", "2/1/2": &"pms_aikotoba", "2/1/3": &"unionobj2d_onlyfront", "2/1/4": &"zukan_data_gira",
	"2/2/9": &"egg_move_list", "2/5/2": &"headbutt", "2/5/4": &"photo_data", "2/6/0": &"guinness", "2/6/1": &"viewfinder", "2/6/2": &"gs_opening", "2/6/3": &"ending",
	"2/6/4": &"voltorb_flip",
}
const ENCOUNTERS: Dictionary = { ## The one of a pair's two wild tables the game reads.
	RomRegistry.DIAMOND: "d_enc_data", RomRegistry.PEARL: "p_enc_data", RomRegistry.PLATINUM: "pl_enc_data",
	RomRegistry.HEARTGOLD: "a/0/3/7", RomRegistry.SOULSILVER: "a/1/3/6",
}
const CAPSULES: String = "custom_ball/edit/pl_cb_data.narc" ## The trainers' ball capsules; `custom_ball/data/cb_data.narc` is the pictures of the seals.
const OLDER_PICTURES: Dictionary = {&"platinum": ["poketool/pokegra/pokegra.narc", "poketool/pokegra/otherpoke.narc"], &"heartgold": ["pbr/pokegra.narc", "pbr/otherpoke.narc"]} ## Diamond's, which the later games still show of whoever dresses up.
const PERSONAL_PEARL: String = "poketool/personal_pearl/personal.narc"
## Download play, Wi-Fi and Battle Revolution payloads, and development leftovers.
const LEFT_OUT: Array[String] = [
	"dwc/", "pbr/", "debug/", "application/wifi_lobby", "data/utility.bin", "data/eoo.dat", "data/plbr.dat", "data/gsbr.dat", "data/kemu_itpconv.dat",
	"graphic/wifi_lobby", "graphic/lobby_news", "graphic/wifinote", "wazaeffect/pt_debug/",
]
const LEFT_OUT_KINDS: Array[String] = ["txt", "naix", "sdat"]
## Archives left out as well: what only play with others and the Pokéwalker show, HeartGold's second copies and its leftovers of Sinnoh.
const UNUSED: Array[StringName] = [
	&"balance_ball_gra", &"balloon_gra", &"bucket", &"codein_gra", &"email_gra", &"footprint_board", &"guru2", &"manene", &"tradelist",
	&"unionobj2d_onlyfront", &"vs_demo_gra", &"wifi_unionobj", &"wifip2pmatch", &"wlmngm_tool", &"worldtimer", &"worldtrade", &"trial",
	&"a/0/8/8", &"a/1/9/2", &"a/1/9/8", &"a/2/0/1", &"a/2/0/7", &"a/2/4/8", &"a/2/5/6", &"farm.dat",
	&"bm_field", &"bm_room", &"a/0/9/3", &"a/1/3/9",
	&"a/0/2/8", &"a/0/4/5", &"a/0/4/8", &"a/0/5/0", &"a/0/5/3", &"a/0/6/2", &"a/1/2/2", &"a/2/2/8",
]
const LIGHTS: String = "light.txt" ## The one kind of text a game reads: Diamond and Pearl's `area00light.txt`.
const SOUND: Dictionary = { ## The sound archive a family's game opens; [NdsSoundArchive] splits it.
	&"diamond": "data/sound/sound_data.sdat", &"platinum": "data/sound/pl_sound_data.sdat", &"heartgold": "data/sound/gs_sound_data.sdat",
}


static func family(id: StringName) -> StringName:
	return FAMILIES.get(id, &"")


static func is_left_out(path: String) -> bool:
	return path.get_extension() in LEFT_OUT_KINDS and not path.ends_with(LIGHTS) \
			or LEFT_OUT.any(func(start: String) -> bool: return path.begins_with(start))


## Empty for a file the pack leaves out. Platinum still carries the Diamond and Pearl version
## of what it changed, which [param paths], the whole file list, tells apart by its `pl_`.
static func archive_name(id: StringName, path: String, paths: Dictionary) -> StringName:
	if path in OLDER_PICTURES.get(family(id), []):
		return StringName("dp_" + path.get_file().get_basename())
	if is_left_out(path):
		return &""
	if path.begins_with("a/"):
		return &"enc_data" if path == ENCOUNTERS.get(id) else NUMBERED.get(path.substr(2), StringName(path))
	if path == PERSONAL_PEARL:
		return &"personal" if id == RomRegistry.PEARL else &""
	if path.ends_with(CAPSULES):
		return &"capsules"
	var file: String = path.get_file()
	var kind: String = file.get_extension()
	var name: String = file.get_basename() if kind in ["narc", "arc"] else file
	if name.ends_with("_enc_data"):
		return &"enc_data" if name == ENCOUNTERS.get(id) else &""
	if name == "move_model_list":
		return &"mm_list" if path.contains("/mm_list/") else &"area_move_models"
	if kind == "narc" and _is_replaced(path, paths) or name == "personal" and id == RomRegistry.PEARL and paths.has(PERSONAL_PEARL):
		return &""
	return StringName(name.trim_prefix("pl_").trim_suffix("_release") if kind in ["narc", "arc"] else file)


static func _is_replaced(path: String, paths: Dictionary) -> bool: ## By Platinum's own.
	var folder: String = path.get_base_dir()
	return [folder, folder.replace("/b_tower", "/b_pl_tower")].any(func(place: String) -> bool: return paths.has("%s/pl_%s" % [place, path.get_file()]))
