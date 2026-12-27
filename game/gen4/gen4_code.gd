class_name Gen4Code
extends RefCounted
## Generation 4's scripts for shared code, loaded when first wanted: a class it names is compiled at every start, with all that one names.

const PATH: String = "res://game/%s.gd"

static var _loaded: Dictionary[StringName, GDScript] = {} # Held, or each would be compiled anew.


static func of(file: StringName) -> Variant: ## The script `res://game/[param file].gd`, for its functions, its constants and `new`.
	if not _loaded.has(file):
		_loaded[file] = load(PATH % file)
	return _loaded[file]


static func is_ready(file: StringName) -> bool: ## Of what a screen can wait for: loaded on a thread from the first asking, as most of them name nearly all the rest.
	if not _loaded.has(file):
		match ResourceLoader.load_threaded_get_status(PATH % file):
			ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				ResourceLoader.load_threaded_request(PATH % file)
			ResourceLoader.THREAD_LOAD_LOADED:
				_loaded[file] = ResourceLoader.load_threaded_get(PATH % file)
	return _loaded.has(file)
