class_name NdsTexture
extends RefCounted

## The `TEX0` block of an NSBTX or of an NSBMD: textures and palettes, each picked by name or number. The five paletted formats come out as one byte a
## texel plus a 256 colour table for that byte, which is what [NdsModelAtlas] keeps; [method image] makes a plain picture of any format.

const BLOCK_MAGIC: String = "TEX0"
const NONE: int = 0
const A3I5: int = 1
const COLOURS_4: int = 2
const COLOURS_16: int = 3
const COLOURS_256: int = 4
const COMPRESSED: int = 5
const A5I3: int = 6
const DIRECT: int = 7
const BITS: Array[int] = [0, 8, 2, 4, 8, 2, 8, 16]
const COLOURS: Array[int] = [0, 32, 4, 16, 256, 0, 8, 0]
const OPAQUE: int = 0xFF000000

static var _quads := PackedInt32Array() ## Four texels of two bits as four bytes, for each byte.

var textures: NdsModelDict = null
var palettes: NdsModelDict = null
var cards: bool = false ## Drawn by code that takes colour 0 for see-through whatever a texture says.
var _file := PackedByteArray()
var _texels: int = 0
var _blocks: int = 0
var _block_palettes: int = 0
var _colours: int = 0
var _colour_count: int = 0


static func open(file: PackedByteArray) -> NdsTexture: ## Null when the file has no textures.
	var at: int = NdsModelDict.block(file, BLOCK_MAGIC)
	if at < 0:
		return null
	var out := NdsTexture.new()
	out._file = file
	out._texels = at + file.decode_u32(at + 0x14)
	out._blocks = at + file.decode_u32(at + 0x24)
	out._block_palettes = at + file.decode_u32(at + 0x28)
	out._colours = at + file.decode_u32(at + 0x38)
	out._colour_count = file.decode_u16(at + 0x30) << 2
	out.textures = NdsModelDict.read(file, at + 0x3C)
	out.palettes = NdsModelDict.read(file, at + file.decode_u16(at + 0x34))
	return out


func count() -> int:
	return textures.names.size()


func format(texture: int) -> int:
	return _parameters(texture) >> 26 & 7


func size(texture: int) -> Vector2i:
	var word: int = _parameters(texture)
	return Vector2i(8 << (word >> 20 & 7), 8 << (word >> 23 & 7))


func clear_zero(texture: int) -> bool: ## Whether colour 0 is see-through.
	return cards or _parameters(texture) >> 29 & 1 != 0


func indices(texture: int) -> PackedByteArray: ## One byte a texel, empty for the two formats without a palette of their own.
	var area: Vector2i = size(texture)
	var kind: int = format(texture)
	var at: int = _texels + ((_parameters(texture) & 0xFFFF) << 3)
	return _bytes(kind, _file.slice(at, at + area.x * area.y * BITS[kind] / 8))


static func _bytes(kind: int, data: PackedByteArray) -> PackedByteArray:
	match kind:
		A3I5, COLOURS_256, A5I3:
			return data
		COLOURS_16:
			return Nds2d.nibbles(data)
		COLOURS_4:
			return _pairs(data)
	return PackedByteArray()


func has_part_alpha(texture: int) -> bool: ## Whether any texel is neither solid nor empty, which only two formats can say.
	var kind: int = format(texture)
	if kind != A3I5 and kind != A5I3:
		return false
	var shift: int = 5 if kind == A3I5 else 3
	var full: int = 255 >> shift
	for value: int in indices(texture):
		var alpha: int = value >> shift
		if alpha != 0 and alpha != full:
			return true
	return false


func has_holes(texture: int, texels: PackedByteArray) -> bool: ## Whether one of its [method indices] is an empty texel.
	var kind: int = format(texture)
	if kind == A3I5 or kind == A5I3:
		var least: int = 32 if kind == A3I5 else 8
		for value: int in texels:
			if value < least:
				return true
		return false
	return clear_zero(texture) and texels.has(0)


func colours(palette: int, kind: int, clear: bool) -> PackedByteArray: ## 256 RGBA8 colours, one for each byte [method indices] can hold in this format.
	if palette < 0 or palette >= palettes.names.size():
		var none := PackedByteArray()
		none.resize(1024)
		return none
	var at: int = _start(palette, kind)
	return _table(kind, _file.slice(at, at + COLOURS[kind] * 2), clear)


