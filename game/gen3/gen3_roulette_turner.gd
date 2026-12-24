class_name Gen3RouletteTurner
extends RefCounted # The wheel and its icons as the affine hardware turns them. A quarter turn reads the same pixels, so each is sampled for ninety angles only.

const CENTER := Vector2i(116, 84) # On the wheel's own picture.
const SIDE: int = 256
const REACH: int = 77
const HUB: int = 64
const HUB_COLORS: int = 256 # Where the hub's palette follows the background's.
const ICON := Vector2i(16, 32)
const ICON_REACH: int = 18
const ICON_ART := Rect2i(-8, -16, 16, 16) # From the icon's middle: its lower half is empty.

var _wheel: Gen3RouletteWheel
var _source := PackedInt32Array()
var _spans := PackedInt32Array()
var _turned: Dictionary = {}
var _icon_tiles: PackedByteArray
var _icons: Dictionary = {}


func _init(assets: Gen3Assets, wheel: Gen3RouletteWheel) -> void:
	_wheel = wheel
	_icon_tiles = assets.bytes("wheel_icons")
	_lay_wheel(assets.bytes("wheel_tiles"), assets.bytes("wheel_map"))
	_lay_hub(assets.bytes("center"))
	for y: int in range(-REACH, REACH + 1):
		_spans.append(mini(ceili(sqrt(REACH * REACH - y * y)), REACH))


func _lay_wheel(tiles: PackedByteArray, map: PackedByteArray) -> void:
	_source.resize(SIDE * SIDE)
	for cell: int in mini(map.size(), 1024):
		var from: int = map[cell] * 64
		var to: int = (cell >> 5) * 8 * SIDE + (cell & 31) * 8
		if from + 64 <= tiles.size():
			for pixel: int in 64:
				_source[to + (pixel >> 3) * SIDE + (pixel & 7)] = tiles[from + pixel]


func _lay_hub(tiles: PackedByteArray) -> void: # It turns with the wheel about the same point.
	var corner: Vector2i = CENTER - Vector2i.ONE * HUB / 2
	for y: int in HUB:
		for x: int in HUB:
			var color: int = pixel_of(tiles, HUB / 8, 0, Vector2i(x, y))
			if color != 0:
				_source[(corner.y + y) * SIDE + corner.x + x] = HUB_COLORS + color


static func pixel_of(tiles: PackedByteArray, columns: int, first: int, at: Vector2i) -> int: # A 4bpp sprite's colour.
	var byte: int = (first + (at.y >> 3) * columns + (at.x >> 3)) * 32 + (at.y & 7) * 4 + ((at.x & 7) >> 1)
	return tiles[byte] >> ((at.x & 1) * 4) & 15 if byte < tiles.size() else 0


func matrix(degrees: int) -> Vector2i: # `Task_SpinWheel`'s cosine and sine, in 256ths.
	return Vector2i(_wheel.cosine(degrees) / 16, _wheel.sine(degrees) / 16)


func wheel(base: PackedInt32Array, shown: PackedInt32Array) -> Image: # [param base] and [param shown] are the palettes at rest and now, BGR555.
	var degrees: int = _wheel.angle % 90
	if not _turned.has(degrees):
		_turned[degrees] = _sample(matrix(degrees), base)
	var row: Array = _turned[degrees]
	var out: Image = row[0].duplicate()
	for color: int in row[1]:
		if shown[color] != base[color]:
			var paint: Color = PokePalette.from_packed(shown[color])
			for run: Rect2i in row[1][color]:
				out.fill_rect(run, paint)
	return _quarters(out, _wheel.angle / 90)


static func _quarters(image: Image, turns: int) -> Image: # On a copy the caller may keep.
	match turns:
		1: image.rotate_90(CLOCKWISE)
		2: image.rotate_180()
		3: image.rotate_90(COUNTERCLOCKWISE)
	return image


func _sample(turn: Vector2i, base: PackedInt32Array) -> Array: # The picture, and the runs of each colour that can flash.
	var side: int = REACH * 2 + 1
	var pixels := PackedInt32Array()
	pixels.resize(side * side)
	var colors := PackedInt32Array()
	for color: int in base:
		colors.append(Gen3FieldVram.rgba(color))
	var runs: Dictionary = {}
	for color: int in Gen3RouletteView.FLASHING:
		runs[color] = []
	for y: int in side:
		var half: int = _spans[y]
		var u: int = (CENTER.x << 8) - turn.x * half + turn.y * (y - REACH)
		var v: int = (CENTER.y << 8) + turn.y * half + turn.x * (y - REACH)
		var to: int = y * side + REACH - half
		var last: int = -1
		var began: int = to
		for index: int in range(to, to + half * 2 + 1):
			var color: int = _source[(v & ~255) + (u >> 8)]
			if color != last:
				if runs.has(last):
					runs[last].append(Rect2i(began % side, y, index - began, 1))
				last = color
				began = index
			pixels[index] = colors[color]
			u += turn.x
			v -= turn.y
		if runs.has(last):
			runs[last].append(Rect2i(began % side, y, to + half * 2 + 1 - began, 1))
	return [Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, pixels.to_byte_array()), runs]


func icon(first: int, degrees: int, palette: PackedInt32Array, look: Variant) -> Image: # The icon whose tiles start at [param first]; [param look] names the palette.
	var key: Array = [first, degrees % 90, look]
	if not _icons.has(key):
		_icons[key] = _sample_icon(first, matrix(degrees % 90), palette)
	return _icons[key] if degrees < 90 else _quarters(_icons[key].duplicate(), degrees / 90)


func _sample_icon(first: int, turn: Vector2i, palette: PackedInt32Array) -> Image:
	var side: int = ICON_REACH * 2 + 1
	var pixels := PackedInt32Array()
	pixels.resize(side * side)
	for y: int in range(-ICON_REACH, ICON_REACH + 1):
		for x: int in _across(turn, y):
			var from := Vector2i(turn.x * x + turn.y * y >> 8, turn.x * y - turn.y * x >> 8)
			if ICON_ART.has_point(from):
				pixels[(y + ICON_REACH) * side + x + ICON_REACH] = palette[pixel_of(_icon_tiles, 2, first, from + ICON / 2)]
	return Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, pixels.to_byte_array())


func _across(turn: Vector2i, y: int) -> Array: # The columns of row [param y] that can reach the art, for a turn under ninety degrees.
	var low: float = -ICON_REACH
	var high: float = ICON_REACH
	if turn.x > 0:
		low = maxf(low, float(ICON_ART.position.x * 256 - turn.y * y) / turn.x - 1)
		high = minf(high, float(ICON_ART.end.x * 256 - turn.y * y) / turn.x + 1)
	if turn.y > 0:
		low = maxf(low, float(turn.x * y - ICON_ART.end.y * 256) / turn.y - 1)
		high = minf(high, float(turn.x * y - ICON_ART.position.y * 256) / turn.y + 1)
	return range(floori(low), ceili(high) + 1).filter(func(x: int) -> bool: return absi(x) <= ICON_REACH)
