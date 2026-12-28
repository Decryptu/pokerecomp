class_name GameData
extends RefCounted

## A decoded cartridge, read back out of the cache: the importer's counterpart and the only way the engine
## sees cartridge content. [RefCounted] and scene-free, so a battle or menu can run in a test. JSON has one
## number type, so every cached number returns as a float and every comparison against an int quietly fails;
## coercion happens here, once. Index buffers and world sections load on first use, because reading them at
## open() made listing three games cost more than entering one.

var gs_ball_event_enabled: bool = false
var id: StringName = &""
var sha1: String = ""
var directory: String = ""
## Which generation wrote this cache. Read from the manifest rather than from [RomRegistry], so a cache opened
## by path alone still knows what it holds and a stale one cannot claim a shape it was not written in.
var generation: int = RomRegistry.GEN2

## Mod content, consulted ahead of the cached tables by [method _content]. Null for a [GameData] built by
## hand, which is what a fixture does.
var _overlay: Gen2ContentOverlay = null
## Mod wording, consulted ahead of the cached boxes by [method text].
var _text_overlay: Gen2TextOverlay = null
var _text_stores: Dictionary = {}

var _species: Array = []
var _moves: Array = []
## TMHMMoves in TMNUM order, restored to integers because JSON reads them back as floats.
var _tmhm_moves: Array[int] = []
## HappinessChanges, one row of three signed changes per HAPPINESS_* constant.
var _happiness_changes: Array = []
var _name_input_chars: Array = []
## StringBufferPointers as WRAM addresses, in `text_buffer` argument order.
var _string_buffer_pointers: Array[int] = []
var _intro_text: Dictionary = {}
## The two cached dex orderings, by the key each mode reads, restored to integers because JSON reads them back
## as floats.
var _dex_orders: Dictionary = {}
var _items: Array = []
var _world_trades: Array = []
var _types: Array = []
var _abilities: Array = []
var _trainers: Array = []
## The matchup chart, folded into a lookup on load: attacker * TYPE_COUNT + defender to the multiplier in
## tenths. The chart is 110 rows of exceptions, so a linear search would be a hundred comparisons per hit,
## twice a turn.
var _matchups: Dictionary = {}
var _foresight_matchups: Dictionary = {}
var _atlases: Dictionary = {}
var _gen3_assets: Dictionary = {}
var _gen3_added: RefCounted = null
var _gen3_added_at: int = -1 # [member Gen2ContentOverlay.revision] it was last looked over for.
var _trainer_palettes: Array = []
var _gen3_species_numbers: Dictionary = {}
var _gen4_files: Gen4Files = null
var _gen4_files_at: int = -1 # [member Gen2ContentOverlay.revision] they were last looked over for.
var _gen4_files_added: bool = false
var _gen4_texts: Dictionary = {}
var _gen4_texts_at: int = 0 # The text overlay's revision they were read under.
## `EggPic` and `PokemonPalettes` entry EGG, which no species record owns.
var _egg_pic: Dictionary = {}
var _tiles: Dictionary = {}
var _bar_palettes: Dictionary = {}
var _battle_grayscale_palette: Array = []
var _move_screen_palette: Array = []
var _stats_screen_palettes: Dictionary = {}
var _player_palettes: Dictionary = {}
var _transition_palettes: Dictionary = {}
var _card_palettes: Dictionary = {}
var _mail_palettes: Array = []
var _mail_items: Array = []
var _pokedex_palettes: Dictionary = {}
var _pack: Dictionary = {}
var _pc_palette: Array = []
var _gender_screen_palette: Array = []
var _copyright_string: Array = []
var _copyright_palette: Array = []
var _text_bg_palette: Array = []
var _presents_palettes: Dictionary = {}
var _title: Dictionary = {}
var _town_map: Dictionary = {}
var _special_warps: Dictionary = {}
var _pikachu: Dictionary = {}
var _intro_names: Dictionary = {}
var _oak_ratings: Dictionary = {}
var _pokecenter_pc: Dictionary = {}
var _decorations: Dictionary = {}
var _mom_phone: Dictionary = {}
var _unown_words: PackedStringArray = PackedStringArray()
var _unown_walls: PackedStringArray = PackedStringArray()
var _odd_eggs: Array = []
var _credits: Dictionary = {}
var _opening: Dictionary = {}
var _intro_movie: Dictionary = {}
var _unown_puzzle: Dictionary = {}
var _diploma: Dictionary = {}
var _mystery_gift: Dictionary = {}
var _link_border: Dictionary = {}
var _other_player_link_mode: int = -1
var _printer_strings: Dictionary = {}
var _surfing: Dictionary = {}
var _slots: Dictionary = {}
var _slots_text: Dictionary = {}
var _card_flip: Dictionary = {}
var _card_flip_text: Dictionary = {}
var _magnet_train: Dictionary = {}
var _gs_intro: Dictionary = {}
var _trade_anim: Dictionary = {}
var _menu_text: Dictionary = {}
var _mart_text: Dictionary = {}
var _name_rater_text: Dictionary = {}
var _move_deleter_text: Dictionary = {}
var _day_care_text: Dictionary = {}
var _special_text: Dictionary = {}
var _special_text_ram: Dictionary = {}
var _battle_text: Dictionary = {}
var _vending: Array = []
var _prizes: Array = []
var _battle_object_palettes: Dictionary = {}
var _indices: Dictionary = {}
var _world_maps: Array = []
var _world_headers: Dictionary = {}
## Group and number to the map's position in [member _world_maps]. Warps, connections and every script warp
## validation ask for a map by its cartridge identity, and walking 388 records to answer costs more than the
## lookup it is part of.
var _world_map_index: Dictionary = {}
var _world_map_names: Dictionary = {}
var _world_scripts: Dictionary = {}
var _world_standard_scripts: Dictionary = {}
var _world_text: Dictionary = {}
var _world_movements: Dictionary = {}
var _world_command_queues: Dictionary = {}
var _world_tilesets: Dictionary = {}
var _world_encounters: Dictionary = {}
var _world_palettes: Array = []
var _world_roofs: Dictionary = {}
var _decoded_palettes: Dictionary = {}
var _world_animation_assets: Dictionary = {}
var _overworld_sprites: Array = []
var _overworld_effects: Array = []
var _overworld_sprite_palettes: Array = []
var _party_menu_icon_palette_rows: Array = []
## [method area_landmark]'s answer, built once: each area's key, then each map.
var _areas: Dictionary = {}
var _world_menus: Dictionary = {}
var _world_marts: Dictionary = {}
## Built on first ask and kept, since the walk behind it is the whole script corpus. See [method catalog].
var _catalog: Gen2WorldCatalog = null
## See [method gen1_toggle_on]. Empty outside Generation 1 and until first read.
var _gen1_toggle_on: Dictionary = {}
var _world_phone: Dictionary = {}
var _world_fruit_trees: Array = []
var _world_spawns: Dictionary = {}
var _world_audio: Dictionary = {}
var _battle_anims_section: Dictionary = {}
var _pic_anims_section: Dictionary = {}
var _battle_tower_section: Dictionary = {}
## Which of the sections above have been read. A section that is genuinely empty is indistinguishable from one
## that has not been read yet, so the answer is recorded rather than inferred from the value.
var _sections: Dictionary = {}
var _listed_behaviors: Dictionary = {} # `{list: {behavior: true}}` of [method _behavior_listed].


static func open(game_id: StringName) -> GameData:
	var rom_hash: String = RomRegistry.sha1_for(game_id)
	if rom_hash.is_empty():
		return null
	return open_directory(RomCache.directory_for(game_id, rom_hash))


## Opens whichever of the two [param argument] names: a directory [method RomCache.is_usable] accepts is a
## cache path, and anything else is a [RomRegistry] id. Null when neither resolves. For a tool whose command
## line carries one string and cannot say which form it is; answered here rather than sniffed by every tool
## that would go stale when the cache naming moves. Named for its argument rather than `open_any`, which
## already means the first cartridge that has a cache at all.
static func open_argument(argument: String) -> GameData:
	if RomCache.is_usable(argument):
		return open_directory(argument)
	return open(StringName(argument))


## The runs every cartridge carries; the rest are its own special runs.
const TEXT_RUNS: Array[StringName] = [
	&"intro", &"menu", &"mart", &"name_rater", &"move_deleter", &"day_care", &"battle",
]
const GEN3_TEXT_RUNS: Array[StringName] = [&"std_string", &"multichoice", &"start_menu", &"fishing"] # Beside [Gen3Assets]' sections.

## Manifest sections copied into a member as they stand, key to member. A section that is missing or the wrong
## type leaves the member's own default, which is what lets a cache written by an older import still open.
const MANIFEST_DICTIONARIES: Dictionary = {
	"atlases": "_atlases",
	"egg_pic": "_egg_pic",
	"tiles": "_tiles",
	"bar_palettes": "_bar_palettes",
	"stats_screen_palettes": "_stats_screen_palettes",
	"player_palettes": "_player_palettes",
	"transition_palettes": "_transition_palettes",
	"card_palettes": "_card_palettes",
	"pokedex_palettes": "_pokedex_palettes",
	"pack": "_pack",
	"battle_object_palettes": "_battle_object_palettes",
	"presents_palettes": "_presents_palettes",
	"title": "_title",
	"town_map": "_town_map",
	"special_warps": "_special_warps",
	"pikachu": "_pikachu",
	"intro_names": "_intro_names",
	"oak_ratings": "_oak_ratings",
	"pokecenter_pc": "_pokecenter_pc",
	"decorations": "_decorations",
	"mom_phone": "_mom_phone",
	"credits": "_credits",
	"opening": "_opening",
	"intro_movie": "_intro_movie",
	"unown_puzzle": "_unown_puzzle",
	"diploma": "_diploma",
	"mystery_gift": "_mystery_gift",
	"link_border": "_link_border",
	"printer_strings": "_printer_strings",
	"surfing": "_surfing",
	"slots": "_slots",
	"slots_text": "_slots_text",
	"card_flip": "_card_flip",
	"card_flip_text": "_card_flip_text",
	"magnet_train": "_magnet_train",
	"gs_intro": "_gs_intro",
	"trade_anim": "_trade_anim",
	"menu_text": "_menu_text",
	"mart_text": "_mart_text",
	"name_rater_text": "_name_rater_text",
	"move_deleter_text": "_move_deleter_text",
	"day_care_text": "_day_care_text",
	"special_text": "_special_text",
	"special_text_ram": "_special_text_ram",
	"battle_text": "_battle_text",
}

## The same for the sections that are lists.
const MANIFEST_ARRAYS: Dictionary = {
	"battle_grayscale_palette": "_battle_grayscale_palette",
	"move_screen_palette": "_move_screen_palette",
	"mail_palettes": "_mail_palettes",
	"mail_items": "_mail_items",
	"pc_palette": "_pc_palette",
	"gender_screen_palette": "_gender_screen_palette",
	"copyright_string": "_copyright_string",
	"vending": "_vending",
	"prizes": "_prizes",
	"copyright_palette": "_copyright_palette",
	"text_bg_palette": "_text_bg_palette",
	"odd_eggs": "_odd_eggs",
	"trainer_palettes": "_trainer_palettes",
}


## Opens a cache directory, or null if it is missing, incomplete, or was written by an importer whose format
## this build does not read.
static func open_directory(path: String) -> GameData:
	if not RomCache.is_usable(path):
		return null

	var manifest: Dictionary = RomCache.read_manifest(path)
	var data := GameData.new()
	data._overlay = Gen2ContentOverlay.shared()
	data._text_overlay = Gen2TextOverlay.shared()
	data.directory = path
	data.id = StringName(manifest.get("game_id", ""))
	data.sha1 = String(manifest.get("sha1", ""))
	data.generation = int(manifest.get("generation", RomRegistry.GEN2))
	for key: String in MANIFEST_DICTIONARIES:
		var section: Variant = manifest.get(key, {})
		if section is Dictionary:
			data.set(MANIFEST_DICTIONARIES[key], section)
	for key: String in MANIFEST_ARRAYS:
		var section: Variant = manifest.get(key, [])
		if section is Array:
			data.set(MANIFEST_ARRAYS[key], section)
	data._unown_words = _string_list(manifest.get("unown_words", []))
	data._unown_walls = _string_list(manifest.get("unown_walls", []))
	data._other_player_link_mode = int(manifest.get("other_player_link_mode", -1))
	data._read_cache(path)
	return data


static func _string_list(raw: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	if not raw is Array:
		return out
	for entry: Variant in raw as Array:
		out.append(String(entry))
	return out


func _read_cache(path: String) -> void:
	_species = _read_array(RomCache.species_path(path))
	_moves = _read_array(RomCache.moves_path(path))
	_tmhm_moves = _read_int_array(RomCache.tmhm_moves_path(path))
	_happiness_changes = _read_array(RomCache.happiness_changes_path(path))
	_name_input_chars = _read_array(RomCache.name_input_chars_path(path))
	_string_buffer_pointers = _read_int_array(RomCache.text_buffers_path(path))
	var intro: Variant = RomCache.read_json(RomCache.intro_text_path(path))
	_intro_text = intro if intro is Dictionary else {}
	_load_dex_orders(RomCache.dex_orders_path(path))
	_items = _read_array(RomCache.items_path(path))
	_world_trades = _read_array(RomCache.world_trades_path(path))
	_types = _read_array(RomCache.types_path(path))
	_abilities = _read_array(RomCache.abilities_path(path))
	_trainers = _read_array(RomCache.trainers_path(path))
	_build_matchups(_read_array(RomCache.matchups_path(path)))


## The first playable registry game with a usable cache, or null if none has been imported. For development
## views that just want something to draw, so a cartridge whose world is not built is skipped: those views
## draw one.
static func open_any() -> GameData:
	for game_id: StringName in RomRegistry.ORDER:
		if not RomRegistry.is_playable(game_id):
			continue
		var data: GameData = open(game_id)
		if data != null:
			return data
	return null


func title() -> String:
	return RomRegistry.title_for(id)


## How many species the cartridge carried, which is not how many exist: mod content is numbered above the
## cartridge's range and enumerated through [method Gen2ContentOverlay.defined_numbers]. Callers here wrap and
## iterate over the cartridge's own run, and a mod number is not part of it.
func species_count() -> int:
	return _species.size()


func map_count() -> int:
	return _headers().size() if RomRegistry.keeps_own_state(generation) else _maps().size()


func world_map_header(group: int, number: int) -> Dictionary:
	return _coerce_service_dictionary(_headers().get("%d:%d" % [group, number], {}))


func world_map_headers() -> Array:
	return _coerce_service_value(_headers().values(), PackedByteArray())


func world_map_events(group: int, number: int) -> Dictionary:
	var events: Dictionary = world_map_header(group, number).get("events", {})
	return gen3_sites().buried(group, number, events) if gen3_sites() != null and not events.is_empty() else events


func world_map_script_entries(group: int, number: int) -> Array:
	return world_map_header(group, number).get("map_scripts", [])


## Dump offsets of the instructions, or of one of [constant Gen3Script.DATA_TABLES].
func world_script_offsets(table: String = "instructions") -> Array[int]:
	var out: Array[int] = []
	if generation != RomRegistry.GEN3:
		return out
	for key: String in _scripts().get(table, {}):
		out.append(int(key))
	out.sort()
	return out


func world_script_instruction(offset: int) -> Dictionary:
	var row: Dictionary = world_script_data("instructions", offset)
	return gen3_sites().rewritten(offset, row) if gen3_sites() != null else row


func gen3_mart(offset: int) -> Dictionary:
	var row: Dictionary = world_script_data("marts", offset)
	return gen3_sites().stocked(offset, row) if gen3_sites() != null else row


func gen3_sites() -> Gen3WorldCatalog: # Null while no mod moves what a Generation 3 site gives, so that nothing asks for the catalog.
	return catalog() as Gen3WorldCatalog if generation == RomRegistry.GEN3 and _overlay != null and _overlay.patches(Gen2ContentOverlay.KIND_CHECK) else null


func gen4_sites() -> Gen2WorldCatalog: # The same from Generation 4 on: a `Gen4WorldCatalog`.
	return catalog() if generation >= RomRegistry.GEN4 and _overlay != null and _overlay.patches(Gen2ContentOverlay.KIND_CHECK) else null


func gen4_site(kind: StringName, index: int) -> Dictionary: # The site of a table's row as mods leave it; empty while none moves any.
	return gen4_sites().table_check(kind, index) if gen4_sites() != null else {}


## A text, braille, movement or mart record a script operand names.
func world_script_data(table: String, offset: int) -> Dictionary:
	if generation != RomRegistry.GEN3 or offset < 0:
		return {}
	var row: Dictionary = _coerce_service_dictionary(_scripts().get(table, {}).get(str(offset), {}), _blob("scripts"))
	if table == "texts" and not row.is_empty() and _text_overlay != null and not _text_overlay.is_empty():
		row["bytes"] = Gen3Wording.world(id, _text_overlay, offset, PackedByteArray(row["bytes"]))
	return row


func world_standard_script_offset(index: int) -> int:
	if generation != RomRegistry.GEN3 or index < 0:
		return -1
	var offsets: Array = _scripts().get("standard", [])
	return int(offsets[index]) if index < offsets.size() else -1


func world_std_string(index: int) -> String: # `gStdStrings[index]`, empty past the table.
	if generation != RomRegistry.GEN3 or index < 0:
		return ""
	return text(&"std_string", str(index))


func world_multichoice(index: int) -> Array: # The row labels of `sMultichoiceLists[index]`, empty past the table.
	if generation != RomRegistry.GEN3 or index < 0:
		return []
	var lists: Array = _scripts().get("multichoice", [])
	return _worded_rows(&"multichoice", lists[index], "%d." % index) if index < lists.size() else []


func world_start_menu() -> Dictionary: # `sStartMenuItems`' labels under `labels`, and FRLG's `sStartMenuDescPointers` under `help`.
	var menu: Dictionary = _scripts().get("start_menu", {}) if generation == RomRegistry.GEN3 else {}
	var out: Dictionary = {}
	for part: String in menu:
		out[part] = _worded_rows(&"start_menu", menu[part], part + ".")
	return out


func world_fishing_text() -> Array:
	return _worded_rows(&"fishing", _scripts().get("fishing_text", []) if generation == RomRegistry.GEN3 else [])


func _worded_rows(run: StringName, rows: Array, prefix: String = "") -> Array:
	return range(rows.size()).map(func(index: int) -> String: return _overlaid_text(run, prefix + str(index), String(rows[index])))


func world_trainer_battle_script(index: int) -> int: # One of `trainer_battle_scripts`, as [method Gen3Script.trainer_script_index] numbers them.
	if generation != RomRegistry.GEN3 or index < 0:
		return -1
	var offsets: Array = _scripts().get("trainer_battle", [])
	return int(offsets[index]) if index < offsets.size() else -1


## A script C code starts by its pret label, from [code]native_scripts[/code] in [Gen3Layout]; -1 when absent.
func world_native_script_offset(name: String) -> int:
	if generation != RomRegistry.GEN3:
		return -1
	return int(_scripts().get("native", {}).get(name, -1))


## `ranged` and `facing` for one `MOVEMENT_TYPE_*`; empty past the cartridge's.
func world_movement_type(type: int) -> Dictionary:
	if generation != RomRegistry.GEN3 or type < 0:
		return {}
	var types: Array = _scripts().get("movement_types", [])
	return _coerce_service_dictionary(types[type]) if type < types.size() else {}


func world_berry(berry: int) -> Dictionary:
	if generation != RomRegistry.GEN3 or berry < 1:
		return {}
	var rows: Array = _scripts().get("berries", [])
	return _coerce_service_dictionary(rows[berry - 1]) if berry <= rows.size() else {}


## Row [param index] of `gObjectEventGraphicsInfoPointers` (Emerald's Mauville table when [param mauville]),
## with its image and affine animations, `GetStepAnimTable` positions, `images` rows and six `subsprite_tables` resolved.
func world_object_graphics(index: int, mauville: bool = false) -> Dictionary:
	if generation != RomRegistry.GEN3 or index < 0:
		return {}
	var rows: Array = _scripts().get("mauville_graphics" if mauville else "object_graphics", [])
	if index >= rows.size():
		return {}
	var row: Dictionary = (rows[index] as Dictionary).duplicate()
	var anims: String = str(int(row["anims"]))
	row["anims"] = _scripts()["sprite_anims"].get(anims, [])
	row["affine_anims"] = _scripts().get("affine_anims", {}).get(str(int(row.get("affine_anims", -1))), [])
	row["step_positions"] = _scripts().get("step_anims", {}).get(anims, [])
	row["images"] = world_sprite_images(int(row.get("images", -1)))
	row["subsprite_tables"] = _scripts().get("subsprite_tables", {}).get(str(int(row.get("subsprite_tables", 0))), [])
	return _coerce_service_dictionary(row)


func world_surfable(behavior: int) -> bool:
	return _behavior_listed("surfable_behaviors", behavior)


func world_encounter_tile(behavior: int) -> bool: # `MetatileBehavior_IsEncounterTile`.
	return _behavior_listed("encounter_behaviors", behavior)


func _behavior_listed(key: String, behavior: int) -> bool: # Kept as ints, for JSON's are floats.
	if not _listed_behaviors.has(key):
		var listed: Dictionary = {}
		for value: int in _scripts().get(key, []) if generation == RomRegistry.GEN3 else []:
			listed[value] = true
		_listed_behaviors[key] = listed
	return _listed_behaviors[key].has(behavior)


func world_shadow_graphics(size: int) -> Dictionary:
	var rows: Array = _scripts().get("shadow_templates", []) if generation == RomRegistry.GEN3 else []
	if size < 0 or size >= rows.size():
		return {}
	var row: Dictionary = _coerce_service_dictionary(rows[size])
	row["images"] = world_sprite_images(int(row["images"]))
	return row


func world_grass_graphics(effect: int) -> Dictionary:
	return _world_effect_graphics("grass_templates", effect)


func world_map_effect_graphics(effect: int) -> Dictionary:
	return _world_effect_graphics("map_effect_templates", effect)


func world_ash_graphics(effect: int = 49) -> Dictionary:
	return _world_effect_graphics("ash_template", effect)


func world_surf_blob_graphics() -> Dictionary:
	return _world_effect_graphics("surf_blob_template", 8)


func world_cut_grass_graphics() -> Dictionary:
	return _world_effect_graphics("cut_grass_template", Gen3CutGrass.FLDEFF_CUT_GRASS)


func world_fly_bird_graphics() -> Dictionary:
	return _world_effect_graphics("fly_bird_template", Gen3Fly.FLDEFFOBJ_BIRD)


func world_heal_graphics(art: int) -> Dictionary:
	return _world_effect_graphics("heal_templates", art)


func world_secret_power_graphics(effect: int) -> Dictionary:
	return _world_effect_graphics("secret_power_templates", effect)


## The show-mon banner's tiles, palette and tilemap in one run, as [Gen3FieldMoveMon] splits them.
func world_field_move_streaks(outdoors: bool) -> PackedByteArray:
	var offsets: Array = _scripts().get("field_move_streaks", []) if generation == RomRegistry.GEN3 else []
	if offsets.size() != 2:
		return PackedByteArray()
	return _gba_graphics_record("field_move_streaks", int(offsets[int(outdoors)])).get("bytes", PackedByteArray())


func gen3_assets(section: StringName) -> Gen3Assets: # [Gen3Assets]' runs for one screen or subsystem, read once.
	var added: Variant = gen3_added()
	if not _gen3_assets.has(section):
		_gen3_assets[section] = Gen3Assets.open(directory, section)
		_gen3_assets[section].wording = Gen3Wording.new(id, section, _text_overlay)
		if added != null:
			added.lay(section, _gen3_assets[section])
	return _gen3_assets[section]


func gen3_added(number: int = 0) -> Variant: # `Gen3Added` once mods add a species, or a save has [param number] of one that did; null with neither.
	if _overlay != null and _overlay.revision != _gen3_added_at:
		_gen3_added_at = _overlay.revision
		if _gen3_added != null or _overlay.adds(Gen2ContentOverlay.KIND_SPECIES):
			_gen3_assets = {}
			_gen3_added = Gen4Code.of(&"gen3/gen3_added").new(self, _overlay)
	if number > 0:
		if _gen3_added == null:
			_gen3_added = Gen4Code.of(&"gen3/gen3_added").new(self, _overlay)
		_gen3_added.reach(number, _gen3_assets)
	return _gen3_added


func gen4_files() -> Gen4Files: # The Nintendo DS cartridge's own files, opened once for each set of content mods add.
	if _overlay != null and _overlay.revision != _gen4_files_at:
		var added: bool = _overlay.adds(Gen2ContentOverlay.KIND_SPECIES) or _overlay.adds(Gen2ContentOverlay.KIND_TRAINER)
		_gen4_files = null if added or _gen4_files_added else _gen4_files
		_gen4_files_added = added
		_gen4_files_at = _overlay.revision
	if _gen4_files == null:
		_gen4_files = Gen4Files.open(directory)
		if _gen4_files_added:
			Gen4Code.part(&"added", generation).lay(self, _gen4_files, _overlay)
	return _gen4_files


const GEN5_SCRIPT_TEXTS: int = 1000 # Added to the number of a bank in Generation 5's second archive, its scripts'.


func gen4_text(bank: int) -> PackedStringArray: # A message bank by its number in the cartridge's `msg` archive.
	if _text_overlay != null and _text_overlay.revision != _gen4_texts_at:
		_gen4_texts_at = _text_overlay.revision
		_gen4_texts = {}
	if not _gen4_texts.has(bank):
		var script: Variant = Gen4Code.of(&"gen5/gen5_text") if generation == RomRegistry.GEN5 else Gen4Text
		var lines: PackedStringArray = script.bank(gen4_files().member(&"msg" if bank < GEN5_SCRIPT_TEXTS else &"scr_msg", bank % GEN5_SCRIPT_TEXTS))
		for index: int in lines.size() if _text_overlay != null and not _text_overlay.wording(Gen2TextOverlay.RUN_WORLD).is_empty() else 0:
			lines[index] = _text_overlay.resolve(Gen2TextOverlay.RUN_WORLD, Gen2TextOverlay.world_name(bank, index), lines[index])
		_gen4_texts[bank] = lines
	return _gen4_texts[bank]


func gen4_names(bank: StringName) -> PackedStringArray: # One of [constant Gen4Records.BANKS], or of `Gen5Records.BANKS`.
	var records: Variant = Gen4Code.of(&"gen5/gen5_records") if generation == RomRegistry.GEN5 else Gen4Records
	return gen4_text(records.bank_number(id, bank))


func gen3_type_chart() -> PackedInt32Array: # `gTypeEffectiveness` with the pairs mods changed: each in the cartridge's place, a new one at the end of its half, and none that leaves the damage alone.
	return _with_matchups(PackedInt32Array(Array(gen3_assets(&"battle").bytes("type_chart"))))


func gen4_type_chart() -> PackedInt32Array: # `sTypeMatchupMultipliers`, laid out the same.
	return _with_matchups(PackedInt32Array(Array(gen4_files().member(&"table/type_chart"))))


func _with_matchups(chart: PackedInt32Array) -> PackedInt32Array:
	if _overlay == null or not _overlay.patches(Gen2ContentOverlay.KIND_MATCHUP):
		return chart
	var rows: Dictionary = {}
	var later: bool = false
	for at: int in range(0, chart.size() - 2, 3):
		later = later or chart[at] == Gen3Layout.MATCHUP_FORESIGHT
		if chart[at] < Gen3Layout.TYPE_COUNT:
			rows[Gen2ContentOverlay.matchup_number(chart[at], chart[at + 1])] = {"multiplier": chart[at + 2], "negated_by_foresight": later}
	for key: int in _overlay.patched_numbers(Gen2ContentOverlay.KIND_MATCHUP):
		rows[key] = _overlay.resolve(Gen2ContentOverlay.KIND_MATCHUP, key, rows.get(key, {"multiplier": Gen2Layout.MATCHUP_EFFECTIVE, "negated_by_foresight": false}))
	var halves: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array([Gen3Layout.MATCHUP_FORESIGHT, Gen3Layout.MATCHUP_FORESIGHT, 0])]
	for key: int in rows:
		if int(rows[key]["multiplier"]) != Gen2Layout.MATCHUP_EFFECTIVE:
			halves[int(rows[key]["negated_by_foresight"])].append_array([key >> 32, key & 0xFFFFFFFF, int(rows[key]["multiplier"])])
	return halves[0] + halves[1] + PackedInt32Array([Gen3Layout.MATCHUP_END, Gen3Layout.MATCHUP_END, 0])


