class_name Gen5City
extends RefCounted
## Who lives in Black City or White Forest, whichever the version has (`field_wfbc_data_local.c`). They grow tired of it
## with every day and go for good one by one, unless the player comes and talks to them. `state.extra.city` holds
## `{people, gone, gifts, counter, goal}`, each of the people as `{id, mood, marks, host}`.

const ARCHIVE: StringName = &"city_people"
const RECORD: String = "city"
const KINDS: int = 30
const MOST: int = 10
const GONE_AT_FIRST: int = 3
const MOST_MOOD: int = 100
const LOW_MOOD: int = 20
const TIRED: int = 5 ## A day.
const VISITED: int = 3
const TALKED: int = 10
const MOST_DAYS: int = 21
const FIRST_ID: int = 0x80 ## Of people on the map.
const FIRST_GIFT_ID: int = 0xA0
const GIFT_LOOK: int = 0x6E
const GIFT_FLAG: int = 0xAA0 ## One of the day's.
const STANDS: int = 3 ## A movement: looking about.
const PLACES_AT: int = 34 ## Members of the archive, by kind of city.
const GOAL: int = 10 ## Of the people to beat, and how much more each time.
const MOST_GOAL: int = 10000
const FIRST_WANTED: int = 1 ## Whose Pokémon is wanted on the first day.
const NOWHERE: int = 0xFFFF
const SOLD: int = 2 ## Things on each of the market's counters.
const ZONES: Array[int] = [0, 1, 2, 3, 4, 5, 424, 425, 426] ## Nobody goes while the player is in one.

enum Mark { FIGHTS = 1, VISITED = 2, TALKED = 4, ALL = 7 } ## What has not been done yet today.
enum Way { GRASS, DARK, WATER } ## Where one may meet a Pokémon somebody brought.

var memory: Dictionary
var forest: bool
var _files: Gen4Files
var _state: Gen4State


func _init(data: GameData, state: Gen4State) -> void:
	_files = data.gen4_files()
	_state = state
	forest = data.id == RomRegistry.WHITE
	if not state.extra.has(RECORD):
		state.extra[RECORD] = {"people": [], "gone": [], "gifts": [], "counter": 0, "goal": GOAL}
		memory = state.extra[RECORD]
		_settle()
	memory = state.extra[RECORD]


func _settle() -> void: ## `FIELD_WFBC_DATA_LOCAL_Init`
	for index: int in MOST + GONE_AT_FIRST:
		var id: int = _newcomer()
		var stays: bool = index < MOST
		people("people" if stays else "gone").append({"id": id, "mood": record(id).decode_u16(4 if forest else 6) if stays else 0, "marks": Mark.ALL, "host": not forest})
	if forest:
		memory.merge({"counter": record(FIRST_WANTED).decode_u16(36), "goal": record(FIRST_WANTED).decode_u16(8)}, true)


func _newcomer() -> int: ## Some are rarer than others.
	var absent: Array = range(KINDS).filter(func(id: int) -> bool: return not _knows(id))
	return _weighed(absent, func(id: int) -> int: return record(id).decode_u16(44))


func _knows(id: int) -> bool:
	return (people() + people("gone")).any(func(one: Dictionary) -> bool: return int(one["id"]) == id)


func _weighed(ids: Array, weight: Callable) -> int:
	var roll: int = _below(ids.reduce(func(sum: int, id: int) -> int: return sum + weight.call(id), 0))
	for id: int in ids:
		roll -= weight.call(id)
		if roll < 0:
			return id
	return -1


func _below(limit: int) -> int:
	return _state.random.next() % maxi(limit, 1)


func record(id: int) -> PackedByteArray: ## Look, two moods, three Pokémon with levels and weights, trainer, script, gift, goods, weight and share in the houses.
	return _files.member(ARCHIVE, id)


func people(list: String = "people") -> Array:
	return memory[list]


func person(id: int) -> Dictionary:
	var at: int = people().find_custom(func(one: Dictionary) -> bool: return int(one["id"]) == id)
	return people()[at] if at >= 0 else {}


# Their moods.


static func _cheer(one: Dictionary, by: int) -> bool: ## Whether that is the end of it.
	var mood: int = int(one["mood"]) + by
	one["mood"] = clampi(mood, 0, MOST_MOOD)
	return mood < 0


func _take_mark(one: Dictionary, mark: Mark) -> bool:
	var had: bool = int(one["marks"]) & mark != 0
	one["marks"] = int(one["marks"]) & ~mark
	return had


