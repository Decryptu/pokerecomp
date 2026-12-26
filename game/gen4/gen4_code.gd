class_name Gen4Code
extends RefCounted
## What every generation's code asks of Generation 4's, loaded when it is first wanted. A class that is named where the
## launcher reaches it is compiled at every start, with all that it names: for most of these, that is the generation.

static var _loaded: Dictionary[StringName, GDScript] = {} # Held, or each would be compiled anew.


static func of(file: StringName) -> Variant: ## The script `res://game/[param file].gd`, for its functions, its constants and `new`.
	if not _loaded.has(file):
		_loaded[file] = load("res://game/%s.gd" % file)
	return _loaded[file]