func gen3_species_number(internal: int) -> int: # `SpeciesToNationalPokedexNum`, for a species id out of a script or var; [constant Gen3Layout.SPECIES_EGG] stays itself.
	if _gen3_species_numbers.is_empty():
		for number: int in range(1, species_count() + 1):
			_gen3_species_numbers[int(species(number)["index"])] = number
	if internal >= Gen3Layout.PIC_TABLE_COUNT and internal < 0xFFFF and gen3_added() != null:
		return internal - Gen3Layout.PIC_TABLE_COUNT + Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER
	return int(_gen3_species_numbers.get(internal, internal if internal == Gen3Layout.SPECIES_EGG else 0))


func gen3_species_id(number: int) -> int: # `NationalPokedexNumToSpecies`, for a var a script reads back.
	return int(species(number).get("index", number if number == Gen3Layout.SPECIES_EGG else 0))


func world_text_box() -> Dictionary: # By [Gen3FieldMessage]'s names, bytes where [Gen3Layout] has offsets.
	var row: Dictionary = _scripts().get("text_box", {}) if generation == RomRegistry.GEN3 else {}
	if row.is_empty():
		return {}
	var out: Dictionary = {"fonts": []}
	for font: Array in row["fonts"]:
		out["fonts"].append({"glyphs": _text_box_bytes(font[0]), "widths": _text_box_bytes(font[1])})
	for key: String in ["frame", "signpost", "arrow", "std_frame", "help"]:
		if row.has(key):
			out[key] = _text_box_bytes(row[key][0])
	for key: String in ["frame_palette", "signpost_palette", "std_frame_palette", "help_palette", "colors"]:
		if row.has(key):
			out[key] = _text_box_bytes(row[key])
	return out


func _text_box_bytes(offset: Variant) -> PackedByteArray:
	return _gba_graphics_record("text_box", int(offset)).get("bytes", PackedByteArray())


func world_door(metatile: int) -> Dictionary: # The `DoorGraphics` row, its frames in `bytes`; empty off a door.
	if generation != RomRegistry.GEN3:
		return {}
	for row: Dictionary in _scripts().get("doors", []):
		if int(row["metatile"]) == metatile:
			var out: Dictionary = row.duplicate()
			out["bytes"] = _gba_graphics_record("doors", int(row["tiles"])).get("bytes", PackedByteArray())
			return out
	return {}


func world_spinda_spots() -> PackedByteArray:
	var at: int = int(_scripts().get("spinda_spots", -1)) if generation == RomRegistry.GEN3 else -1
	return _gba_graphics_record("spinda_spots", at).get("bytes", PackedByteArray())


func world_icon_graphics(effect: int) -> Dictionary:
	return _world_effect_graphics("icon_templates", effect)


func _world_effect_graphics(table: String, effect: int) -> Dictionary:
	if generation != RomRegistry.GEN3:
		return {}
	var row: Dictionary = _coerce_service_dictionary(_scripts().get(table, {}).get(str(effect), {}))
	if not row.is_empty():
		row["images"] = world_sprite_images(int(row["images"]))
		var colors: Dictionary = _gba_graphics_record("object_palettes", int(row.get("palette_offset", -1)))
		row["palette_bytes"] = colors.get("bytes", PackedByteArray())
	return row


## A `SpriteFrameImage` table by dump offset, as [data offset, size] rows.
func world_sprite_images(offset: int) -> Array:
	if generation != RomRegistry.GEN3:
		return []
	var rows: Variant = _coerce_service_value(_scripts().get("sprite_images", {}).get(str(offset), []), PackedByteArray())
	return rows if rows is Array else []


func world_sprite_image(offset: int, size: int) -> PackedByteArray:
	var record: Dictionary = _gba_graphics_record("sprite_images", offset)
	return (record.get("bytes", PackedByteArray()) as PackedByteArray).slice(0, size)


## The colours of the first `sObjectEventSpritePalettes` row with [param tag], as `FindObjectEventPaletteIndexByTag` finds it.
func world_object_palette(tag: int) -> PackedByteArray:
	for row: Array in world_object_palette_sets().get("rows", []):
		if int(row[0]) == tag:
			return _gba_graphics_record("object_palettes", int(row[1])).get("bytes", PackedByteArray())
	return PackedByteArray()


## StartWeather's sprite palette, the sprite weathers' palettes and sheets by [constant Gen3WeatherSprites.SHEETS]
## name, and the six drought tables, [code]summed[/code] on
## Emerald, where they are the colours themselves, and not on Ruby and Sapphire, whose deltas the field sums as
## it loads them. FireRed and LeafGreen have no tables.
func world_weather() -> Dictionary:
	var row: Dictionary = _scripts().get("weather", {}) if generation == RomRegistry.GEN3 else {}
	if row.is_empty():
		return {}
	var drought: Array = []
	for offset: Variant in row.get("drought", []):
		drought.append(_gba_graphics_record("weather", int(offset)).get("bytes", PackedByteArray()))
	var sheets: Dictionary = {}
	var offsets: Dictionary = row.get("sheets", {})
	for sheet: String in offsets:
		sheets[sheet] = _gba_graphics_record("weather", int(offsets[sheet])).get("bytes", PackedByteArray())
	return {"palette": _gba_graphics_record("weather", int(row["palette"])).get("bytes", PackedByteArray()),
		"drought": drought, "summed": bool(row.get("summed", false)), "sheets": sheets}


func world_object_palette_sets() -> Dictionary:
	if generation != RomRegistry.GEN3:
		return {}
	return _coerce_service_dictionary(_scripts().get("object_palettes", {}))


func world_map_layout(group: int, number: int) -> Dictionary:
	return world_layout(int(world_map_header(group, number).get("layout_offset", -1)))


func world_map_tileset(group: int, number: int, secondary: bool = false) -> Dictionary:
	var header: Dictionary = world_map_header(group, number)
	var field: String = "secondary_tileset_offset" if secondary else "primary_tileset_offset"
	return world_gba_tileset(int(header.get(field, -1)))


func world_layout(offset: int) -> Dictionary:
	return _gba_graphics_record("layouts", offset)


func world_gba_tileset(offset: int) -> Dictionary:
	return _gba_graphics_record("tilesets", offset)


func world_layout_row(id: int) -> Dictionary: # `gMapLayouts[id - 1]`'s shape and offsets, empty for a row no script names.
	if generation != RomRegistry.GEN3 or id < 1:
		return {}
	if _claim_section("gba_graphics"):
		_world_tilesets = _read_section(RomCache.world_tilesets_path(directory), false)
	var rows: Array = _world_tilesets.get("layout_table", [])
	return _coerce_service_dictionary(rows[id - 1]) if id <= rows.size() else {}


func world_metatile(group: int, number: int, metatile_id: int) -> Dictionary:
	var split: int = Gen3World.primary_tile_count(id)
	return Gen3World.metatile(world_map_tileset(group, number, metatile_id >= split), metatile_id)


func _gba_graphics_record(table: String, offset: int) -> Dictionary:
	if generation != RomRegistry.GEN3 or offset < 0:
		return {}
	if _claim_section("gba_graphics"):
		_world_tilesets = _read_section(RomCache.world_tilesets_path(directory), false)
	return _coerce_service_dictionary(_world_tilesets.get(table, {}).get(str(offset), {}), _blob("tilesets"))


func world_map(group: int, number: int) -> Gen2WorldMap:
	var maps: Array = _maps()
	var at: int = int(_world_map_index.get(Vector2i(group, number), -1))
	return maps[at] if at >= 0 and at < maps.size() else null


## The map a `map_const` names on this cartridge, or null where it has none.
func world_map_named(name: StringName) -> Gen2WorldMap:
	_maps()
	var at: int = int(_world_map_names.get(name, -1))
	return _world_maps[at] if at >= 0 and name != &"" else null


func world_maps() -> Array:
	return _maps().duplicate()


## `ToggleableObjectStates`' ON column by global index, derived once from the objects carrying one. The three
## rows reaching no object read as ON, which is what a flag nothing draws from is worth.
func gen1_toggle_on(index: int) -> bool:
	if _gen1_toggle_on.is_empty():
		for map: Gen2WorldMap in _maps():
			for object: Dictionary in map.events.get("objects", []) as Array:
				if object.has("toggle_index"):
					_gen1_toggle_on[int(object["toggle_index"])] = \
						bool(object.get("toggle_on", true))
	return bool(_gen1_toggle_on.get(index, true))


## Every imported script's `bank:address` key, sorted, for a caller that has to walk the whole corpus rather
## than follow one pointer. See [Gen2WorldCatalog]. The keys an item ball, a hidden item or a conditional
## background event points at are NOT here: their bytes live in the map-scripts bank and are cached with the
## scripts, but they are `db item, quantity` and the like rather than commands, and a corpus walk that decoded
## them read item counts as opcodes.
func world_script_keys() -> Array:
	if generation == RomRegistry.GEN3:
		return []
	var data_only: Dictionary = _script_data_pointers()
	var out: Array = []
	for key: Variant in _scripts():
		if not data_only.has(String(key)):
			out.append(key)
	out.sort()
	return out


## The pointer keys [method world_script_keys] leaves out, derived from the maps rather than stored, so the
## importer and this side cannot drift apart.
func _script_data_pointers() -> Dictionary:
	var out: Dictionary = {}
	for map: Gen2WorldMap in _maps():
		var bank: int = int(map.events.get("bank", 0))
		for source: String in ["bg_events", "objects"]:
			for raw: Variant in map.events.get(source, []):
				if not raw is Dictionary:
					continue
				var event: Dictionary = raw
				if Gen2WorldImporter.event_pointer_is_script(source, event):
					continue
				out[Gen2WorldScript.pointer_key(bank, int(event.get("script", 0)))] = true
	return out


## Raw bounded script bytes indexed by the cartridge's bank and CPU address. Runtime never opens a ROM; these
## bytes come from the user cache only.
func world_script(bank: int, address: int) -> PackedByteArray:
	return _payload_bytes(
		_scripts().get(Gen2WorldScript.pointer_key(bank, address), []), _blob("scripts")
	)


## The cached bytes from [param address] onward, whether or not a slice starts there: a `elevfloor` list sits
## behind the script that names it and is inside that script's own slice rather than at a key of its own.
## Empty when no cached slice in [param bank] covers the address.
func world_script_at(bank: int, address: int) -> PackedByteArray:
	var exact: PackedByteArray = world_script(bank, address)
	if not exact.is_empty():
		return exact
	## Slices overlap: every script is cached as a fixed span from its own start, so several can cover one
	## address and the useful one is whichever reaches furthest past it.
	var prefix: String = "%d:" % bank
	var best: PackedByteArray = PackedByteArray()
	for key: Variant in _scripts():
		var name: String = String(key)
		if not name.begins_with(prefix):
			continue
		var start: int = name.substr(prefix.length()).hex_to_int()
		if address < start:
			continue
		var bytes: PackedByteArray = _payload_bytes(_scripts()[key], _blob("scripts"))
		if address >= start + bytes.size():
			continue
		var reach: PackedByteArray = bytes.slice(address - start)
		if reach.size() > best.size():
			best = reach
	return best


func world_menu(bank: int, address: int) -> Dictionary:
	var value: Variant = _menus().get(Gen2WorldScript.pointer_key(bank, address), {})
	return _coerce_service_dictionary(value)


func world_menu_count() -> int:
	return _menus().size()


## One mart item list by the source MART_* index, or the default list when the cartridge requested an index
## outside the static table.
func world_mart(index: int) -> Dictionary:
	var rows: Variant = _marts().get("marts", [])
	if rows is Array and index >= 0 and index < (rows as Array).size():
		return _coerce_service_dictionary((rows as Array)[index])
	var default_value: Variant = _marts().get("default", {})
	return _coerce_service_dictionary(default_value)


## `GetFruitTreeItem`: the item a tree bears, by the `fruittree` command's own one-based tree id. Zero for an
## id no cartridge tree carries.
func world_fruit_tree_item(tree_id: int) -> int:
	var rows: Array = _fruit_trees()
	if tree_id < 1 or tree_id > rows.size():
		return 0
	return int(rows[tree_id - 1])


## `SpawnPoints` row [param index]: `{ map_group, map_number, x, y }`, and empty for an index no spawn
## carries. This is where a Fly, a Dig, a Teleport and a blackout each put the player down.
func spawn_point(index: int) -> Dictionary:
	var rows: Variant = _spawns().get("spawns", [])
	if not rows is Array or index < 0 or index >= (rows as Array).size():
		return {}
	var row: Variant = (rows as Array)[index]
	if not row is Dictionary:
		return {}
	return {
		"map_group": int((row as Dictionary).get("map_group", 0)),
		"map_number": int((row as Dictionary).get("map_number", 0)),
		"x": int((row as Dictionary).get("x", 0)),
		"y": int((row as Dictionary).get("y", 0)),
	}


func spawn_point_count() -> int:
	var rows: Variant = _spawns().get("spawns", [])
	return (rows as Array).size() if rows is Array else 0


## `Flypoints` row [param index]: `{ landmark, spawn }`. The index is a `FLY_*` constant, which is what the
## fly map's cursor walks, not a landmark.
func flypoint(index: int) -> Dictionary:
	var rows: Variant = _spawns().get("flypoints", [])
	if not rows is Array or index < 0 or index >= (rows as Array).size():
		return {}
	var row: Variant = (rows as Array)[index]
	if not row is Dictionary:
		return {}
	return {
		"landmark": int((row as Dictionary).get("landmark", 0)),
		"spawn": int((row as Dictionary).get("spawn", 0)),
	}


func flypoint_count() -> int:
	var rows: Variant = _spawns().get("flypoints", [])
	return (rows as Array).size() if rows is Array else 0


## One imported priced or special mart list. The source keeps these lists apart from the indexed standard mart
## table because their prices and availability are handled by a different shop routine.
func world_mart_special(variant: StringName) -> Dictionary:
	var special: Variant = _marts().get("special", {})
	if not special is Dictionary:
		return {}
	var items: Variant = (special as Dictionary).get(String(variant), [])
	if not items is Array:
		return {}
	return {"variant": variant, "items": _coerce_service_value(items, PackedByteArray())}


func world_mart_count() -> int:
	var rows: Variant = _marts().get("marts", [])
	return (rows as Array).size() if rows is Array else 0


func world_phone_contact(index: int) -> Dictionary:
	return _service_row(_phone().get("contacts", []), index)


func world_special_phone_call(index: int) -> Dictionary:
	return _service_row(_phone().get("special_calls", []), index)


func world_phone_contact_count() -> int:
	return _service_rows_count(_phone().get("contacts", []))


func world_phone_metadata() -> Dictionary:
	return _coerce_service_dictionary(_phone().get("metadata", {}))


func world_phone_script(kind: StringName) -> Dictionary:
	var metadata: Dictionary = world_phone_metadata()
	var key: String = "just_talk_script" if kind == &"just_talk" else "out_of_area_script"
	return _coerce_service_dictionary(metadata.get(key, {}))


## One audio record by the number the caller spells it with. A Generation 2 cache is indexed directly; a
## Generation 1 cache takes the same number as a role and answers with the sound id that plays it, which is
## the one seam every Crystal-numbered request in the tree passes through.
func world_audio(kind: StringName, index: int) -> Dictionary:
	if generation == RomRegistry.GEN1:
		return _gen1_role(kind, index)
	return _service_row(_audio().get(String(kind), []), index, _blob("audio"))


func _gen1_role(kind: StringName, index: int) -> Dictionary:
	if kind == &"music":
		## Crystal's MUSIC_NONE is `_InitSound`, which is `PlaySound $ff` here.
		if index == 0:
			return {"index": 0, "bank": -1, "sound_id": Gen1SoundEngine.SFX_STOP_ALL_MUSIC}
		var role: Array = Gen1Layout.music_role(index)
		return {} if role.is_empty() else gen1_sound(int(role[0]), int(role[1]))
	var sound_id: int = Gen1Layout.sfx_role(index)
	return {} if sound_id < 0 else gen1_sound(-1, sound_id)


## One Generation 1 sound, named the way `PlaySound` names it. A bank below zero is `wAudioROMBank`: an effect
## plays out of whichever copy of the driver the game is already on, which is why the same request sounds
## different in battle.
func gen1_sound(bank: int, sound_id: int) -> Dictionary:
	if sound_id <= 0:
		return {}
	if sound_id == Gen1SoundEngine.SFX_STOP_ALL_MUSIC:
		return {"index": 0, "bank": bank, "sound_id": sound_id}
	var row: Dictionary = _gen1_audio_row(bank, sound_id)
	if row.is_empty():
		return {}
	row["sound_id"] = sound_id
	row["bank"] = bank
	return row


## One of Yellow's `PikachuCriesPointerTable` clips, empty elsewhere.
func gen1_pikachu_cry(index: int) -> PackedByteArray:
	var rows: Variant = _audio().get("pikachu_cries", [])
	if not rows is Array or index < 0 or index >= (rows as Array).size():
		return PackedByteArray()
	var row: Variant = (rows as Array)[index]
	if not row is Dictionary:
		return PackedByteArray()
	return _payload_bytes(
		row if (row as Dictionary).has(RomCache.PAYLOAD_KEY) else (row as Dictionary).get("bytes", []),
		_blob("audio")
	)


## `Music_RivalAlternateStart` and its three siblings: the piece's record with the routine's own channel
## pointers, fade and wait on it.
func gen1_alternate_music(name: String) -> Dictionary:
	var rows: Variant = _audio().get("alternate_music", {})
	if not rows is Dictionary or not (rows as Dictionary).has(name):
		return {}
	var row: Dictionary = _coerce_service_dictionary((rows as Dictionary)[name], _blob("audio"))
	var record: Dictionary = gen1_sound(int(row.get("bank", -1)), int(row.get("id", -1)))
	if record.is_empty():
		return {}
	record["pointers"] = row.get("pointers", [])
	record["fade_frames"] = int(row.get("fade_frames", 0))
	record["delay_frames"] = int(row.get("delay_frames", 0))
	return record


func gen1_poke_flute() -> Dictionary:
	var channels: Variant = _audio().get("poke_flute", [])
	if not channels is Array or (channels as Array).size() < 3:
		return {}
	var record: Dictionary = gen1_sound(-1, Gen1Sfx.SFX_CAUGHT_MON)
	if record.is_empty():
		return {}
	record["channels"] = (channels as Array).duplicate()
	return record


## Every Generation 1 record of one kind, in the order the header tables walk: what a corpus sweep and the
## parity harness both iterate.
func gen1_audio_rows(kind: StringName) -> Array:
	var rows: Variant = _audio().get(String(kind), [])
	if not rows is Array:
		return []
	var out: Array = []
	for value: Variant in rows as Array:
		if value is Dictionary:
			out.append((value as Dictionary).duplicate(true))
	return out


func _gen1_audio_row(bank: int, sound_id: int) -> Dictionary:
	for kind: String in ["music", "sfx"]:
		var rows: Variant = _audio().get(kind, [])
		if not rows is Array:
			continue
		for value: Variant in rows as Array:
			if not value is Dictionary \
				or int((value as Dictionary).get("index", -1)) != sound_id:
				continue
			if bank >= 0 and int((value as Dictionary).get("bank", -1)) != bank:
				continue
			return (value as Dictionary).duplicate(true)
	return {}


## The audio banks a Generation 1 driver reads, or the wave samples and drum kits a Generation 2 one does.
## Every host that plays a record hands these across.
func audio_assets() -> Dictionary:
	if generation == RomRegistry.GEN1:
		return {
			"generation": RomRegistry.GEN1,
			"yellow": id == RomRegistry.YELLOW,
			"audio_banks": _coerce_service_value(
				_audio().get("audio_banks", []), _blob("audio")
			),
		}
	return {
		"wave_samples": world_audio_asset(&"wave_samples"),
		"drumkits": world_audio_asset(&"drumkits"),
	}


func world_audio_pointer(kind: StringName, bank: int, address: int) -> Dictionary:
	var rows: Variant = _audio().get(String(kind), [])
	if not rows is Array:
		return {}
	for value: Dictionary in rows as Array:
		if int(value.get("bank", -1)) == bank and int(value.get("address", -1)) == address:
			return _coerce_service_dictionary(value, _blob("audio"))
	return {}


