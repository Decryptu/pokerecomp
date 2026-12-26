class_name Gen4SafariAreas
extends RefCounted
## What a player makes of Johto's Safari Zone (`safari_zone.c`, `unk_02097268.c`): its six areas, what was set up in them,
## and who moves in as the days go by. All of it is in `extra.safari`: `areas`, each `{area, objects}` with rows of an
## object, its square and height, `levels` by area, `waiting` for the days that pass during a game, and `unlocked`,
## `since` and `news`, which Baoba's calls are about.

enum Kind { NONE, PLAINS, FOREST, PEAK, WATER }

const AREAS: int = 6
const ACROSS: int = 3
const NUMBERS: int = 12 ## How many different areas there are.
const SETS: int = 10
const MOST_OBJECTS: int = 30
const HIGHEST: int = 255
const SLOTS: int = 10
const KINDS: int = 5 ## The first of [enum Gen4FieldWild.Kind].
const TIMES: int = 3
const NOBODY := Vector2i(129, 5) ## Who bites where an area has no water of its own.
const ENCOUNTERS: StringName = &"a/2/3/0"
const HEADER: int = 8
const ROW: int = 4
const FOUNTAIN: int = 10 ## The one object that goes on water.
const STATUE: int = 18 ## It and the next look like the player.
const FIRST_MODEL: int = 189
const OBJECTS: Array[Vector3i] = [ ## A [enum Kind], and how many squares it covers across and down (`sObjects`).
	Vector3i(1, 1, 1), Vector3i(1, 1, 1), Vector3i(1, 1, 1), Vector3i(2, 2, 2), Vector3i(2, 2, 2), Vector3i(2, 2, 2),
	Vector3i(3, 1, 1), Vector3i(3, 2, 2), Vector3i(3, 2, 2), Vector3i(4, 2, 2), Vector3i(4, 2, 2), Vector3i(4, 2, 2),
	Vector3i(0, 2, 1), Vector3i(0, 1, 1), Vector3i(0, 1, 1), Vector3i(0, 2, 1), Vector3i(0, 1, 2), Vector3i(0, 1, 1),
	Vector3i(0, 1, 1), Vector3i(0, 1, 1), Vector3i(0, 1, 1), Vector3i(0, 1, 1), Vector3i(0, 1, 1), Vector3i(0, 1, 1),
]
const GROUPS: Array[Array] = [[0, 1, 2, 12, 19, 20], [3, 4, 5, 13, 14, 17], [6, 7, 8, 21, 22, 23], [9, 10, 11, 15, 16, 18]] ## What one call unlocks (`ov108_021EAD08`).
const FIRST_GROUP: Array[int] = [0, 0, 0, 1, 1, 1, 2, 2, 3, 3] ## By the last digit of the player's number.
const RIPENS: Array[int] = [0, 4, 9, 14, 19] ## Tens of days until an object is worth one more, its [enum Kind] added (`sObjectLevelBoosts`).
const RIPE: int = 25

var state: Gen4State
var record: Dictionary: ## `extra.safari`, the areas a game begins with made on first use (`SafariZone_ResetAreaSetToDefaultSet`).
	get:
		var out: Dictionary = state.extra.get_or_add("safari", {})
		if not out.has("areas"):
			var first: int = state.trainer_id % SETS * AREAS
			out["areas"] = Array(_files.member(&"table/safari_sets").slice(first, first + AREAS)).map(bare)
			out["levels"] = range(NUMBERS).map(func(_area: int) -> int: return 0)
		return out
var _files: Gen4Files


func _init(files: Gen4Files, of: Gen4State) -> void:
	_files = files
	state = of


static func bare(area: int) -> Dictionary:
	return {"area": area, "objects": []}


func numbers() -> PackedByteArray: ## Which area is at each of the six places.
	return PackedByteArray((record["areas"] as Array).map(func(row: Dictionary) -> int: return int(row["area"])))


func objects(place: int) -> Array: ## `[object, x, height, z]`, the square being the left one of its lowest row, within the area.
	return record["areas"][place]["objects"]


func unlocked() -> int:
	return int((state.extra.get("safari", {}) as Dictionary).get("unlocked", 0))


# --- What the customizer and the player change -----------------------------------------------------------------

func swap(first: int, second: int) -> void: ## `SafariZone_SwapAreasInSet`
	var areas: Array = record["areas"]
	var held: Dictionary = areas[first]
	areas[first] = areas[second]
	areas[second] = held


func replace(place: int, area: int) -> void: ## `SafariZone_InitAreaInSet`: what was set up there is lost.
	record["areas"][place] = bare(area)


func add(place: int, row: Array) -> void: ## `SafariZone_AddObjectToArea`
	if objects(place).size() < MOST_OBJECTS:
		objects(place).append(row)


func remove(place: int, index: int) -> void: ## `SafariZone_RemoveObjectFromArea`
	if index < objects(place).size():
		objects(place).remove_at(index)


