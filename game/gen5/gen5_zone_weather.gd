class_name Gen5ZoneWeather
extends RefCounted
## Which weather a zone has (`zone_weather.c`): its own, that of a calendar for some, or one the story brings.

enum { SUNNY, FLAKES, RAIN, SANDSTORM, BLIZZARD, FLUTTER, THUNDERSTORM, GUSTY_RAIN, DIAMOND_DUST, HAZE, ENTRALINK_WHITE, ENTRALINK_BLACK, OTHER_SANDSTORM }

const NONE: int = 0xFFFF
const OPELUCID: int = 120 ## Without its fog until it is frozen.
const DAYS: Array[int] = [0, 31, 60, 91, 121, 152, 182, 213, 244, 274, 305, 335] ## Before each month, of a year with a 29th of February.
const STORM_ZONE: int = 337
const STORM_FLAG: Dictionary[StringName, int] = {Gen5Layout.FIRST: 0x96F, Gen5Layout.SECOND: 0x96D}
const UNSEEN: int = 3 ## More for a place of the Entralink where the player was not yet.


static func of(field: Gen5Field, zone: int) -> int: ## `GetWeatherAll`
	var story: int = _of_story(field, zone)
	if story >= 0:
		return story
	var places: PackedByteArray = Gen5Tables.of(field.files, &"entralink_flags")
	for at: int in range(0, places.size(), 4):
		if places.decode_u16(at) == zone:
			return (ENTRALINK_BLACK if _is_dark(field) else ENTRALINK_WHITE) + (0 if field.state.flag(places.decode_u16(at + 2)) else UNSEEN)
	var today: Dictionary = field.clock.now.call()
	var out: int = -1 if field.season() != field.clock.calendar() else by_calendar(field.files, zone, int(today.month), int(today.day))
	return out if out >= 0 else int(field.header_of(zone).weather)


static func again(field: Gen5Field, zone: int) -> int: ## `UpdateWeatherToDefault`: a saved game goes on with the weather that it had.
	var was: int = int(field.memory.get("weather", NONE))
	var story: int = _of_story(field, zone)
	if was == NONE or story >= 0:
		return of(field, zone)
	return int(field.header_of(zone).weather) if was in [THUNDERSTORM, GUSTY_RAIN] and field.roamers.any_awake() else was


static func _of_story(field: Gen5Field, zone: int) -> int: ## `GetDefaultWeatherValue`, or -1.
	var storm: int = field.roamers.storm_in(zone)
	if storm < 0 and zone == STORM_ZONE and field.state.flag(STORM_FLAG[field.family]):
		return GUSTY_RAIN if _is_dark(field) else THUNDERSTORM
	return storm


static func _is_dark(field: Gen5Field) -> bool:
	return field.data.id in [RomRegistry.BLACK, RomRegistry.BLACK2]


static func fog(field: Gen5Field) -> Dictionary: ## `{offset, slope}`, or nothing: the last member of `zone_fog` says which zones have one.
	var files: Gen4Files = field.files
	var zones: PackedByteArray = files.member(&"zone_fog", files.count(&"zone_fog") - 1)
	if field.family == Gen5Layout.SECOND and field.zone == OPELUCID and not field.lands.is_replaced(Gen5FieldLands.FROZEN):
		return {}
	for at: int in range(0, zones.size() - 3, 4):
		if zones.decode_u16(at) == field.zone:
			var row: PackedByteArray = files.member(&"zone_fog", zones.decode_u16(at + 2))
			return {"offset": row.decode_u32(0), "slope": row.decode_u32(4)}
	return {}


static func by_calendar(files: Gen4Files, zone: int, month: int, day: int) -> int: ## -1 for a zone that has none.
	var zones: PackedByteArray = files.member(&"weather_calendar", 1)
	for at: int in range(2, zones.size() - 3, 4):
		if zones.decode_u16(at) == zone:
			return files.member(&"weather_calendar", 0)[zones.decode_u16(at + 2) + DAYS[month - 1] + day - 1]
	return -1


static func in_battle(weather: int) -> int: ## The number of what falls there too, or 0.
	match weather:
		RAIN, THUNDERSTORM, GUSTY_RAIN:
			return RAIN
		SANDSTORM, OTHER_SANDSTORM:
			return SANDSTORM
	return BLIZZARD if weather == BLIZZARD or weather == FLUTTER else SUNNY
