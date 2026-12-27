class_name Gen5CityBlocks
extends RefCounted
## The houses or trees of Black City and White Forest (`field_wfbc.c`): eight by eight pieces of ground of eight tiles
## each. The more people live there, the grander they are; each player's number draws its own.

const SIDE: int = 8
const TILES: int = 8 ## A piece's side.
const PIECES: int = SIDE * SIDE * 2 ## Where the numbers of the patches start in the table of the houses.
const GRANDEURS: int = 8 ## Of each kind of house, in two sorts.
const EMPTY: int = 0xFF
const TABLES_AT: int = 30 ## Members of the city's archive, by kind of city.
const DOORS_AT: int = 32

var _files: Gen4Files
var _city: Gen5City
var _pieces: Array[Dictionary] = [] ## `{kind, x, z, patch}` or `{}`, row by row: `x` and `z` are the piece's own place in the house.


func _init(files: Gen4Files, city: Gen5City, owner: int) -> void:
	_files = files
	_city = city
	var dice := Gen5Random.new()
	dice.value = owner & 0xFFFFFFFF
	var table: PackedByteArray = files.member(Gen5City.ARCHIVE, TABLES_AT + int(city.forest))
	for index: int in SIDE * SIDE:
		_pieces.append(_piece(table, dice, index))


func _piece(table: PackedByteArray, dice: Gen5Random, index: int) -> Dictionary: ## `FIELD_WFBC_BLOCK_BuildGrid`
	if table[index * 2 + 1] == EMPTY:
		return {}
	var out: Dictionary = {"kind": table[index * 2 + 1], "x": table[index * 2] & 0xF, "z": table[index * 2] >> 4}
	if out.x != 0 or out.z != 0:
		out["patch"] = _pieces[index - out.z * SIDE - out.x].patch
		return out
	var x: int = index % SIDE
	var z: int = index / SIDE
	var ids: int = 0
	var share: int = 0
	for one: Dictionary in _city.people():
		ids += int(one["id"])
		share += _city.record(int(one["id"])).decode_u16(46)
	var lived_in: bool = not _city.people().is_empty()
	var grandeur: int = _city.people().size() * GRANDEURS / Gen5City.MOST + dice.below(share + 2 if lived_in else 1)
	var sort: int = ((ids + x + z) & 0xFF) / (x + z + 4) % 2
	out["patch"] = table.decode_u32(PIECES + ((out.kind * 2 + sort) * GRANDEURS + mini(grandeur, GRANDEURS - 1)) * 4)
	return out


func shut_doors(events: Gen5Events) -> void: ## Of houses that are not there.
	var rows: PackedByteArray = _files.member(Gen5City.ARCHIVE, DOORS_AT + int(_city.forest))
	var open: Dictionary[int, bool] = {}
	for at: int in range(0, rows.size(), 8):
		var there: bool = _pieces.any(func(piece: Dictionary) -> bool:
			return piece.get("kind", EMPTY) == rows.decode_u16(at) and piece.patch == rows.decode_u16(at + 2))
		open[rows.decode_u32(at + 4)] = there or open.get(rows.decode_u32(at + 4), false)
	for door: int in open:
		if not open[door]:
			events.place_warp(door, Vector3i(-1, 0, -1))


func build(matrix: Gen4Matrix) -> void: ## Into the lands of the zone.
	var spots: Array[Dictionary] = []
	for index: int in _pieces.size():
		var piece: Dictionary = _pieces[index]
		if not piece.is_empty():
			var from: Vector2i = Vector2i(piece.x, piece.z) * TILES
			spots.append({"patch": piece.patch, "at": Vector2i(index % SIDE, index / SIDE) * TILES, "size": Vector2i(TILES, TILES), "from": from,
				"props": from == Vector2i.ZERO})
	Gen5LandPatches.lay(_files, matrix, spots)
