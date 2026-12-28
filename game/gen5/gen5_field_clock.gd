class_name Gen5FieldClock
extends RefCounted
## The season, which changes with the month, and the part of the day, whose hours change with the season.

enum Season { SPRING, SUMMER, AUTUMN, WINTER }
enum Part { MORNING, DAY, EVENING, NIGHT, LATE_NIGHT }

const PARTS: int = 5

var now: Callable = Time.get_datetime_dict_from_system ## `{year, month, day, weekday, hour, minute, second}`
var season: int = Season.SPRING ## What the field shows: it catches up with the calendar on entering a zone.
var _hours: PackedByteArray ## The one each part starts at, by season; the last starts at midnight.


func _init(hours: PackedByteArray) -> void:
	_hours = hours
	season = calendar()


func calendar() -> int: ## `Season_GetRealTime`
	return (int(now.call().month) - 1) % Season.size()


func seconds() -> int: ## Counted from 1970.
	return Time.get_unix_time_from_datetime_dict(now.call())


func part() -> int: ## `GetRealTimeDayPeriod`
	return part_at(int(now.call().hour))


func part_at(hour: int) -> int:
	var out: int = Part.LATE_NIGHT
	for index: int in PARTS - 1:
		if season * PARTS + index < _hours.size() and hour >= _hours[season * PARTS + index]:
			out = index
	return out


func night() -> bool:
	return part() >= Part.NIGHT


func starts(which: Part) -> int: ## The hour, this season.
	var row: int = season * PARTS + which
	return _hours[row] if row < _hours.size() else 0
