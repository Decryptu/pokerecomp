class_name Gen4FieldClock
extends RefCounted
## What time it is for the field, and what the passing days and minutes change (`unk_020559DC.c`, `rtc.c`).

enum Part { MORNING, DAY, TWILIGHT, NIGHT, LATE_NIGHT } ## `TIMEOFDAY_*`

const PARTS: Array[int] = [4, 10, 17, 20] ## The hours each begins at.
const SHAYMIN: int = 492
const DAY: int = 1440 ## Minutes, as the two that follow, from midnight on.
const NIGHTFALL: int = 1200
const DAWN: int = 240
const LATEST_LEVEL: int = 98 ## The day's level for the hotel's guests is from 2 to 99.
## Hidden items that come back: two of the first list, by `[map, flag]`, and two of the second, a day.
const STAR_PIECES: Array[Array] = [[291, 0x30E], [292, 0x30F], [293, 0x310], [293, 0x311]]
const HONEY: Array[int] = [0x314, 0x315, 0x3B5, 0x3B6, 0x3B7, 0x3B8]
const HONEY_MAP: int = 256
const RESORT: Array[int] = [457, 464] ## The villa's visitor stays while the player is about.
const PIECES: int = 20 ## Of furniture.
const VISITS: Array[Array] = [[25, 4], [75, 12], [90, 15]] ## The highest roll for one to come, and out of how many: with few pieces, 8 and 12.
const NOBODY: int = 0xFF
const VISITOR_WORDS: int = 5

var now: Callable = Time.get_datetime_dict_from_system ## `{year, month, day, weekday, hour, minute, second}`
var minutes_pass: Array[Callable] = [] ## Told how many went by, and what the hour is.
var _field: Gen4Field


func _init(field: Gen4Field) -> void:
	_field = field


func hour() -> int:
	return now.call().hour


func part() -> int: ## `RTC_ConvertHourToTimeOfDay`
	var at: int = hour()
	if at < PARTS[0]:
		return Part.LATE_NIGHT
	var out: int = Part.MORNING
	for index: int in range(1, PARTS.size()):
		if at >= PARTS[index]:
			out = index
	return out


func night() -> bool: ## `RTC_IsNight`
	return part() >= Part.NIGHT


func weekday() -> int: ## From Sunday, 0.
	return now.call().weekday


func date() -> Array: ## As a Pokémon remembers it, the year from 2000.
	var today: Dictionary = now.call()
	return [int(today.year) - 2000, int(today.month), int(today.day)]


func day_number() -> int: ## Since 1970.
	return minute_number() / 1440


func minute_number() -> int:
	var date: Dictionary = now.call()
	return Time.get_unix_time_from_datetime_dict({"year": date.year, "month": date.month, "day": date.day, "hour": date.hour, "minute": date.minute, "second": 0}) / 60


func weather_of(id: int, map: int) -> int: ## `FieldSystem_GetWeather`: from 0x20 up, 0x18 in Diamond and Pearl, a calendar of the year chooses.
	var date: Dictionary = now.call()
	if _field.is_heartgold():
		return Gen4FieldLands.weather(_field.state, map, id, date.month, date.day)
	var dated: int = 0x18 if _field.family == &"diamond" else 0x20
	if id < dated:
		return id
	var first: int = Time.get_unix_time_from_datetime_dict({"year": 2000, "month": 1, "day": 1}) / 86400
	var day: int = Time.get_unix_time_from_datetime_dict({"year": 2000, "month": date.month, "day": date.day}) / 86400 - first
	var calendar: PackedByteArray = _field.files.member(&"table/yearly_weather")
	var at: int = day * 5 + id - dated
	return calendar[at] if at < calendar.size() else 0


func catch_up() -> void: ## `sub_020559DC`, at every change of map by a warp.
	var memory: Dictionary = _field.memory
	var today: int = day_number()
	var then: int = int(memory.get("day", today))
	memory["day"] = today
	if today > then:
		_new_day(today - then)
	var minute: int = minute_number()
	var past: int = minute - int(memory.get("minute", minute))
	memory["minute"] = minute
	if past > 0:
		for told: Callable in minutes_pass:
			told.call(past, hour())
		if not _field.is_heartgold():
			Gen4Television.new(_field.state).pass_minutes(past, minute % 60)
		_close_flowers(past, minute)


func daily_number() -> int: ## `SpecialEncounter_GetDailyMon`: the day's swarm, marsh and more are drawn from it.
	return int(_field.memory.get("daily", 0))