## `NNS_G3dBindMdlPltt`: a palette says itself whether it counts in eights, for four colours, or in sixteens, but the hardware
## goes by the texture. Where the two differ, as on the floor of Goldenrod's bike shop, another palette shows.
func _start(palette: int, kind: int) -> int:
	var at: int = palettes.offsets[palette]
	return _colours + (_file.decode_u16(at) << 3 + (_file.decode_u16(at + 2) & 1) - int(kind == COLOURS_4))


static func _table(kind: int, words: PackedByteArray, clear: bool) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(1024)
	for index: int in mini(words.size() / 2, COLOURS[kind]):
		out.encode_u32(index * 4, Nds2d.rgba(words.decode_u16(index * 2)))
	if kind == A3I5 or kind == A5I3:
		return _with_alpha(out, 5 if kind == A3I5 else 3)
	if clear:
		out.encode_u32(0, 0)
	return out


## `TintPalette_CustomTone`: a palette of sixteen as greys, then times [param tone] in 256ths.
func tint(palette: int, tone: Vector3i) -> void:
	_tint(_start(palette, COLOURS_16), 16, tone)


func tint_all(tone: Vector3i) -> void:
	_tint(_colours, _colour_count, tone)


func _tint(at: int, count_of_them: int, tone: Vector3i) -> void:
	for index: int in count_of_them:
		var colour: int = _file.decode_u16(at + index * 2)
		var grey: int = (76 * (colour & 31) + 151 * (colour >> 5 & 31) + 29 * (colour >> 10 & 31)) >> 8
		var parts: Vector3i = (tone * grey / 256).clampi(0, 31)
		_file.encode_u16(at + index * 2, parts.x | parts.y << 5 | parts.z << 10)


func image(texture: int, palette: int) -> Image:
	var area: Vector2i = size(texture)
	var kind: int = format(texture)
	var pixels: PackedByteArray
	match kind:
		DIRECT:
			pixels = direct(_file, _texels + ((_parameters(texture) & 0xFFFF) << 3), area)
		COMPRESSED:
			pixels = _compressed(texture, palette, area)
		_:
			pixels = _coloured(indices(texture), colours(palette, kind, clear_zero(texture)))
	if pixels.size() != area.x * area.y * 4:
		return null
	return Image.create_from_data(area.x, area.y, false, Image.FORMAT_RGBA8, pixels)


static func picture(kind: int, area: Vector2i, texels: PackedByteArray, words: PackedByteArray, clear: bool) -> Image: ## One with a palette, from its own bytes and not a `TEX0` block's.
	return Image.create_from_data(area.x, area.y, false, Image.FORMAT_RGBA8, _coloured(_bytes(kind, texels), _table(kind, words, clear)))


func paint(texture: String, palette: String, picture: Image, words: PackedByteArray) -> void: ## Puts a picture of indices and its sixteen colours in the place of one that has as many.
	var number: int = textures.find(texture)
	var row: int = palettes.find(palette)
	if number < 0 or row < 0:
		return
	var texels: PackedByteArray = picture.get_data()
	var at: int = _texels + ((_parameters(number) & 0xFFFF) << 3)
	for index: int in texels.size() / 2:
		_file[at + index] = texels[index * 2] | texels[index * 2 + 1] << 4
	at = _start(row, COLOURS_16)
	for index: int in words.size():
		_file[at + index] = words[index]


func by_place() -> PackedInt32Array: ## Its textures in the order of their texels, which is that of an animation's frames.
	var out: Array = range(count())
	out.sort_custom(func(one: int, other: int) -> bool: return _parameters(one) & 0xFFFF < _parameters(other) & 0xFFFF)
	return PackedInt32Array(out)


func texels_at() -> int: ## Where in the file the first texture's texels are,
	return _texels


func colours_at(palette: int) -> int: ## and a palette of sixteen.
	return _start(palette, COLOURS_16)


func _parameters(texture: int) -> int:
	return _file.decode_u32(textures.offsets[texture])


