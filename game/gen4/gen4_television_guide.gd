class_name Gen4TelevisionGuide
extends RefCounted
## What a television set of Sinnoh shows now (`ov6_022465FC.c`, `tv_commercials.c`): the programme by the day of the
## week and the quarter of the hour, its next segment, the words around it and the commercials in between.

enum Framing { GREETING, INTRODUCTION, FAREWELL, LONG_FAREWELL } ## `TV_PROGRAM_FRAMING_MESSAGE_*`
enum Condition { ALWAYS, FLOAROMA, JUBILIFE, OREBURGH, ETERNA, HEARTHOME, FIGHT_AREA, FIVE_BADGES, SINNOH_SEEN, POKEDEX, CLEARED } ## `TV_COMMERCIAL_UNLOCK_*`; what comes after never holds.

const Kind := Gen4Television.Kind
const BANKS: Dictionary = { ## Of each kind of programme, by [enum Gen4Television.Kind].
	&"diamond": {Kind.INTERVIEWS: 365, Kind.SIGHTINGS: 366, Kind.RECORDS: 367, Kind.SINNOH_NOW: 368},
	&"platinum": {Kind.INTERVIEWS: 415, Kind.SIGHTINGS: 416, Kind.RECORDS: 417, Kind.SINNOH_NOW: 418, Kind.VARIETY: 419},
}
const FRAMING_BANK: Dictionary = {&"diamond": 563, &"platinum": 622}
const COMMERCIAL_BANK: Dictionary = {&"diamond": 564, &"platinum": 623}
const SEGMENTS: Dictionary = {&"diamond": 8, &"platinum": 11} ## At most, of one programme.
const PENDING: int = 16
const DAYS: int = 7
const FIRST_HOUR: int = 5 ## The table begins with it.
const EPOCH_DAY: int = 3 ## The first of January 1970 was a Thursday, the table's weeks begin on Monday.
const LINES: int = 7 ## Around each programme.
const TOWNS: Dictionary[int, int] = {Condition.FLOAROMA: 2, Condition.JUBILIFE: 7, Condition.OREBURGH: 9, Condition.ETERNA: 10, Condition.HEARTHOME: 11, Condition.FIGHT_AREA: 17}
const COMMERCIALS: StringName = &"table/television_commercials" ## `sTVCommercialMessageUnlockConditions`

var television: Gen4Television
var _field: Gen4Field
var _shows: Gen4TelevisionShows
var _now: Gen4SinnohNow


func _init(names: Gen4ScriptNames) -> void:
	_field = names.field
	television = Gen4Television.new(_field.state)
	_shows = Gen4TelevisionShows.new(television, names)
	_now = Gen4SinnohNow.new(_shows)


func programme() -> int: ## `TVBroadcast_GetScheduledProgramID`, from 1; by the time the field last looked, which stands while a script runs.
	var minute: int = int(_field.memory.get("minute", _field.clock.minute_number()))
	var row: int = (minute / 60 + 24 - FIRST_HOUR) % 24 * 4 + minute % 60 / Gen4Television.SLOT
	return _field.files.member(&"tv", 0)[row * DAYS + (minute / 1440 + EPOCH_DAY) % DAYS]


func _row() -> PackedByteArray: ## Its kind, then its segments.
	var size: int = 1 + int(SEGMENTS[_field.family])
	return _field.files.member(&"tv", 1).slice((programme() - 1) * size, programme() * size)


func framing(which: Framing) -> int: ## `TVBroadcast_GetProgramFramingMessage`
	var line: int = 0
	match which:
		Framing.GREETING:
			line = mini(_field.clock.part(), 2)
		Framing.INTRODUCTION:
			line = 3 if television.played_count() == 0 else 4
		_:
			line = 3 + which
	return (programme() - 1) * LINES + line


func next() -> int: ## `TVBroadcast_GetNextSegmentID`: first what others did, then the player's; and only then what was shown before.
	for before: bool in [false, true] as Array[bool]:
		for own: bool in [false, true] as Array[bool]:
			var number: int = pending(own, before)
			if number != 0:
				return number
	return 0


func pending(own: bool, before: bool) -> int: ## `ov6_022468B0`
	var row: PackedByteArray = _row()
	var kind: Kind = row[0] as Kind
	var numbers: Array[int] = []
	for segment: int in row.slice(1):
		if segment == 0:
			break
		for number: int in _numbers(kind, segment, own, before):
			numbers.append(number if _fits(kind, number) else 0)
	for index: int in numbers.size():
		if numbers[index] == 0: # The cartridge looks no further for what was already shown.
			break
		if television.has_played(numbers[index]):
			numbers[index] = 0
	var left: Array = numbers.slice(0, SEGMENTS[_field.family]).filter(func(number: int) -> bool: return number != 0)
	return left.pick_random() if not left.is_empty() else 0


func _numbers(kind: Kind, segment: int, own: bool, before: bool) -> PackedInt32Array: ## `ov6_0224678C`
	if kind not in [Kind.SINNOH_NOW, Kind.VARIETY]:
		return television.told(kind, segment, own, before)
	return PackedInt32Array([segment]) if own and not before and not television.has_played(segment) else PackedInt32Array()


func _fits(kind: Kind, number: int) -> bool:
	return _now.fits(kind, number) if kind in [Kind.SINNOH_NOW, Kind.VARIETY] else _shows.fits(kind, number)


func show(number: int) -> Vector2i: ## `TVBroadcast_LoadSegmentMessage`: the bank and line of a segment that begins, its names being written.
	var kind: Kind = _row()[0] as Kind
	television.play(number)
	if kind in [Kind.SINNOH_NOW, Kind.VARIETY]:
		return Vector2i(BANKS[_field.family][kind], _now.line(kind, number))
	television.count_showing(kind, number)
	return Vector2i(BANKS[_field.family][kind], _shows.line(kind, number))


func commercial() -> int: ## `TVBroadcast_GetProgramCommercialMessage`
	var conditions: PackedByteArray = _field.files.member(COMMERCIALS)
	var held: Array = Condition.values().map(_holds)
	var lines: Array = range(conditions.size()).filter(func(line: int) -> bool: return conditions[line] < held.size() and held[conditions[line]])
	return lines.pick_random()


func _holds(condition: Condition) -> bool:
	var state: Gen4State = _field.state
	match condition:
		Condition.ALWAYS:
			return true
		Condition.FIVE_BADGES:
			return state.badge_count() >= 5
		Condition.SINNOH_SEEN:
			return Gen4FieldRecords.regional_done(_field.files, state, _field.family)
		Condition.POKEDEX:
			return _field.dex()["obtained"]
		Condition.CLEARED:
			return state.flag(Gen4FieldFlags.CLEARED)
	return _shows.visited(TOWNS[condition])