## `PokemonCries`' row for one species: which cry stream it plays and the `wCryPitch`/`wCryLength` it plays it
## at. An empty answer is a species outside the table, which is what a mod's own number is.
func mon_cry(number: int) -> Dictionary:
	var rows: Variant = _audio().get("mon_cries", [])
	number = species_like(number)
	if not rows is Array or number < 1 or number > (rows as Array).size():
		return {}
	var row: Variant = (rows as Array)[number - 1]
	if not row is Dictionary:
		return {}
	return {
		"index": int((row as Dictionary).get("index", 0)),
		"pitch": int((row as Dictionary).get("pitch", 0)),
		"length": int((row as Dictionary).get("length", 0)),
	}


## The cry one number plays, which is `PlayCry`'s own two steps: the `PokemonCries` row, then the stream it
## names, with the row's pitch and length carried on the record so `_PlayCry`'s modulation reaches the
## decoder.
func species_cry(number: int) -> Dictionary:
	var row: Dictionary = mon_cry(number)
	if row.is_empty():
		return {}
	## `GetCryData`: the cry column counts cries, and the id is `CRY_SFX_START` plus three times it because
	## every cry header is three channels long.
	var record: Dictionary = gen1_sound(
		-1, Gen1Layout.AUDIO_CRY_FIRST_ID + int(row["index"]) * 3
	) if generation == RomRegistry.GEN1 else world_audio(&"cries", int(row["index"]))
	if record.is_empty():
		return {}
	record["cry_pitch"] = int(row["pitch"])
	record["cry_length"] = int(row["length"])
	return record


func world_audio_asset(kind: StringName) -> Dictionary:
	var value: Variant = _audio().get(String(kind), {})
	return _coerce_service_dictionary(value, _blob("audio"))


func world_audio_asset_bytes(kind: StringName) -> PackedByteArray:
	return _payload_bytes(world_audio_asset(kind).get("bytes", []), _blob("audio"))


func world_service_counts() -> Dictionary:
	return {
		"menus": _menus().size(),
		"marts": world_mart_count(),
		"phone_contacts": world_phone_contact_count(),
		"music": _service_rows_count(_audio().get("music", [])),
		"sfx": _service_rows_count(_audio().get("sfx", [])),
		"cries": _service_rows_count(_audio().get("cries", [])),
	}


## One standard-script entry by its source table index. The pointer is retained for diagnostics, while the
## bounded bytes keep the runtime independent of ROMs.
func world_standard_script(index: int) -> Dictionary:
	var value: Variant = _standard_scripts().get(str(index), {})
	if not value is Dictionary:
		return {}
	var entry: Dictionary = (value as Dictionary).duplicate(true)
	entry["bank"] = int(entry.get("bank", -1))
	entry["address"] = int(entry.get("address", -1))
	entry["data"] = _payload_bytes(entry, _blob("standard_scripts")) if entry.has("payload") \
		else _payload_bytes(entry.get("bytes", []), _blob("standard_scripts"))
	return entry


func world_text(bank: int, address: int) -> PackedByteArray:
	return _payload_bytes(
		_text().get(Gen2WorldScript.pointer_key(bank, address), []), _blob("text")
	)


## One map dialogue, decoded, with any mod wording folded in. Every runtime reader of a box takes this; the
## three reading a NAME stay on the bytes.
func world_text_string(bank: int, address: int, context: Dictionary = {}) -> Dictionary:
	if generation == RomRegistry.GEN3: # The ROM offset in bank 0, [param context] by the placeholders' own names.
		var row: Dictionary = world_script_data("texts", address)
		return {"ok": not row.is_empty(), "text": Gen3Text.expand_placeholders(Gen3Text.decode_fixed(id, PackedByteArray(row.get("bytes", [])), 0, 0xFFFF), context)}
	var decoded: Dictionary = Gen2TextStream.decode(world_text(bank, address), 0, context)
	if not bool(decoded.get("ok", false)) or _text_overlay == null \
		or _text_overlay.is_empty():
		return decoded
	var name: String = Gen2TextOverlay.world_name(bank, address)
	var replaced: String = _text_overlay.resolve(
		Gen2TextOverlay.RUN_WORLD, name, String(decoded.get("text", ""))
	)
	if replaced != String(decoded.get("text", "")):
		decoded["text"] = Gen2TextStream.fill_context(replaced, context)
	return decoded


func world_movement(bank: int, address: int) -> PackedByteArray:
	return _payload_bytes(
		_movements().get(Gen2WorldScript.pointer_key(bank, address), []), _blob("movements")
	)


## The decoded `cmdqueue` a `writecmdqueue` at this pointer writes. Empty when the cartridge has none there,
## which is every map but two.
func world_command_queue(bank: int, address: int) -> Dictionary:
	var value: Variant = _command_queues().get(
		Gen2WorldScript.pointer_key(bank, address), {}
	)
	return (value as Dictionary).duplicate(true) if value is Dictionary else {}


## One decoded tileset's metatile and collision tables, or null if absent.
func world_tileset(number: int) -> Gen2WorldTileset:
	return _tilesets().get(number, null)


func world_tileset_count() -> int:
	return _tilesets().size()


## One normal encounter record by method and map group/number. The runtime names the water method "surf" while
## the cache keeps the cartridge table's "water" name.
func world_encounter(method: StringName, group: int, number: int, variant: int = 0) -> Dictionary:
	if generation >= RomRegistry.GEN4:
		var own: Dictionary = Gen4Code.part(&"encounters", generation).row(self, method, number, variant) if group == 0 else {}
		return _overlaid(Gen2ContentOverlay.KIND_ENCOUNTER, Gen2ContentOverlay.encounter_number(method, group, number, variant, true), own)
	var table_name: String = "water" if method == &"surf" else String(method)
	var table: Variant = _encounters().get(table_name, {})
	if not table is Dictionary:
		return {}
	var value: Variant = (table as Dictionary).get("%d:%d" % [group, number], {})
	if variant != 0 and generation != RomRegistry.GEN3:
		return {}
	var row: Dictionary = value.duplicate(true) if value is Dictionary else {}
	if generation == RomRegistry.GEN3:
		row = _service_row(value, variant) if method != &"swarm_grass" else Gen3Television.swarm_record(self, group, number)
	return _overlaid(
		Gen2ContentOverlay.KIND_ENCOUNTER,
		Gen2ContentOverlay.encounter_number(method, group, number, variant),
		row
	)


func world_encounter_sites() -> Array[Dictionary]: # What [method world_encounter] answers for, as `{method, group, number, variant}`.
	if generation >= RomRegistry.GEN4:
		return Gen4Code.part(&"encounters", generation).sites(self)
	var out: Array[Dictionary] = []
	for method: StringName in Gen2ContentOverlay.ENCOUNTER_METHODS:
		var keys: Array = (_encounters().get("water" if method == &"surf" else String(method), {}) as Dictionary).keys()
		if generation == RomRegistry.GEN3 and method == &"swarm_grass":
			keys = Gen3Television.swarm_maps(self).map(func(number: int) -> String: return "0:%d" % number)
		for key: String in keys:
			var at: PackedStringArray = key.split(":")
			for variant: int in maxi(world_encounter_variant_count(method, int(at[0]), int(at[1])), 1):
				out.append({"method": method, "group": int(at[0]), "number": int(at[1]), "variant": variant})
	return out


## GBA's Altering Cave holds nine sets under one map identity, and a map of Generation 5 up to four seasons.
func world_encounter_variant_count(method: StringName, group: int, number: int) -> int:
	if generation == RomRegistry.GEN5 and method != &"swarm_grass":
		return Gen4Code.part(&"encounters", generation).variants(self, number) if not world_encounter(method, group, number).is_empty() else 0
	if generation >= RomRegistry.GEN4:
		return int(not world_encounter(method, group, number).is_empty())
	var table: Dictionary = _encounters().get("water" if method == &"surf" else String(method), {})
	var value: Variant = table.get("%d:%d" % [group, number], {})
	return _service_rows_count(value) if generation == RomRegistry.GEN3 else (0 if value.is_empty() else 1)


## One region's normal encounter table, in the cartridge's own row order, which is what `FindNest` walks.
## [param region] is `"johto"` or `"kanto"`; each row carries the `"map"` key its group and number were merged
## under.
func world_encounter_region_rows(method: StringName, region: String) -> Array:
	var table: Variant = _encounters().get("water" if method == &"surf" else String(method), {})
	if not table is Dictionary:
		return []
	var out: Array = []
	for map_key: String in table as Dictionary:
		var row: Variant = (table as Dictionary)[map_key]
		if row is Dictionary and String((row as Dictionary).get("region", "")) == region:
			var pair: PackedStringArray = map_key.split(":")
			out.append(_overlaid(
				Gen2ContentOverlay.KIND_ENCOUNTER,
				Gen2ContentOverlay.encounter_number(
					method, int(pair[0]), int(pair[1]) if pair.size() > 1 else -1
				),
				(row as Dictionary).duplicate(true)
			))
	return out


## `ItemUseOldRod`'s pair and `GoodRodMons`' two, as fishing groups above every `SuperRodData` row so a mod
## patches them the way it patches a Super Rod group.
const PP_UPS_MAX: int = 3
const PP_UP_STEP_MAX: int = 7
const GEN1_OLD_ROD_GROUP: int = 0x100
const GEN1_GOOD_ROD_GROUP: int = 0x101
const GEN1_ROD_GROUPS: Dictionary = {
	GEN1_OLD_ROD_GROUP: Gen2WorldEncounter.METHOD_OLD_ROD,
	GEN1_GOOD_ROD_GROUP: Gen2WorldEncounter.METHOD_GOOD_ROD,
}


## One imported fishing group, indexed by the source map-header value. Group zero is the cartridge's
## no-fishing sentinel.
func world_fishing_group(group: int) -> Dictionary:
	if group < 1:
		return {}
	if GEN1_ROD_GROUPS.has(group):
		if generation != RomRegistry.GEN1:
			return {}
		return _overlaid(Gen2ContentOverlay.KIND_FISHING, group, {
			"slots": Gen1Layout.rod_slots(GEN1_ROD_GROUPS[group]),
		})
	var fishing: Variant = _encounters().get("fishing", {})
	if not fishing is Dictionary:
		return {}
	var groups: Variant = (fishing as Dictionary).get("groups", [])
	if not groups is Array or group > (groups as Array).size():
		return {}
	var value: Variant = (groups as Array)[group - 1]
	return _overlaid(
		Gen2ContentOverlay.KIND_FISHING, group,
		value.duplicate(true) if value is Dictionary else {}
	)


## [method world_fishing_group]'s groups from 1, without [constant GEN1_ROD_GROUPS].
func world_fishing_group_count() -> int:
	var fishing: Variant = _encounters().get("fishing", {})
	var groups: Variant = (fishing as Dictionary).get("groups", []) if fishing is Dictionary else []
	return (groups as Array).size() if groups is Array else 0


## Generation 1's `SuperRodData` index: the one-based fishing group a map is named by, or zero for a map no
## row names, which is `ReadSuperRodData`'s own "no fish on this map". [method world_fishing_group] reads the
## group itself.
func world_fishing_map(map_number: int) -> int:
	var fishing: Variant = _encounters().get("fishing", {})
	if not fishing is Dictionary:
		return 0
	var maps: Variant = (fishing as Dictionary).get("maps", {})
	return int((maps as Dictionary).get(str(map_number), 0)) if maps is Dictionary else 0


## The twenty-two day/night fishing substitutions used by entries whose species byte is zero in the cartridge
## stream.
func world_fishing_time_groups() -> Array:
	var fishing: Variant = _encounters().get("fishing", {})
	if not fishing is Dictionary:
		return []
	var groups: Variant = (fishing as Dictionary).get("time_groups", [])
	if not groups is Array:
		return []
	return _overlaid_rows(Gen2ContentOverlay.KIND_FISHING_TIME, groups as Array)


func world_roaming_maps() -> Array:
	var roaming: Variant = _encounters().get("roaming", {})
	if not roaming is Dictionary:
		return []
	var maps: Variant = (roaming as Dictionary).get("maps", [])
	return maps.duplicate(true) if maps is Array else []


func world_roaming_mons() -> Array:
	if generation == RomRegistry.GEN3:
		return _overlaid_rows(Gen2ContentOverlay.KIND_ROAMING, Gen3Roamer.MONS[id])
	if generation >= RomRegistry.GEN4:
		return _overlaid_rows(Gen2ContentOverlay.KIND_ROAMING, Gen4Code.part(&"roamers", generation).own(self))
	var roaming: Variant = _encounters().get("roaming", {})
	if not roaming is Dictionary:
		return []
	var mons: Variant = (roaming as Dictionary).get("mons", [])
	if not mons is Array:
		return []
	return _overlaid_rows(Gen2ContentOverlay.KIND_ROAMING, mons as Array)


## GetTreeMonSet against TreeMonMaps or RockMonMaps: the treemon set number for a map, or 0 for a map neither
## table names. Set 0 is TREEMON_SET_NONE, which GetTreeMons refuses anyway, so a miss and a NONE row answer
## alike.
func treemon_set_for_map(group: int, number: int, rock: bool = false) -> int:
	if generation == RomRegistry.GEN4:
		return number if not rock and not Gen4Code.of(&"gen4/gen4_encounter_tables").trees(self, number).is_empty() else 0
	var treemons: Variant = _encounters().get("treemons", {})
	if not treemons is Dictionary:
		return 0
	var rows: Variant = (treemons as Dictionary).get("rock_maps" if rock else "tree_maps", [])
	if not rows is Array:
		return 0
	for row: Variant in rows as Array:
		if not row is Dictionary:
			continue
		if int((row as Dictionary).get("map_group", 0)) == group \
			and int((row as Dictionary).get("map_number", 0)) == number:
			return int((row as Dictionary).get("set", 0))
	return 0


## How many treemon sets this cartridge imported, which is what a caller walking them needs: Gold and Silver
## ship six and Crystal nine.
func treemon_set_count() -> int:
	var treemons: Variant = _encounters().get("treemons", {})
	if not treemons is Dictionary:
		return 0
	var sets: Variant = (treemons as Dictionary).get("sets", [])
	return (sets as Array).size() if sets is Array else 0


## GetTreeMons: one set's common and rare tables by set number. The caller applies the profile's own set limit
## first; this answers the raw table.
func treemon_set(index: int) -> Dictionary:
	if generation == RomRegistry.GEN4: # A map's, `secret` trees beside the other two.
		return _overlaid(Gen2ContentOverlay.KIND_TREEMON, index, Gen4Code.of(&"gen4/gen4_encounter_tables").trees(self, index))
	var treemons: Variant = _encounters().get("treemons", {})
	if not treemons is Dictionary:
		return {}
	var sets: Variant = (treemons as Dictionary).get("sets", [])
	if not sets is Array or index < 0 or index >= (sets as Array).size():
		return {}
	var value: Variant = (sets as Array)[index]
	return _overlaid(
		Gen2ContentOverlay.KIND_TREEMON, index,
		value.duplicate(true) if value is Dictionary else {}
	)


## `ContestMons`, the eleven `%, species, min, max` rows `ChooseWildEncounter_BugContest` walks. All three
## cartridges ship the same table.
func bug_contest_mons() -> Array:
	if generation == RomRegistry.GEN4:
		return _overlaid_rows(Gen2ContentOverlay.KIND_BUG_CONTEST, Gen4Code.of(&"gen4/gen4_encounter_tables").contest(self))
	return _bug_contest_table("mons")


## `BugContestantPointers`' ten AI contestants, each `db class, id` and three `dbw mon, score` placings. The
## player's own entry zero is not among them.
func bug_contestants() -> Array:
	return _bug_contest_table("contestants")


func _bug_contest_table(key: String) -> Array:
	var contest: Variant = _encounters().get("bug_contest", {})
	if not contest is Dictionary:
		return []
	var value: Variant = (contest as Dictionary).get(key, [])
	if not value is Array:
		return []
	## Only the mon rows are patchable. A contestant is a trainer and its three placings are the judging's own
	## scores, which a wild shuffle has no say in.
	if key != "mons":
		return (value as Array).duplicate(true)
	return _overlaid_rows(Gen2ContentOverlay.KIND_BUG_CONTEST, value as Array)


## A table stored as an ARRAY of rows, each row overlaid under its own index. The map tables are dictionaries
## keyed by a coordinate and go through [method _overlaid]; these four are lists and the index IS the number.
func _overlaid_rows(kind: StringName, rows: Array) -> Array:
	var out: Array = []
	for index: int in rows.size():
		var row: Variant = rows[index]
		out.append(_overlaid(
			kind, index, row.duplicate(true) if row is Dictionary else {}
		))
	return out


## CheckSleepingTreeMon's list for one time of day. Empty on Gold and Silver, which import no such lists
## because pokegold ships none.
func asleep_treemons(time_of_day: int) -> Array:
	var treemons: Variant = _encounters().get("treemons", {})
	if not treemons is Dictionary:
		return []
	var asleep: Variant = (treemons as Dictionary).get("asleep", {})
	if not asleep is Dictionary:
		return []
	var key: String = Gen2WorldTreemon.asleep_list_key(time_of_day)
	var value: Variant = (asleep as Dictionary).get(key, [])
	if not value is Array:
		return []
	# Restored to integers because JSON reads them back as floats, and this is the one treemon list a caller
	# searches by value rather than by index.
	var numbers: Array[int] = []
	for entry: Variant in value as Array:
		numbers.append(int(entry))
	return numbers


func world_encounter_count(method: StringName) -> int:
	var table_name: String = "water" if method == &"surf" else String(method)
	var table: Variant = _encounters().get(table_name, {})
	return (table as Dictionary).size() if table is Dictionary else 0


## One battle animation region: the cached bytes plus the bank and address the cartridge holds them at, so an
## in-bank pointer resolves by subtraction. [param name] is `scripts`, `objects`, `framesets` or `oam_sets` on
## a Generation 2 cache and the single `anims` on a Generation 1 one, whose four tables share a bank and are
## reached through [method battle_anim_table]. Answers [code]{ bank, address, count, data }[/code], empty when
## the section is absent or the name is not one the cache holds.
func battle_anim_region(name: StringName) -> Dictionary:
	var value: Variant = _battle_anims().get(String(name), null)
	if not value is Dictionary:
		return {}
	var region: Dictionary = value
	return {
		"bank": int(region.get("bank", -1)),
		"address": int(region.get("address", -1)),
		"count": int(region.get("count", 0)),
		"data": _payload_bytes(region, _blob("battle_anims")),
	}


## Where one animation's script starts, as the cartridge addresses it, or -1 when the index is outside
## `BattleAnimations`. The table is the first bytes of the scripts region, so this reads it rather than a
## copy: index 0 is `BattleAnim_Dummy` and the rest are move numbers.
func battle_anim_address(index: int) -> int:
	var region: Dictionary = battle_anim_region(&"scripts")
	if region.is_empty() or index < 0 or index >= int(region["count"]):
		return -1
	var data: PackedByteArray = region["data"]
	var at: int = index * 2
	if at + 2 > data.size():
		return -1
	return data[at] | (data[at + 1] << 8)


## Where one of the Generation 1 animation layer's tables stands inside the `anims` region: `subanims`,
## `frame_blocks` or `base_coords`. -1 on a Generation 2 cache, which gives each table a region of its own.
func battle_anim_table(name: StringName) -> int:
	var value: Variant = _battle_anims().get("tables", null)
	if not value is Dictionary:
		return -1
	return int((value as Dictionary).get(String(name), -1))


## `SpecialEffectPointers`' ids, which is every special effect a Generation 1 animation may name. Empty on a
## Generation 2 cache.
func battle_anim_special_effects() -> PackedInt32Array:
	var value: Variant = _battle_anims().get("special_effects", null)
	var out := PackedInt32Array()
	if value is Array:
		for effect: Variant in value as Array:
			out.append(int(effect))
	return out


## `FallingObjects_DeltaXs` and the bytes past it two of Petal Dance's objects read as their own drift; see
## [constant Gen1Layout.FALLING_DELTA_BYTES]. Empty on a Generation 2 cache.
func battle_anim_falling_deltas() -> PackedInt32Array:
	var value: Variant = _battle_anims().get("falling_deltas", null)
	var out := PackedInt32Array()
	if value is Array:
		for byte: Variant in value as Array:
			out.append(int(byte))
	return out


## `BattleAnimSineWave` as its own 64 cartridge bytes, or empty when the section is absent. Thirty-two
## little-endian words, read rather than computed.
func battle_anim_sine() -> PackedByteArray:
	var value: Variant = _battle_anims().get("sine", null)
	if not value is Dictionary:
		return PackedByteArray()
	return _payload_bytes(value, _blob("battle_anims"))


## One `battleanimobj` row as [code]{ flags, y_fix, frameset, function, palette, gfx }[/code], empty when the
## index is outside `BattleAnimObjects`.
func battle_anim_object(index: int) -> Dictionary:
	var region: Dictionary = battle_anim_region(&"objects")
	if region.is_empty() or index < 0 or index >= int(region["count"]):
		return {}
	var data: PackedByteArray = region["data"]
	var at: int = index * Gen2Layout.BATTLE_ANIM_OBJECT_SIZE
	if at + Gen2Layout.BATTLE_ANIM_OBJECT_SIZE > data.size():
		return {}
	return {
		"flags": data[at + Gen2BattleAnimImporter.OBJECT_FLAGS],
		"y_fix": data[at + Gen2BattleAnimImporter.OBJECT_Y_FIX],
		"frameset": data[at + Gen2BattleAnimImporter.OBJECT_FRAMESET],
		"function": data[at + Gen2BattleAnimImporter.OBJECT_FUNCTION],
		"palette": data[at + Gen2BattleAnimImporter.OBJECT_PALETTE],
		"gfx": data[at + Gen2BattleAnimImporter.OBJECT_GFX],
	}


## One `AnimObjGFX` row as [code]{ tiles, bank, address, sheet }[/code]. `sheet` is false for the three rows
## that name no graphics: index 0, which no `anim_*gfx` reaches, and the two `NULL` rows the battler-graphics
## commands fill in from the battler's own pic.
func battle_anim_gfx(index: int) -> Dictionary:
	var rows: Variant = _battle_anims().get("object_gfx", [])
	if not rows is Array or index < 0 or index >= (rows as Array).size():
		return {}
	var row: Variant = (rows as Array)[index]
	if not row is Dictionary:
		return {}
	return {
		"tiles": int((row as Dictionary).get("tiles", 0)),
		"bank": int((row as Dictionary).get("bank", 0)),
		"address": int((row as Dictionary).get("address", 0)),
		"sheet": bool((row as Dictionary).get("sheet", false)),
	}


func battle_anim_gfx_count() -> int:
	var rows: Variant = _battle_anims().get("object_gfx", [])
	return (rows as Array).size() if rows is Array else 0


## Indexed pixels for one decompressed `AnimObjGFX` sheet, loaded on demand.
func battle_anim_gfx_indices(index: int) -> PackedByteArray:
	var key: String = "battle_anim_gfx/%d" % index
	if _indices.has(key):
		return _indices[key]
	var data: PackedByteArray = RomCache.read_indices(
		RomCache.battle_anim_gfx_path(directory, index)
	)
	_indices[key] = data
	return data


## Metadata for one cartridge overworld sprite, indexed by the source sprite number. Sprite number zero is
## reserved for no sprite by the cartridge.
func overworld_sprite(number: int) -> Gen2WorldSprite:
	if generation == RomRegistry.GEN3:
		return null if world_object_graphics(number).is_empty() else Gen2WorldSprite.from_object_graphics(number)
	var row: Dictionary = _entry(_sprites(), number - 1)
	return Gen2WorldSprite.from_cache(row) if not row.is_empty() else null


func overworld_sprite_count() -> int:
	return _sprites().size()


func overworld_sprite_indices(number: int) -> PackedByteArray:
	var key: String = "overworld_sprites/%d" % number
	if _indices.has(key):
		return _indices[key]
	var data: PackedByteArray = RomCache.read_indices(
		RomCache.overworld_sprite_path(directory, number)
	)
	_indices[key] = data
	return data


## One of the sprites the engine draws over the map rather than as an object, by the name
## `data/sprites/emotes.asm` or `Gen2WorldImporter.FIELD_MOVE_SHEETS` gives it: { tiles, vtile, indices,
## colors }, empty when the cache lacks it. `colors` is only on the heal machine, which is the one sheet that
## brings its own palette instead of wearing an overworld one.
func overworld_effect(name: String) -> Dictionary:
	for row: Variant in _overworld_effect_records():
		if not row is Dictionary or String((row as Dictionary).get("name", "")) != name:
			continue
		var record: Dictionary = row as Dictionary
		var colors: PackedColorArray = PackedColorArray()
		for packed: Variant in (record.get("colors", []) as Array):
			colors.append(PokePalette.from_packed(int(packed)))
		return {
			"name": name,
			"tiles": int(record.get("tiles", 0)),
			"vtile": int(record.get("vtile", 0)),
			"colors": colors,
			"indices": _payload_bytes(
				record if record.has(RomCache.PAYLOAD_KEY) else record.get("bytes", []),
				_blob("overworld_effects"),
			),
		}
	return {}


