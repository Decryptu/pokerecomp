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
const PATCHES: StringName = &"land_patches"
const LANDS: StringName = &"land_data"
const SQUARE: int = 24 ## Bytes of a tile of such ground, after its width and height.
const SIZE_AT: int = 4
const UNIT: int = 16

static var _untouched: Dictionary = {} ## Lands as they were, by the pack and their number.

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


func build(matrix: Gen4Matrix) -> void: ## Into the lands of the zone, as if the cartridge had them so.
	var chunk: int = Gen4FieldGround.SIDE / TILES
	for z: int in matrix.height:
		for x: int in matrix.width:
			var member: int = matrix.land(x, z)
			if member < 0:
				continue
			var key: Array = [_files.get_instance_id(), member]
			var bytes: PackedByteArray = _untouched.get_or_add(key, _files.member(LANDS, member))
			_files.replace(LANDS, member, _built(bytes, Vector2i(x, z) * chunk, chunk))


func _built(land: PackedByteArray, from: Vector2i, chunk: int) -> PackedByteArray:
	var ground: int = land.decode_u32(8)
	var models: int = land.decode_u32(12)
	var out: PackedByteArray = land.duplicate()
	var props := PackedByteArray()
	for index: int in chunk * chunk:
		var at := Vector2i(index % chunk, index / chunk)
		var cell: Vector2i = from + at
		var piece: Dictionary = _pieces[cell.y * SIDE + cell.x] if cell.x < SIDE and cell.y < SIDE else {}
		if not piece.is_empty():
			var patch: PackedByteArray = _files.member(PATCHES, piece.patch)
			out = _paved(out, ground, patch, Vector2i(piece.x, piece.z) * TILES, at * TILES)
			if piece.x == 0 and piece.z == 0:
				props.append_array(_moved(patch, at * TILES))
	var before: PackedByteArray = land.slice(models, land.decode_u32(16))
	before.encode_u32(0, before.decode_u32(0) + props.size() / Gen5Land.PROP_ROW)
	out = out.slice(0, models) + before + props
	out.encode_u32(16, out.size())
	return out


static func _paved(land: PackedByteArray, ground: int, patch: PackedByteArray, from: Vector2i, to: Vector2i) -> PackedByteArray:
	var source: int = patch.decode_u16(0)
	for row: int in TILES:
		var read: int = source + SIZE_AT + (from.x + (from.y + row) * patch.decode_u16(source)) * SQUARE
		var write: int = ground + SIZE_AT + (to.x + (to.y + row) * land.decode_u16(ground)) * SQUARE
		for at: int in range(0, TILES * SQUARE, 8):
			land.encode_s64(write + at, patch.decode_s64(read + at))
	return land


static func _moved(patch: PackedByteArray, by: Vector2i) -> PackedByteArray:
	var from: int = patch.decode_u16(2)
	var out: PackedByteArray = patch.slice(from + 4, from + 4 + patch.decode_u32(from) * Gen5Land.PROP_ROW)
	for at: int in range(0, out.size(), Gen5Land.PROP_ROW):
		out.encode_s32(at, out.decode_s32(at) + by.x * UNIT * Gen4Object.UNIT)
		out.encode_s32(at + 8, out.decode_s32(at + 8) - by.y * UNIT * Gen4Object.UNIT)
	return out
