class_name Gen4SramRecords
extends RefCounted
## What a cartridge counts for the trainer card, under `Gen4State.extra`: `records` by the cartridge's own whole numbers,
## `trainer_case` with the badges' `polish` and the `signature`, and the days the game was `started` and `completed`;
## under its `field` the `day` and `minute` up to which time has passed for the maps.

const RECORDS: Dictionary = { ## The 32-bit counters, then 77 of 16 bits; from which one they are enciphered, -1 for never.
	&"diamond": [44, -1], &"platinum": [71, 1], &"heartgold": [72, 2],
}
const SHORT_RECORDS: int = 77
const POLISHES: int = 8
const SIGNATURE_AT: int = 0x20
const SIGNATURE: int = 1536
const STARTED_AT: int = 0x34 ## `GameTime.startTimestamp`, and `firstCompletionTimestamp` behind it: seconds of the year 2000's clock.
const COMPLETED_AT: int = 0x3C
const YEAR: int = 2000 ## The first of a cartridge's clock.
const RUNS_AT: int = 0x10 ## `GameTime.canary`.
const CLOCK: Dictionary = {"year": 0x14, "month": 0x18, "day": 0x1C, "weekday": 0x20, "hour": 0x24, "minute": 0x28, "second": 0x2C}
const DAY_AT: int = 0x30 ## From the year 2000 on.

var _block: Gen4SramBlock
var _entries: Dictionary
var _family: StringName


func _init(block: Gen4SramBlock, entries: Dictionary, family: StringName) -> void:
	_block = block
	_entries = entries
	_family = family


func run(extra: Dictionary) -> void:
	_count(extra)
	_case(extra)
	_block.day(extra, "started", int(_entries["system"]) + STARTED_AT, 3, YEAR)
	_block.day(extra, "completed", int(_entries["system"]) + COMPLETED_AT, 5, YEAR)
	_clock(extra.get_or_add("field", {}))


func _count(extra: Dictionary) -> void:
	var at: int = _entries["records"]
	var words: int = RECORDS[_family][0]
	var hidden: int = RECORDS[_family][1]
	var end: int = at + words * 4 + (SHORT_RECORDS + 1) * 2
	if hidden >= 0:
		Gen4MonCodec.crypt(_block.bytes, at + hidden * 4, end, _block.peek(end, 4))
	var counted: bool = extra.has("records") # Then a counter without a row stands at zero.
	var records: Dictionary = extra.get_or_add("records", {})
	for number: int in words + SHORT_RECORDS:
		var place: int = at + number * 4 if number < words else at + words * 4 + (number - words) * 2
		var size: int = 4 if number < words else 2
		if _block.writing and counted:
			_block.put(place, size, int(records.get(number, 0)))
		elif not _block.writing and _block.peek(place, size) != 0:
			records[number] = _block.peek(place, size)
	if hidden >= 0:
		var sum: int = 0
		for index: int in range(at + hidden * 4, end):
			sum += _block.bytes[index]
		_block.put(end, 2, sum)
		Gen4MonCodec.crypt(_block.bytes, at + hidden * 4, end, _block.peek(end, 4))


func _case(extra: Dictionary) -> void:
	var at: int = _entries["case"]
	var case: Dictionary = extra.get_or_add("trainer_case", {})
	_block.numbers(case, "polish", at, POLISHES, 4)
	_block.drawing(case, "signature", at + SIGNATURE_AT, SIGNATURE)


func _clock(field: Dictionary) -> void: ## `GameTime`, as [method Gen4FieldClock.catch_up] keeps it; the same minute keeps its seconds.
	var at: int = _entries["system"]
	var date: Dictionary = {}
	for part: String in CLOCK:
		date[part] = _block.peek(at + int(CLOCK[part]), 4)
	date["year"] += YEAR
	var known: int = Time.get_unix_time_from_datetime_dict(date) / 60 if _block.peek(at + RUNS_AT, 4) != 0 else -1
	if not _block.writing:
		if known >= 0:
			field.merge({"minute": known, "day": _block.peek(at + DAY_AT, 4) + Gen4SramBlock.EPOCH / 86400}, true)
	elif field.has("minute") and int(field["minute"]) != known:
		date = Time.get_datetime_dict_from_unix_time(int(field["minute"]) * 60)
		date["year"] -= YEAR
		for part: String in CLOCK:
			_block.put(at + int(CLOCK[part]), 4, int(date[part]))
	if _block.writing and field.has("day"):
		_block.put(at + DAY_AT, 4, int(field["day"]) - Gen4SramBlock.EPOCH / 86400)