func overworld_icon(icon_number: int) -> Gen2WorldSprite:
	if RomRegistry.is_ds(generation): # [method NdsWorldAPI.look]'s numbers.
		return Gen2WorldSprite.from_mon_icon(icon_number, generation) if icon_number > 0 else null
	if icon_number <= 0 or icon_number > (gen3_assets(&"mon").bytes("icon_palette_indices").size() - 1 if generation == RomRegistry.GEN3 else Gen2Layout.MON_ICON_COUNT):
		return null
	return Gen2WorldSprite.from_mon_icon(icon_number, generation)


func overworld_icon_indices(icon_number: int) -> PackedByteArray:
	var key: String = "overworld_icons/%d" % icon_number
	if _indices.has(key):
		return _indices[key]
	var data: PackedByteArray = RomCache.read_indices(
		RomCache.overworld_icon_path(directory, icon_number)
	)
	_indices[key] = data
	return data


## `ReadMonMenuIcon`: the icon a species is drawn with in a party menu, or zero when the cache does not hold
## the table. Its `cp EGG` is [param egg], which this save model carries beside a real species rather than as
## species $fd. A mod species numbered past the cartridge's own range has no row in the imported table, so its
## own row names one of the cartridge's icons instead; a mod that supplied indices of its own answers zero
## here and is drawn through [method species_icon_indices].
func mon_menu_icon(species_number: int, egg: bool = false) -> int:
	if generation == RomRegistry.GEN3: # Icons go by internal species id there.
		return Gen3Layout.SPECIES_EGG if egg else gen3_species_id(species_number)
	if egg:
		return Gen2Layout.ICON_EGG
	var icon: Variant = species(species_number).get("icon", null)
	if icon is int or icon is float:
		if int(icon) > 0 and int(icon) <= Gen2Layout.MON_ICON_COUNT:
			return int(icon)
	var table: PackedByteArray = mon_menu_icon_table()
	if species_number < 1 or species_number > table.size():
		return 0
	return table[species_number - 1]


## The two-frame strip a species is drawn with in a party menu: the cartridge icon [method mon_menu_icon]
## names, or a mod's own indices where it supplied them. Empty when neither exists, which is what a menu draws
## no icon for.
func species_icon_indices(species_number: int, egg: bool = false) -> PackedByteArray:
	if not egg:
		var icon: Variant = species(species_number).get("icon", null)
		if icon is Dictionary:
			var indices: Variant = (icon as Dictionary).get("indices", null)
			if indices is PackedByteArray:
				return indices
	return overworld_icon_indices(mon_menu_icon(species_number, egg))


func mon_menu_icon_table() -> PackedByteArray:
	var key: String = "overworld_icons/species"
	if _indices.has(key):
		return _indices[key]
	var data: PackedByteArray = RomCache.read_indices(RomCache.mon_menu_icons_path(directory))
	_indices[key] = data
	return data


## `HeldItemIcons`, two tiles' worth of colour indices: the mail marker and the item one, in that order.
func held_item_icon_indices() -> PackedByteArray:
	var key: String = "overworld_icons/held_item"
	if _indices.has(key):
		return _indices[key]
	var data: PackedByteArray = RomCache.read_indices(RomCache.held_item_icon_path(directory))
	_indices[key] = data
	return data


## One of `PartyMenuOBPals`' two palettes, colour 0 first. Colour 0 is an object palette's transparent index;
## the caller decides that, not this.
func party_menu_icon_palette(index: int = 0) -> PackedColorArray:
	var palettes: Array = _party_menu_icon_palettes()
	if index < 0 or index >= palettes.size() or not palettes[index] is Array:
		return PackedColorArray()
	var out := PackedColorArray()
	for packed: Variant in palettes[index] as Array:
		out.append(PokePalette.from_packed(int(packed)))
	return out


## One of the eight overworld object palette kinds for a time-of-day group. The source's palette override bit
## selects the same eight rows while marking that the object event, rather than the sprite table, supplied the
## choice.
func overworld_sprite_palette(palette_index: int, time_of_day: int) -> PackedColorArray:
	var group: int = clampi(time_of_day, 0, 3) * Gen2Layout.OVERWORLD_SPRITE_PALETTE_COUNT \
		+ (palette_index & (Gen2Layout.OVERWORLD_SPRITE_PALETTE_COUNT - 1))
	if group < 0 or group >= _sprite_palettes().size():
		return PackedColorArray()
	var raw: Variant = _sprite_palettes()[group]
	if not raw is Array:
		return PackedColorArray()
	var out := PackedColorArray()
	for packed: Variant in raw as Array:
		out.append(PokePalette.from_packed(int(packed)))
	return out


## One of the cartridge's four-colour background palette groups. Decoded once and kept: there are forty-two
## groups, they never change, and the overworld asks for them again every time an animated tile redraws the
## atlas.
func world_palette(number: int) -> PackedColorArray:
	if _decoded_palettes.has(number):
		return _decoded_palettes[number]
	var out := PackedColorArray()
	if number < 0 or number >= _palettes().size():
		return out
	var raw: Variant = _palettes()[number]
	if not raw is Array:
		return out
	for packed: Variant in raw as Array:
		out.append(PokePalette.from_packed(int(packed)))
	_decoded_palettes[number] = out
	return out


## `LoadSpecialMapPalette`'s eight, or nothing for a tileset with no set and for the INDOOR Hall of Fame
## sharing `TILESET_ICE_PATH`.
func special_map_palettes(tileset: int, environment: int) -> Array:
	var index: int = Gen2Layout.SPECIAL_PALETTE_TILESETS.find(tileset)
	if index < 0:
		return []
	if tileset == Gen2Layout.SPECIAL_PALETTE_ICE_PATH \
		and (environment & 0x07) == Gen2Layout.SPECIAL_PALETTE_ENVIRONMENT_INDOOR:
		return []
	var base: int = Gen2Layout.SPECIAL_PALETTE_BASE + index * 8
	if base + 8 > _palettes().size():
		return []
	var out: Array = []
	for slot: int in 8:
		out.append(world_palette(base + slot))
	return out


## The three tilesets `home/map.asm` gates `LoadMapGroupRoof` on: "These tilesets support dynamic per-mapgroup
## roof tiles." Every other tileset owns tiles $0A..$12 itself, so writing a roof over them is the map's own
## art destroyed. pokegold ships no `TilesetBattleTowerOutside` and its gate is the two Johto rows alone,
## which is also why every tileset past index 3 sits one lower there; the numbers below are each pin's own.
const ROOF_TILESETS: Array[int] = [0x01, 0x02, 0x04]
const ROOF_TILESETS_GOLD_SILVER: Array[int] = [0x01, 0x02]


## The roof [param map] is drawn with, or -1 for a map that takes none. This is `MapGroupRoofs` behind
## `home/map.asm`'s own tileset gate, and it is the one question both readers of a roof ask, so neither can
## apply one to an indoor map: the bedroom, every house, every gym and every Pokemon Center in a roofed group
## had tiles $0A..$12 of their own art overwritten with roof shingles.
func map_roof(map: Gen2WorldMap, tileset: Gen2WorldTileset) -> int:
	if map == null or tileset == null:
		return -1
	var roofed: Array[int] = ROOF_TILESETS if Gen2WorldState.is_crystal_profile(self) \
		else ROOF_TILESETS_GOLD_SILVER
	if tileset.number not in roofed:
		return -1
	return map_group_roof(map.group)


## `MapGroupRoofs`: which of the five roof runs a map group draws, or -1 for a group whose maps have no roof
## tiles of their own. `_LoadMapPals` reads this off `wMapGroup` alone, which is why the tileset gate is
## [method map_roof]'s and not this one's.
func map_group_roof(map_group: int) -> int:
	var groups: Variant = _roofs().get("groups", [])
	if not groups is Array or map_group < 0 or map_group >= (groups as Array).size():
		return -1
	var value: int = int((groups as Array)[map_group])
	return -1 if value == 0xFF else value


## One roof run as an eight-row index strip, the shape a tileset's own tiles come in, so [constant
## Gen2Layout.ROOF_TILES] tiles can be written straight over `vTiles2 tile $0a`.
func roof_tile_indices(roof: int) -> PackedByteArray:
	var tiles: Variant = _roofs().get("tiles", [])
	if not tiles is Array or roof < 0 or roof >= (tiles as Array).size():
		return PackedByteArray()
	var raw: Variant = (tiles as Array)[roof]
	if not raw is Array:
		return PackedByteArray()
	var out := PackedByteArray()
	out.resize((raw as Array).size())
	for index: int in out.size():
		out[index] = int((raw as Array)[index]) & 0xFF
	return out


## A map group's two roof colours, which stand in for colours 1 and 2 of `PAL_BG_ROOF`. `_LoadMapPals` walks
## four bytes forward for NITE and DARKNESS, so [param night] is the second pair rather than a third row.
func roof_palette(map_group: int, night: bool) -> PackedColorArray:
	var palettes: Variant = _roofs().get("palettes", [])
	var out := PackedColorArray()
	if not palettes is Array or map_group < 0 or map_group >= (palettes as Array).size():
		return out
	var raw: Variant = (palettes as Array)[map_group]
	if not raw is Array or (raw as Array).size() < 4:
		return out
	var at: int = 2 if night else 0
	for index: int in 2:
		out.append(PokePalette.from_packed(int((raw as Array)[at + index])))
	return out


## `LoadMapGroupRoof`, which runs on every map load whatever the environment is: a map group's nine roof tiles
## are copied over `vTiles2 tile $0a`, so they replace whatever the tileset's own strip holds there. A group
## with no roof (`cp -1 / ret z`) is handed its strip back unchanged. [param roof] is [method
## map_group_roof]'s answer, passed in rather than a map, because the overworld's animated strip goes through
## here on every pass that rotates a tile and the group is already resolved by then.
func roofed_tile_indices(
	indices: PackedByteArray, roof: int, tile_count: int
) -> PackedByteArray:
	if roof < 0:
		return indices
	var tiles: PackedByteArray = roof_tile_indices(roof)
	var roof_width: int = Gen2Layout.ROOF_TILES * PokeTiles.TILE_WIDTH
	var width: int = tile_count * PokeTiles.TILE_WIDTH
	var left: int = Gen2Layout.ROOF_VRAM_TILE * PokeTiles.TILE_WIDTH
	if tiles.size() < roof_width * PokeTiles.TILE_HEIGHT \
		or indices.size() < width * PokeTiles.TILE_HEIGHT or left + roof_width > width:
		return indices
	var out: PackedByteArray = indices.duplicate()
	for y: int in PokeTiles.TILE_HEIGHT:
		for x: int in roof_width:
			out[y * width + left + x] = tiles[y * roof_width + x]
	return out


## The strip a map is actually drawn from: its tileset's own tiles with its map group's roof over them. Every
## static reader of a map's tiles goes through this so none of them can forget the roof.
func map_tile_indices(map: Gen2WorldMap, tileset: Gen2WorldTileset) -> PackedByteArray:
	if map == null or tileset == null:
		return PackedByteArray()
	return roofed_tile_indices(
		world_tileset_indices(tileset.number), map_roof(map, tileset), tileset.tile_count
	)


## Raw 2bpp frames embedded in the cartridge's animation routines.
func world_animation_asset(name: String) -> PackedByteArray:
	var raw: Variant = _animation_assets().get(name, [])
	if not raw is Array:
		return PackedByteArray()
	var out := PackedByteArray()
	out.resize((raw as Array).size())
	for index: int in out.size():
		out[index] = int((raw as Array)[index])
	return out


## Indexed 2bpp pixels for one tileset's overworld tiles, loaded on demand. The strip is [constant
## Gen2Layout.TILESET_TILE_COUNT] tiles wide and is indexed by the metatile byte itself, so both graphics
## blocks are addressable; see that constant for what sits where.
func world_tileset_indices(number: int) -> PackedByteArray:
	var key: String = "world_tiles/%d" % number
	if _indices.has(key):
		return _indices[key]
	var data: PackedByteArray = RomCache.read_indices(RomCache.world_tile_path(directory, number))
	_indices[key] = data
	return data


## `LoadMonFrontSprite`'s cost for one species, off its own picture; see [method Gen1Layout.pic_load_frames].
## Zero outside Generation 1.
func gen1_pic_load_frames(number: int) -> int:
	var entry: Dictionary = species(number)
	if generation != RomRegistry.GEN1 or not entry.has("front_tiles"):
		return 0
	var tiles: Array = entry["front_tiles"]
	return Gen1Layout.pic_load_frames(
		int(tiles[0]) * int(tiles[1]), int(entry.get("front_bytes", 0))
	)


## A Generation 1 internal index as the dex number the cache speaks, off the `index` each species row keeps; 0
## for a slot no species stands in.
func gen1_dex_of_index(index: int) -> int:
	for number: int in range(1, species_count() + 1):
		if int(species(number).get("index", -1)) == index:
			return number
	return 0


## One species by Pokédex number, or an empty Dictionary if there is no such number. Out of range is a
## question, not a crash: a mod may well ask.
func species(number: int) -> Dictionary:
	if number >= Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER and generation == RomRegistry.GEN3:
		return gen3_added(number).species(number)
	var row: Dictionary = _content(Gen2ContentOverlay.KIND_SPECIES, _species, number)
	if row.is_empty() and RomRegistry.is_ds(generation) and number >= Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER:
		return Gen2ContentOverlay.UNKNOWN_LATE_SPECIES.merged(Gen2ContentOverlay.late_species(generation))
	if row.is_empty() and generation == RomRegistry.GEN5:
		return Gen4Code.of(&"gen5/gen5_records").prop(id, gen4_files(), number)
	return row


func has_species(number: int) -> bool: # Not one whose mod is gone.
	return not species(number).is_empty() and not species(number).has("unknown")


func species_like(number: int) -> int: # The cartridge's own, or the one whose voice a mod's has: 0 for none.
	return number if number <= _species.size() else int(species(number).get("like", 0))


## A species' level-up moves, in the cartridge's own order, as { level, move } with both coerced back to int.
## The order is not sorted and must not be: it decides which four moves a fresh Pokémon ends up with, and one
## species' list genuinely is out of order. See [Gen2Learnset], which is what turns this into an answer.
func learnset(number: int) -> Array:
	return _rows(species(number), "learnset", ["level", "move"])


## How a species evolves, as { method, parameter, condition, target }. Empty for the ones that do not.
## [code]method[/code] is one of the [code]Gen2Layout.EVOLVE_*[/code] constants and decides what
## [code]parameter[/code] means: a level, an item, a held item or a time of day. [code]condition[/code] is
## only ever set by [constant Gen2Layout.EVOLVE_STAT].
func evolutions(number: int) -> Array:
	return _rows(species(number), "evolutions", ["method", "parameter", "condition", "target"])


## The moves a species can inherit from its father, in `EggMovePointers`' own order. Empty for the 145 or 146
## species that inherit none, and for a mod species that named none. Move numbers alone: an egg move has no
## level, unlike a [method learnset] row. Which of them a hatched Pokémon actually knows is the breeding rule
## rather than this table: [method Gen2WorldDayCare.inherits_move] is that rule, and this is one of the three
## ways in it reads.
func egg_moves(number: int) -> Array[int]:
	var out: Array[int] = []
	for move_id: Variant in species(number).get("egg_moves", []):
		out.append(int(move_id))
	return out


## A species' Pokedex entry as { category, height, weight, pages }, or an empty Dictionary if there is no such
## number. [code]height[/code] and [code]weight[/code] are the cartridge's own numbers, not measurements: see
## [method RomImporter.read_dex_entry]. [code]pages[/code] is the pages in order, one on FireRed, LeafGreen
## and Emerald. It goes through [method species] so a mod that replaces a species replaces its dex entry too.
func dex_entry(number: int) -> Dictionary:
	var entry: Variant = species(number).get("dex", {})
	if not entry is Dictionary or (entry as Dictionary).is_empty():
		return {}
	var dex: Dictionary = entry
	var pages: PackedStringArray = PackedStringArray()
	for page: Variant in dex.get("pages", []):
		pages.append(String(page))
	return {
		"category": String(dex.get("category", "")),
		"height": int(dex.get("height", 0)),
		"weight": int(dex.get("weight", 0)),
		"pages": pages,
	}


## Every species number a mod defined, ascending, and empty when no mod did. Both dex order tables are
## cartridge data of exactly [constant Gen2Layout.SPECIES_COUNT] entries, so a mod row can only follow them;
## see [method Gen2Pokedex.order_by_mode].
func mod_species_numbers() -> Array[int]:
	if _overlay == null:
		return [] as Array[int]
	return _overlay.defined_numbers(Gen2ContentOverlay.KIND_SPECIES)


## data/pokemon/dex_order_new.asm, the order DEXMODE_NEW lists species in.
func dex_order_new() -> PackedInt32Array:
	return _dex_orders.get("new", PackedInt32Array())


## data/pokemon/dex_order_alpha.asm, the order DEXMODE_ABC filters down to the species that have been seen.
func dex_order_alpha() -> PackedInt32Array:
	return _dex_orders.get("alpha", PackedInt32Array())


## Both order tables, coerced out of JSON's single number type once on open. A table that is missing or the
## wrong length is dropped rather than half-kept: an order with a hole in it would list a species number of
## zero, which `.PrintEntry` treats as the end of the list.
func _load_dex_orders(path: String) -> void:
	var raw: Variant = RomCache.read_json(path)
	if not raw is Dictionary:
		return
	for key: String in ["new", "alpha"]:
		var value: Variant = (raw as Dictionary).get(key, [])
		if not value is Array or (value as Array).size() != Gen2Layout.SPECIES_COUNT:
			continue
		var order: PackedInt32Array = PackedInt32Array()
		for number: Variant in value as Array:
			order.append(int(number))
		_dex_orders[key] = order


func moves_at_level(number: int, level: int) -> Array:
	var known: Array = starting_moves(number)
	Gen2Learnset.fill_moves(learnset(number), known, level)
	return known


## `wMonHMoves`: the four moves a Generation 1 base-stats row carries, which `AddPartyMon` writes before
## `WriteMonMoves` walks the learnset over them. Crystal dropped the column and starts every Pokemon empty.
func starting_moves(number: int) -> Array:
	var out: Array = []
	for known: Variant in species(number).get("starting_moves", []) as Array:
		out.append(int(known))
	return out


## The moves a Pokémon of this species is offered on reaching exactly [param level] by levelling up, which is
## not [method moves_at_level]'s question asked again: see [Gen2Learnset] for why Muk's own list answers the
## two differently.
func moves_learned_at(number: int, level: int) -> Array:
	return Gen2Learnset.moves_learned_at(
		learnset(number), level, generation == RomRegistry.GEN1
	)


## One of the per-species lists, with every named field coerced out of JSON's single number type.
func _rows(entry: Dictionary, key: String, fields: Array) -> Array:
	var value: Variant = entry.get(key, [])
	if not value is Array:
		return []

	var out: Array = []
	for row: Dictionary in value as Array:
		var coerced: Dictionary = {}
		for field: String in fields:
			coerced[field] = int(row.get(field, 0))
		out.append(coerced)
	return out


## How many moves the cartridge carried, the counterpart of [method species_count] and [method trainer_count]:
## mod moves are numbered above the cartridge's range and enumerated through [method
## Gen2ContentOverlay.defined_numbers].
func move_count() -> int:
	return _moves.size()


func move(number: int) -> Dictionary:
	var row: Dictionary = _content(Gen2ContentOverlay.KIND_MOVE, _moves, number)
	if row.is_empty() and generation >= RomRegistry.GEN3 and number >= Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER:
		return Gen2ContentOverlay.UNKNOWN_GEN3_MOVE if generation == RomRegistry.GEN3 else Gen2ContentOverlay.late_move(generation).merged(Gen2ContentOverlay.UNKNOWN_GEN3_MOVE, true).merged(Gen2ContentOverlay.UNKNOWN_GEN4_MOVE, true)
	return row


## `ComputeMaxPP` and `AddBonusPP`: each PP Up adds a fifth of the base, at most 7.
func move_max_pp(number: int, pp_ups: int) -> int:
	var base: int = int(move(number).get("pp", 0))
	return base + clampi(pp_ups, 0, PP_UPS_MAX) * mini(base / 5, PP_UP_STEP_MAX)


## Every TM/HM/tutor move in TMNUM order, so index n-1 is TM/HM number n.
func tmhm_moves() -> Array[int]:
	return _tmhm_moves.duplicate()


## GetTMHMMove: the move one TM/HM number teaches, or 0 when the number is not one this cartridge carries.
func tmhm_move(number: int) -> int:
	if number < 1 or number > _tmhm_moves.size():
		return 0
	return _tmhm_moves[number - 1]


## CanLearnTMHMMove's own scan of TMHMMoves for wPutativeTMHMMove: the one-based number that teaches [param
## move_number], or 0. The source takes the first match, so this does too.
func tmhm_number_for_move(move_number: int) -> int:
	if move_number <= 0:
		return 0
	var found: int = _tmhm_moves.find(move_number)
	return found + 1 if found >= 0 else 0


## `ChangeHappiness`'s own row lookup: the three changes HAPPINESS_[param kind] makes, below 100, below 200
## and above it. [param kind] is one-based the way the source passes it. Empty for a row this cartridge does
## not carry, which is HAPPINESS_GAINLEVELATHOME off Crystal, and a caller reads that as no change.
func happiness_changes(kind: int) -> Array[int]:
	var out: Array[int] = []
	if kind < 1 or kind > _happiness_changes.size():
		return out
	for change: Variant in _happiness_changes[kind - 1]:
		out.append(int(change))
	return out


## One of data/text/name_input_chars.asm's four keyboards as rows of raw cartridge codes, in block order:
## NameInputLower, BoxNameInputLower, NameInputUpper, BoxNameInputUpper. Empty when the table is missing,
## which the caller reports rather than drawing a blank grid.
func name_input_chars(table: int) -> Array:
	if table < 0 or table >= _name_input_chars.size():
		return []
	var out: Array = []
	for row: Variant in _name_input_chars[table]:
		var codes: Array[int] = []
		for code: Variant in row:
			codes.append(int(code))
		out.append(codes)
	return out


## `MailItems`, the ten item numbers `ItemIsMail` answers for. Empty on a cache written before mail was
## imported, which is what [method Gen2HeldItem.is_mail] falls back to its own pin for.
func mail_items() -> Array:
	var out: Array = []
	for number: Variant in _mail_items:
		out.append(int(number))
	return out


## One of `LoadMailPalettes.MailPals`' ten, in `MailGFXPointers` order and whole: the read-mail screen draws
## every one of its four colours, unlike the pairs `LoadPalette_White_Col1_Col2_Black` expands.
func mail_palette(index: int) -> PackedColorArray:
	if index < 0 or index >= _mail_palettes.size():
		return PokePalette.pic_palette(PackedColorArray([Color.WHITE, Color.BLACK]))
	var stored: Array = _mail_palettes[index]
	var out := PackedColorArray()
	for word: Variant in stored:
		out.append(PokePalette.from_packed(int(word)))
	return out


## Which `text_buffer` argument a `TX_RAM` address names, or -1 for an address this cartridge does not use as
## a string buffer. `TextCommand_RAM` prints from a raw WRAM pointer while `getstring` and `verbosegiveitem`
## fill buffers by number, so a runner that only knows the numbers cannot answer a `text_ram`.
## StringBufferPointers is the way across.
func string_buffer_for_address(address: int) -> int:
	return _string_buffer_pointers.find(address)


## StringBufferPointers as read from this dump, in `text_buffer` argument order.
func string_buffer_addresses() -> Array[int]:
	return _string_buffer_pointers.duplicate()


## The intro's texts, named by [constant RomImporter.INTRO_TEXT_OPENINGS]: `oak_1`, `oak_2`, `oak_4` to
## `oak_7`, and Crystal's own `gender`.
func intro_text(key: String) -> String:
	return text(&"intro", key)


