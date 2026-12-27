class_name Gen5CallBook
extends RefCounted

## Whom the sequels' Xtransceiver reaches, how often each was called and what they say next (`local_tvt_calldata.c`), the stranger among
## them, whose calls lead from surveys to meetings (`local_tvt_person_secret.c`).

enum Person { PROFESSOR, RIVAL, CHEREN, BIANCA, MOTHER, STRANGER }
enum Line { PERSON, COUNT, PLACE, ZONE, LISTED, GREETING, CHAT, BYE, EXTRA } ## An entry's numbers.
enum Call { TOPICS, SURVEY, SHORT, RANDOM, WHOLE }
enum Stage { LAST, CALL, FACE, MEETING, OPEN, RINGS }
enum Meeting { NONE, FIRST, AGAIN }
const RECORD: String = "hollow_rival"
const ENTRY: int = 20
const STAGES: Array[Array] = [ ## By how many calls the stranger had.
	[8, Call.SURVEY, 0, 0, false, 2], [9, Call.WHOLE, 0, 3, false, 2], [28, Call.TOPICS, 1, 0, true, 2], [29, Call.TOPICS, 3, 1, true, 2],
	[38, Call.RANDOM, 3, 2, true, 2], [39, Call.TOPICS, 0, 0, true, 4], [48, Call.RANDOM, 3, 2, true, 2], [49, Call.SHORT, 2, 0, true, 4],
	[50, Call.TOPICS, 3, 0, true, 2], [51, Call.RANDOM, 3, 2, true, 2],
]
const FACES: Array[int] = [Gen5CallScreen.STRANGER, 9, 6, 11] ## For a girl; a boy has the next, but for the first.
const PERSONS: Array[int] = [4, 1, 2, 3, 5] ## Of [Gen5CallScreen], by [enum Person].
const NAMES: Array[int] = [4, 1, 2, 3, 5, 6]
const FRIGATE: int = 552
const ZONES: Array[int] = [62, 96, 107, 406, 412, 458, 329, 331, 337, 348, 365, 368, 370, 374, 383] ## Where the stranger may answer,
const DRAWN: int = 3 ## in as many at a time,
const ANYWHERE: int = 10 ## but in all of them after this many calls.
const DRAWN_KEY: String = "call_zones"

var _field: Gen5Field
var _record: Dictionary
var _entries: PackedByteArray


func _init(field: Gen5Field) -> void:
	_field = field
	_record = field.state.extra.get_or_add(RECORD, {})
	_entries = field.files.unpacked(&"local_tvt_call_data", 0)


static func knows(state: Gen4State, person: Person) -> bool: ## A script gave their number.
	return ((state.extra.get(RECORD, {}) as Dictionary).get("flags", {}) as Dictionary).has(str(person))


static func new_day(state: Gen4State) -> void:
	(state.extra.get(RECORD, {}) as Dictionary).erase("today")


func count(person: Person) -> int:
	return int((_record.get("values", {}) as Dictionary).get(str(person), 0))


func line(person: Person, which: Line) -> int:
	var calls: int = count(person)
	for at: int in range(0, _entries.size() - ENTRY + 1, ENTRY):
		if _entries.decode_u16(at) == person and _entries.decode_u16(at + 2) == calls:
			return _entries.decode_u16(at + which * 2)
	return 0


func place(person: Person) -> Dictionary: ## `{place, sky}`; two of the pictures belong to no zone.
	var out: Dictionary = Gen5CallPlace.of(_field, line(person, Line.ZONE))
	var own: int = line(person, Line.PLACE)
	return out.merged({"place": own - 1}, true) if own > 0 else out


func people() -> Array[Person]: ## In the list's order. Nobody hears the player on the Plasma Frigate.
	var out: Array[Person] = []
	if int(_field.header["parent"]) != FRIGATE:
		for person: Person in Person.values():
			if _answers(person) and line(person, Line.LISTED) != 0:
				out.append(person)
	return out


func _answers(person: Person) -> bool:
	if not knows(_field.state, person):
		return false
	return person != Person.STRANGER or int(_record.get("meeting", 0)) == Meeting.NONE and stage(Stage.OPEN) and _field.zone in _zones()


func _zones() -> Array:
	return ZONES if count(Person.STRANGER) == ANYWHERE else _field.memory.get_or_add(DRAWN_KEY, _draw())


func _draw() -> Array:
	var left: Array = ZONES.duplicate()
	return range(DRAWN).map(func(_index: int) -> int: return left.pop_at(_field.below(left.size())))


func stage(which: Stage) -> Variant: ## Of the stranger.
	var calls: int = count(Person.STRANGER)
	for row: Array in STAGES:
		if calls <= int(row[Stage.LAST]):
			return row[which]
	return STAGES[-1][which]


func face(person: Person) -> int:
	if person != Person.STRANGER:
		return PERSONS[person]
	var out: int = FACES[stage(Stage.FACE)]
	return out + int(out != Gen5CallScreen.STRANGER and _is_boy())


func name_of(person: Person) -> int: ## Its message.
	return NAMES[person] + int(person == Person.STRANGER and _is_boy())


func _is_boy() -> bool:
	return _field.state.gender != 1


func meeting() -> int: ## What this call to the stranger proposes, once a day.
	return Meeting.NONE if _record.get("today", false) else int(stage(Stage.MEETING))


func forget_meeting() -> void: ## They were met.
	if _record.get("met", false):
		_record["meeting"] = Meeting.NONE
		_record.erase("species")
		_record.erase("met")


func end_strangers_call(has_talked: bool) -> void:
	if has_talked:
		var agreed: int = meeting()
		if agreed != Meeting.NONE:
			_record["meeting"] = agreed
			if agreed in [Meeting.FIRST, Meeting.AGAIN]:
				_record["today"] = true
		add_strangers_call()
	_field.memory[DRAWN_KEY] = _draw()


func add_strangers_call() -> void:
	(_record.get_or_add("values", {}) as Dictionary)[str(Person.STRANGER)] = mini(count(Person.STRANGER) + 1, STAGES[-1][Stage.LAST])
