class_name Gen4Code
extends RefCounted
## Generation 4's scripts for shared code, loaded when first wanted: a class it names is compiled at every start, with all that one names.

static var _loaded: Dictionary[StringName, GDScript] = {} # Held, or each would be compiled anew.


static func of(file: StringName) -> Variant: ## The script `res://game/[param file].gd`, for its functions, its constants and `new`.
	if not _loaded.has(file):
		_loaded[file] = load("res://game/%s.gd" % file)
	return _loaded[file]