func item(number: int) -> Dictionary:
	var row: Dictionary = _content(Gen2ContentOverlay.KIND_ITEM, _items, number)
	if gs_ball_event_enabled and number == Gen2WorldState.GS_BALL_ITEM:
		row = row.duplicate(true)
		row.merge({
			"name": "GS BALL", "description": "A mysterious BALL.", "price": 0,
			"pocket": Gen2WorldPack.TYPE_KEY_ITEM,
			"permissions": Gen2WorldPack.CANT_TOSS, "effect": 0, "parameter": 0,
			"field_menu": Gen2WorldPack.ITEMMENU_CLOSE, "battle_menu": Gen2WorldPack.ITEMMENU_NOUSE,
		}, true)
	if row.is_empty() and generation == RomRegistry.GEN3 and number > 0:
		return Gen2ContentOverlay.UNKNOWN_GEN3_ITEM
	if RomRegistry.is_ds(generation) and number >= Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER:
		row = row if not row.is_empty() else Gen2ContentOverlay.UNKNOWN_GEN3_ITEM.merged(Gen2ContentOverlay.late_item(generation), generation == RomRegistry.GEN5)
		var shown: Dictionary = _entry(_items, maxi(int(row["icon"]), 1) - 1)
		return row.merged({"icon": int(shown.get("icon", 0)), "icon_palette": int(shown.get("icon_palette", 0))}, true)
	return row


func item_name(number: int) -> String:
	return String(item(number).get("name", ""))


## How many items the cartridge carried, the counterpart of [method species_count]: mod items are numbered
## above this run.
func item_count() -> int:
	return _items.size()


## One imported NPC trade record, or an empty dictionary when this cartridge does not contain the requested
## row.
func world_trade(index: int) -> Dictionary:
	return _entry(_world_trades, index)


func world_trade_count() -> int:
	return _world_trades.size()


## How many types the cartridge carried. Generation 1 leaves an eleven-entry hole in its own numbering and
## does not cache it, so this is not the highest type number plus one.
func type_count() -> int:
	return _types.size()


## Type names are indexed from zero, unlike everything else here, which is why this passes the number to the
## overlay untouched rather than through [method _content]'s one-based subtraction.
func type_name(number: int) -> String:
	return String(_overlaid(Gen2ContentOverlay.KIND_TYPE, number, _type_row(number))
		.get("name", ""))


func type_like(number: int) -> int: # The cartridge's own, or the one whose colours a mod's has.
	return number if number < Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER else int(_overlaid(Gen2ContentOverlay.KIND_TYPE, number, {}).get("like", 0))


## The row a type number names. Generation 1's numbering skips $09 to $13 and the cache holds only the types
## that exist, so a row answers for its own `number` rather than for its place in the array; Crystal's run is
## dense and takes the first test.
func _type_row(number: int) -> Dictionary:
	var row: Dictionary = _entry(_types, number)
	if int(row.get("number", -1)) == number:
		return row
	for candidate: Variant in _types:
		if int((candidate as Dictionary).get("number", -1)) == number:
			return candidate
	return {}


## A Generation 3 ability from `ABILITY_NONE` as { number, name, description }.
func ability(number: int) -> Dictionary:
	return _entry(_abilities, number)


func ability_count() -> int:
	return _abilities.size()


## Which stat pair a type attacks and defends with. The cartridge's answer is [method
## Gen2Damage.is_physical]'s number comparison, or `IS_TYPE_PHYSICAL`'s on Generation 3; a mod type carries the
## choice on its own row, since neither has a per-move category.
func type_is_physical(number: int) -> bool:
	if generation == RomRegistry.GEN3 and number < Gen3Layout.TYPE_COUNT:
		return number < Gen3Layout.TYPE_MYSTERY
	return Gen2Damage.is_physical(number)


## Every type number a mod defined, ascending. The cartridge's own run is [constant Gen2Layout.TYPE_COUNT]
## wide and includes the padding these follow.
func mod_type_numbers() -> Array[int]:
	if _overlay == null:
		return [] as Array[int]
	return _overlay.defined_numbers(Gen2ContentOverlay.KIND_TYPE)


## The defending types [param attacking] has a chart row against, in table order.
func matched_defending_types(attacking: int, defending: Array) -> Array:
	var out: Array = []
	for key: int in _matchups.keys():
		for kind: int in defending:
			if key == Gen2ContentOverlay.matchup_number(attacking, kind) and not out.has(kind):
				out.append(kind)
	return out


## `wDamageMultipliers` after `AdjustDamageForMoveType`: each matched row overwrites it, so the last in table
## order, not [method type_effectiveness]'s product.
func last_matched_multiplier(attacking: int, defending: Array) -> int:
	var matched: Array = matched_defending_types(attacking, defending)
	if matched.is_empty():
		return Gen2Layout.MATCHUP_EFFECTIVE
	return type_matchup(attacking, int(matched[-1]))


## BattleCommand_Stab walks TypeMatchups in table order, not the species' slots.
func ordered_defending_types(attacking: int, defending: Array) -> Array:
	var out: Array = matched_defending_types(attacking, defending)
	for kind: int in defending:
		if not out.has(kind):
			out.append(kind)
	return out


## How effective [param attacking] is against [param defending], in tenths: 0 an immunity, 5 a resistance, 20
## a weakness, 10 otherwise. Tenths because that is what the cartridge stores and what the damage formula
## divides by, truncating after each of a defender's two types. Only exceptions are listed, so an absent pair
## is neutral, as is a type missing from the chart. [param foresight] cancels the Ghost immunities alone. The
## key keeps both ids whole so a mod type cannot alias a cartridge pair, and the overlay is asked only when a
## mod loaded.
func type_matchup(attacking: int, defending: int, foresight: bool = false) -> int:
	var key: int = Gen2ContentOverlay.matchup_number(attacking, defending)
	if _overlay != null and not _overlay.is_empty():
		var row: Dictionary = _overlay.resolve(
			Gen2ContentOverlay.KIND_MATCHUP, key, _matchup_row(key)
		)
		if foresight and bool(row.get("negated_by_foresight", false)):
			return Gen2Layout.MATCHUP_EFFECTIVE
		return int(row.get("multiplier", Gen2Layout.MATCHUP_EFFECTIVE))
	if foresight and _foresight_matchups.has(key):
		return Gen2Layout.MATCHUP_EFFECTIVE
	return int(_matchups.get(key, Gen2Layout.MATCHUP_EFFECTIVE))


## The cartridge's own row for a pair, in the shape a patch merges onto. Never empty, because an absent pair
## is a real answer here (neutral) rather than a row the cartridge does not carry: [method
## Gen2ContentOverlay.resolve] leaves an empty base untouched.
func _matchup_row(key: int) -> Dictionary:
	return {
		"multiplier": int(_matchups.get(key, Gen2Layout.MATCHUP_EFFECTIVE)),
		"negated_by_foresight": _foresight_matchups.has(key),
	}


## `AIGetTypeEffectiveness`: the first chart row hitting either of [param defending], or -1. The walk returns
## on the first match, so a dual type answers with whichever of its two the table lists first.
func first_matchup(attacking: int, defending: Array) -> int:
	for key: int in _matchups.keys():
		for kind: int in defending:
			if key == Gen2ContentOverlay.matchup_number(attacking, kind):
				return int(_matchups[key])
	return -1


## How effective [param attacking] is against a defender of one or two types, in tenths, accumulated the way
## the cartridge accumulates it: start at ten, multiply by each matching type in turn, truncate after each.
## The number a battle announces, not the one it deals damage with. The hardware computes them separately and
## they disagree: a move resisted by both halves of a dual type reports 2 rather than 2.5. Use [method
## type_matchup] per type for damage. A single-type Pokemon carries its type in both slots and repeats skip.
func type_effectiveness(attacking: int, defending: Array, foresight: bool = false) -> int:
	var out: int = Gen2Layout.MATCHUP_EFFECTIVE
	for defending_type: int in ordered_defending_types(attacking, defending):
		@warning_ignore("integer_division")
		out = out * type_matchup(attacking, defending_type, foresight) \
			/ Gen2Layout.MATCHUP_EFFECTIVE
	return out


## Folds the cached rows into the lookup the engine asks questions of.
func _build_matchups(rows: Array) -> void:
	_matchups = {}
	_foresight_matchups = {}
	for row: Dictionary in rows:
		var key: int = Gen2ContentOverlay.matchup_number(
			int(row["attacker"]), int(row["defender"])
		)
		_matchups[key] = int(row["multiplier"])
		if bool(row.get("negated_by_foresight", false)):
			_foresight_matchups[key] = true


## A species palette in index order; Generation 3 forms select a sixteen-colour row.
func palette(number: int, shiny: bool = false, form: int = 0) -> PackedColorArray:
	var entry: Dictionary = species(number)
	var entry_palette: Dictionary = entry.get("palette", {})
	if entry_palette.is_empty():
		return PokePalette.pic_palette(PackedColorArray([Color.WHITE, Color.BLACK]))

	# Generation 1's `SuperPalettes` row is all four colours and has no shiny half; Generation 2 stores only
	# the two that sit between white and black.
	if entry_palette.has("colors"):
		var colors: PackedColorArray = PackedColorArray()
		for packed: Variant in entry_palette["colors"] as Array:
			colors.append(PokePalette.from_packed(int(packed)))
		return _gen1_shiny_row(number, colors) if shiny else colors

	var stored: Array = entry_palette["shiny" if shiny else "normal"]
	if generation == RomRegistry.GEN3:
		if form < 0 or (form + 1) * 16 > stored.size():
			return PackedColorArray()
		var colors := PackedColorArray()
		for packed: Variant in stored.slice(form * 16, (form + 1) * 16):
			colors.append(PokePalette.from_packed(int(packed)))
		return colors
	return PokePalette.pic_palette(PackedColorArray([
		PokePalette.from_packed(int(stored[0])),
		PokePalette.from_packed(int(stored[1])),
	]))


static var _gen2_shiny_pairs: Dictionary = {}
static var _gen2_shiny_pairs_read: bool = false


## `SuperPalettes` has no shiny half: the Generation 2 pair, or a turn of the row's own.
func _gen1_shiny_row(number: int, colors: PackedColorArray) -> PackedColorArray:
	if colors.size() < PokePalette.COLORS_PER_PIC:
		return colors
	var pair: PackedColorArray = _gen2_shiny_pair(number)
	if pair.is_empty():
		pair = PokePalette.derived_shiny_pair(colors)
	return PackedColorArray([colors[0], pair[0], pair[1], colors[3]])


static func _gen2_shiny_pair(number: int) -> PackedColorArray:
	if not _gen2_shiny_pairs_read:
		_gen2_shiny_pairs_read = true
		for cartridge: StringName in RomRegistry.ids_of_generation(RomRegistry.GEN2):
			var other: GameData = open(cartridge)
			if other == null:
				continue
			for dex: int in range(1, Gen1Layout.SPECIES_COUNT + 1):
				var stored: Array = (other.species(dex).get("palette", {}) as Dictionary).get("shiny", [])
				if stored.size() >= 2:
					_gen2_shiny_pairs[dex] = PackedColorArray([
						PokePalette.from_packed(int(stored[0])), PokePalette.from_packed(int(stored[1])),
					])
			break
	return _gen2_shiny_pairs.get(number, PackedColorArray())


## One of the battle bars' palettes, by the names in [constant Gen2Layout.BAR_PALETTE_NAMES]. An unknown name
## answers with white and black, which draws a bar that is legible and obviously not coloured.
func bar_palette(name: String) -> PackedColorArray:
	var stored: Variant = _bar_palettes.get(name, null)
	if not stored is Array or (stored as Array).size() < 2:
		return PokePalette.pic_palette(PackedColorArray([Color.WHITE, Color.BLACK]))

	# Generation 1 stores a `SuperPalettes` row whole; Crystal stores only the two colours that sit between
	# white and black.
	if (stored as Array).size() >= Gen1Layout.SUPER_PALETTE_COLORS:
		var row := PackedColorArray()
		for packed: Variant in stored as Array:
			row.append(PokePalette.from_packed(int(packed)))
		return row
	return PokePalette.pic_palette(PackedColorArray([
		PokePalette.from_packed(int(stored[0])),
		PokePalette.from_packed(int(stored[1])),
	]))


## One of `_CGB_TrainerCard`'s eight background palettes, expanded the way `LoadPalette_White_Col1_Col2_Black`
## expands a trainer class pair.
func card_palette(slot: int) -> PackedColorArray:
	var stored: Variant = _card_palettes.get("background", [])
	if not stored is Array or slot < 0 or slot >= (stored as Array).size():
		return PokePalette.pic_palette(PackedColorArray([Color.WHITE, Color.BLACK]))
	var pair: Array = (stored as Array)[slot]
	return PokePalette.pic_palette(PackedColorArray([
		PokePalette.from_packed(int(pair[0])),
		PokePalette.from_packed(int(pair[1])),
	]))


## One of the eight `PAL_BATTLE_OB_*` object palettes an animation object is drawn with, whole. Slots 0 and 1
## are the two battlers' own and are not in the table: `_CGB_BattleScreenLayout` fills them from whoever is on
## the field, so a caller passes those two in as [param enemy] and [param player] pairs. Everything from
## `PAL_BATTLE_OB_GRAY` on is `BattleObjectPals`, four colours each.
func battle_object_palette(
	slot: int, enemy: Array = [], player: Array = []
) -> PackedColorArray:
	if slot < 0 or slot >= Gen2Layout.BATTLE_OBJECT_PALETTE_COUNT:
		return PokePalette.pic_palette(PackedColorArray([Color.WHITE, Color.BLACK]))
	if slot < Gen2Layout.BATTLE_OBJECT_PALETTE_FIRST_STORED:
		# `LoadPalette_White_Col1_Col2_Black` over the battler's own pair.
		var pair: Array = enemy if slot == 0 else player
		if pair.size() < 2:
			return PokePalette.pic_palette(PackedColorArray([Color.WHITE, Color.BLACK]))
		return PokePalette.pic_palette(PackedColorArray([
			PokePalette.from_packed(int(pair[0])),
			PokePalette.from_packed(int(pair[1])),
		]))
	var name: String = Gen2Layout.BATTLE_OBJECT_PALETTE_NAMES[
		slot - Gen2Layout.BATTLE_OBJECT_PALETTE_FIRST_STORED
	]
	var stored: Variant = _battle_object_palettes.get(name, null)
	if not stored is Array \
			or (stored as Array).size() < Gen2Layout.BATTLE_OBJECT_PALETTE_COLORS:
		return PokePalette.pic_palette(PackedColorArray([Color.WHITE, Color.BLACK]))
	var colors := PackedColorArray()
	for packed: Variant in stored as Array:
		colors.append(PokePalette.from_packed(int(packed)))
	return colors


## `Palette_TextBG7`, the four colours a text box is drawn through. Empty on a cartridge that ships none,
## which leaves a caller on its own black-on-white.
func text_bg_palette() -> PackedColorArray:
	if _text_bg_palette.size() < Gen2Layout.TEXT_BG_PALETTE_COLORS:
		return PackedColorArray()
	var colors := PackedColorArray()
	for packed: Variant in _text_bg_palette:
		colors.append(PokePalette.from_packed(int(packed)))
	return colors


## `LoadGenderScreenPal`'s four colours, whole. Empty on a cartridge with no gender screen, which is the
## caller's cue that the screen is not asked for.
func gender_screen_palette() -> PackedColorArray:
	if _gender_screen_palette.size() < Gen2Layout.GENDER_SCREEN_PALETTE_COLORS:
		return PackedColorArray()
	var colors := PackedColorArray()
	for packed: Variant in _gender_screen_palette:
		colors.append(PokePalette.from_packed(int(packed)))
	return colors


## `CopyrightString`'s tile codes, in source order and including the `next` that separates its rows. Empty on
## a cache that has no copyright screen, which is the caller's cue not to draw one.
func copyright_string() -> PackedByteArray:
	var out := PackedByteArray()
	for code: Variant in _copyright_string:
		out.append(int(code) & 0xFF)
	return out


## PREDEFPAL_GAMEFREAK_LOGO_BG, the copyright screen's own four colours. Empty on a cache imported before they
## were.
func copyright_palette() -> PackedColorArray:
	if _copyright_palette.size() < Gen2Layout.COPYRIGHT_PALETTE_COLORS:
		return PackedColorArray()
	var colors := PackedColorArray()
	for packed: Variant in _copyright_palette:
		colors.append(PokePalette.from_packed(int(packed)))
	return colors


## One named box with any mod wording folded in, still carrying [Gen2TextStream]'s markers. A run outside
## [constant TEXT_RUNS] is a `Gen2Layout.SPECIAL_TEXT_RUNS` one; a box the cartridge lacks reads empty.
func text(run: StringName, name: String) -> String:
	var value: Variant = _text_store(run).get(name, "")
	return _overlaid_text(run, name, String(value) if value is String else "")


func text_runs() -> Array[StringName]:
	var out: Array[StringName] = TEXT_RUNS.duplicate()
	if generation == RomRegistry.GEN3:
		out.assign(GEN3_TEXT_RUNS + Gen3Assets.PROVIDERS.keys().filter(func(section: StringName) -> bool: return not _text_store(section).is_empty()))
	for run: Variant in _special_text:
		out.append(StringName(run))
	out.sort()
	return out


## Every name [param run] carries, sorted. What a mod addresses a box by.
func text_names(run: StringName) -> Array[String]:
	var store: Dictionary = _text_store(run)
	var out: Array[String] = []
	for name: Variant in store:
		if store[name] is String:
			out.append(String(name))
	out.sort()
	return out


## The same for map dialogue, whose names are pointer keys.
func world_text_names() -> Array[String]:
	var out: Array[String] = []
	if generation == RomRegistry.GEN3:
		out.assign(_scripts().get("texts", {}).keys().map(func(offset: String) -> String: return Gen2TextOverlay.world_name(0, int(offset))))
	for bank: int in _gen4_banks() if RomRegistry.is_ds(generation) else []:
		out.append_array(range(gen4_text(bank).size()).map(func(index: int) -> String: return Gen2TextOverlay.world_name(bank, index)))
	for name: Variant in _text():
		out.append(String(name))
	out.sort()
	return out


func _gen4_banks() -> Array:
	return range(gen4_files().count(&"msg")) + (range(GEN5_SCRIPT_TEXTS, GEN5_SCRIPT_TEXTS + gen4_files().count(&"scr_msg")) if generation == RomRegistry.GEN5 else [])


func _gen3_text_store(run: StringName) -> Dictionary:
	if not _text_stores.has(run):
		_text_stores[run] = gen3_assets(run).texts() if Gen3Assets.PROVIDERS.has(run) else _gen3_script_texts(run)
	return _text_stores[run]


func _gen3_script_texts(run: StringName) -> Dictionary: # The texts [Gen3Script] keeps decoded.
	var out: Dictionary = {}
	match run:
		&"std_string": _name_rows(out, "", _scripts().get("std_strings", []))
		&"fishing": _name_rows(out, "", _scripts().get("fishing_text", []))
		&"start_menu":
			for part: String in _scripts().get("start_menu", {}):
				_name_rows(out, part + ".", _scripts()["start_menu"][part])
		&"multichoice":
			var lists: Array = _scripts().get("multichoice", [])
			for list: int in lists.size():
				_name_rows(out, "%d." % list, lists[list])
	return out


func _name_rows(out: Dictionary, prefix: String, rows: Array) -> void:
	for index: int in rows.size():
		out[prefix + str(index)] = String(rows[index])


func _text_store(run: StringName) -> Dictionary:
	if generation == RomRegistry.GEN3:
		return _gen3_text_store(run)
	if _text_stores.is_empty():
		_text_stores = {
			&"intro": _intro_text, &"menu": _menu_text, &"mart": _mart_text,
			&"name_rater": _name_rater_text, &"move_deleter": _move_deleter_text,
			&"day_care": _day_care_text, &"battle": _battle_text,
		}
	var store: Variant = _text_stores.get(run, _special_text.get(run, {}))
	return store as Dictionary if store is Dictionary else {}


func _overlaid_text(run: StringName, name: String, base: String) -> String:
	if _text_overlay == null or _text_overlay.is_empty():
		return base
	return _text_overlay.resolve(run, name, base)


## The pack's boxes, named by `RomImporter.PACK_TEXT_OPENINGS`.
func menu_text(key: String) -> String:
	return text(&"menu", key)


## `engine/items/mart.asm`'s boxes, named by `Gen2Layout.MART_TEXT_AT`.
func mart_text(name: String) -> String:
	return text(&"mart", name)


## `engine/events/name_rater.asm`'s, named by `Gen2Layout.NAME_RATER_TEXT_ORDER`.
func name_rater_text(name: String) -> String:
	return text(&"name_rater", name)


## `engine/events/move_deleter.asm`'s, by `Gen2Layout.MOVE_DELETER_TEXT_ORDER`.
func move_deleter_text(name: String) -> String:
	return text(&"move_deleter", name)


## The Day-Care's boxes, named by `Gen2Layout.DAY_CARE_TEXT_RUNS`.
func day_care_text(name: String) -> String:
	return text(&"day_care", name)


## `data/text/battle.asm`'s texts, by label; empty outside Generation 2.
func battle_text(label: String) -> String:
	return text(&"battle", label)

## One box of one `Gen2Layout.SPECIAL_TEXT_RUNS` run.
func special_text(run: String, name: String) -> String:
	return text(StringName(run), name)


## `PrizeDifferentMenuPtrs`' three menus, each `{tms, rows}` with a row's item, cost and the level a prize
## Pokemon arrives at. Empty outside Generation 1.
func prize_menus() -> Array:
	return _prizes.duplicate(true)


## `VendingPrices` as `{item, price}`, empty outside Generation 1.
func vending_rows() -> Array:
	return _vending.duplicate(true)


## The WRAM address a `text_ram` in one of those boxes names, by the name `Gen2Layout`'s own
## `special_text_ram` gives it, or -1 on a cartridge that ships no such buffer.
func special_text_ram(name: String) -> int:
	return int(_special_text_ram.get(name, -1))


## Whether the cartridge shipped [param run] at all, which is not the same question as whether one box of it
## is empty.
func has_special_text(run: String) -> bool:
	return (_special_text.get(run, {}) as Dictionary).size() > 0 \
		if _special_text.get(run, {}) is Dictionary else false


## `.MenuDesc`'s line for one start-menu item, by the item's own kind. Empty for an item the cartridge has no
## description for, and for every item on a cache imported before the run was.
func menu_description(kind: StringName) -> String:
	var descriptions: Variant = _menu_text.get("descriptions", {})
	var base: String = String((descriptions as Dictionary).get(String(kind), "")) \
		if descriptions is Dictionary else ""
	return _overlaid_text(&"menu_description", String(kind), base)


## One of the splash's object palettes: `object` is PREDEFPAL_GAMEFREAK_LOGO_OB, `ditto` is
## `gfx/splash/ditto.pal` and `ditto_fade` is the sixteen-step transform. Empty for a palette this profile
## does not ship, which is how Gold and Silver say they have no Ditto.
func presents_palette(name: String) -> PackedColorArray:
	var stored: Variant = _presents_palettes.get(name, [])
	if not stored is Array:
		return PackedColorArray()
	var colors := PackedColorArray()
	for packed: Variant in stored as Array:
		colors.append(PokePalette.from_packed(int(packed)))
	return colors


## One of the title screen's palette runs, four colours to a palette: [code]palettes[/code] is Crystal's
## sixteen, and [code]bg_palettes[/code] and [code]ob_palettes[/code] are Gold and Silver's five and two.
## Empty for a run this profile does not ship, which is how the two screens are told apart.
func title_palettes(name: String) -> Array[PackedColorArray]:
	var stored: Variant = _title.get(name, [])
	var out: Array[PackedColorArray] = []
	if not stored is Array:
		return out
	var packed: Array = stored
	for first: int in range(0, packed.size(), Gen2Layout.TITLE_PALETTE_COLORS):
		var colors := PackedColorArray()
		for index: int in Gen2Layout.TITLE_PALETTE_COLORS:
			colors.append(PokePalette.from_packed(int(packed[first + index])))
		out.append(colors)
	return out


## `TitleScreenTilemap`, the `$FF`-terminated run `LoadTitleScreenTilemap` writes straight into the BG map.
## Empty on Crystal, which draws its title screen with `DrawTitleGraphic` instead of a stored map.
func title_tilemap() -> PackedByteArray:
	var stored: Variant = _title.get("tilemap", [])
	var out := PackedByteArray()
	if not stored is Array:
		return out
	for code: Variant in stored as Array:
		out.append(int(code))
	return out


