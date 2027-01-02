class_name Gen2ModState
extends RefCounted

## The installation's choices about installed mods: which are switched off, and
## whose view draws the game. Disabled ids are stored, so a new mod runs without an
## entry and a lost file runs every mod. A disabled mod is still listed; only
## [method Gen2ModHost.load_discovered] skips it.

## Named for the list it was written for; it now also carries the selected view.
const PATH: String = "user://mods_disabled.json"

static var _disabled: Dictionary = {}
## The id whose renderers the game is drawn with, or the built-in one. Stored as
## a bare id and never validated here: whether the mod behind it is installed,
## enabled and registered is [Gen2ModHost]'s question, and it is asked every time
## a surface builds a renderer rather than once at load.
static var _view: StringName = Gen2ModHost.BUILT_IN_RENDERER
static var _loaded: bool = false
## [method Gen2GameRuntime.check_mods]: a check reads and writes no file.
static var _check: Variant = null


## The selected view's id. See [method Gen2ModHost.select_view].
static func selected_view() -> StringName:
	_ensure_loaded()
	return _view


## False only when the write failed, which rolls the in-memory value back.
static func set_selected_view(id: StringName) -> bool:
	_ensure_loaded()
	if String(id).is_empty():
		return false
	var previous: StringName = _view
	_view = id
	if _write():
		return true
	_view = previous
	return false


static func is_enabled(id: StringName) -> bool:
	_ensure_loaded()
	if _check != null and not (_check as PackedStringArray).is_empty():
		return (_check as PackedStringArray).has(String(id)) and not _disabled.has(id)
	return not _disabled.has(id)


static func disabled_ids() -> Array[StringName]:
	_ensure_loaded()
	var out: Array[StringName] = []
	for id: StringName in _disabled:
		out.append(id)
	out.sort()
	return out


## As [method set_selected_view], for the enabled set.
static func set_enabled(id: StringName, enabled: bool) -> bool:
	_ensure_loaded()
	if String(id).is_empty():
		return false
	var was_disabled: bool = _disabled.has(id)
	if enabled:
		_disabled.erase(id)
	else:
		_disabled[id] = true
	if _write():
		return true
	if was_disabled:
		_disabled[id] = true
	else:
		_disabled.erase(id)
	return false


static func set_all_enabled(ids: Array, enabled: bool) -> bool:
	_ensure_loaded()
	var previous: Dictionary = _disabled.duplicate()
	for id: Variant in ids:
		if enabled:
			_disabled.erase(StringName(id))
		else:
			_disabled[StringName(id)] = true
	if _write():
		return true
	_disabled = previous
	return false


## Drops an id entirely, for a mod that no longer exists. A removed mod that
## stayed in the file would silently switch itself off if it were reinstalled.
static func forget(id: StringName) -> bool:
	_ensure_loaded()
	if not _disabled.has(id):
		return true
	_disabled.erase(id)
	return _write()


static func reload() -> void:
	reload_for(Gen2GameRuntime.check_mods())


## Reads the state again under a [method Gen2GameRuntime.check_mods] answer.
static func reload_for(check: Variant) -> void:
	_loaded = true
	_disabled = {}
	_view = Gen2ModHost.BUILT_IN_RENDERER
	_check = check
	var file_path: String = PokeDataDir.path("mods_disabled.json")
	if _check != null or not FileAccess.file_exists(file_path):
		return
	var file: FileAccess = FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return
	var text: String = file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		return
	if json.data is not Dictionary:
		return
	var stored_view: Variant = (json.data as Dictionary).get("view", "")
	if stored_view is String and not (stored_view as String).is_empty():
		_view = StringName(stored_view as String)
	var raw: Variant = (json.data as Dictionary).get("disabled", [])
	if raw is not Array:
		return
	for id: Variant in raw as Array:
		var name := StringName(String(id))
		if not String(name).is_empty():
			_disabled[name] = true


static func _ensure_loaded() -> void:
	if not _loaded:
		reload()


static func _write() -> bool:
	if _check != null:
		return true
	var ids: Array[String] = []
	for id: StringName in _disabled:
		ids.append(String(id))
	ids.sort()
	var file_path: String = PokeDataDir.path("mods_disabled.json")
	var dir: String = file_path.get_base_dir()
	if not dir.is_empty() and dir != "user:":
		DirAccess.make_dir_recursive_absolute(dir)
	var file: FileAccess = FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"disabled": ids, "view": String(_view)}, "\t"))
	file.close()
	return true