func pass_days(days: int, zone: int) -> void: ## `FIELD_WFBC_DATA_LOCAL_AdvanceDays`
	var room: int = MOST - people("gone").size()
	for one: Dictionary in people().duplicate():
		one["marks"] = Mark.ALL
		if not _cheer(one, -TIRED * clampi(days, 1, MOST_DAYS)):
			continue
		if room <= 0:
			one["mood"] = 1
			continue
		room -= 1
		if zone in ZONES:
			one["marks"] = Mark.FIGHTS
		else:
			_send_away(one)
	memory["gifts"] = []
	if forest:
		_leave_gifts()
		_want()


func _send_away(one: Dictionary) -> void:
	people().erase(one)
	people("gone").push_front(one)
	people("gone").resize(mini(people("gone").size(), MOST))


func _leave_gifts() -> void: ## Things to find, `[place, script]`.
	for one: Dictionary in people():
		var row: PackedByteArray = record(int(one["id"]))
		if _below(100) < row.decode_u16(38):
			var at: int = _below(MOST)
			if not people("gifts").any(func(gift: Array) -> bool: return int(gift[0]) == at):
				people("gifts").append([at, row.decode_u16(36)])


func _want() -> void:
	if not people().is_empty():
		var row: PackedByteArray = record(int(people()[_below(people().size())]["id"]))
		memory.merge({"goal": row.decode_u16(8 + _below(3) * 2), "counter": row.decode_u16(36)}, true)


func welcome() -> void: ## The player comes in: who had enough is gone, the others are glad.
	for one: Dictionary in people().duplicate():
		if int(one["mood"]) == 0:
			_send_away(one)
		elif _take_mark(one, Mark.VISITED):
			_cheer(one, VISITED)


func listen(id: int) -> void:
	if _take_mark(person(id), Mark.TALKED):
		_cheer(person(id), TALKED)


func fights(id: int) -> bool:
	return int(person(id).get("marks", 0)) & Mark.FIGHTS != 0


func count_beaten(id: int) -> void:
	if _take_mark(person(id), Mark.FIGHTS):
		memory["counter"] = int(memory["counter"]) + 1


func raise_goal() -> void:
	if int(memory["goal"]) < MOST_GOAL:
		memory["goal"] = int(memory["goal"]) + GOAL


# On the map.


func rows() -> Array[Dictionary]: ## Everybody and the gifts, as [method Gen5Actors.add_row] takes them.
	var places: PackedByteArray = _files.member(ARCHIVE, PLACES_AT + int(forest))
	var out: Array[Dictionary] = []
	for index: int in people().size():
		var id: int = int(people()[index]["id"])
		out.append(_row(FIRST_ID + id, record(id).decode_u16(0), record(id).decode_u16(28 if forest else 30), Vector2i(places[index * 2], places[index * 2 + 1])))
		out[-1]["movement"] = STANDS
	for gift: Array in people("gifts"):
		var at: int = int(gift[0])
		if not _state.flag(GIFT_FLAG + at):
			out.append(_row(FIRST_GIFT_ID + at, GIFT_LOOK, int(gift[1]), Vector2i(places[(MOST + at) * 2], places[(MOST + at) * 2 + 1])))
			out[-1]["flag"] = GIFT_FLAG + at
	return out


static func _row(id: int, look: int, script: int, at: Vector2i) -> Dictionary:
	return {"id": id, "gfx": look, "movement": 0, "trainer": 0, "flag": 0, "script": script, "facing": 0, "data": PackedInt32Array([0, 0, 0]),
		"range_x": 0, "range_z": 0, "rail": false, "x": at.x, "y": 0, "z": at.y}


func brought(way: Way) -> Vector2i: ## A Pokémon that came with one of them, and its level; `(0, 0)` when nobody is left.
	var ids: Array = people().map(func(one: Dictionary) -> int: return int(one["id"]))
	ids.sort()
	var id: int = _weighed(ids, func(whose: int) -> int: return record(whose)[20 + way])
	return Vector2i(record(id).decode_u16(8 + way * 2), record(id)[16 + way]) if id >= 0 else Vector2i.ZERO


func goods(counter: int) -> Array[Vector2i]: ## What two of them sell there, and for how much.
	var out: Array[Vector2i] = []
	for one: Dictionary in people().slice(counter * SOLD, counter * SOLD + SOLD):
		out.append(Vector2i(record(int(one["id"])).decode_u16(40), record(int(one["id"])).decode_u16(42)))
	return out


# What the scripts say.


func words(id: int, which: int) -> int: ## Of the four things each says, counted from 1.
	return id * 4 + which + (8 if forest else 0)