func roll_day(days: int = 1) -> void: ## `RecordMixedRNG_AdvanceEntries`
	Gen4RecordGroups.new(_field.state).pass_days(days)
	_field.memory["daily"] = Gen4RecordGroups.number(_field.state)


func _new_day(days: int) -> void: ## `FieldSystem_HandleDailyEvents`
	var state: Gen4State = _field.state
	Gen4FieldFlags.clear_daily(state)
	Gen4TrainerCasePage.gather_dirt(state, days)
	roll_day(days)
	Gen4Mon.age_pokerus(state.party, days)
	Gen4Geonet.new_day(state)
	if _field.is_heartgold():
		state.extra.erase("athlete_prizes")
		state.extra.erase("picked_trees")
		_field.rings.new_day(days)
		draw_lottery(daily_number())
		draw_level()
		return
	state.set_variable(Gen4FieldFlags.VAR_DEADLINE, maxi(state.variable(Gen4FieldFlags.VAR_DEADLINE) - days, 0))
	draw_lottery(daily_number())
	draw_level()
	if _field.family == &"platinum":
		draw_visitor()
	Gen4Underground.new(state).pass_days(days)
	_refill_hidden_items()
	Gen4TelevisionNews.new_day(state)


func draw_lottery(seed: int) -> void: ## `SystemVars_SynchronizeJubilifeLotteryTrainerID`
	var number: int = (seed * 0x41C64E6D + 12345) & 0xFFFFFFFF
	if _field.is_heartgold(): # It writes the upper half over the lower one.
		_field.state.set_variable(Gen4FieldFlags.VAR_LOTTERY, number >> 16)
		return
	_field.state.set_variable(Gen4FieldFlags.VAR_LOTTERY, number & 0xFFFF)
	_field.state.set_variable(Gen4FieldFlags.VAR_LOTTERY + 1, number >> 16)


func draw_level() -> void: ## `SystemVars_InitDailyRandomLevel`
	_field.state.set_variable(Gen4FieldFlags.VAR_DAILY_LEVEL, _field.state.random.next() % LATEST_LEVEL + 2)


func draw_visitor() -> void: ## `SystemVars_UpdateVillaVisitor`: more come, and more often, the more furniture there is.
	if _field.map in RESORT:
		return
	var state: Gen4State = _field.state
	var pieces: int = range(PIECES).filter(func(piece: int) -> bool: return state.flag(Gen4FieldFlags.VILLA_FURNITURE + piece)).size()
	var chance: Array = VISITS[2 if pieces >= 12 else (1 if pieces >= 8 else 0)]
	state.set_flag(Gen4FieldFlags.VILLA_VISITOR_INSIDE, false)
	state.set_flag(Gen4FieldFlags.VILLA_VISITOR_OUTSIDE, false)
	var comes: bool = state.random.next() % 100 <= int(chance[0])
	state.set_variable(Gen4FieldFlags.VAR_VILLA_VISITOR, state.random.next() % int(chance[1]) if comes else NOBODY)
	state.set_variable(Gen4FieldFlags.VAR_VILLA_VISITOR_SAYS, state.random.next() % VISITOR_WORDS)


func _refill_hidden_items() -> void: ## `FieldSystem_ClearDailyHiddenItemFlags`
	var here: int = _field.map
	var random: Gen3Random = _field.state.random
	for turn: int in 2:
		var piece: Array = STAR_PIECES[random.next() % STAR_PIECES.size()]
		if here != piece[0]:
			_field.state.set_flag(piece[1], false)
	if here != HONEY_MAP:
		for turn: int in 2:
			_field.state.set_flag(HONEY[random.next() % HONEY.size()], false)


static func night_fell(past: int, minute: int) -> bool: ## In the last [param past] minutes, or it did and has gone again.
	var of_day: int = posmod(minute, DAY)
	var night: bool = of_day >= NIGHTFALL or of_day < DAWN
	return posmod(of_day - (NIGHTFALL if night else DAWN), DAY) < past + int(night)


func _close_flowers(past: int, minute: int) -> void: ## `Party_SetShayminForm`: back on the ground for the night.
	if not night_fell(past, minute):
		return
	for mon: Dictionary in _field.state.party:
		if int(mon.species) == SHAYMIN and int(mon.form) == 1:
			Gen4Mon.set_form(_field.data, mon, 0)
