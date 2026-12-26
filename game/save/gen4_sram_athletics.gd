class_name Gen4SramAthletics
extends RefCounted
## HeartGold's Pokéathlon (`PokeathlonSave`) and the statues of its winners, as [Gen4Athletics] keeps them; with it
## the Athlete Points, the Data Cards and what the counter has sold today, which stand in `extra` by themselves.

const COURSE_SIZE: int = 0x2C
const COURSE_MONS: Array[int] = [8, 12] ## Where they start and how far they lie apart.
const COURSE_MON: Dictionary = {"species": [0, 9], "form": [9, 5], "gender": [14, 2], "shiny": [16, 1]}
const MEDALS_AT: int = 0xDC
const EVENTS: Dictionary[String, Array] = {"solo": [0x2CC, 0x2C], "link": [0x484, 0xA4]} ## Where they start and their size.
const ROW_SIZE: int = 8
const TIMES_AT: int = 0x28
const OWNERS: Array[int] = [0x2C, 0x18]
const OWNER_NAME_AT: int = 4
const OWNER_LANGUAGE_AT: int = 20
const NAME_LENGTH: int = 8
const FIRSTS_AT: int = 0xAEC
const COUNTERS_AT: int = 0xB00
const POINTS_AT: int = 0xB74
const CARDS: Array[int] = [0xB78, 4, 27] ## Where, in how many bytes, and how many there are.
const PRIZES: Array[int] = [0xB7C, 2, 12]
const STATUE: Dictionary = {"species": [0, 2], "gender": [2, 1], "form": [3, 1]}
const FORM_SHIFT: int = 10

var _block: Gen4SramBlock
var _at: int
var _statues: int


func _init(block: Gen4SramBlock, entries: Dictionary) -> void:
	_block = block
	_at = entries["athletics"]
	_statues = entries["statues"]


func run(extra: Dictionary) -> void:
	var kept: Dictionary = extra.get_or_add(Gen4Athletics.KEY, Gen4Athletics.fresh())
	for course: int in Gen4Athletics.COURSES:
		_course(kept["courses"], course)
	_medals(kept["medals"])
	for kind: String in EVENTS:
		for event: int in Gen4Athletics.EVENTS:
			_event(kept[kind][event], _at + EVENTS[kind][0] + event * EVENTS[kind][1], kind == "link")
	_block.numbers(kept, "firsts", _at + FIRSTS_AT, Gen4Athletics.EVENTS, 2)
	_block.numbers(kept, "counters", _at + COUNTERS_AT, Gen4Athletics.COUNTERS, 4)
	_block.number(extra, "athlete_points", _at + POINTS_AT, 4)
	_numbered(extra, "data_cards", CARDS)
	_numbered(extra, "athlete_prizes", PRIZES)
	for index: int in Gen4Athletics.TEAM:
		_statue(kept["statues"], index)


func _course(courses: Array, number: int) -> void:
	var here: int = _at + number * COURSE_SIZE
	var record: Dictionary = courses[number]
	if not _block.writing and _block.peek(here + 6, 2) == 0:
		return
	_block.numbers(record, "scores", here, Gen4Athletics.TEAM, 2)
	_block.number(record, "total", here + 6, 2)
	if not _block.writing:
		record["mons"] = [{}, {}, {}]
	for index: int in record.get("mons", []).size():
		var mon: Dictionary = record["mons"][index]
		var place: int = here + COURSE_MONS[0] + index * COURSE_MONS[1]
		for field: String in COURSE_MON:
			_block.bits(mon, field, place, COURSE_MON[field][0], COURSE_MON[field][1])
		_block.number(mon, "personality", place + 4, 4)


func _medals(medals: Dictionary) -> void:
	for species: int in range(1, Gen4FieldRecords.SPECIES + 1):
		var place: int = _at + MEDALS_AT + species - 1
		if _block.writing:
			_block.put(place, 1, int(medals.get(species, 0)))
		elif _block.peek(place, 1) != 0:
			medals[species] = _block.peek(place, 1)


func _event(record: Dictionary, here: int, linked: bool) -> void:
	_block.number(record, "times", here + TIMES_AT, 4)
	var rows: Array = record["rows"]
	for index: int in Gen4Athletics.BEST:
		var place: int = here + index * ROW_SIZE
		if not _block.writing:
			if _block.peek(place, 2) == Gen4Athletics.NONE:
				return
			rows.append({})
		elif index >= rows.size():
			_block.put(place, 2, Gen4Athletics.NONE)
			continue
		_row(rows[index], place)
		if linked:
			_owner(rows[index], here + OWNERS[0] + index * OWNERS[1])


func _row(row: Dictionary, place: int) -> void:
	_block.number(row, "score", place, 2)
	if not _block.writing:
		row["mons"] = range(Gen4Athletics.TEAM).map(func(index: int) -> Array:
			var word: int = _block.peek(place + 2 + index * 2, 2)
			return [word & (1 << FORM_SHIFT) - 1, word >> FORM_SHIFT])
		return
	for index: int in Gen4Athletics.TEAM:
		var mon: Array = row["mons"][index]
		_block.put(place + 2 + index * 2, 2, int(mon[0]) | int(mon[1]) << FORM_SHIFT)


func _owner(row: Dictionary, place: int) -> void:
	_block.number(row, "trainer_id", place, 4)
	_block.text(row, "name", place + OWNER_NAME_AT, NAME_LENGTH)
	_block.number(row, "language", place + OWNER_LANGUAGE_AT)


func _numbered(extra: Dictionary, name: String, shape: Array[int]) -> void: ## A list of numbers as a bit for each.
	if _block.writing:
		_block.put(_at + shape[0], shape[1], extra.get(name, []).reduce(func(bits: int, index: int) -> int: return bits | 1 << index, 0))
		return
	var bits: int = _block.peek(_at + shape[0], shape[1])
	extra[name] = range(shape[2]).filter(func(index: int) -> bool: return bits >> index & 1 != 0)


func _statue(statues: Array, index: int) -> void:
	var place: int = _statues + index * 4
	if not _block.writing:
		if _block.peek(place, 2) == 0:
			return
		statues.append({})
	elif index >= statues.size():
		_block.put(place, 4, 0)
		return
	_block.fields(statues[index], STATUE, place)