func choices() -> PackedByteArray: ## The objects the player has, in their order (`ov108_021EA63C`).
	var out := PackedByteArray()
	for turn: int in mini(unlocked(), GROUPS.size()):
		out.append_array(PackedByteArray(GROUPS[(FIRST_GROUP[state.trainer_id % SETS] + turn) % GROUPS.size()]))
	out.sort()
	return out


static func model(object: int, gender: int) -> int: ## `GetSafariObjectConfig`: a building's.
	return FIRST_MODEL + object + clampi(object - STATUE, 0, 2) + (gender if object == STATUE or object == STATUE + 1 else 0)


static func size_of(object: int) -> Vector2i:
	return Vector2i(OBJECTS[object].y, OBJECTS[object].z)


func counts(place: int) -> PackedInt32Array: ## How many objects there are by [enum Kind].
	var out := PackedInt32Array([0, 0, 0, 0, 0])
	for row: Array in objects(place):
		out[OBJECTS[int(row[0])].x] += 1
	return out


# --- Who lives there -------------------------------------------------------------------------------------------

func strengths(place: int) -> PackedInt32Array: ## What an area's objects add up to by [enum Kind] (`SafariZoneAreaSet_GetObjectsInArea`).
	var out: PackedInt32Array = counts(place)
	var tens: int = int(record["levels"][int(record["areas"][place]["area"])]) / 10
	for kind: int in out.size():
		out[kind] = mini(out[kind] * worth(tens, kind), HIGHEST)
	return out


static func worth(tens: int, kind: int) -> int: ## `getObjectLevelBoost`
	if kind == Kind.NONE:
		return 0
	for step: int in RIPENS.size():
		if tens < RIPENS[step] + kind:
			return step + 1
	return RIPENS.size() + (1 if tens < RIPE else 2)


## Species and level by slot (`SafariZoneAreaSet_LoadAreaEncounters`). A member has ten rows for each time of the day,
## then those that only objects let in, which take the first slots once the area is worth enough for them.
func slots(place: int, kind: int, time: int) -> Array[Vector2i]:
	var bytes: PackedByteArray = _files.member(ENCOUNTERS, numbers()[place])
	var out: Array[Vector2i] = []
	if kind != 0 and bytes[1] == 0:
		out.resize(SLOTS)
		out.fill(NOBODY)
		return out
	var at: int = HEADER
	for before: int in kind:
		at += (TIMES * SLOTS + (TIMES + 1) * bytes[before]) * ROW
	for slot: int in SLOTS:
		out.append(_row(bytes, at + (time * SLOTS + slot) * ROW))
	at += TIMES * SLOTS * ROW
	var let_in: int = 0
	var here: PackedInt32Array = strengths(place)
	for index: int in bytes[kind]:
		if let_in < SLOTS and _suits(here, bytes, at + (TIMES * bytes[kind] + index) * ROW):
			out[let_in] = _row(bytes, at + (time * bytes[kind] + index) * ROW)
			let_in += 1
	return out


static func _row(bytes: PackedByteArray, at: int) -> Vector2i:
	return Vector2i(bytes.decode_u16(at), bytes.decode_u16(at + 2))


static func _suits(here: PackedInt32Array, wants: PackedByteArray, at: int) -> bool:
	return here[wants[at]] >= wants[at + 1] and (wants[at + 2] == Kind.NONE or here[wants[at + 2]] >= wants[at + 3])


## Lets [param days] pass (`SaveData_SafariZone_CheckAreasWithUpdatedEncounters`): whether anybody looked who is new,
## which `news` then tells. During a game they wait for its end.
func pass_days(days: int) -> bool:
	if unlocked() == 0 or days <= 0:
		return false
	if state.flag(Gen4FieldFlags.SAFARI):
		record["waiting"] = (int(record.get("waiting", 0)) + days) & HIGHEST
		return false
	var before: Array[Array] = _everybody()
	var areas: PackedByteArray = numbers()
	for area: int in NUMBERS:
		if areas.has(area):
			record["levels"][area] = mini(int(record["levels"][area]) + days, HIGHEST)
	var now: Array[Array] = _everybody()
	var news: Array = []
	for place: int in AREAS:
		if before[place] != now[place] and not news.has(areas[place]):
			news.append(areas[place])
	record["news"] = news
	return true


func end() -> bool: ## A game is over, and the days that waited for it pass (`ScrCmd_SafariZoneAction`).
	var days: int = int(record.get("waiting", 0))
	record["waiting"] = 0
	return pass_days(days)


func _everybody() -> Array[Array]: ## By place, as they are in the morning.
	var out: Array[Array] = []
	for place: int in AREAS:
		out.append(range(KINDS).map(func(kind: int) -> Array[Vector2i]: return slots(place, kind, 0)))
	return out
