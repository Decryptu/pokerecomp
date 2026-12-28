class_name Gen4Code
extends RefCounted
## The scripts of the two Nintendo DS generations for shared code, loaded when first wanted: a class it names is compiled at every start, with all that one names.

const PATH: String = "res://game/%s.gd"
const PARTS: Dictionary[StringName, Dictionary] = { ## What each generation has of its own under one name.
	&"title": {RomRegistry.GEN4: &"gen4/gen4_title_page", RomRegistry.GEN5: &"gen5/gen5_title_page"},
	&"audio": {RomRegistry.GEN4: &"gen4/gen4_audio", RomRegistry.GEN5: &"gen5/gen5_audio"},
	&"state": {RomRegistry.GEN4: &"gen4/gen4_state", RomRegistry.GEN5: &"gen5/gen5_state"},
	&"rehearsal": {RomRegistry.GEN4: &"gen4/gen4_rehearsal", RomRegistry.GEN5: &"gen5/gen5_rehearsal"},
	&"sram": {RomRegistry.GEN4: &"save/gen4_sram_adapter", RomRegistry.GEN5: &"gen5/gen5_sram_adapter"},
	&"encounters": {RomRegistry.GEN4: &"gen4/gen4_encounter_tables", RomRegistry.GEN5: &"gen5/gen5_encounter_tables"},
	&"roamers": {RomRegistry.GEN4: &"gen4/gen4_field_roamers", RomRegistry.GEN5: &"gen5/gen5_field_roamers"},
	&"field_moves": {RomRegistry.GEN4: &"gen4/gen4_field_moves", RomRegistry.GEN5: &"gen5/gen5_field_uses"},
	&"records": {RomRegistry.GEN4: &"gen4/gen4_field_records", RomRegistry.GEN5: &"gen5/gen5_counts"},
	&"move_scripts": {RomRegistry.GEN4: &"gen4/gen4_move_scripts", RomRegistry.GEN5: &"gen5/gen5_move_scripts"},
	&"added": {RomRegistry.GEN4: &"gen4/gen4_added", RomRegistry.GEN5: &"gen5/gen5_added"},
	&"world_catalog": {RomRegistry.GEN4: &"gen4/gen4_world_catalog", RomRegistry.GEN5: &"gen5/gen5_world_catalog"},
	&"world_reachability": {RomRegistry.GEN4: &"gen4/gen4_world_reachability", RomRegistry.GEN5: &"gen5/gen5_world_reachability"},
	&"save_editor": {RomRegistry.GEN4: &"save/gen4_save_editor", RomRegistry.GEN5: &"gen5/gen5_save_editor"},
}

static var _loaded: Dictionary[StringName, GDScript] = {} # Held, or each would be compiled anew.


static func of(file: StringName) -> Variant: ## The script `res://game/[param file].gd`, for its functions, its constants and `new`.
	if not _loaded.has(file):
		_loaded[file] = load(PATH % file)
	return _loaded[file]


static func part(what: StringName, generation: int) -> Variant: ## The script one of [constant PARTS] is in [param generation].
	return of(PARTS[what][generation])


static func is_ready(file: StringName) -> bool: ## Of what a screen can wait for: loaded on a thread from the first asking, as most of them name nearly all the rest.
	if not _loaded.has(file):
		match ResourceLoader.load_threaded_get_status(PATH % file):
			ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				ResourceLoader.load_threaded_request(PATH % file)
			ResourceLoader.THREAD_LOAD_LOADED:
				_loaded[file] = ResourceLoader.load_threaded_get(PATH % file)
	return _loaded.has(file)
