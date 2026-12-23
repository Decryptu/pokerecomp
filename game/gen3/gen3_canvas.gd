class_name Gen3Canvas
extends RefCounted # Cartridge tiles, tilemaps and OAM as [Image]s, blended in drawing order; colour 0 of every sixteen is clear.

const SIZE := Vector2i(240, 160)
const CLEAR: int = 0
const HFLIP: int = 0x400
const VFLIP: int = 0x800

static var _solids: Dictionary = {}

var image: Image


func _init(color: int = Gen3FieldVram.rgba(0), size: Vector2i = SIZE) -> void:
	image = solid(size, color).duplicate()


static func colors(bytes: PackedByteArray, opaque: bool = false) -> PackedInt32Array: # BGR555 halfwords as RGBA words.
	var out := PackedInt32Array()
	out.resize(bytes.size() >> 1)
	for index: int in out.size():
		out[index] = Gen3FieldVram.rgba(bytes.decode_u16(index * 2)) if opaque or index & 15 != 0 else CLEAR
	return out


static func solid(size: Vector2i, color: int) -> Image: # Shared: duplicate before drawing on it.
	var key := Vector3i(size.x, size.y, color)
	if not _solids.has(key):
		var pixels := PackedInt32Array()
		pixels.resize(size.x * size.y)
		pixels.fill(color)
		if _solids.size() > 256:
			_solids.clear()
		_solids[key] = _image(size, pixels)
	return _solids[key]


static func tiles(bytes: PackedByteArray, palette: PackedInt32Array, columns: int, first: int = 0, count: int = -1, bank: int = 0) -> Image: # 4bpp tiles laid out [param columns] wide.
	var total: int = count if count >= 0 else bytes.size() / GbaTiles.TILE_BYTES - first
	var size := Vector2i(columns * 8, maxi(ceili(float(total) / columns), 1) * 8)
	var pixels := PackedInt32Array()
	pixels.resize(size.x * size.y)
	for tile: int in total:
		_tile(pixels, size.x, Vector2i(tile % columns, tile / columns) * 8, bytes, first + tile, palette, bank * 16, 0)
	return _image(size, pixels)


static func tilemap(bytes: PackedByteArray, map: PackedByteArray, palette: PackedInt32Array, size: Vector2i, options: Dictionary = {}) -> Image: # A text BG's halfwords over [param size] tiles. `base` is the tile its char block starts at, `bank` a palette offset, `stride` the map's width.
	var pixels := PackedInt32Array()
	pixels.resize(size.x * size.y * 64)
	var base: int = int(options.get("base", 0))
	var bank: int = int(options.get("bank", 0))
	var stride: int = int(options.get("stride", size.x))
	var from: Vector2i = options.get("from", Vector2i.ZERO)
	for y: int in size.y:
		for x: int in size.x:
			var at: int = ((from.y + y) * stride + from.x + x) * 2
			if at + 1 < map.size():
				var word: int = map.decode_u16(at)
				_tile(pixels, size.x * 8, Vector2i(x, y) * 8, bytes, (word & 0x3FF) - base, palette, ((word >> 12) - bank) * 16, word)
	return _image(size * 8, pixels)


static func tilemap8(bytes: PackedByteArray, map: PackedByteArray, palette: PackedInt32Array, size: Vector2i, wide: bool = false) -> Image: # An 8bpp BG: byte entries for an affine map, halfwords when [param wide].
	var pixels := PackedInt32Array()
	pixels.resize(size.x * size.y * 64)
	for cell: int in mini(size.x * size.y, map.size() >> (1 if wide else 0)):
		var word: int = map.decode_u16(cell * 2) if wide else map[cell]
		var from: int = (word & 0x3FF) * 64
		if from + 64 > bytes.size():
			continue
		var origin: int = (cell / size.x * 8 * size.x + cell % size.x) * 8
		for y: int in 8:
			for x: int in 8:
				var color: int = bytes[from + (7 - y if word & VFLIP != 0 else y) * 8 + (7 - x if word & HFLIP != 0 else x)]
				if color != 0 and color < palette.size():
					pixels[origin + y * size.x * 8 + x] = palette[color]
	return _image(size * 8, pixels)


