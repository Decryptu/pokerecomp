class_name Gen4Heights
extends RefCounted
## The height plates of one land block (`BDHC`, overlay005/bdhc.c): the ground under a point, given the height
## it is reached from. Lengths are the cartridge's 20.12 numbers, 16 units a tile, from the block's centre.
## Platinum and HeartGold cut the ground in rectangles, Diamond and Pearl in triangles under a grid of cells.

const NONE: int = -0x80000000 ## No plate there.
const TILE: int = 0x10000
const CANDIDATES: int = 10 ## `BDHC_NEW_OBJECT_HEIGHT_CANDIDATES_ARRAY_SIZE`
const TRIANGLES_MARK: int = 0x20 ## Diamond's header size, where the later format counts its points.

var _points := PackedInt32Array() ## x, z of each corner.
var _corners := PackedInt32Array() ## Corner numbers, [member _sides] a plate.
var _planes := PackedInt32Array() ## Normal x, y, z and the constant of each plate.
var _strips := PackedInt32Array() ## Lower edge, plates and first plate of each strip.
var _lists := PackedInt32Array()
var _cells := PackedInt32Array() ## Strips and first strip of each cell.
var _grid := PackedInt32Array() ## Left, top, cell width, cell height, columns, rows.
var _sides: int = 2


static func parse(bytes: PackedByteArray) -> Gen4Heights:
	var out := Gen4Heights.new()
	if bytes.size() < 16:
		return out
	if bytes.decode_u32(4) == TRIANGLES_MARK and bytes.decode_u16(8) == 12:
		out._read_triangles(bytes)
	else:
		out._read_rectangles(bytes)
	return out


func _read_rectangles(bytes: PackedByteArray) -> void:
	var at: int = 16
	_points = _words(bytes, at, bytes.decode_u16(4) * 2)
	at += _points.size() * 4
	var normals: PackedInt32Array = _words(bytes, at, bytes.decode_u16(6) * 3)
	at += normals.size() * 4
	var constants: PackedInt32Array = _words(bytes, at, bytes.decode_u16(8))
	at += constants.size() * 4
	for plate: int in bytes.decode_u16(10):
		_corners.append(bytes.decode_u16(at))
		_corners.append(bytes.decode_u16(at + 2))
		_add_plane(normals, bytes.decode_u16(at + 4), constants[bytes.decode_u16(at + 6)])
		at += 8
	_cells = PackedInt32Array([bytes.decode_u16(12), 0])
	for strip: int in _cells[0]:
		_strips.append_array(PackedInt32Array([bytes.decode_s32(at), bytes.decode_u16(at + 4), bytes.decode_u16(at + 6)]))
		at += 8
	for index: int in bytes.decode_u16(14):
		_lists.append(bytes.decode_u16(at + index * 2))


func _read_triangles(bytes: PackedByteArray) -> void:
	_sides = 3
	_grid = PackedInt32Array([bytes.decode_s32(0x2C), bytes.decode_s32(0x30), bytes.decode_s32(0x3C), bytes.decode_s32(0x40),
			bytes.decode_u16(0x28), bytes.decode_u16(0x2A)])
	var at: int = 0x44
	for point: int in bytes.decode_u16(10):
		_points.append(bytes.decode_s32(at))
		_points.append(bytes.decode_s32(at + 8))
		at += 12
	var normals: PackedInt32Array = _words(bytes, at, bytes.decode_u16(14) * 3)
	at += normals.size() * 4
	for plate: int in bytes.decode_u16(18):
		for corner: int in 3:
			_corners.append(bytes.decode_u16(at + corner * 2))
		_add_plane(normals, bytes.decode_u16(at + 6), bytes.decode_s32(at + 8))
		at += 12
	for cell: int in bytes.decode_u16(24):
		_cells.append(bytes.decode_u16(at))
		_cells.append(bytes.decode_u16(at + 2))
		at += 4
	for strip: int in bytes.decode_u32(0x20) / 10:
		_strips.append_array(PackedInt32Array([bytes.decode_s32(at + 2), bytes.decode_u16(at), bytes.decode_u16(at + 6)]))
		at += 10
	for index: int in bytes.decode_u32(0x24) / 2:
		_lists.append(bytes.decode_u16(at + index * 2))


static func _words(bytes: PackedByteArray, at: int, count: int) -> PackedInt32Array:
	return bytes.slice(at, at + count * 4).to_int32_array()


func _add_plane(normals: PackedInt32Array, normal: int, constant: int) -> void:
	_planes.append(normals[normal * 3])
	_planes.append(normals[normal * 3 + 1])
	_planes.append(normals[normal * 3 + 2])
	_planes.append(constant)


## CalculateObjectHeight: of the plates under the point, the one nearest to [param from]; NONE without any.
func height(x: int, z: int, from: int) -> int:
	var strip: int = _strip_at(x, z)
	if strip < 0:
		return NONE
	var out: int = NONE
	var nearest: int = 0
	var found: int = 0
	var first: int = _strips[strip * 3 + 2]
	for index: int in range(first, first + _strips[strip * 3 + 1]):
		var plate: int = _lists[index]
		if not _covers(plate, x, z):
			continue
		var there: int = _plane_height(plate, x, z)
		if found == 0 or absi(from - there) < nearest:
			nearest = absi(from - there)
			out = there
		found += 1
		if found == CANDIDATES:
			break
	return out