## One of Prof Oak's PC's four fixed texts: `ask` is `_OakPCText1`'s question, `level` `_OakPCText2`, `counts`
## `_OakPCText3` with its two `text_ram` markers still in, and `closed` `_OakPCText4`. Empty on a cache
## imported without them.
func oak_pc_text(name: String) -> String:
	return String(_oak_ratings.get(name, ""))


## One row string of either of the PC's two menus, by the name `Gen2Layout.POKECENTER_PC_ROWS` or
## `POKECENTER_PC_PLAYERS_ROWS` gives it. `<PLAYER>` is still in `players_pc`, the way the cartridge stores
## it. Empty on a cache imported without them.
func pokecenter_pc_row(name: String, players: bool = false) -> String:
	var rows: Variant = _pokecenter_pc.get("players_rows" if players else "rows", {})
	return String((rows as Dictionary).get(name, "")) if rows is Dictionary else ""


## `.WhichPC`: which rows each of the menu's per-state lists offers, as indices into the row order above.
## Empty on a cache imported without them. JSON numbers come back as floats, so the rows are converted here
## rather than at every reader.
func pokecenter_pc_lists(players: bool = false) -> Array:
	var lists: Variant = _pokecenter_pc.get("players_lists" if players else "lists", [])
	if not lists is Array:
		return []
	var out: Array = []
	for raw_list: Variant in lists as Array:
		var rows: Array[int] = []
		if raw_list is Array:
			for row: Variant in raw_list as Array:
				rows.append(int(row))
		out.append(rows)
	return out


## One of the routine's own six texts, by the name `Gen2Layout.POKECENTER_PC_TEXT_AT` gives it.
func pokecenter_pc_text(name: String) -> String:
	var texts: Variant = _pokecenter_pc.get("texts", {})
	return String((texts as Dictionary).get(name, "")) if texts is Dictionary else ""


## One `DecorationAttributes` row by its own `DECO_*` id, as [code]{ type, name, action, flag, sprite
## }[/code]. Empty for an id outside the table and on a cache imported without it.
func decoration(deco: int) -> Dictionary:
	var rows: Variant = _decorations.get("attributes", [])
	if not rows is Array or deco < 0 or deco >= (rows as Array).size():
		return {}
	var row: Variant = (rows as Array)[deco]
	if not row is Dictionary:
		return {}
	var out: Dictionary = {}
	for key: Variant in row as Dictionary:
		out[String(key)] = int((row as Dictionary)[key])
	return out


func decoration_count() -> int:
	var rows: Variant = _decorations.get("attributes", [])
	return (rows as Array).size() if rows is Array else 0


## One `momitem` row as `{ trigger, cost, kind, item }`. [param set_number] is `wWhichMomItemSet`: 0 is
## `MomItems_2`, the ladder, and anything else is `MomItems_1`, the five she picks between. Empty for a row
## outside its list.
func mom_item(set_number: int, index: int) -> Dictionary:
	var rows: Variant = _mom_phone.get("items_2" if set_number == 0 else "items_1", [])
	if not rows is Array or index < 0 or index >= (rows as Array).size():
		return {}
	var row: Variant = (rows as Array)[index]
	return (row as Dictionary).duplicate() if row is Dictionary else {}


func mom_item_count(set_number: int) -> int:
	var rows: Variant = _mom_phone.get("items_2" if set_number == 0 else "items_1", [])
	return (rows as Array).size() if rows is Array else 0


## `Mom_GetScriptPointer`'s two answers, as the `{ bank, address }` every phone script carries. [param doll]
## picks `.DollScript` over `.ItemScript`.
func mom_phone_script(doll: bool) -> Dictionary:
	var script: Variant = _mom_phone.get("doll_script" if doll else "item_script", {})
	return (script as Dictionary).duplicate() if script is Dictionary else {}


## `DecorationIDs`: the decoration a `DECOFLAG_*` index names, or 0 for an index outside the run. Zero is the
## CANCEL row, which owns nothing.
func decoration_id_for_flag(index: int) -> int:
	var ids: Variant = _decorations.get("ids", [])
	if not ids is Array or index < 0 or index >= (ids as Array).size():
		return 0
	return int((ids as Array)[index])


## One `DecorationNames` part by its own index, which is what a row's `name` field carries for every type but
## the poster, doll and big doll: those name a species instead.
func decoration_name_part(index: int) -> String:
	var names: Variant = _decorations.get("names", [])
	if not names is Array or index < 0 or index >= (names as Array).size():
		return ""
	return String((names as Array)[index])


## The word `PrintUnownWord` puts under Unown form [param form], A being 1. Empty for a form outside the range
## or a cache imported without the table.
func unown_word(form: int) -> String:
	if form < 1 or form > _unown_words.size():
		return ""
	return _unown_words[form - 1]


## The word `DisplayUnownWords` spells on a chamber wall, by its own `UNOWNWORDS_*` index. Empty for an index
## outside the four and on Gold and Silver, which ship neither the words nor the special that draws them.
func unown_wall_word(index: int) -> String:
	if index < 0 or index >= _unown_walls.size():
		return ""
	return _unown_walls[index]


## `OddEggProbabilities` and `OddEggs` as one table: the cumulative word the roll is compared against, and the
## nicknamed-mon bytes the row hands over. Empty on Gold and Silver, which ship no Odd Egg.
func odd_eggs() -> Array:
	return _odd_eggs


## Row [param index] of that table as the Pokemon it is, or null outside it.
func odd_egg_mon(index: int) -> Gen2SaveMon:
	if index < 0 or index >= _odd_eggs.size():
		return null
	var row: Variant = _odd_eggs[index]
	if not row is Dictionary:
		return null
	var bytes: Variant = (row as Dictionary).get("bytes", [])
	if not bytes is Array:
		return null
	return Gen2SramAdapter.read_nicknamed_mon(PackedByteArray(bytes as Array), 0)


## `OakRatings`, as [code]{ threshold, sfx, text }[/code] rows in table order.
func oak_ratings() -> Array:
	var stored: Variant = _oak_ratings.get("ratings", [])
	return stored if stored is Array else []


## `CreditsScript`, terminator included. Empty on a cache imported without the credits, which is the caller's
## cue not to open them.
func credits_script() -> PackedByteArray:
	var stored: Variant = _credits.get("script", [])
	var out := PackedByteArray()
	if not stored is Array:
		return out
	for command: Variant in stored as Array:
		out.append(int(command) & 0xFF)
	return out


## One `CreditsStringsPointers` entry, as the tile codes `PlaceString` writes: letters and `<NEXT>` for a name
## or a heading, `CopyrightGFX`'s own tile numbers for the copyright.
func credits_string(index: int) -> PackedByteArray:
	var stored: Variant = _credits.get("strings", [])
	var out := PackedByteArray()
	if not stored is Array or index < 0 or index >= (stored as Array).size():
		return out
	for code: Variant in (stored as Array)[index] as Array:
		out.append(int(code) & 0xFF)
	return out


## The two `CreditsScript` indices `ParseCredits` branches on: `staff` is the first heading, below which every
## index is a name, and `copyright` the one string printed from column 2. -1 on a cache without the credits.
func credits_index(name: String) -> int:
	return int(_credits.get(name, -1))


## `SurfingPikachuMinigame`'s tables; empty off Yellow.
func surfing() -> Dictionary:
	return _surfing


## `PlayIntro`'s and `DisplayTitleScreen`'s tables, as [method Gen1Importer.read_opening] wrote them. Empty on
## a cache with no Generation 1 opening.
func opening() -> Dictionary:
	return _opening


## Generation 1's own `db -n` column per string; -1 outside the table.
func credits_string_column(index: int) -> int:
	var stored: Variant = _credits.get("columns", [])
	if not stored is Array or index < 0 or index >= (stored as Array).size():
		return -1
	return int((stored as Array)[index])


## `CreditsMons` by dex number, one per `_MON` command in the order.
func credits_mons() -> PackedInt32Array:
	var stored: Variant = _credits.get("mons", [])
	var out := PackedInt32Array()
	if stored is Array:
		for number: Variant in stored as Array:
			out.append(int(number))
	return out


## `CopyrightTextString`'s rows of `LoadCopyrightTiles` codes.
func credits_copyright_rows() -> Array:
	var stored: Variant = _credits.get("copyright_rows", [])
	var out: Array = []
	if not stored is Array:
		return out
	for row: Variant in stored as Array:
		var codes := PackedByteArray()
		if row is Array:
			for code: Variant in row as Array:
				codes.append(int(code) & 0xFF)
		out.append(codes)
	return out


## Whether this cache carries `CrystalIntro`'s art. False on Gold and Silver, which run `GoldSilverIntro`
## instead; [method has_gs_intro] is that one.
func has_intro_movie() -> bool:
	return not (_intro_movie.get("maps", []) as Array).is_empty()


## Whether this cache carries `GoldSilverIntro`'s art. False on Crystal.
func has_gs_intro() -> bool:
	return not (_gs_intro.get("maps", []) as Array).is_empty()


## One of `GoldSilverIntro`'s metatile runs, by the name `Gen2Layout.GS_INTRO_SECTION` gives it: a `_tilemap`
## is a 16-wide map of metatile numbers and a `_meta` the four tiles each of those names.
func gs_intro_map(name: String) -> PackedByteArray:
	return tile_indices("gs_intro_%s" % name)


## One of `GoldSilverIntro`'s palette runs: `magikarp` and `shellder_lapras` for the two INCLUDEd inside the
## code, and the `Gen2Layout.GS_INTRO_PREDEF` names for the entries the scenes take out of `PredefPals`.
func gs_intro_palette(name: String) -> PackedColorArray:
	var stored: Variant = (_gs_intro.get("palettes", {}) as Dictionary).get(name, [])
	var colors := PackedColorArray()
	if not stored is Array:
		return colors
	for packed: Variant in stored as Array:
		colors.append(PokePalette.from_packed(int(packed)))
	return colors


## All three cartridges ship the art, so a false here is an old cache.
func has_trade_anim() -> bool:
	return not (_trade_anim.get("maps", []) as Array).is_empty()


func trade_anim_tilemap(name: String) -> PackedByteArray:
	return tile_indices("trade_anim_%s" % name)


## A Generation 1 trade tilemap's `[columns, rows]`, off `TileIDListPointerTable`.
func gen1_trade_tilemap_shape(name: String) -> Array:
	return (_trade_anim.get("shapes", {}) as Dictionary).get(name, [0, 0])


## `Trade_MonInfoText`'s four lines as codes.
func gen1_trade_info_lines() -> Array:
	return _trade_anim.get("info_text", [])


## The address one of the trade's `text_ram` buffers stands at: `string`, `name` or `enemy_trainer`. Zero on a
## cache without the movie.
func gen1_trade_buffer(name: String) -> int:
	return int((_trade_anim.get("buffers", {}) as Dictionary).get(name, 0))


func trade_anim_palette(name: String) -> PackedColorArray:
	var stored: Variant = (_trade_anim.get("palettes", {}) as Dictionary).get(name, [])
	var colors := PackedColorArray()
	if not stored is Array:
		return colors
	for packed: Variant in stored as Array:
		colors.append(PokePalette.from_packed(int(packed)))
	return colors


## One of the intro movie's 32x32 BG maps or attribute planes, by the name `Gen2Layout.INTRO_SECTION` gives
## it. Empty on a cache without the movie.
func intro_map(name: String) -> PackedByteArray:
	return tile_indices("intro_%s" % name)


## One of the intro movie's palette runs, by the name `Gen2Layout.INTRO_SECTION` gives it, plus `fade` and
## `unown`. Sixteen palettes for a scene's own run, eight for the fade and two for the Unown.
func intro_palette(name: String) -> PackedColorArray:
	var stored: Variant = (_intro_movie.get("palettes", {}) as Dictionary).get(name, [])
	var colors := PackedColorArray()
	if not stored is Array:
		return colors
	for packed: Variant in stored as Array:
		colors.append(PokePalette.from_packed(int(packed)))
	return colors


## Whether the cache carries `_UnownPuzzle`'s art. False refuses the special rather than opening an empty
## board.
func has_unown_puzzle() -> bool:
	return not (_unown_puzzle.get("palette", []) as Array).is_empty()


## One of `_UnownPuzzle`'s tile strips, by the name `Gen2Layout.UNOWN_PUZZLE_SECTION` gives it plus
## `tile_borders`.
func unown_puzzle_indices(name: String) -> PackedByteArray:
	return tile_indices("unown_puzzle_%s" % name)


## PREDEFPAL_UNOWN_PUZZLE, the one palette `_CGB_UnownPuzzle` gives all four background slots and object
## palette 0.
func unown_puzzle_palette() -> PackedColorArray:
	var colors := PackedColorArray()
	for packed: Variant in _unown_puzzle.get("palette", []) as Array:
		colors.append(PokePalette.from_packed(int(packed)))
	return colors


## `DiplomaGFX`'s own strip, and one of `PlaceDiplomaOnScreen`'s two tilemaps by its page number. A cache
## imported before format 84 carries neither, which is what `has_diploma` answers for.
func has_diploma() -> bool:
	return not (_diploma.get("page1", []) as Array).is_empty() \
		or not (_diploma.get("strings", []) as Array).is_empty()


func gen1_diploma_strings() -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	for codes: Variant in _diploma.get("strings", []) as Array:
		var row := PackedByteArray()
		for code: Variant in codes as Array:
			row.append(int(code))
		out.append(row)
	return out


func diploma_indices() -> PackedByteArray:
	return tile_indices("diploma")


func diploma_tilemap(page: int) -> PackedByteArray:
	var out := PackedByteArray()
	for code: Variant in _diploma.get("page%d" % page, []) as Array:
		out.append(int(code))
	return out


## PREDEFPAL_DIPLOMA, the one palette SCGB_DIPLOMA's own layout gives every cell of the page.
func diploma_palette() -> PackedColorArray:
	var colors := PackedColorArray()
	for packed: Variant in _diploma.get("palette", []) as Array:
		colors.append(PokePalette.from_packed(int(packed)))
	return colors


## `InitMysteryGiftLayout`'s art and the two gift tables beside it. A cache imported before format 89 carries
## none of it, which is what [method has_mystery_gift] answers for.
func has_mystery_gift() -> bool:
	return not (_mystery_gift.get("items", []) as Array).is_empty()


func mystery_gift_indices() -> PackedByteArray:
	return tile_indices("mystery_gift")


## `_CGB_MysteryGift`'s own copy into `wBGPals1`: two palettes on Crystal and one on Gold and Silver.
func mystery_gift_palette() -> PackedColorArray:
	var colors := PackedColorArray()
	for packed: Variant in _mystery_gift.get("palette", []) as Array:
		colors.append(PokePalette.from_packed(int(packed)))
	return colors


## `.String_PressAToLink_BToCancel`, the box the screen opens on.
func mystery_gift_prompt() -> String:
	return String(_mystery_gift.get("prompt", ""))


## `MysteryGiftItems` or `MysteryGiftDecos`, whichever `wMysteryGiftPartnerSentDeco` names.
func mystery_gift_table(decorations: bool) -> Array:
	return (_mystery_gift.get("decos" if decorations else "items", []) as Array).duplicate()


## `LinkCommsBorderGFX`'s strip and, on Crystal alone, the three tilemaps the trade screen is laid out from. A
## cache imported before the border carries neither, which [method has_link_border] answers for; one with the
## strip and no screen is Gold or Silver, whose trade screen is two `LinkTextboxAtHL` boxes. Below it,
## `wOtherPlayerLinkMode`, whose address the cartridges do not share: a runner writing Crystal's leaves Gold's
## zero and "can't link to the past".
func other_player_link_mode_address() -> int:
	return _other_player_link_mode


func has_link_border() -> bool:
	return int(_link_border.get("tiles", 0)) > 0


func link_border_indices() -> PackedByteArray:
	return tile_indices("link_border")


## `MobileTradeBorderTilemap`, `CableTradeBorderTopTilemap` and `CableTradeBorderBottomTilemap` by name, empty
## on Gold and Silver.
func link_border_tilemap(name: String) -> PackedByteArray:
	var out := PackedByteArray()
	for code: Variant in _link_border.get(name, []) as Array:
		out.append(int(code))
	return out


## One `GBPrinterStrings` entry by the status it names, or the empty string, which is what a status of zero
## prints and what a cache too old to carry the run answers for every name.
func printer_status_string(name: String) -> String:
	return String(_printer_strings.get(name, ""))


## Whether the cache carries `_SlotMachine`'s art. False refuses the special rather than opening an empty
## machine.
func has_slots() -> bool:
	return not (_slots.get("palettes", []) as Array).is_empty()


## One of `_SlotMachine`'s three tile strips, by the name `Gen2Layout.SLOTS_SECTION` gives it.
func slots_indices(name: String) -> PackedByteArray:
	return tile_indices(name)


## `Reel1Tilemap`, `Reel2Tilemap` or `Reel3Tilemap` as `SLOTS_*` symbol values, eighteen long: the fifteen the
## reel carries and its own first three again; a Generation 1 cache answers `SlotMachineWheel1` to `3` as
## bytes.
func slots_reel(reel: int) -> PackedByteArray:
	var stored: Variant = _slots.get("reels", [])
	var out := PackedByteArray()
	if not stored is Array or reel < 0 or reel >= (stored as Array).size():
		return out
	for symbol: Variant in (stored as Array)[reel] as Array:
		out.append(int(symbol))
	return out


func magnet_train_tilemap(name: String) -> PackedByteArray:
	var out := PackedByteArray()
	for code: Variant in _magnet_train.get(name, []) as Array:
		out.append(int(code))
	return out


func has_magnet_train() -> bool:
	return magnet_train_tilemap("bg").size() == Gen2Layout.MAGNET_TRAIN_BG_BYTES \
		and magnet_train_tilemap("fg").size() == Gen2Layout.MAGNET_TRAIN_FG_BYTES


## `SlotsTilemap`, the twelve rows above the text box.
func slots_tilemap() -> PackedByteArray:
	var out := PackedByteArray()
	for code: Variant in _slots.get("tilemap", []) as Array:
		out.append(int(code))
	return out


## One of `SlotMachinePals`'s sixteen palettes: 0 to 7 are the background's and 8 to 15 the objects', which is
## what `FarCopyWRAM`'s `16 palettes` copies across `wBGPals1` and the `wOBPals1` behind it.
func slots_palette(index: int) -> PackedColorArray:
	var stored: Variant = _slots.get("palettes", [])
	var colors := PackedColorArray()
	if not stored is Array or index < 0:
		return colors
	var first: int = index * Gen2Layout.PREDEF_PALETTE_COLORS
	if first + Gen2Layout.PREDEF_PALETTE_COLORS > (stored as Array).size():
		return colors
	for offset: int in Gen2Layout.PREDEF_PALETTE_COLORS:
		colors.append(PokePalette.from_packed(int((stored as Array)[first + offset])))
	return colors


## `BlkPacket_Slots`' five `ATTR_BLK` rows; a Crystal cache holds none.
func slots_blocks() -> Array:
	var stored: Variant = _slots.get("blocks", [])
	return (stored as Array).duplicate(true) if stored is Array else []


## One of the slot machine's boxes, by the name `Gen2Layout.SLOTS_TEXT_RUNS` or `Gen1Layout.SLOTS_TEXT_AT`
## gives it.
func slots_text(name: String) -> String:
	return String(_slots_text.get(name, ""))


## Whether the cache carries `_CardFlip`'s art, which is what the special is refused on rather than opening an
## empty table.
func has_card_flip() -> bool:
	return not (_card_flip.get("palettes", []) as Array).is_empty()


## One of `_CardFlip`'s five tile strips, by the name `Gen2Layout.CARD_FLIP_SECTION` gives it.
func card_flip_indices(name: String) -> PackedByteArray:
	return tile_indices(name)


## `CardFlipTilemap`, the eleven-wide picture `CardFlip_InitTilemap` places at column nine.
func card_flip_tilemap() -> PackedByteArray:
	var out := PackedByteArray()
	for code: Variant in _card_flip.get("tilemap", []) as Array:
		out.append(int(code))
	return out


## One of `gfx/card_flip/card_flip.pal`'s nine, all of them background palettes: `CardFlip_InitAttrPals`
## copies the run into `wBGPals1` and writes no object palette at all, which is why every sprite here is drawn
## through `wOBP0`.
func card_flip_palette(index: int) -> PackedColorArray:
	var stored: Variant = _card_flip.get("palettes", [])
	var colors := PackedColorArray()
	if not stored is Array or index < 0:
		return colors
	var first: int = index * Gen2Layout.PREDEF_PALETTE_COLORS
	if first + Gen2Layout.PREDEF_PALETTE_COLORS > (stored as Array).size():
		return colors
	for offset: int in Gen2Layout.PREDEF_PALETTE_COLORS:
		colors.append(PokePalette.from_packed(int((stored as Array)[first + offset])))
	return colors


## One of the card flip's eight boxes, by the name `Gen2Layout.CARD_FLIP_TEXT_ORDER` gives it.
func card_flip_text(name: String) -> String:
	return String(_card_flip_text.get(name, ""))


## `CreditsPalettes` for one scene: three palettes on Crystal (the banner, the border and the text region) and
## one on Gold and Silver, which gives the same four colours to the first two slots.
func credits_palette(scene: int, slot: int = 0) -> PackedColorArray:
	var stored: Variant = _credits.get("palettes", [])
	var per_scene: int = int(_credits.get("scene_palettes", 0))
	var colors := PackedColorArray()
	if not stored is Array or per_scene <= 0 or scene < 0:
		return colors
	var packed: Array = stored
	var first: int = (
		scene * per_scene + mini(slot, per_scene - 1)
	) * Gen2Layout.CREDITS_PALETTE_COLORS
	if first + Gen2Layout.CREDITS_PALETTE_COLORS > packed.size():
		return colors
	for index: int in Gen2Layout.CREDITS_PALETTE_COLORS:
		colors.append(PokePalette.from_packed(int(packed[first + index])))
	return colors


## `Credits_LoadBorderGFX.Frames`: which sixteen-tile block of the mon run one scene's frame draws. -1 outside
## the table.
func credits_frame_block(scene: int, frame: int) -> int:
	var stored: Variant = _credits.get("frames", [])
	var at: int = scene * Gen2Layout.CREDITS_SCENE_FRAMES + frame
	if not stored is Array or at < 0 or at >= (stored as Array).size():
		return -1
	return int((stored as Array)[at])


## `JohtoMap` or `KantoMap`: one tile number per cell of the whole screen, in `FillTownMap`'s own order. Empty
## on a cache imported without the region map.
func town_map_region(region: String) -> PackedByteArray:
	var stored: Variant = _town_map.get(region, [])
	var out := PackedByteArray()
	if not stored is Array:
		return out
	for cell: Variant in stored as Array:
		out.append(int(cell))
	return out


## `ClockTilemapRLE` and its two neighbours, decoded: the twelve rows a Pokegear card draws above its text
## box. Empty for a name no card has.
func pokegear_card(card: StringName) -> PackedByteArray:
	var cards: Variant = _town_map.get("cards", {})
	var out := PackedByteArray()
	if not cards is Dictionary:
		return out
	var stored: Variant = (cards as Dictionary).get(String(card), [])
	if not stored is Array:
		return out
	for cell: Variant in stored as Array:
		out.append(int(cell))
	return out


## One of the Pokegear's own two texts, by the name `Gen2Layout` gives it.
func pokegear_text(name: String) -> String:
	var texts: Variant = _town_map.get("card_texts", {})
	if not texts is Dictionary:
		return ""
	return String((texts as Dictionary).get(name, ""))


## `TownMapPals`: which of the six palettes a region-map tile is drawn through. Its table covers $00 to $5f;
## $60 and above take palette 0, and so does a cache that has no palette map.
func town_map_palette_of(tile: int) -> int:
	var stored: Variant = _town_map.get("palette_map", [])
	if not stored is Array or tile < 0 or tile >= Gen2Layout.TOWN_MAP_PALETTE_MAP_LIMIT:
		return 0
	var packed: Array = stored
	@warning_ignore("integer_division")
	var index: int = tile / 2
	if index >= packed.size():
		return 0
	var byte: int = int(packed[index])
	return (byte >> 4) & 0x07 if tile & 1 else byte & 0x07


## One of the six region-map palettes. [param female] is Kris's own city colours, which only Crystal ships;
## every other palette of the pair is the same.
func town_map_palette(slot: int, female: bool = false) -> PackedColorArray:
	var name: String = "palettes_female" if female and _town_map.has("palettes_female") \
		else "palettes"
	var stored: Variant = _town_map.get(name, [])
	var colors := PackedColorArray()
	if not stored is Array or slot < 0 or slot >= Gen2Layout.TOWN_MAP_PALETTES:
		return colors
	var packed: Array = stored
	var first: int = slot * Gen2Layout.TOWN_MAP_PALETTE_COLORS
	if first + Gen2Layout.TOWN_MAP_PALETTE_COLORS > packed.size():
		return colors
	for index: int in Gen2Layout.TOWN_MAP_PALETTE_COLORS:
		colors.append(PokePalette.from_packed(int(packed[first + index])))
	return colors