static func _tile(pixels: PackedInt32Array, stride: int, at: Vector2i, bytes: PackedByteArray, tile: int, palette: PackedInt32Array, bank: int, flips: int) -> void:
	var from: int = tile * GbaTiles.TILE_BYTES
	if from < 0 or from + GbaTiles.TILE_BYTES > bytes.size() or bank < 0 or bank + 16 > palette.size():
		return
	var flip_x: int = 7 if flips & HFLIP != 0 else 0
	var flip_y: int = 7 if flips & VFLIP != 0 else 0
	for y: int in 8:
		var row: int = bytes.decode_u32(from + (y ^ flip_y) * 4)
		if row == 0:
			continue
		var to: int = (at.y + y) * stride + at.x
		for x: int in 8:
			var color: int = (row >> ((x ^ flip_x) * 4)) & 15
			if color != 0:
				pixels[to + x] = palette[bank + color]


static func _image(size: Vector2i, pixels: PackedInt32Array) -> Image:
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, pixels.to_byte_array())


func draw(source: Image, at: Vector2i, from: Rect2i = Rect2i()) -> void:
	image.blend_rect(source, from if from.has_area() else Rect2i(Vector2i.ZERO, source.get_size()), at)


func draw_wrapped(source: Image, scroll: Vector2i, rows: Rect2i = Rect2i(Vector2i.ZERO, SIZE)) -> void: # A BG layer [param scroll]ed over its own wrap, inside [param rows].
	var size: Vector2i = source.get_size()
	var start := Vector2i(posmod(scroll.x + rows.position.x, size.x), posmod(scroll.y + rows.position.y, size.y))
	var y: int = 0
	while y < rows.size.y:
		var from_y: int = (start.y + y) % size.y
		var height: int = mini(size.y - from_y, rows.size.y - y)
		var x: int = 0
		while x < rows.size.x:
			var from_x: int = (start.x + x) % size.x
			var width: int = mini(size.x - from_x, rows.size.x - x)
			image.blend_rect(source, Rect2i(from_x, from_y, width, height), rows.position + Vector2i(x, y))
			x += width
		y += height


func fill(area: Rect2i, color: int) -> void:
	image.blend_rect(solid(area.size, color), Rect2i(Vector2i.ZERO, area.size), area.position)


func outline(area: Rect2i, color: int) -> void:
	fill(Rect2i(area.position, Vector2i(area.size.x, 1)), color)
	fill(Rect2i(area.position.x, area.end.y - 1, area.size.x, 1), color)
	fill(Rect2i(area.position, Vector2i(1, area.size.y)), color)
	fill(Rect2i(area.end.x - 1, area.position.y, 1, area.size.y), color)


func frame(sheet: Image, area: Rect2i, paper: int) -> void: # `DrawStdFrame`: [param sheet] is nine tiles in a row and [param area] the window's own cells.
	fill(Rect2i(area.position * 8, area.size * 8), paper)
	for y: int in range(-1, area.size.y + 1):
		for x: int in range(-1, area.size.x + 1):
			var column: int = 0 if x < 0 else (2 if x == area.size.x else 1)
			var row: int = 0 if y < 0 else (2 if y == area.size.y else 1)
			if column != 1 or row != 1:
				image.blend_rect(sheet, Rect2i((row * 3 + column) * 8, 0, 8, 8), (area.position + Vector2i(x, y)) * 8)


func fade(coefficient: int, color: int = 0) -> void: # `BeginNormalPaletteFade`'s sixteenths toward a BGR555 [param color].
	if coefficient <= 0:
		return
	var tint: int = Gen3FieldVram.rgba(color) & 0xFFFFFF
	fill(Rect2i(Vector2i.ZERO, image.get_size()), tint | (mini(coefficient * 16, 255) << 24))


static func scaled(source: Image, size: Vector2i) -> Image: # An affine sprite's nearest-pixel scale.
	var out: Image = source.duplicate()
	out.resize(maxi(size.x, 1), maxi(size.y, 1), Image.INTERPOLATE_NEAREST)
	return out


static func flipped(source: Image) -> Image:
	var out: Image = source.duplicate()
	out.flip_x()
	return out


static func rotated(source: Image, angle: float) -> Image: # An affine sprite turned [param angle] radians to the left; hosts keep the picture.
	var size: Vector2i = source.get_size()
	var out: Image = Image.create_empty(size.x, size.y, false, source.get_format())
	var middle := Vector2(size) / 2.0
	var basis := Transform2D(angle, Vector2.ZERO)
	for y: int in size.y:
		for x: int in size.x:
			var from := Vector2i((basis * (Vector2(x, y) - middle) + middle).floor())
			if Rect2i(Vector2i.ZERO, size).has_point(from):
				out.set_pixel(x, y, source.get_pixelv(from))
	return out
