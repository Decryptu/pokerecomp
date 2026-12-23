class_name Gen3TileSheet
extends RefCounted # One loaded run of OBJ tiles: 4bpp bytes, or a picture already unpacked to colour indices.

const CACHE_LIMIT: int = 1024
static var _count: int = 0

var id: int
var tiles := PackedByteArray()
var pixels := PackedByteArray() # Colour indices, [member stride] wide and as many frames down as it holds.
var stride: int = 0
var _cells: Dictionary = {}


static func of_tiles(bytes: PackedByteArray) -> Gen3TileSheet:
	var out := Gen3TileSheet.new()
	out.tiles = bytes
	return out


static func of_pixels(indices: PackedByteArray, width: int) -> Gen3TileSheet:
	var out := Gen3TileSheet.new()
	out.pixels = indices
	out.stride = width
	return out


func _init() -> void:
	_count += 1
	id = _count


func cell(tile: int, size: Vector2i) -> PackedByteArray: # The OBJ [param size] pixels large whose first tile is [param tile], one-dimensional mapping.
	var key := Vector3i(tile, size.x, size.y)
	if not _cells.has(key):
		if _cells.size() >= CACHE_LIMIT:
			_cells.clear()
		_cells[key] = _unpack(tile, size) if stride == 0 else _crop(tile, size)
	return _cells[key]


func write(tile: int, bytes: PackedByteArray) -> void: # A copy into OBJ VRAM.
	for at: int in bytes.size():
		if tile * GbaTiles.TILE_BYTES + at < tiles.size():
			tiles[tile * GbaTiles.TILE_BYTES + at] = bytes[at]
	changed()


func changed() -> void:
	_cells.clear()
	_count += 1
	id = _count


func _unpack(tile: int, size: Vector2i) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(size.x * size.y)
	var columns: int = size.x >> 3
	for cell_index: int in columns * (size.y >> 3):
		var from: int = (tile + cell_index) * GbaTiles.TILE_BYTES
		if from < 0 or from + GbaTiles.TILE_BYTES > tiles.size():
			continue
		var to: int = (cell_index / columns * size.x + cell_index % columns) * 8
		for y: int in 8:
			var row: int = tiles.decode_u32(from + y * 4)
			if row != 0:
				for x: int in 8:
					out[to + y * size.x + x] = row >> (x * 4) & 15
	return out


func _crop(tile: int, size: Vector2i) -> PackedByteArray:
	var out := PackedByteArray()
	var first: int = tile / ((stride >> 3) * (size.y >> 3)) * size.y
	for y: int in size.y:
		var from: int = (first + y) * stride
		out.append_array(pixels.slice(from, from + size.x) if from + size.x <= pixels.size() else PackedByteArray())
	out.resize(size.x * size.y)
	return out