## `TownMapOrder`, the map ids `DisplayTownMap`'s cursor walks. Empty on a Generation 2 cache, whose cursor
## walks a landmark window instead.
func town_map_order() -> PackedInt32Array:
	var stored: Variant = _town_map.get("order", [])
	var out := PackedInt32Array()
	if not stored is Array:
		return out
	for entry: Variant in stored as Array:
		out.append(int(entry))
	return out


## `FlyWarpDataPtr`'s row for [param map]: `{ x, y }`, the tile `.usedFlyWarp` puts the player on. Empty for a
## map no row names, which is what `.flyWarpDataPtrLoop` never returning from means for a bad destination.
func gen1_fly_warp(map: int) -> Dictionary:
	var stored: Variant = _town_map.get("fly_warps", [])
	if not stored is Array:
		return {}
	for row: Variant in stored as Array:
		if row is Dictionary and int((row as Dictionary).get("map", -1)) == map:
			return {
				"x": int((row as Dictionary).get("x", 0)),
				"y": int((row as Dictionary).get("y", 0)),
			}
	return {}


## `.dungeonWarpListLoop`: the `DungeonWarpData` tile hole [param warp] falling onto [param map] lands on.
## Empty for a pair the list does not hold, which is Victory Road 3F's switch alone and which the source walks
## off the end for.
func gen1_dungeon_warp(map: int, warp: int) -> Dictionary:
	for row: Variant in _special_warps.get("dungeon_warps", []) as Array:
		var entry: Dictionary = row
		if int(entry.get("map", -1)) == map and int(entry.get("warp", -1)) == warp:
			return {"x": int(entry.get("x", 0)), "y": int(entry.get("y", 0))}
	return {}


## Whether `ForcedBikeOrSurfMaps` holds [param map] at [param cell], which is everything
## `CheckForceBikeOrSurf` asks of the table: which of the two rides it forces is the map id's own answer.
func gen1_forces_ride(map: int, cell: Vector2i) -> bool:
	for row: Variant in _special_warps.get("forced_bike_surf", []) as Array:
		var entry: Dictionary = row
		if int(entry.get("map", -1)) == map and int(entry.get("x", -1)) == cell.x \
			and int(entry.get("y", -1)) == cell.y:
			return true
	return false


## `BoulderDustAnimationOffsets` as pixel offsets from the player, by facing.
func gen1_boulder_dust_offsets() -> Array:
	var out: Array = []
	for row: Variant in _special_warps.get("boulder_dust_offsets", []) as Array:
		out.append(Vector2i(int((row as Dictionary)["x"]), int((row as Dictionary)["y"])))
	return out


## The Snorlax whose flute cells hold [param cell] on [param map], as the `SetEvent` and `CheckEvent` pair
## `ItemUsePokeFlute` reads there.
func gen1_snorlax_flute(map: int, cell: Vector2i) -> Dictionary:
	for row: Variant in _special_warps.get("snorlax_flute", []) as Array:
		var flute: Dictionary = row
		if int(flute.get("map", -1)) != map:
			continue
		for entry: Variant in flute.get("cells", []) as Array:
			var coords: Dictionary = entry
			if int(coords.get("x", -1)) == cell.x and int(coords.get("y", -1)) == cell.y:
				return {"fight": int(flute["fight"]), "beat": int(flute["beat"])}
	return {}


func gen1_new_game_warp() -> Dictionary:
	return _special_warp(_special_warps.get("new_game_warp", {}))


## One of `LoadSpecialWarpData`'s four cable club rows, by its name in `Gen1Layout.CABLE_CLUB_WARP_ROWS`;
## empty outside Generation 1.
func gen1_cable_club_warp(name: String) -> Dictionary:
	return _special_warp((_special_warps.get("cable_club_warps", {}) as Dictionary).get(name, {}))


func _special_warp(stored: Variant) -> Dictionary:
	if not stored is Dictionary or (stored as Dictionary).is_empty():
		return {}
	var row: Dictionary = stored
	return {
		"map": int(row["map"]), "x": int(row["x"]), "y": int(row["y"]),
		"tileset": int(row["tileset"]),
	}


func gen1_default_names(rival: bool) -> Array[String]:
	var out: Array[String] = []
	for value: Variant in _intro_names.get("rival" if rival else "player", []) as Array:
		out.append(String(value))
	return out


