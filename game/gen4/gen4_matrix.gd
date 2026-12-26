class_name Gen4Matrix
extends RefCounted

## A `map_matrix` member: the grid of 32 by 32 tile land blocks a map is laid out on, with the
## map header and the height of each cell where the member carries them.

const NO_LAND: int = 0xFFFF
const BLOCK: int = 32

var width: int = 0
var height: int = 0
var name: String = ""
var headers := PackedInt32Array() ## Empty when one map owns the whole matrix.
var altitudes := PackedInt32Array()
var lands := PackedInt32Array()


static func parse(bytes: PackedByteArray) -> Gen4Matrix:
	var out := Gen4Matrix.new()
	if bytes.size() < 5:
		return out
	out.width = bytes[0]
	out.height = bytes[1]
	out.name = bytes.slice(5, 5 + bytes[4]).get_string_from_ascii()
	var cells: int = out.width * out.height
	var at: int = 5 + bytes[4]
	if bytes[2] != 0:
		out.headers = _words(bytes, at, cells)
		at += cells * 2
	if bytes[3] != 0:
		for index: int in cells:
			out.altitudes.append(bytes[at + index])
		at += cells
	out.lands = _words(bytes, at, cells)
	return out


static func _words(bytes: PackedByteArray, at: int, count: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for index: int in count:
		out.append(bytes.decode_u16(at + index * 2))
	return out


func cell(block_x: int, block_z: int) -> int: ## -1 outside the matrix.
	return block_z * width + block_x if block_x >= 0 and block_z >= 0 and block_x < width and block_z < height else -1


func land(block_x: int, block_z: int) -> int: ## The `land_data` member there, or -1.
	var at: int = cell(block_x, block_z)
	return -1 if at < 0 or lands[at] == NO_LAND else lands[at]


func header(block_x: int, block_z: int, otherwise: int) -> int: ## The map there, [param otherwise] when the matrix does not say.
	var at: int = cell(block_x, block_z)
	return headers[at] if at >= 0 and not headers.is_empty() else otherwise


func altitude(block_x: int, block_z: int) -> int:
	var at: int = cell(block_x, block_z)
	return altitudes[at] if at >= 0 and not altitudes.is_empty() else 0
