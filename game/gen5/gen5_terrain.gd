class_name Gen5Terrain
extends RefCounted
## Heights and squares of the ground (`map_chunk_height.c`, `map_chunk_rd.c`). A square is one plane, or two that meet
## on a diagonal; a plane is a normal and how far it lies from the middle of its block. All in the cartridge's numbers.

const SQUARE: int = 0x10000
const FLAT: int = 0
const SPLIT: int = 2
const OWN_ROW: int = 24

var _normals := PackedInt32Array()
var _offsets := PackedInt32Array()


func _init(files: Gen4Files) -> void:
	var slopes: PackedByteArray = Gen5Tables.of(files, &"terrain_slopes")
	for at: int in range(0, slopes.size() - 1, 2):
		_normals.append(slopes.decode_s16(at))
	_offsets = Gen5Tables.of(files, &"terrain_offsets").to_int32_array()


## Height and square at a place, counted from the corner of a block that is [param side] squares wide.
func sample(ground: PackedByteArray, own_planes: bool, x: int, z: int, side: int) -> Vector2i:
	var index: int = (z / SQUARE) * side + x / SQUARE
	var row: int = 4 + index * (OWN_ROW if own_planes else 8)
	if row + 8 > ground.size():
		return Vector2i(0, Gen5FieldTiles.NONE)
	var last: int = ground.decode_u32(row + (20 if own_planes else 4))
	var beyond: int = _beyond(x % SQUARE, z % SQUARE, last >> 31)
	var plane := PackedInt32Array([0, 0x1000, 0, 0])
	if own_planes:
		var normal: int = row + beyond * 6
		plane = PackedInt32Array([ground.decode_s16(normal), ground.decode_s16(normal + 2), ground.decode_s16(normal + 4), ground.decode_s32(row + 12 + beyond * 4)])
	else:
		var first: int = ground.decode_u16(row)
		if first & 3 == FLAT:
			plane = _plane(first >> 2, ground.decode_u16(row + 2))
		elif first & 3 == SPLIT:
			var split: int = 4 + side * side * 8 + ground.decode_u16(row + 2) * 8
			var slope: int = ground.decode_u16(split + 2) if beyond == 1 else ground.decode_u16(split) >> 2
			plane = _plane(slope, ground.decode_u16(split + 4 + beyond * 2))
	return Vector2i(_height(plane, x - side * SQUARE / 2, z - side * SQUARE / 2), last & 0x7FFFFFFF)


static func _beyond(x: int, z: int, diagonal: int) -> int: ## Which half of a split square.
	return 0 if (x > z if diagonal == 1 else x + z < SQUARE) else 1


func _plane(slope: int, offset: int) -> PackedInt32Array:
	return PackedInt32Array([_normals[slope * 3], _normals[slope * 3 + 1], _normals[slope * 3 + 2], _offsets[offset]])


static func _height(plane: PackedInt32Array, x: int, z: int) -> int:
	var over: int = -(plane[3] + _times(plane[0], x) + _times(-plane[2], z))
	return over if plane[1] == 0x1000 else roundi(over * 4096.0 / plane[1])


static func _times(a: int, b: int) -> int: ## `FX_Mul`
	return a * b + 0x800 >> 12
