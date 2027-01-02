class_name PokeDataDir
extends RefCounted

static var _override: String = ""
static var _resolved: bool = false


static func root() -> String:
	if not _resolved:
		_resolved = true
		_override = _detect_override()
	return _override


static func use_override(dir: String) -> void:
	_resolved = true
	_override = dir.strip_edges().trim_suffix("/").trim_suffix("\\")


static func reset() -> void:
	_resolved = false
	_override = ""


static func path(rel: String) -> String:
	var base: String = root()
	if base.is_empty():
		return "user://%s" % rel
	return "%s/%s" % [base, rel]


static func cache(rel: String) -> String:
	var base: String = root()
	if base.is_empty():
		return "user://%s" % rel
	return "%s/cache/%s" % [base, rel]


static func launch_args(args: PackedStringArray = OS.get_cmdline_args() + OS.get_cmdline_user_args()) -> Dictionary:
	var out: Dictionary = {"game": &"", "rom": ""}
	var i: int = 0
	while i < args.size():
		var arg: String = args[i]
		if arg.begins_with("--game="):
			out["game"] = StringName(arg.trim_prefix("--game=").strip_edges().to_lower())
		elif arg == "--game" and i + 1 < args.size():
			i += 1
			out["game"] = StringName(args[i].strip_edges().to_lower())
		elif arg.begins_with("--rom="):
			out["rom"] = arg.trim_prefix("--rom=").strip_edges()
		elif arg == "--rom" and i + 1 < args.size():
			i += 1
			out["rom"] = args[i].strip_edges()
		i += 1
	return out


static func _detect_override() -> String:
	var env: String = OS.get_environment("RECOMPLAUNCHER_DATA").strip_edges()
	if not env.is_empty():
		return env.trim_suffix("/").trim_suffix("\\")
	var args: PackedStringArray = OS.get_cmdline_args() + OS.get_cmdline_user_args()
	var i: int = 0
	while i < args.size():
		var arg: String = args[i]
		if arg.begins_with("--data="):
			return arg.trim_prefix("--data=").strip_edges().trim_suffix("/").trim_suffix("\\")
		if arg == "--data" and i + 1 < args.size():
			return args[i + 1].strip_edges().trim_suffix("/").trim_suffix("\\")
		i += 1
	return ""
