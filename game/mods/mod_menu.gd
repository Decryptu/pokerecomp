class_name PokeModMenu
extends RefCounted

## What a session's MODS pages list, whichever generation draws them: the mods with settings under
## their categories, one mod's settings, or a mod's own page. Drawing and buttons are the screen's.

var rows: Array = [] ## As `label`, `value`, `detail`, `icon` and what choosing one needs.
var title: String = ""
var page: StringName = &"" ## A mod's own, or empty for the list of mods.
var _path: Array[String] = [] ## The categories above this level.
var _mod: StringName = &"" ## Whose settings are up.
var _places: Array = [] ## Each level's place in its list, kept for the way back.


func _init(shown_page: StringName = &"") -> void:
	page = shown_page
	read()


static func _host() -> Gen2ModHost:
	return Gen2ModHost.instance()


func read() -> void:
	if page != &"":
		title = String(_host().page(page).get("title", ""))
		rows = _host().page_rows(page)
		return
	if _mod != &"":
		rows = _host().options(_mod)
		for row: Dictionary in rows:
			row["value"] = _value(row)
		return
	title = _path.back() if not _path.is_empty() else "MODS"
	rows = _host().option_menu(_path)
	if _path.is_empty() and _host().view_ids().size() > 1:
		rows.push_front({"kind": &"view", "label": "VIEW", "value": _host().view_label(_host().selected_view())})


static func _value(row: Dictionary) -> String:
	match StringName(row["kind"]):
		Gen2ModHost.OPTION_BUTTON: return String(row["press_label"])
		Gen2ModHost.OPTION_NUMBER: return str(int(row["value"]))
	return String(row["labels"][int(row["index"])])


func turn(row: Dictionary, by: int) -> bool: ## LEFT or RIGHT on a row with a value; false when it has none to change.
	if StringName(row.get("kind", &"")) == &"view":
		var ids: Array[StringName] = _host().view_ids()
		_host().select_view(ids[posmod(ids.find(_host().selected_view()) + by, ids.size())])
	elif _mod == &"" or row["kind"] == Gen2ModHost.OPTION_BUTTON or not bool(_host().adjust_option(_mod, StringName(row["key"]), by).get("ok", false)):
		return false
	read()
	return true


func pick(row: Dictionary, place: Variant) -> bool: ## A on a row; true when another level is up, [param place] being where this one stood.
	if _mod != &"":
		if row["kind"] == Gen2ModHost.OPTION_BUTTON:
			_host().press_option(_mod, StringName(row["key"]))
			read()
		return false
	if page != &"" or row["kind"] == &"view":
		return false
	_places.append(place)
	if row["kind"] == &"category":
		_path.append(String(row["label"]))
	else:
		_mod = StringName(row["id"])
		title = String(row["label"])
	read()
	return true


func back() -> Variant: ## The place the level above stood at, or null when this is the first.
	if _places.is_empty():
		return null
	if _mod != &"":
		_mod = &""
	else:
		_path.pop_back()
	read()
	return _places.pop_back()
