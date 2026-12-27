class_name Gen4PokedexPlaces
extends RefCounted

## Where a species lives in Sinnoh, at a time of day (`pokedex_enc_data.c`, `pokedex_field_map.c`): routes and
## towns as cells of a map of 30 by 30, caves as marks on it. What is met by other means than walking
## through the grass is told apart, and left out where the species also walks.

enum Part { MORNING, DAY, NIGHT }
enum Kind { CAVES = 0, SPECIAL_CAVES = 3, FIELDS = 5, SPECIAL_FIELDS = 8 } ## The three times of a day follow the first and the third; one more, once every species counts, the others.
enum Member { CAVE_PLACES = 0, FIELD_PLACES = 2, LISTS = 4 }
const SPECIES: int = 495 ## Lists of each kind, the eggs' included.
const ACROSS: int = 30
const CELL: int = 5
const FIELD_BYTES: int = 36
const FIELD_CELLS: int = 4
const CAVE_BYTES: int = 4
const SPRING_CAVE: int = 10 ## Shown once the Spring Path is.
const FULL: int = 1
const ABOVE: int = 1
const BELOW: int = 2
const LEFT: int = 4
const RIGHT: int = 8
const ABOVE_LEFT: int = 16
const ABOVE_RIGHT: int = 32
const BELOW_LEFT: int = 64
const BELOW_RIGHT: int = 128
const EDGES: Array[int] = [ ## `GetNeighborType`: the neighbours each picture of an edge stands for, from the third picture on.
	1, 2, 4, 8, 3, 5, 9, 6, 10, 12, 7, 11, 13, 14, 15, 16, 32, 64, 128, 48, 80, 144, 96, 160, 192, 112, 176, 208, 224, 240, 193, 50, 164, 88, 133, 73, 38, 26,
	65, 129, 18, 34, 36, 132, 24, 72,
]
const FIRST_EDGE: int = 2

var walked := PackedByteArray() ## The cells of the fields, row by row.
var special := PackedByteArray()
var caves: Array[Dictionary] = [] ## `{at, coronet, special}`, [code]at[/code] in cells.
var _files: Gen4Files
var _archive: StringName


func _init(data: GameData, species: int, time: Part, national: bool, spring_path: bool) -> void:
	_files = data.gen4_files()
	_archive = StringName("zukan_enc_%s" % data.id)
	var fields: PackedInt32Array = _list(species, Kind.FIELDS + time)
	walked = _cells(fields)
	special = _cells(_without(_list(species, Kind.SPECIAL_FIELDS + int(national)), fields))
	var hidden: PackedInt32Array = [] if spring_path else [SPRING_CAVE]
	var deep: PackedInt32Array = _without(_list(species, Kind.CAVES + time), hidden)
	_mark(deep, false)
	_mark(_without(_without(_list(species, Kind.SPECIAL_CAVES + int(national)), hidden), deep), true)


func is_empty() -> bool:
	return caves.is_empty() and walked.count(0) == walked.size() and special.count(0) == special.size()


func _list(species: int, kind: int) -> PackedInt32Array: ## Up to the 0 that ends each.
	if species >= SPECIES:
		return []
	var out: PackedInt32Array = _files.member(_archive, Member.LISTS + SPECIES * kind + species).to_int32_array()
	return out.slice(0, maxi(out.size() - 1, 0))


static func _without(list: PackedInt32Array, others: PackedInt32Array) -> PackedInt32Array:
	return PackedInt32Array(Array(list).filter(func(place: int) -> bool: return place not in others))


func _mark(list: PackedInt32Array, other: bool) -> void:
	var places: PackedByteArray = _files.member(_archive, Member.CAVE_PLACES)
	for place: int in list:
		var from: int = place * CAVE_BYTES
		caves.append({"at": Vector2i(places[from], places[from + 1]), "coronet": places[from + 2] != 0, "special": other})


func _cells(list: PackedInt32Array) -> PackedByteArray:
	var places: PackedByteArray = _files.member(_archive, Member.FIELD_PLACES)
	var out := PackedByteArray()
	out.resize(ACROSS * ACROSS)
	for place: int in list:
		var from: int = place * FIELD_BYTES
		var area := Rect2i(places[from], places[from + 1], places[from + 2], places[from + 3])
		for y: int in area.size.y:
			for x: int in area.size.x:
				out[(area.position.y + y) * ACROSS + area.position.x + x] |= places[from + FIELD_CELLS + y * area.size.x + x]
	return smoothed(out)


static func smoothed(cells: PackedByteArray) -> PackedByteArray: ## `PokedexFieldMap_SmoothFields`: the empty cells beside full ones take an edge.
	var out: PackedByteArray = cells.duplicate()
	for index: int in cells.size():
		if cells[index] == 0:
			var around: int = _around(cells, index % ACROSS, index / ACROSS)
			if around != 0:
				out[index] = EDGES.find(around) + FIRST_EDGE
	return out


static func _around(cells: PackedByteArray, x: int, y: int) -> int: ## A corner counts only between two sides that are free.
	var out: int = _full(cells, x, y - 1) * ABOVE | _full(cells, x, y + 1) * BELOW | _full(cells, x - 1, y) * LEFT | _full(cells, x + 1, y) * RIGHT
	if out & (ABOVE | LEFT) == 0:
		out |= _full(cells, x - 1, y - 1) * ABOVE_LEFT
	if out & (ABOVE | RIGHT) == 0:
		out |= _full(cells, x + 1, y - 1) * ABOVE_RIGHT
	if out & (BELOW | LEFT) == 0:
		out |= _full(cells, x - 1, y + 1) * BELOW_LEFT
	if out & (BELOW | RIGHT) == 0:
		out |= _full(cells, x + 1, y + 1) * BELOW_RIGHT
	return out


static func _full(cells: PackedByteArray, x: int, y: int) -> int:
	return int(x >= 0 and y >= 0 and x < ACROSS and y < ACROSS and cells[y * ACROSS + x] == FULL)


## Lays [param cells] over [param canvas] from [param at], with the pictures of [param edges], a row of squares.
static func draw(canvas: Image, cells: PackedByteArray, edges: Image, at: Vector2i) -> void:
	var mask: Image = Gen4Window.mask(edges)
	for index: int in cells.size():
		if cells[index] != 0:
			var from := Rect2i(cells[index] * CELL, 0, CELL, CELL)
			canvas.blit_rect_mask(edges, mask, from, at + Vector2i(index % ACROSS, index / ACROSS) * CELL)