static func _pairs(data: PackedByteArray) -> PackedByteArray:
	if _quads.is_empty():
		var made := PackedInt32Array()
		for value: int in 256:
			made.append(value & 3 | (value >> 2 & 3) << 8 | (value >> 4 & 3) << 16 | (value >> 6) << 24)
		_quads = made
	var out := PackedInt32Array()
	out.resize(data.size())
	var at: int = 0
	for value: int in data:
		out[at] = _quads[value]
		at += 1
	return out.to_byte_array()


static func _with_alpha(base: PackedByteArray, shift: int) -> PackedByteArray:
	var out: PackedByteArray = base.duplicate()
	for value: int in 256:
		var alpha: int = value >> shift
		if shift == 5:
			alpha = alpha * 4 + alpha / 2
		var word: int = base.decode_u32((value & ((1 << shift) - 1)) * 4) & 0xFFFFFF
		out.encode_u32(value * 4, word | roundi(alpha * 255.0 / 31.0) << 24)
	return out


static func _coloured(texels: PackedByteArray, table: PackedByteArray) -> PackedByteArray:
	var words: PackedInt32Array = table.to_int32_array()
	var out := PackedInt32Array()
	out.resize(texels.size())
	var at: int = 0
	for value: int in texels:
		out[at] = words[value]
		at += 1
	return out.to_byte_array()


static func direct(file: PackedByteArray, at: int, area: Vector2i) -> PackedByteArray: ## RGBA8 from a colour a dot, with a bit for the dots that show.
	var out := PackedByteArray()
	out.resize(area.x * area.y * 4)
	for index: int in area.x * area.y:
		var word: int = file.decode_u16(at + index * 2)
		out.encode_u32(index * 4, Nds2d.rgba(word) if word & 0x8000 != 0 else 0)
	return out


## Four by four blocks of two bit texels; each block has its own palette offset and one of four ways to fill its last two colours.
func _compressed(texture: int, palette: int, area: Vector2i) -> PackedByteArray:
	if palette < 0 or palette >= palettes.names.size():
		return PackedByteArray()
	var start: int = (_parameters(texture) & 0xFFFF) << 3
	var block_count: int = area.x * area.y / 16
	if _blocks + start + block_count * 4 > _file.size() \
		or _block_palettes + start / 2 + block_count * 2 > _file.size():
		return PackedByteArray()
	var base: int = _start(palette, COMPRESSED)
	var out := PackedByteArray()
	out.resize(area.x * area.y * 4)
	for number: int in block_count:
		var rows: int = _file.decode_u32(_blocks + start + number * 4)
		var link: int = _file.decode_u16(_block_palettes + start / 2 + number * 2)
		var four: PackedInt32Array = _block_colours(base + (link & 0x3FFF) * 4, link >> 14)
		var left: int = number % (area.x / 4) * 4
		var top: int = number / (area.x / 4) * 4
		for texel: int in 16:
			out.encode_u32(((top + texel / 4) * area.x + left + texel % 4) * 4, four[rows >> texel * 2 & 3])
	return out


func _block_colours(at: int, mode: int) -> PackedInt32Array:
	var first: int = Nds2d.rgba(_colour(at))
	var second: int = Nds2d.rgba(_colour(at + 2))
	match mode:
		0:
			return PackedInt32Array([first, second, Nds2d.rgba(_colour(at + 4)), 0])
		1:
			return PackedInt32Array([first, second, _blend(at, 1, 1, 1), 0])
		2:
			return PackedInt32Array([first, second, Nds2d.rgba(_colour(at + 4)), Nds2d.rgba(_colour(at + 6))])
	return PackedInt32Array([first, second, _blend(at, 5, 3, 3), _blend(at, 3, 5, 3)])


func _colour(at: int) -> int:
	return _file.decode_u16(at) if at + 2 <= _file.size() else 0


func _blend(at: int, first: int, second: int, shift: int) -> int:
	var from: int = _colour(at)
	var to: int = _colour(at + 2)
	var out: int = 0
	for channel: int in [0, 5, 10]:
		out |= ((from >> channel & 31) * first + (to >> channel & 31) * second >> shift) << channel
	return Nds2d.rgba(out)
