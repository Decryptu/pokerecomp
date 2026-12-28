class_name Gen5Days
extends RefCounted
## What the passing days change (`EvTime_Update`, `FIELD_CLOCK_UpdateDays`), caught up with on the way into a zone.

const KEY: String = "day" ## In [member Gen5Field.memory]: the last one seen, counted from 1970.
const DAILY_FLAGS: Dictionary[StringName, Vector2i] = {Gen5Layout.FIRST: Vector2i(0xAA0, 0xB5F), Gen5Layout.SECOND: Vector2i(0xAA0, 0xB03)}
const HIDDEN_ROW: int = 10
const SWARM_ROW: int = 8
const FOUND_AGAIN: int = 20 ## In a hundred, for a hidden item that comes back.


static func today(field: Gen5Field) -> int:
	return Time.get_unix_time_from_datetime_dict(field.clock.now.call()) / 86400


static func catch_up(field: Gen5Field) -> void: ## A clock put back changes nothing.
	var now: int = today(field)
	var passed: int = now - int(field.memory.get(KEY, now))
	if passed > 0:
		_pass(field, passed)
	elif not field.memory.has(KEY):
		_draw_swarm(field)
	field.memory[KEY] = now


static func _pass(field: Gen5Field, days: int) -> void:
	var flags: Vector2i = DAILY_FLAGS[field.family]
	for flag: int in range(flags.x, flags.y + 1):
		field.state.set_flag(flag, false)
	Gen4Mon.age_pokerus(field.state.party, days)
	Gen5Geonet.new_day(field.state)
	Gen5Counts.end_day(field.family, field.state)
	_draw_swarm(field)
	_hide_items(field)
	if field.family == Gen5Layout.FIRST:
		Gen5City.new(field.data, field.state).pass_days(days, field.zone)
		return
	Gen5CallBook.new_day(field.state)
	if Gen5Avenue.exists(field):
		var avenue := Gen5Avenue.new(field)
		for _day: int in mini(days, Gen5Avenue.PROMOTION):
			avenue.pass_day()


static func _draw_swarm(field: Gen5Field) -> void:
	field.memory["swarm"] = field.below(maxi(Gen5Tables.of(field.files, &"swarms").size() / SWARM_ROW, 1))


static func _hide_items(field: Gen5Field) -> void:
	var rows: PackedByteArray = Gen5Tables.of(field.files, &"hidden_items")
	for at: int in range(0, rows.size(), HIDDEN_ROW):
		if rows[at + 3] != 0 and field.below(100) < FOUND_AGAIN:
			field.state.set_flag(Gen5Events.HIDDEN_FLAGS[field.family] + rows.decode_u16(at), false)
