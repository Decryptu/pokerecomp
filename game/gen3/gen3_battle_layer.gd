class_name Gen3BattleLayer
extends RefCounted # One text background of the battle: its tiles and map in memory, its scroll, and what stands in it.

var tiles := PackedByteArray()
var map := PackedByteArray()
var size := Vector2i(32, 32) # In tiles; the map is stored as 32x32 screens.
var base: int = 0
var x: int = 0
var y: int = 0
var priority: int = 3
var visible: bool = true # An empty one shows nothing.
var lines := PackedInt32Array() # A horizontal offset for each scanline, or empty.
var columns := PackedInt32Array() # A vertical one.
var mon: Dictionary = {} # What `MoveBattlerSpriteToBG` copied to the map's corner: `sheet`, `tile` and palette `bank`.
var mosaic: bool = false
var version: int = 0
var banks: Array[int] = []
var windows: Array = [] # `[image, position]` rows printed over the map, which scroll with it.


func fill(tile_bytes: PackedByteArray, map_bytes: PackedByteArray, tile_size: Vector2i = Vector2i(32, 32), first_tile: int = 0) -> void:
	tiles = tile_bytes
	map = map_bytes
	size = tile_size
	base = first_tile
	changed()


func clear() -> void:
	fill(PackedByteArray(), PackedByteArray())
	lines = PackedInt32Array()
	columns = PackedInt32Array()


func changed() -> void:
	version += 1
	var found: Dictionary = {}
	for at: int in range(0, map.size() - 1, 2):
		found[map.decode_u16(at) >> 12] = true
	banks.assign(found.keys())


func word_at(cell: Vector2i) -> int: # -1 past the map.
	var screen: int = (cell.y >> 5) * (size.x >> 5) + (cell.x >> 5)
	var at: int = (screen * 1024 + (cell.y & 31) * 32 + (cell.x & 31)) * 2
	return map.decode_u16(at) if at + 1 < map.size() else -1


func draw(colors: Array) -> Image: # [param colors] holds sixteen banks of sixteen words.
	var width: int = size.x * 8
	var out := PackedInt32Array()
	out.resize(width * size.y * 8)
	for cell_y: int in size.y:
		for cell_x: int in size.x:
			var word: int = word_at(Vector2i(cell_x, cell_y))
			if word >= 0:
				Gen3Canvas._tile(out, width, Vector2i(cell_x, cell_y) * 8, tiles, (word & 0x3FF) - base, colors[word >> 12], 0, word)
	return Image.create_from_data(width, size.y * 8, false, Image.FORMAT_RGBA8, out.to_byte_array())
