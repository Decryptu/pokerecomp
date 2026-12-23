class_name Gen3Clock
extends RefCounted # rtc.c and clock.c for Ruby, Sapphire and Emerald: the host's clock as `gLocalTime`, and what a passing day or minute changes.

const DAY: int = 86400
const VAR_DAYS: int = 0x4040
const VAR_MIRAGE_RND_H: int = 0x4024
const VAR_MIRAGE_RND_L: int = 0x4025
const VAR_BIRCH_STATE: int = 0x4049
const VAR_LOTTERY_L: int = 0x404B
const VAR_LOTTERY_H: int = 0x404C
const DAILY_FLAGS: Dictionary = {&"ruby": 0x8C0, &"emerald": 0x920}
const DAILY_FLAG_COUNT: int = 0x40
const CLOCK_SET: Dictionary = {&"ruby": 0x835, &"emerald": 0x895}
const SHOAL_ITEM: Dictionary = {&"ruby": 0x85F, &"emerald": 0x8BF}


static func now() -> int: # Local seconds, so that midnight is the player's own.
	return int(Time.get_unix_time_from_system()) + int(Time.get_time_zone_from_system()["bias"]) * 60


static func local(events: Gen3EventData, at: int = now()) -> Dictionary: # `RtcCalcLocalTime`.
	var seconds: int = maxi(at - events.clock_offset, 0)
	return {"days": seconds / DAY, "hours": seconds % DAY / 3600, "minutes": seconds % 3600 / 60, "seconds": seconds % 60}


static func set_local(events: Gen3EventData, hours: int, minutes: int, at: int = now()) -> void: # `RtcInitLocalTimeOffset`: the wall clock starts day 0.
	events.clock_offset = at - hours * 3600 - minutes * 60
	events.berry_minute = hours * 60 + minutes


static func is_day(events: Gen3EventData) -> bool: # The evolution tables' noon to midnight; FireRed and LeafGreen have no clock and stay on day.
	return Gen3FieldInput.ENGINES[events.game] == &"firered" or int(local(events)["hours"]) >= 12


static func update(events: Gen3EventData, at: int = now()) -> void: # `DoTimeBasedEvents`.
	var engine: StringName = Gen3FieldInput.ENGINES[events.game]
	if not CLOCK_SET.has(engine) or not events.flag_get(CLOCK_SET[engine]):
		return
	var time: Dictionary = local(events, at)
	var passed: int = int(time["days"]) - events.var_get(VAR_DAYS)
	if passed > 0:
		_pass_days(events, engine, passed)
		events.var_set(VAR_DAYS, int(time["days"]))
	var minute: int = int(time["days"]) * 1440 + int(time["hours"]) * 60 + int(time["minutes"])
	if minute > events.berry_minute and events.berries != null:
		events.berries.advance_minutes(minute - events.berry_minute)
		events.berry_minute = minute


static func _pass_days(events: Gen3EventData, engine: StringName, days: int) -> void: # `UpdatePerDay`.
	for flag: int in DAILY_FLAG_COUNT:
		events.flag_clear(DAILY_FLAGS[engine] + flag)
	events.weather_cycle_stage = (events.weather_cycle_stage + days) % 4
	for mon: Dictionary in events.party:
		var strain: int = int(mon["pokerus"])
		if strain & 15 != 0:
			strain = strain & 0xF0 if strain & 15 < days or days > 4 else strain - days
			mon["pokerus"] = strain if strain != 0 else 0x10
	var mirage: int = (events.var_get(VAR_MIRAGE_RND_H) << 16) | events.var_get(VAR_MIRAGE_RND_L)
	var lottery: int = events.random.next()
	for day: int in mini(days, 0xFFFF):
		mirage = _randomize(mirage)
		lottery = _randomize(lottery)
	events.var_set(VAR_MIRAGE_RND_H, mirage >> 16)
	events.var_set(VAR_MIRAGE_RND_L, mirage)
	events.var_set(VAR_LOTTERY_H, lottery >> 16)
	events.var_set(VAR_LOTTERY_L, lottery)
	events.var_set(VAR_BIRCH_STATE, (events.var_get(VAR_BIRCH_STATE) + days) % 7)
	events.flag_set(SHOAL_ITEM[engine])
	Gen3DewfordTrend.pass_days(events, days)
	Gen3Television.new(null, events).pass_days(days)
	if engine == &"emerald":
		Gen3Frontier.pass_days(events, days)


static func _randomize(value: int) -> int: # `ISO_RANDOMIZE2`.
	return (value * 1103515245 + 12345) & 0xFFFFFFFF
