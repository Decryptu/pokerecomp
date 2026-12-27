class_name Gen4HeartGoldPokedexPlaces
extends RefCounted

## Where a species lives in Johto or in Kanto at one time of the day (`ov18_021E8528`), and where on the map
## that is marked (`ov18_021F41C4`, `ov18_021F42E4`, `ov18_021F47F8`).

enum Kind { TIMED = 1, SPECIAL = 2 } ## The encounters of the time asked for, and those of any time.
enum Member { CAVES = 0, FIELDS = 1, FIRST_LIST = 2 }
const ARCHIVE: StringName = &"zukan_enc"
const SPECIES: int = 495
const FIELD_LISTS := Vector2i(3, 7) ## The first of the three times, and any time.
const CAVE_LISTS := Vector2i(0, 6)
const FIELD_SIZE: int = 36
const CAVE_SIZE: int = 4
const KANTO: int = 22 ## The first column of its map, both being one.
const TILE: int = 8
const FIELD_AT := Vector2i(64, 40)
const CAVE_AT := Vector2i(68, 44)
const SHAPES: Dictionary[Vector2i, int] = {
	Vector2i(1, 1): 0, Vector2i(2, 1): 1, Vector2i(3, 1): 2, Vector2i(4, 1): 3, Vector2i(5, 1): 4, Vector2i(6, 1): 5,
	Vector2i(1, 2): 6, Vector2i(1, 3): 7, Vector2i(1, 4): 8, Vector2i(1, 5): 9, Vector2i(2, 2): 10, Vector2i(3, 2): 11,
}
const ROUTE_2: Array[int] = [10, 414] ## Both sides of a gate are one place on the list.
const ROUTE_10: int = 18
const ROUTE_16: Array[int] = [24, 422]
const ROUTE_2_AREA := Rect2i(32, 4, 1, 3)
const ROUTE_16_AREA := Rect2i(35, 8, 2, 1)
const ROUTE_10_SIZE := Vector2i(1, 2)
const TALL: int = 6
const TALL_CAVES: Array[int] = [113, 124, 178, 179, 315, 490, 491, 492]
const LOWER_CAVES: Array[int] = [96, 487]
const ELSEWHERE: Dictionary[int, Array] = { ## The other marks of caves with more than one way in.
	106: [Vector2i(148, 76)], 120: [Vector2i(236, 76)], 237: [Vector2i(236, 76)], 238: [Vector2i(236, 76)], 239: [Vector2i(236, 76)],
	123: [Vector2i(228, 92), Vector2i(220, 124)], 176: [Vector2i(228, 92), Vector2i(220, 124)],
}

var rows: Array[Dictionary] = [] ## `{name, kinds, marks}`, by the alphabet; a mark is its shape and where its middle is.
var _files: Gen4Files
var _kanto: bool


func _init(data: GameData, species: int, time: int, kanto: bool) -> void:
	_files = data.gen4_files()
	_kanto = kanto
	var found: Array[Dictionary] = []
	for field: bool in [true, false]:
		var lists: Vector2i = FIELD_LISTS if field else CAVE_LISTS
		_find(found, field, lists.x + time, species, Kind.TIMED)
		_find(found, field, lists.y, species, Kind.SPECIAL)
	var alphabet: Array = Array(Gen4Tables.of(_files, &"dex_alphabet").to_int32_array())
	for index: int in found.size():
		found[index]["order"] = Vector2i(maxi(alphabet.find(found[index]["map"]), 0), index)
	found.sort_custom(func(one: Dictionary, other: Dictionary) -> bool: return one["order"] < other["order"])
	for each: Dictionary in found:
		var header: Dictionary = data.world_map_header(0, each["map"])
		rows.append({"name": String(header.get("name", "")), "kinds": each["kinds"], "marks": _field(each) if each["field"] else _cave(each)})


func _find(found: Array[Dictionary], field: bool, list: int, species: int, kind: Kind) -> void:
	var maps: PackedByteArray = Gen4Tables.of(_files, &"dex_fields" if field else &"dex_caves")
	var places: PackedByteArray = _files.member(ARCHIVE, Member.FIELDS if field else Member.CAVES)
	var listed: PackedInt32Array = _files.member(ARCHIVE, Member.FIRST_LIST + list * SPECIES + species).to_int32_array() if species < SPECIES else PackedInt32Array()
	for number: int in listed.slice(0, -1):
		var at: int = number * (FIELD_SIZE if field else CAVE_SIZE)
		if at + 3 >= places.size() or (places[at] >= KANTO) != _kanto:
			continue
		var map: int = maps.decode_u16(number * 2)
		if field and _kanto:
			map = ROUTE_2[0] if map in ROUTE_2 else ROUTE_16[0] if map in ROUTE_16 else map
		var known: int = found.find_custom(func(each: Dictionary) -> bool: return each["map"] == map and each["field"] == field)
		if known >= 0:
			found[known]["kinds"] = int(found[known]["kinds"]) | kind
		else:
			found.append({"map": map, "field": field, "kinds": kind, "area": Rect2i(places[at], places[at + 1], places[at + 2], places[at + 3])})


func _shifted(at: Vector2i) -> Vector2i: ## From blocks of the map to pixels.
	return (at - Vector2i(KANTO if _kanto else 0, 0)) * TILE


func _field(found: Dictionary) -> Array[Vector3i]:
	var area: Rect2i = found["area"]
	match int(found["map"]):
		10: area = ROUTE_2_AREA
		ROUTE_10: area.size = ROUTE_10_SIZE
		24: area = ROUTE_16_AREA
	var at: Vector2i = _shifted(area.position) + FIELD_AT + area.size * TILE / 2
	return [Vector3i(SHAPES.get(area.size, 0), at.x, at.y)]


func _cave(found: Dictionary) -> Array[Vector3i]:
	var map: int = found["map"]
	var at: Vector2i = _shifted((found["area"] as Rect2i).position) + CAVE_AT
	var shape: int = 0
	if map in TALL_CAVES:
		shape = TALL
		at.y += TILE / 2
	elif map in LOWER_CAVES:
		at += Vector2i(TILE, TILE) / 2
	var out: Array[Vector3i] = [Vector3i(shape, at.x, at.y)]
	for other: Vector2i in ELSEWHERE.get(map, []):
		out.append(Vector3i(0, other.x, other.y))
	return out
