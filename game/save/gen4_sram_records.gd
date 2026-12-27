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
const EPOCH: int = 946684800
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
	_day(extra, "started", STARTED_AT, 3)
	_day(extra, "completed", COMPLETED_AT, 5)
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
	if not _block.writing:
		case["signature"] = Marshalls.raw_to_base64(_block.bytes.slice(at + SIGNATURE_AT, at + SIGNATURE_AT + SIGNATURE))
		return
	var drawn: PackedByteArray = Marshalls.base64_to_raw(String(case.get("signature", "")))
	for index: int in SIGNATURE if drawn.size() == SIGNATURE else 0:
		_block.bytes[at + SIGNATURE_AT + index] = drawn[index]


func _day(extra: Dictionary, name: String, offset: int, parts: int) -> void: ## `[year since 2000, month, day, hour, minute]`, as many as [param parts]; the same day keeps its seconds.
	var at: int = int(_entries["system"]) + offset
	var seconds: int = _block.bytes.decode_s64(at)
	var date: Dictionary = Time.get_datetime_dict_from_unix_time(seconds + EPOCH)
	var known: Array = [int(date["year"]) - 2000, date["month"], date["day"], date["hour"], date["minute"]].slice(0, parts) if seconds > 0 else []
	if not _block.writing:
		if not known.is_empty():
			extra[name] = known
		return
	var wanted: Array = extra.get(name, known)
	if wanted.is_empty():
		_block.bytes.encode_s64(at, 0)
	elif wanted != known and wanted.size() == parts:
		var clock: Array = wanted + [0, 0]
		_block.bytes.encode_s64(at, Time.get_unix_time_from_datetime_dict({
			"year": 2000 + int(clock[0]), "month": int(clock[1]), "day": int(clock[2]), "hour": int(clock[3]), "minute": int(clock[4]), "second": 0}) - EPOCH)


func _clock(field: Dictionary) -> void: ## `GameTime`, as [method Gen4FieldClock.catch_up] keeps it; the same minute keeps its seconds.
	var at: int = _entries["system"]
	var date: Dictionary = {}
	for part: String in CLOCK:
		date[part] = _block.peek(at + int(CLOCK[part]), 4)
	date["year"] += 2000
	var known: int = Time.get_unix_time_from_datetime_dict(date) / 60 if _block.peek(at + RUNS_AT, 4) != 0 else -1
	if not _block.writing:
		if known >= 0:
			field.merge({"minute": known, "day": _block.peek(at + DAY_AT, 4) + EPOCH / 86400}, true)
	elif field.has("minute") and int(field["minute"]) != known:
		date = Time.get_datetime_dict_from_unix_time(int(field["minute"]) * 60)
		date["year"] -= 2000
		for part: String in CLOCK:
			_block.put(at + int(CLOCK[part]), 4, int(date[part]))
	if _block.writing and field.has("day"):
		_block.put(at + DAY_AT, 4, int(field["day"]) - EPOCH / 86400)
