class_name Gen5ScriptUnity
extends Gen5ScriptCommands
## Unity Tower and what GeoNet knows of the player. The tower's people are those met over Wi-Fi, so that its floors stay shut and
## empty. The record is `state.extra.unity = {country, region, hobby, rating, countries, floor: [country, level]}`: the page of
## GeoNet sets the first two, and `seen` has the places met.

enum Floor { VISITORS, COUNTRY, LEVEL }

const NOBODY: int = 11 ## A look.
const HOBBIES: int = 9
const RATINGS: int = 5
const FIRST: Dictionary[StringName, StringName] = { ## Black and White's names for the same.
	&"geonet_count_countries": &"get_wifi_history_country_count", &"geonet_mark_partner": &"mark_partner_candidate",
	&"geonet_is_partner_marked": &"unity_tower_get_visitor_param", &"geonet_set_rating": &"unity_tower_set_rating_level",
	&"geonet_fill_partners": &"unity_tower_set_floor", &"geonet_get_sync_item": &"unity_tower_get_trainer_class",
	&"geonet_get_sync_header": &"unity_tower_get_state_param", &"geonet_get_greeting": &"unity_tower_init_visitor_message",
	&"geonet_start_picker": &"unity_tower_call_floor_select", &"geonet_count_entries": &"unity_tower_get_visitor_count",
	&"geonet_set_greetings": &"unity_tower_set_hobby", &"geonet_get_greetings": &"unity_tower_get_hobby",
}


func more() -> Dictionary:
	var out: Dictionary = {
		&"unity_tower_get_visitor_count": host.answering([0]), &"unity_tower_get_visitor_param": host.answering([0]), &"mark_partner_candidate": host.answering([]),
		&"unity_tower_init_visitor_message": host.answering([0]), &"unity_tower_get_trainer_class": host.answering([NOBODY]),
		&"get_wifi_history_country_count": _getting.bind(_countries), &"unity_tower_get_state_param": _getting.bind(_state_of_floor),
		&"unity_tower_get_visitor_country": _getting.bind(_has_country), &"unity_tower_get_hobby": _getting.bind(_hobby),
		&"unity_tower_set_hobby": _set_hobby, &"unity_tower_set_rating_level": _set_rating, &"unity_tower_set_floor": _set_floor,
		&"unity_tower_call_floor_select": _choose_floor,
	}
	for name: StringName in FIRST:
		out[name] = out[FIRST[name]]
	return out


func _record() -> Dictionary:
	return state.extra.get_or_add("unity", {})


func _getting(_context: Gen5ScriptContext, values: PackedInt32Array, what: Callable) -> bool:
	host.set_variable(values[-1], what.call(values[0]))
	return false


func _countries(_with_own: int) -> int:
	return (_record().get("countries", []) as Array).size()


func _has_country(_nothing: int) -> int:
	return int(int(_record().get("country", 0)) != 0)


func _hobby(_nothing: int) -> int:
	return int(_record().get("hobby", 0))


func _state_of_floor(what: int) -> int:
	return 0 if what == Floor.VISITORS else int(_record().get("floor", [0, 0])[what - Floor.COUNTRY])


func _set_hobby(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	if values[0] < HOBBIES:
		_record()["hobby"] = values[0]
	return false


func _set_rating(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	if values[0] < RATINGS:
		_record()["rating"] = values[0]
	return false


func _set_floor(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	_record()["floor"] = [values[0], values[1]]
	return false


func _choose_floor(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## Its level, its country and whether one was chosen.
	return ask({"kind": "screen", "screen": "unity_floors", "floor": values[0], "countries": _record().get("countries", [])}, [values[1], values[2], values[3]])