## The ground under the centre of each of the block's squares: `[a height by square, NONE for a hole, and the squares
## with more than one, lowest first]`. Heights closer than [param apart] are one.
func squares(side: int, apart: int) -> Array:
	var ground := PackedInt32Array()
	ground.resize(side * side)
	ground.fill(NONE)
	var layers: Dictionary[int, PackedInt32Array] = {}
	for plate: int in _planes.size() / 4:
		var flat: bool = _planes[plate * 4] == 0 and _planes[plate * 4 + 2] == 0
		var there: int = _plane_height(plate, 0, 0)
		var area: Rect2i = _squares_under(plate, side)
		for row: int in range(area.position.y, area.end.y):
			for column: int in range(area.position.x, area.end.x):
				var at: int = row * side + column
				if flat and ground[at] == there:
					continue
				var x: int = (column * 2 + 1 - side) * TILE / 2
				var z: int = (row * 2 + 1 - side) * TILE / 2
				if _sides == 3 and not _covers(plate, x, z):
					continue
				if not flat:
					there = _plane_height(plate, x, z)
				if ground[at] == NONE:
					ground[at] = there
				elif absi(ground[at] - there) >= apart:
					_layer(layers, at, ground[at], there, apart)
	return [ground, layers]


static func _layer(layers: Dictionary[int, PackedInt32Array], at: int, first: int, there: int, apart: int) -> void:
	var held: PackedInt32Array = layers.get(at, PackedInt32Array([first]))
	for height_there: int in held:
		if absi(height_there - there) < apart:
			return
	held.append(there)
	held.sort()
	layers[at] = held


func _squares_under(plate: int, side: int) -> Rect2i: ## Those whose centre lies between a plate's corners.
	var low := Vector2i(0x7FFFFFFF, 0x7FFFFFFF)
	var high: Vector2i = -low
	for corner: int in _sides:
		var point: int = _corners[plate * _sides + corner] * 2
		var at := Vector2i(_points[point], _points[point + 1])
		low = low.min(at)
		high = high.max(at)
	var first: Vector2i = ((low + Vector2i.ONE * (side - 1) * (TILE / 2)) / float(TILE)).ceil()
	var last: Vector2i = ((high + Vector2i.ONE * (side - 1) * (TILE / 2)) / float(TILE)).floor()
	return Rect2i(first, last - first + Vector2i.ONE).intersection(Rect2i(0, 0, side, side))


func _strip_at(x: int, z: int) -> int:
	if _cells.is_empty():
		return -1
	var cell: int = 0
	if not _grid.is_empty():
		var column: int = clampi((x - _grid[0]) / _grid[2], 0, _grid[4] - 1)
		cell = column + clampi((z - _grid[1]) / _grid[3], 0, _grid[5] - 1) * _grid[4]
	var count: int = _cells[cell * 2]
	var first: int = _cells[cell * 2 + 1]
	if count < 2:
		return first if count == 1 else -1
	return first + _search(first, count, z)


## BDHC_FindStripIndexByScanline.
func _search(first: int, count: int, z: int) -> int:
	var low: int = 0
	var high: int = count - 1
	var middle: int = high / 2
	while true:
		if _strips[(first + middle) * 3] > z:
			if high - 1 <= low:
				return middle
			high = middle
		else:
			if low + 1 >= high:
				return mini(middle + 1, count - 1)
			low = middle
		middle = (low + high) / 2
	return 0


func _covers(plate: int, x: int, z: int) -> bool:
	var a: int = _corners[plate * _sides] * 2
	var b: int = _corners[plate * _sides + 1] * 2
	if _sides == 2:
		return x >= mini(_points[a], _points[b]) and x <= maxi(_points[a], _points[b]) \
				and z >= mini(_points[a + 1], _points[b + 1]) and z <= maxi(_points[a + 1], _points[b + 1])
	var c: int = _corners[plate * _sides + 2] * 2
	var ab: int = _side(a, b, x, z)
	var bc: int = _side(b, c, x, z)
	var ca: int = _side(c, a, x, z)
	return (ab >= 0 and bc >= 0 and ca >= 0) or (ab <= 0 and bc <= 0 and ca <= 0)


func _side(a: int, b: int, x: int, z: int) -> int:
	return (_points[b] - _points[a]) * (z - _points[a + 1]) - (_points[b + 1] - _points[a + 1]) * (x - _points[a])


func _plane_height(plate: int, x: int, z: int) -> int:
	var at: int = plate * 4
	var sum: int = ((_planes[at] * x + 0x800) >> 12) + ((_planes[at + 2] * z + 0x800) >> 12) + _planes[at + 3]
	return -sum if _planes[at + 1] == 0x1000 else roundi(-sum * 4096.0 / _planes[at + 1])