## One of the `db` lists ending in `-1` that `_import_special_warps` reads: `EscapeRopeTilesets`,
## `SafariZoneRestHouses` or `BikeRidingTilesets`.
func gen1_special_warp_list(name: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	for value: Variant in _special_warps.get(name, []) as Array:
		out.append(int(value))
	return out


## Yellow's `PikachuEmotionTable` with its mood and happiness lookups, empty on the other two.
func gen1_pikachu() -> Dictionary:
	return _pikachu


func landmark_count() -> int:
	var stored: Variant = _town_map.get("landmarks", [])
	return (stored as Array).size() if stored is Array else 0


## One `Landmarks` row: [code]{ x, y, codes }[/code], where x and y are screen pixels and `codes` is the name
## as `GetLandmarkName` copies it.
func landmark(index: int) -> Dictionary:
	var stored: Variant = _town_map.get("landmarks", [])
	if not stored is Array or index < 0 or index >= (stored as Array).size():
		return {}
	var row: Dictionary = (stored as Array)[index]
	var codes := PackedByteArray()
	for code: Variant in row.get("codes", []) as Array:
		codes.append(int(code))
	return {
		"x": int(row.get("x", 0)), "y": int(row.get("y", 0)), "codes": codes,
		## `LoadTownMapEntry`'s own packed pair, which only Generation 1 stores and only
		## `DisplayWildLocations`' Cerulean Cave test reads.
		"packed": int(row.get("packed", -1)),
	}


## The landmark standing for [param index]'s AREA: the lowest map id drawing the same `LoadTownMapEntry` cell
## under the same name, which is what a dungeon's floors share. Generation 2 has that in `wCurLandmark`, so it
## answers itself.
func area_landmark(index: int) -> int:
	if generation != RomRegistry.GEN1:
		return index
	if _areas.is_empty():
		for map: int in landmark_count():
			var entry: Dictionary = landmark(map)
			var key: String = "%d|%s" % [int(entry.get("packed", -1)), landmark_name(map)]
			if not _areas.has(key):
				_areas[key] = map
			_areas[map] = int(_areas[key])
	return int(_areas.get(index, index))


## The landmark naming [param map]'s area: `wCurLandmark` on Generation 2 and the shared `LoadTownMapEntry`
## cell on Generation 1, whose headers carry none.
func map_landmark(map: Gen2WorldMap) -> int:
	if map == null:
		return 0
	return area_landmark(map.number) if generation == RomRegistry.GEN1 else map.location


## A landmark's name as text. `<BSP>` reads as the space it is everywhere but the region map, where
## [Gen2TownMapPage] breaks the line on it instead.
func landmark_name(index: int) -> String:
	var entry: Dictionary = landmark(index)
	if entry.is_empty():
		return ""
	var out: String = ""
	for code: int in entry.get("codes", PackedByteArray()) as PackedByteArray:
		out += Gen1Text.character(code) if generation == RomRegistry.GEN1 \
			else Gen2Text.character(code)
	return out


## `PREDEFPAL_CGB_BADGE`, stored whole rather than as a pair.
func card_badge_palette() -> PackedColorArray:
	var stored: Variant = _card_palettes.get("badge", [])
	if not stored is Array or (stored as Array).size() < Gen2Layout.CARD_BADGE_PALETTE_COLORS:
		return PokePalette.pic_palette(PackedColorArray([Color.WHITE, Color.BLACK]))
	var colors := PackedColorArray()
	for packed: Variant in stored as Array:
		colors.append(PokePalette.from_packed(int(packed)))
	return colors


## One of `_CGB_Pokedex`'s three palettes by name: `interface` is PREDEFPAL_POKEDEX, `question_mark` what an
## unseen species' picture wears, and `cursor` the arrow's object palette. Empty when the cache does not carry
## it.
func pokedex_palette(name: String) -> PackedColorArray:
	var stored: Variant = _pokedex_palettes.get(name, [])
	if not stored is Array or (stored as Array).size() < PokePalette.COLORS_PER_PIC:
		return PackedColorArray()
	var colors := PackedColorArray()
	for packed: Variant in stored as Array:
		colors.append(PokePalette.from_packed(int(packed)))
	return colors


## `BillsPCOrangePalette`, the mon-pic box's colours while the PC's cursor stands on a row holding no Pokemon.
## Empty for a cache without the screen.
func pc_palette() -> PackedColorArray:
	if _pc_palette.size() < Gen2Layout.PC_PALETTE_COLORS:
		return PackedColorArray()
	var colors := PackedColorArray()
	for packed: Variant in _pc_palette:
		colors.append(PokePalette.from_packed(int(packed)))
	return colors


## `DrawPocketName`'s own 5x3 piece for [param pocket], as the tile numbers it copies. Empty for a cache
## without the screen, or for a pocket outside the four the tilemap holds.
func pack_pocket_name(pocket: int) -> PackedByteArray:
	var stored: Variant = _pack.get("pocket_names", [])
	var cells: int = Gen2Layout.PACK_NAME_COLUMNS * Gen2Layout.PACK_NAME_ROWS
	if not stored is Array or pocket < 0 or pocket >= Gen2Layout.PACK_POCKETS \
		or (stored as Array).size() < Gen2Layout.PACK_NAME_CELLS:
		return PackedByteArray()
	var out := PackedByteArray()
	for cell: int in cells:
		out.append(int((stored as Array)[pocket * cells + cell]))
	return out


## One of `_CGB_PackPals`' six palettes, Kris's set for [param female]. Empty where the cache does not carry
## it, which is every Gold and Silver cache for the female set.
func pack_palette(index: int, female: bool = false) -> PackedColorArray:
	var stored: Variant = _pack.get("female_palettes" if female else "palettes", [])
	if not stored is Array or index < 0 or index >= Gen2Layout.PACK_PALETTES:
		return PackedColorArray()
	var first: int = index * Gen2Layout.PACK_PALETTE_COLORS
	if (stored as Array).size() < first + Gen2Layout.PACK_PALETTE_COLORS:
		return PackedColorArray()
	var colors := PackedColorArray()
	for offset: int in Gen2Layout.PACK_PALETTE_COLORS:
		colors.append(PokePalette.from_packed(int((stored as Array)[first + offset])))
	return colors


## The four tiles of a species' footprint, in the `footprints` strip's own numbering: the two top halves where
## the species sits, and the two bottom halves [constant Gen2Layout.FOOTPRINT_HALF_STRIDE] tiles further on,
## which is the offset the source calls a forgotten tile-editor fix. Empty for a species outside the run.
func footprint_tiles(number: int) -> PackedInt32Array:
	if number < 1 or number > Gen2Layout.FOOTPRINT_SPECIES:
		return PackedInt32Array()
	var index: int = number - 1
	var first: int = (index / 8) * (8 * Gen2Layout.FOOTPRINT_TILES) \
		+ (index % 8) * Gen2Layout.FOOTPRINT_HALF_TILES
	return PackedInt32Array([
		first, first + 1,
		first + Gen2Layout.FOOTPRINT_HALF_STRIDE,
		first + Gen2Layout.FOOTPRINT_HALF_STRIDE + 1,
	])


## The three bar palettes in `GetHPPal`'s own order, and `ExpBarPalette`'s key beside them, both as [method
## bar_palette] takes them.
const PERSON: int = 0x10000 # Times a person of a Generation 3 mod's trainer, from one: 1024 alone is a secret base's owner.
const HP_BAR_PALETTE_NAMES: Array[String] = ["hp_green", "hp_yellow", "hp_red"]
const EXP_BAR_PALETTE: String = "exp"


## Which HP bar palette a bar of [param lit] pixels is drawn in. The colour follows what is drawn rather than
## the numbers behind it, which is why a bar can turn red on a Pokémon that still has a good few hit points.
static func hp_bar_palette_name(lit: int, gen1: bool = false) -> String:
	return HP_BAR_PALETTE_NAMES[hp_bar_palette_index(lit, gen1)]


## `GetHPPal`'s own answer, HP_GREEN, HP_YELLOW or HP_RED, for the callers that index a table with it rather
## than naming a palette; `GetHealthBarColor`'s 27.
static func hp_bar_palette_index(lit: int, gen1: bool = false) -> int:
	if lit >= (Gen1Layout.HP_GREEN_PIXELS if gen1 else Gen2Layout.HP_GREEN_PIXELS):
		return 0
	if lit >= Gen2Layout.HP_YELLOW_PIXELS:
		return 1
	return 2


func trainer_count() -> int:
	return _trainers.size()


## A trainer class in Generations 1 and 2, or an individual trainer ID in Generation 3. Zero is reserved and
## has no cached entry.
func trainer(number: int) -> Dictionary:
	if number > PERSON and generation == RomRegistry.GEN3:
		var persons: Array = trainer(number % PERSON).get("trainers", [])
		return trainer(number % PERSON).merged(persons[number / PERSON - 1], true) if number / PERSON <= persons.size() else {}
	var row: Dictionary = _content(Gen2ContentOverlay.KIND_TRAINER, _trainers, number)
	if generation < RomRegistry.GEN3 or int(row.get("class", 0)) < Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER:
		return row
	var own: Dictionary = row if number >= Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER else trainer(int(row["class"])) # A cartridge's trainer in a mod's class.
	row = row.merged({"class_name": own.get("class_name", "")}, true)
	return row if RomRegistry.is_ds(generation) or own.is_empty() else row.merged({"base_money": own["base_money"], "picture": own["picture"] if not (own["pic"] as Dictionary).is_empty() else _class_picture(int(own["like"]))}, true)


func gen3_trainer(number: int, index: int) -> int:
	return number if number > PERSON or index == 0 and number < Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER else number + (index + 1) * PERSON


func _class_picture(trainer_class: int) -> int: # What the first trainer of a Generation 3 class looks like.
	for row: Dictionary in _trainers:
		if int(row.get("class", -1)) == trainer_class:
			return int(row["picture"])
	return 0


func trainer_name(number: int) -> String:
	return String(trainer(number).get("name", ""))


## A trainer palette in index order: four colours on GB, sixteen on GBA.
func trainer_palette(number: int) -> PackedColorArray:
	var entry: Dictionary = trainer(number)
	if entry.is_empty():
		return PokePalette.pic_palette(PackedColorArray([Color.WHITE, Color.BLACK]))

	var stored: Array = entry.get("palette", [])
	if generation == RomRegistry.GEN3:
		var colors := PackedColorArray()
		for packed: Variant in stored:
			colors.append(PokePalette.from_packed(int(packed)))
		return colors
	if stored.size() < 2:
		return PokePalette.monochrome()
	return PokePalette.pic_palette(PackedColorArray([
		PokePalette.from_packed(int(stored[0])),
		PokePalette.from_packed(int(stored[1])),
	]))


## Individual trainers within a GB class, or one for a stored GBA trainer ID.
func trainer_party_count(number: int) -> int:
	if generation == RomRegistry.GEN3:
		return (trainer(number).get("trainers", [{}]) as Array).size() if not trainer(number).is_empty() else 0
	return (trainer(number).get("trainers", []) as Array).size()


## A GB class member or a GBA individual (index zero but for a mod's). Party fields are integers; GBA rows also retain IV
## bytes and the trainer's own flags and attributes.
func trainer_party(number: int, index: int = 0) -> Dictionary:
	if generation == RomRegistry.GEN3:
		return _gen3_trainer_party(gen3_trainer(number, index))
	var trainers: Array = trainer(number).get("trainers", [trainer(number)] if RomRegistry.is_ds(generation) and not trainer(number).is_empty() else [])
	if index < 0 or index >= trainers.size():
		return {}

	var entry: Dictionary = trainers[index]
	var party: Array = []
	for mon: Dictionary in (entry.get("party", []) as Array):
		var moves: Array = []
		for move_number: Variant in (mon.get("moves", []) as Array):
			moves.append(int(move_number))
		party.append({
			"level": int(mon.get("level", 0)),
			"species": int(mon.get("species", 0)),
			"item": int(mon.get("item", 0)),
			"moves": moves,
		})

	return {
		"name": String(entry.get("name", "")),
		"type": int(entry.get("type", 0)),
		"party": party,
		## Generation 1's `ReadTrainer` rows, see [method Gen2TrainerParty.apply_special_moves].
		"special_moves": (entry.get("special_moves", []) as Array).duplicate(true),
	}


## Restore Generation 3's scalar and array numbers without dropping its IV byte or individual attributes,
## which the older class-party schema cannot express.
func _gen3_trainer_party(number: int) -> Dictionary:
	var entry: Dictionary = trainer(number).duplicate(true)
	if entry.is_empty():
		return {}
	for key: String in ["number", "class", "type", "picture", "encounter_music", "ai_flags", "base_money", "pic_size"]:
		entry[key] = int(entry[key])
	for key: String in ["items", "palette"]:
		entry[key] = (entry[key] as Array).map(func(value: Variant) -> int: return int(value))
	for key: String in ["size", "y_offset"]:
		entry["pic_coordinates"][key] = int(entry["pic_coordinates"][key])
	for mon: Dictionary in entry["party"]:
		for key: String in ["species", "level", "iv", "item"]:
			mon[key] = int(mon[key])
		mon["moves"] = (mon["moves"] as Array).map(func(move_number: Variant) -> int: return int(move_number))
	return entry


## A GB class's AI and reward, or a GBA individual's items, AI and battle flags.
func trainer_attributes(number: int) -> Dictionary:
	if generation == RomRegistry.GEN3:
		var individual: Dictionary = _gen3_trainer_party(number)
		if individual.is_empty():
			return {}
		return {"items": individual["items"], "ai_flags": individual["ai_flags"],
			"base_money": individual["base_money"], "double_battle": individual["double_battle"]}
	var entry: Dictionary = trainer(number)
	if entry.is_empty():
		return {}

	var attributes: Dictionary = entry.get("attributes", {})
	var layers: Array = []
	for layer: Variant in attributes.get("ai_layers", []) as Array:
		layers.append(int(layer))
	return {
		"item1": int(attributes.get("item1", 0)),
		"item2": int(attributes.get("item2", 0)),
		"base_reward": int(attributes.get("base_reward", 0)),
		"ai_move_weights": int(attributes.get("ai_move_weights", 0)),
		"ai_item_switch": int(attributes.get("ai_item_switch", 0)),
		## `TrainerClassMoveChoiceModifications` and `TrainerAIPointers`.
		"ai_layers": layers,
		"ai_count": int(attributes.get("ai_count", 0)),
		"ai_routine": String(attributes.get("ai_routine", "")),
	}


## A trainer class's own DVs as [method Gen2BattleMon.create]'s [code]dv_word[/code], [constant
## Gen2BattleMon.PERFECT_DVS] for a class the cache does not carry. Generation 1 writes one word for every
## class; Generation 3 has IVs, not DVs.
func trainer_dvs(number: int) -> int:
	if generation == RomRegistry.GEN3:
		return 0
	if generation == RomRegistry.GEN1:
		return Gen1Layout.TRAINER_DVS
	var entry: Dictionary = trainer(number)
	if entry.is_empty():
		return Gen2BattleMon.PERFECT_DVS
	return int(entry.get("dvs", Gen2BattleMon.PERFECT_DVS))


## A GB encounter track; GBA encounter categories await its music engine.
func trainer_encounter_music(number: int) -> Dictionary:
	if generation == RomRegistry.GEN3:
		return {}
	var track: int = int(trainer(number).get("encounter_music", -1))
	if track <= 0:
		return {}
	if generation == RomRegistry.GEN1:
		return gen1_sound(Gen1Layout.MEET_TRAINER_MUSIC_BANK, track)
	return world_audio(&"music", track)


## `GetPlayerOrMonPalettePointer`: the backpic's colours, which the Dude shares, so [param kind] is a gender
## rather than a picture.
func player_palette(kind: String) -> PackedColorArray:
	var stored: Variant = _player_palettes.get(kind, null)
	if not stored is Array or (stored as Array).size() < 2:
		return PokePalette.pic_palette(PackedColorArray([Color.WHITE, Color.BLACK]))
	return PokePalette.pic_palette(PackedColorArray([
		PokePalette.from_packed(int((stored as Array)[0])),
		PokePalette.from_packed(int((stored as Array)[1])),
	]))


## `_CGB_BattleGrayscale`'s, which is `PredefPals`' `BLACKOUT`: white, two grays and black. Every background
## and object palette holds it from `StartBattle`'s own `GetSGBLayout` until `SCGB_BATTLE_COLORS` replaces it
## after `BattleIntroSlidingPics`, which is why a battle slides in without colour.
func battle_grayscale_palette() -> PackedColorArray:
	if _battle_grayscale_palette.size() < Gen2Layout.PREDEF_PALETTE_COLORS:
		return PackedColorArray()
	var out := PackedColorArray()
	for packed: Variant in _battle_grayscale_palette:
		out.append(PokePalette.from_packed(int(packed)))
	return out


## `_CGB_MoveList`'s background palette, `PredefPals`' `GOLDENROD`. White and black on a cartridge with no pin
## for it, which is what the screen was drawn in before it was imported.
func move_screen_palette() -> PackedColorArray:
	return _predef_colors(_move_screen_palette)


## One of `StatsScreenPagePals`, the whole four-colour palette a page indicator block wears. Pages past the
## cartridge's three are this project's own ([method Gen2StatsScreenPage.page_count]), so they cycle the
## three.
func stats_page_palette(page: int) -> PackedColorArray:
	var pages: Variant = _stats_screen_palettes.get("pages", [])
	if not pages is Array or (pages as Array).is_empty():
		return PokePalette.pic_palette(PackedColorArray([Color.WHITE, Color.BLACK]))
	return _predef_colors((pages as Array)[_stats_page_index(page, (pages as Array).size())])


## One of `StatsScreenPals`, the colour `LoadStatsScreenPals` writes over colour 0 of the HP and exp palettes,
## so the open page tints the lower screen. White for a cartridge with no pin, which draws the page the way it
## was drawn before.
func stats_page_tint(page: int) -> Color:
	var tints: Variant = _stats_screen_palettes.get("tints", [])
	if not tints is Array or (tints as Array).is_empty():
		return Color.WHITE
	return PokePalette.from_packed(
		int((tints as Array)[_stats_page_index(page, (tints as Array).size())])
	)


## `LoadStatsScreenPals`' own `dec c`: the pink page is 1 and the table starts at 0.
func _stats_page_index(page: int, count: int) -> int:
	return posmod(page - Gen2StatsScreenPage.PINK_PAGE, count)


func _predef_colors(stored: Variant) -> PackedColorArray:
	if not stored is Array or (stored as Array).size() < Gen2Layout.PREDEF_PALETTE_COLORS:
		return PokePalette.pic_palette(PackedColorArray([Color.WHITE, Color.BLACK]))
	var out := PackedColorArray()
	for packed: Variant in stored as Array:
		out.append(PokePalette.from_packed(int(packed)))
	return out


## `StartTrainerBattle_LoadPokeBallGraphics`' own palette, which every background tile is drawn in while a
## trainer transition runs. The dark one is `wTimeOfDayPal`'s `DARKNESS_F`.
func battle_transition_palette(dark: bool = false) -> PackedColorArray:
	var stored: Variant = _transition_palettes.get("dark" if dark else "day", null)
	if not stored is Array or (stored as Array).size() < Gen2Layout.TRANSITION_PALETTE_COLORS:
		return PokePalette.pic_palette(PackedColorArray([Color.WHITE, Color.BLACK]))
	var out := PackedColorArray()
	for packed: Variant in stored as Array:
		out.append(PokePalette.from_packed(int(packed)))
	return out


## `GetTrainerBackpic`. The kinds are the generation's own: Chris, Kris and the Dude in Generation 2, the
## player and the old man in Generation 1; Gold and Silver ship no Kris and answer empty.
func player_backpic(kind: String) -> Dictionary:
	var kinds: Array[String] = Gen1Layout.PLAYER_BACKPICS if generation == RomRegistry.GEN1 \
		else Gen2Layout.PLAYER_BACKPICS
	var slot: int = kinds.find(kind)
	if slot < 0:
		return {}
	var cell: int = int(atlas("player_back").get("cell", 0))
	if cell <= 0:
		return {}
	return {"atlas": "player_back", "slot": slot, "width": cell, "height": cell}


func player_frontpic(slot: int = 0) -> Dictionary:
	var cell: int = int(atlas("player_front").get("cell", 0))
	if cell <= 0 or slot < 0 or slot >= int(atlas("player_front").get("decoded", 0)):
		return {}
	return {"atlas": "player_front", "slot": slot, "width": cell, "height": cell}


func gen3_trainer_palette(picture: int) -> Array: # `gTrainerFrontPicPaletteTable[picture]` as BGR555 numbers, for a GBA picture no individual need use.
	if picture >= Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER:
		return trainer(picture).get("palette", [])
	return _trainer_palettes[picture] if picture >= 0 and picture < _trainer_palettes.size() else []


## GB classes index atlas cells; GBA individuals carry a shared picture ID.
func trainer_pic(number: int) -> Dictionary:
	var entry: Dictionary = trainer(number)
	if entry.is_empty():
		return {}

	var supplied: Dictionary = _supplied_pic(entry.get("pic", {}))
	if not supplied.is_empty():
		return supplied

	var cell: int = int(atlas("trainers").get("cell", 0))
	if cell <= 0:
		return {}
	var slot: int = int(entry["picture"]) if generation == RomRegistry.GEN3 else number - 1
	return {"atlas": "trainers", "slot": slot, "width": cell, "height": cell}


func atlas(name: String) -> Dictionary:
	var value: Variant = _atlases.get(name, {})
	if not value is Dictionary:
		return {}

	var out: Dictionary = {}
	for key: String in value:
		out[key] = int(value[key])
	return out


func atlas_indices(name: String) -> PackedByteArray:
	if _indices.has(name):
		return _indices[name]

	var indices: PackedByteArray = RomCache.read_indices(RomCache.pic_path(directory, name))
	_indices[name] = indices
	return indices


func tile_sheet(name: String) -> Dictionary:
	var value: Variant = _tiles.get(name, {})
	if not value is Dictionary:
		return {}

	var out: Dictionary = {}
	for key: String in value:
		out[key] = int(value[key])
	return out


func tile_indices(name: String) -> PackedByteArray:
	var key: String = "tiles/%s" % name
	if _indices.has(key):
		return _indices[key]

	var indices: PackedByteArray = RomCache.read_indices(RomCache.tile_path(directory, name))
	_indices[key] = indices
	return indices


## Where a species sits in an atlas: { atlas, slot, width, height } in pixels. Smaller Game Boy pics occupy
## the top-left of a cell. Generation 3 frame -1 selects the cartridge's native picture; nonnegative frames
## select stored data. Mod pictures carry their own pixels; see [method _supplied_pic].
func species_pic(number: int, back: bool = false, frame: int = -1) -> Dictionary:
	if number >= Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER and generation == RomRegistry.GEN3:
		return gen3_added(number).picture(number, back, frame)
	var entry: Dictionary = species(number)
	if entry.is_empty():
		return {}

	var supplied: Dictionary = _supplied_pic(
		(entry.get("pics", {}) as Dictionary).get("back" if back else "front", {})
	)
	if not supplied.is_empty():
		return supplied

	# Unown's main slot is form A; the other forms have their own atlases.
	var name: String = "back" if back else "front"
	if generation == RomRegistry.GEN3:
		var selected: int = frame
		if selected < 0:
			selected = int(entry.get("pic_default_frames", {}).get(name, 0))
		if selected >= int(entry.get("pic_frames", {}).get(name, 0)):
			return {}
		name = name if selected == 0 else "%s_%d" % [name, selected]
	var cell: int = int(atlas(name).get("cell", 0))
	if cell <= 0:
		return {}
	if back:
		return {"atlas": name, "slot": number - 1, "width": cell, "height": cell}

	var tiles: Array = entry["front_tiles"]
	return {
		"atlas": name,
		"slot": number - 1,
		"width": int(tiles[0]) * PokeTiles.TILE_WIDTH,
		"height": int(tiles[1]) * PokeTiles.TILE_HEIGHT,
	}


## `GetEggFrontpic`'s picture, in [method species_pic]'s shape. Empty on a cache written before eggs had one.
func egg_pic() -> Dictionary:
	if _egg_pic.is_empty() or atlas("egg_front").is_empty():
		return {}
	var name: String = "egg_front"
	var side: int = int(_egg_pic.get("tiles", 0)) * PokeTiles.TILE_WIDTH
	return {"atlas": name, "slot": 0, "width": side, "height": side}


## `Hatch_LoadFrontpicPal`'s palette for the egg itself.
func egg_palette(shiny: bool = false) -> PackedColorArray:
	var stored: Variant = (_egg_pic.get("palette", {}) as Dictionary).get(
		"shiny" if shiny else "normal", null
	)
	if not stored is Array or (stored as Array).size() < 2:
		return PokePalette.pic_palette(PackedColorArray([Color.WHITE, Color.BLACK]))
	return PokePalette.pic_palette(PackedColorArray([
		PokePalette.from_packed(int((stored as Array)[0])),
		PokePalette.from_packed(int((stored as Array)[1])),
	]))


## A mod's own picture for a numbered row, in [method species_pic]'s shape but carrying the pixels instead of
## an atlas cell to crop. The atlases hold exactly the cartridge's slots, so a defined species or trainer
## class has no cell to point at and supplies decoded indices on its own row instead. [method
## Gen2PicImage.atlas_cell] takes either, which is what lets every screen draw both without knowing which it
## has.
func _supplied_pic(art: Variant) -> Dictionary:
	if not art is Dictionary or (art as Dictionary).is_empty():
		return {}
	var tiles: int = int((art as Dictionary).get("tiles", 0))
	var indices: Variant = (art as Dictionary).get("indices", null)
	if tiles <= 0 or not indices is PackedByteArray:
		return {}
	return {
		"atlas": "",
		"slot": -1,
		"indices": indices,
		"width": tiles * PokeTiles.TILE_WIDTH,
		"height": tiles * PokeTiles.TILE_HEIGHT,
	}


## Where a species' animation tiles sit, in [method species_pic]'s shape. The cell is the same square as the
## front pic's and holds the `w * h` tiles `GetAnimatedEnemyFrontpic` copies out of the run behind the
## picture. Empty for a cartridge with no pic animation and for a mod's own supplied picture, neither of which
## has frames to draw. One of `GetMonHeader`'s three pictures outside the species run, by name.
func gen1_special_pic(name: String) -> Dictionary:
	var slot: int = Gen1Layout.SPECIAL_PICS.values().find(name)
	var cell: int = int(atlas("special_front").get("cell", 0))
	if slot < 0 or cell <= 0:
		return {}
	var side: int = int(Gen1Layout.SPECIAL_PIC_TILES.get(name, 0)) * PokeTiles.TILE_WIDTH
	return {"atlas": "special_front", "slot": slot, "width": side, "height": side}


func species_pic_animation(number: int, unown_form: int = 0) -> Dictionary:
	if pic_animation(number, unown_form).is_empty():
		return {}
	var pic: Dictionary = species_pic(number, false)
	if pic.is_empty() or pic.has("indices"):
		return {}
	if number == Gen2Layout.UNOWN_SPECIES and unown_form > 0:
		pic["atlas"] = "unown_front_anim"
		pic["slot"] = unown_form - 1
		return pic
	pic["atlas"] = "front_anim"
	return pic


## `AnimateFrontpic`'s record for a species, or for one of Unown's letters when [param unown_form] is a letter
## rather than zero: { height, script, idle, frames }, the scripts and each frame as a [PackedByteArray].
## Empty for Gold and Silver, which have no pic animation at all, and for an egg: `AnimateMon_CheckIfPokemon`
## refuses `EGG`; see [method egg_pic_animation].
func pic_animation(number: int, unown_form: int = 0) -> Dictionary:
	var section: Dictionary = _pic_anims()
	if section.is_empty():
		return {}

	var value: Variant = null
	if number == Gen2Layout.UNOWN_SPECIES and unown_form > 0:
		var letters: Variant = section.get("unown", [])
		if letters is Array and unown_form - 1 < (letters as Array).size():
			value = (letters as Array)[unown_form - 1]
	else:
		value = (section.get("species", {}) as Dictionary).get(str(number), null)
	if not value is Dictionary:
		return {}

	return _pic_anim_record(value as Dictionary)


## `EggAnimation`, `EggAnimationIdle`, `EggFrames` and `EggBitmasks` in [method pic_animation]'s shape:
## `StatsScreen_AnimateEgg`'s, Crystal only.
func egg_pic_animation() -> Dictionary:
	var value: Variant = _pic_anims().get("egg", null)
	return _pic_anim_record(value as Dictionary) if value is Dictionary else {}


func egg_pic_animation_cell() -> Dictionary:
	var pic: Dictionary = egg_pic()
	if pic.is_empty() or egg_pic_animation().is_empty() or atlas("egg_front_anim").is_empty():
		return {}
	pic["atlas"] = "egg_front_anim"
	return pic


func _pic_anim_record(record: Dictionary) -> Dictionary:
	var blob: PackedByteArray = _blob("pic_anims")
	var frames: Array = []
	for frame: Variant in (record.get("frames", []) as Array):
		frames.append(_payload_bytes(frame, blob))
	return {
		"height": int(record.get("height", 0)),
		"script": _payload_bytes(record.get("script", []), blob),
		"idle": _payload_bytes(record.get("idle", []), blob),
		"frames": frames,
	}


## The whole Battle Tower block, empty on a cartridge that has no tower: { trainers, mons, class_genders,
## class_sprites, texts, level_rows, menu_rows, menu_text }. See [Gen2BattleTower], which is the only reader.
func battle_tower() -> Dictionary:
	if _claim_section("battle_tower"):
		_battle_tower_section = _read_section(RomCache.battle_tower_path(directory), false)
	return _battle_tower_section


func has_battle_tower() -> bool:
	return not battle_tower().is_empty()


## One `BattleTowerMons` row as the party-mon struct plus nickname it is: [param group] is
## `wBTChoiceOfLvlGroup - 1` and [param index] the row inside it. Empty when either is outside the table.
func battle_tower_mon(group: int, index: int) -> PackedByteArray:
	var groups: Variant = battle_tower().get("mons", [])
	if not groups is Array or group < 0 or group >= (groups as Array).size():
		return PackedByteArray()
	var rows: Variant = (groups as Array)[group]
	if not rows is Array or index < 0 or index >= (rows as Array).size():
		return PackedByteArray()
	return _payload_bytes((rows as Array)[index], _blob("battle_tower"))


func _pic_anims() -> Dictionary:
	if _claim_section("pic_anims"):
		_pic_anims_section = _read_section(RomCache.pic_anims_path(directory), false)
	return _pic_anims_section


## One of Unown's forms, which live outside the species tables.
func unown_pic(form: int, back: bool = false, frame: int = -1) -> Dictionary:
	var forms: int = Gen3Layout.UNOWN_FORMS if generation == RomRegistry.GEN3 else Gen2Layout.UNOWN_FORMS
	if form < 0 or form >= forms:
		return {}

	var pic: Dictionary = species_pic(Gen2Layout.UNOWN_SPECIES, back, frame)
	if pic.is_empty():
		return {}

	pic["atlas"] = "unown_back" if back else "unown_front"
	if generation == RomRegistry.GEN3 and frame > 0:
		pic["atlas"] = "%s_%d" % [pic["atlas"], frame]
	if atlas(pic["atlas"]).is_empty():
		return {}
	pic["slot"] = form
	return pic


## True once [param section] has been read, marking it read on the first ask. The caller fills the matching
## member; a section is only ever read once.
func _claim_section(section: String) -> bool:
	if _sections.has(section):
		return false
	_sections[section] = true
	return true


## One cached world file, as an Array or a Dictionary. A file that is missing or the wrong shape answers
## empty, which is the same answer an unimported section gave before these became lazy.
func _read_section(path: String, as_array: bool) -> Variant:
	var value: Variant = RomCache.read_json(path)
	if as_array:
		return value if value is Array else []
	return value if value is Dictionary else {}


## The binary blob a section's byte spans address, read once and kept. It is a [PackedByteArray], so it costs
## one byte per cartridge byte rather than the twenty-odd a Variant in an Array costs.
func _blob(section: String) -> PackedByteArray:
	var key: String = "blob/%s" % section
	if _indices.has(key):
		return _indices[key]
	var data: PackedByteArray = RomCache.read_blob(
		RomCache.blob_path(_section_json_path(section))
	)
	_indices[key] = data
	return data


func _section_json_path(section: String) -> String:
	match section:
		"tilesets":
			return RomCache.world_tilesets_path(directory)
		"scripts":
			return RomCache.world_scripts_path(directory)
		"standard_scripts":
			return RomCache.world_standard_scripts_path(directory)
		"text":
			return RomCache.world_text_path(directory)
		"movements":
			return RomCache.world_movements_path(directory)
		"command_queues":
			return RomCache.world_command_queues_path(directory)
		"audio":
			return RomCache.world_audio_path(directory)
		"battle_anims":
			return RomCache.battle_anims_path(directory)
		"pic_anims":
			return RomCache.pic_anims_path(directory)
		"battle_tower":
			return RomCache.battle_tower_path(directory)
		"overworld_effects":
			return RomCache.overworld_effects_path(directory)
	return ""


func _headers() -> Dictionary: # Generation 4 numbers its maps in one run: group 0.
	if not RomRegistry.keeps_own_state(generation):
		return {}
	if _claim_section("headers"):
		_world_headers = _read_section(RomCache.world_maps_path(directory), false)
	return _world_headers


func _maps() -> Array:
	if RomRegistry.keeps_own_state(generation):
		return []
	if _claim_section("maps"):
		for value: Dictionary in _read_section(RomCache.world_maps_path(directory), true):
			var map: Gen2WorldMap = Gen2WorldMap.from_cache(value)
			map.generation = generation
			map.name = Gen1Layout.map_name(id, map.number) \
				if generation == RomRegistry.GEN1 \
				else Gen2Layout.map_name(Gen2WorldState.is_crystal_game_id(id), map.group, map.number)
			# The first record of a duplicated identity wins, matching the scan this replaced.
			var key := Vector2i(map.group, map.number)
			if not _world_map_index.has(key):
				_world_map_index[key] = _world_maps.size()
				_world_map_names[map.name] = _world_map_index[key]
			_world_maps.append(map)
	return _world_maps


func _scripts() -> Dictionary:
	if _claim_section("scripts"):
		_world_scripts = _read_section(RomCache.world_scripts_path(directory), false)
	return _world_scripts


func _standard_scripts() -> Dictionary:
	if _claim_section("standard_scripts"):
		_world_standard_scripts = _read_section(
			RomCache.world_standard_scripts_path(directory), false
		)
	return _world_standard_scripts


func _text() -> Dictionary:
	if _claim_section("text"):
		_world_text = _read_section(RomCache.world_text_path(directory), false)
	return _world_text


func _movements() -> Dictionary:
	if _claim_section("movements"):
		_world_movements = _read_section(RomCache.world_movements_path(directory), false)
	return _world_movements


func _command_queues() -> Dictionary:
	if _claim_section("command_queues"):
		_world_command_queues = _read_section(
			RomCache.world_command_queues_path(directory), false
		)
	return _world_command_queues


func _tilesets() -> Dictionary:
	if generation == RomRegistry.GEN3:
		return {}
	if _claim_section("tilesets"):
		for value: Dictionary in _read_section(RomCache.world_tilesets_path(directory), true):
			var tileset: Gen2WorldTileset = Gen2WorldTileset.from_cache(value)
			tileset.name = Gen1Layout.tileset_name(id, tileset.number) \
				if generation == RomRegistry.GEN1 \
				else Gen2Layout.tileset_name(Gen2WorldState.is_crystal_game_id(id), tileset.number)
			_world_tilesets[tileset.number] = tileset
	return _world_tilesets


func world_tileset_named(name: StringName) -> Gen2WorldTileset:
	for tileset: Gen2WorldTileset in _tilesets().values():
		if tileset.name == name:
			return tileset
	return null


func _encounters() -> Dictionary:
	if _claim_section("encounters"):
		_world_encounters = _read_section(RomCache.world_encounters_path(directory), false)
	return _world_encounters


func _palettes() -> Array:
	if _claim_section("palettes"):
		_world_palettes = _read_section(RomCache.world_palettes_path(directory), true)
	return _world_palettes


func _roofs() -> Dictionary:
	if _claim_section("roofs"):
		_world_roofs = _read_section(RomCache.world_roofs_path(directory), false)
	return _world_roofs


func _animation_assets() -> Dictionary:
	if _claim_section("animation_assets"):
		_world_animation_assets = _read_section(
			RomCache.world_animation_assets_path(directory), false
		)
	return _world_animation_assets


func _sprites() -> Array:
	if _claim_section("sprites"):
		_overworld_sprites = _read_section(RomCache.overworld_sprites_path(directory), true)
	return _overworld_sprites


func _overworld_effect_records() -> Array:
	if _claim_section("overworld_effects"):
		_overworld_effects = _read_section(RomCache.overworld_effects_path(directory), true)
	return _overworld_effects


func _party_menu_icon_palettes() -> Array:
	if _claim_section("party_menu_icon_palettes"):
		_party_menu_icon_palette_rows = _read_section(
			RomCache.party_menu_icon_palettes_path(directory), true
		)
	return _party_menu_icon_palette_rows


func _sprite_palettes() -> Array:
	if _claim_section("sprite_palettes"):
		_overworld_sprite_palettes = _read_section(
			RomCache.overworld_sprite_palettes_path(directory), true
		)
	return _overworld_sprite_palettes


func _menus() -> Dictionary:
	if _claim_section("menus"):
		_world_menus = _read_section(RomCache.world_menus_path(directory), false)
	return _world_menus


func _marts() -> Dictionary:
	if _claim_section("marts"):
		_world_marts = _read_section(RomCache.world_marts_path(directory), false)
	return _world_marts


func _fruit_trees() -> Array:
	if _claim_section("fruit_trees"):
		_world_fruit_trees = _read_section(
			RomCache.world_fruit_trees_path(directory), true
		)
	return _world_fruit_trees


func _spawns() -> Dictionary:
	if _claim_section("spawns"):
		_world_spawns = _read_section(RomCache.world_spawns_path(directory), false)
	return _world_spawns


func _phone() -> Dictionary:
	if _claim_section("phone"):
		_world_phone = _read_section(RomCache.world_phone_path(directory), false)
	return _world_phone


func _audio() -> Dictionary:
	if _claim_section("audio"):
		_world_audio = _read_section(RomCache.world_audio_path(directory), false)
	return _world_audio


func _battle_anims() -> Dictionary:
	if _claim_section("battle_anims"):
		_battle_anims_section = _read_section(RomCache.battle_anims_path(directory), false)
	return _battle_anims_section


func _read_array(path: String) -> Array:
	var value: Variant = RomCache.read_json(path)
	return value if value is Array else []


func _read_int_array(path: String) -> Array[int]:
	var out: Array[int] = []
	for value: Variant in _read_array(path):
		out.append(int(value))
	return out


func _entry(rows: Array, index: int) -> Dictionary:
	if index < 0 or index >= rows.size():
		return {}
	return rows[index]


## One numbered content row, with the mod overlay consulted first: the chokepoint species, moves, items and
## trainers all read through, and so the one place that has to know a mod may have added or changed one.
## Everything carried on a species row rides along, because [method learnset], [method evolutions] and the
## TM/HM gate all read them back off this row. Numbering is one-based, the cartridge's own.
func _content(kind: StringName, rows: Array, number: int) -> Dictionary:
	return _overlaid(kind, number, _entry(rows, number - 1))


## The same for a row that is not one of the numbered content tables: an encounter record or a fishing group,
## whose number is a table coordinate. A number of -1 is a row no mod could have named and is answered
## untouched.
func _overlaid(kind: StringName, number: int, base: Dictionary) -> Dictionary:
	if _overlay == null or _overlay.is_empty() or number < 0:
		return base
	return _overlay.resolve(kind, number, base)


## The catalog of gameplay sites this cartridge holds, built once and kept: the walk is the whole script
## corpus and nothing about it changes while a cache is open. See [Gen2WorldCatalog].
func catalog() -> Gen2WorldCatalog:
	if _catalog != null:
		return _catalog
	## The scan costs about thirteen seconds and its answer is a function of the cache alone, so it is read
	## from the sidecar the import wrote. A cache from a build before the sidecar existed, or one whose
	## sidecar is stale, pays the scan once and then has one.
	_catalog = Gen2WorldCatalog.from_dict(
		self, RomCache.read_json(RomCache.world_catalog_path(directory))
	)
	if _catalog != null:
		return _catalog
	_catalog = Gen2WorldCatalog.build(self)
	RomCache.write_json(RomCache.world_catalog_path(directory), _catalog.to_dict())
	return _catalog


## One catalog row with any patch folded in. Called by the catalog itself, which holds the rows; nothing else
## should need it.
func overlaid_check(check_id: int, base: Dictionary) -> Dictionary:
	return _overlaid(Gen2ContentOverlay.KIND_CHECK, check_id, base)


## Whether any mod content reaches this cache at all, which is the one check a hot path pays before asking the
## overlay anything. Not the SHARED overlay: a tool or a test may hand this cache one of its own.
func set_text_overlay(overlay: Gen2TextOverlay) -> void:
	_text_overlay = overlay
	_gen3_assets = {}
	_gen4_texts = {}


func has_content_overlay() -> bool:
	return _overlay != null and not _overlay.is_empty()


## Replaces the mod content this cache answers with. For a tool or a test that needs content of its own
## without touching the shared overlay.
func set_content_overlay(overlay: Gen2ContentOverlay) -> void:
	_overlay = overlay


func content_revision() -> int:
	return _overlay.revision if _overlay != null else 0


func _service_row(
	value: Variant, index: int, blob: PackedByteArray = PackedByteArray()
) -> Dictionary:
	if not value is Array or index < 0 or index >= (value as Array).size():
		return {}
	return _coerce_service_dictionary((value as Array)[index], blob)


func _service_rows_count(value: Variant) -> int:
	return (value as Array).size() if value is Array else 0


func _coerce_service_dictionary(
	value: Variant, blob: PackedByteArray = PackedByteArray()
) -> Dictionary:
	var coerced: Variant = _coerce_service_value(value, blob)
	return coerced if coerced is Dictionary else {}


func _coerce_service_value(value: Variant, blob: PackedByteArray) -> Variant:
	if value is float:
		return int(value)
	if value is Array:
		var array: Array = []
		for entry: Variant in value as Array:
			array.append(_coerce_service_value(entry, blob))
		return array
	if value is Dictionary:
		var dictionary: Dictionary = {}
		for key: Variant in value:
			# Downstream readers receive blob payloads through the same `bytes` field.
			if String(key) == RomCache.PAYLOAD_KEY:
				dictionary[RomCache.BYTES_KEY] = _span_bytes(value[key], blob)
				continue
			dictionary[key] = _coerce_service_value(value[key], blob)
		return dictionary
	return value


## Resolves one cached byte run, whichever way the cache holds it. A record carrying a [constant
## RomCache.PAYLOAD_KEY] is a span into the section's blob. A bare Array is read inline, which is what a
## hand-written test fixture holds. The two never have to be told apart by shape: the key says which one this
## is.
func _payload_bytes(value: Variant, blob: PackedByteArray) -> PackedByteArray:
	if value is PackedByteArray:
		return value
	if value is Dictionary and (value as Dictionary).has(RomCache.PAYLOAD_KEY):
		return _span_bytes((value as Dictionary)[RomCache.PAYLOAD_KEY], blob)
	if not value is Array:
		return PackedByteArray()
	var raw: Array = value as Array
	var out := PackedByteArray()
	out.resize(raw.size())
	for index: int in out.size():
		out[index] = int(raw[index]) & 0xFF
	return out


## Reads an [offset, length] span out of a section blob. A span that does not address the blob answers empty
## rather than reading a neighbouring record.
func _span_bytes(span: Variant, blob: PackedByteArray) -> PackedByteArray:
	if not span is Array or (span as Array).size() != RomCache.PAYLOAD_SPAN:
		return PackedByteArray()
	var at: int = int((span as Array)[0])
	var length: int = int((span as Array)[1])
	if at < 0 or length < 0 or at + length > blob.size():
		return PackedByteArray()
	return blob.slice(at, at + length)
