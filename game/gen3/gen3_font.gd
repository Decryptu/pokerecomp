class_name Gen3Font
extends RefCounted # `text.c`'s fonts drawn onto an [Image] at once: menus' `AddTextPrinterParameterized` with speed 0.

const SMALL: StringName = &"small"
const NORMAL: StringName = &"normal"
const NARROW: StringName = &"narrow"
const SHORT: StringName = &"short"
const MALE: StringName = &"male" # FireRed's two for people's speech, which [method adopt] brings.
const FEMALE: StringName = &"female"
const VOICES: Array[StringName] = [MALE, FEMALE]
const CACHE_LIMIT: int = 4096
const CELLS: Dictionary = { # Bytes a glyph, its cell, and its bits a pixel.
	&"emerald": {SMALL: [64, 16, 16, 2], NORMAL: [64, 16, 16, 2], NARROW: [64, 16, 16, 2], SHORT: [64, 16, 16, 2]},
	&"firered": {SMALL: [32, 8, 16, 2], NORMAL: [64, 16, 16, 2], NARROW: [64, 16, 16, 2], MALE: [64, 16, 16, 2], FEMALE: [64, 16, 16, 2]},
	&"ruby": {SMALL: [64, 8, 16, 4], NORMAL: [64, 8, 16, 4]},
}
const RUBY_TEXT: int = 15 # `ApplyColors_ShadowedFont`'s two source colours.
const RUBY_SHADOW: int = 14
const EXTRA: int = 0x100 # `CHAR_EXTRA_SYMBOL`'s glyphs follow the font's first page.
const ESCAPE: int = 0x0C # `EXT_CTRL_CODE_ESCAPE`.
const CLEAR: int = 0x11 # `EXT_CTRL_CODE_CLEAR` moves the pen on by its argument, `CLEAR_TO` to it.
const CLEAR_TO: int = 0x13
const ADVANCE: int = 0x1000 # What [method _codes] adds to those arguments.
const REACH: int = 0x2000
const KEYPAD: int = 0x4000 # `CHAR_KEYPAD_ICON`, as a code of its own.
const KEYPAD_ICONS: Array[Vector2i] = [ # `sKeypadIcons`: first tile and width; all are 12 pixels high.
	Vector2i(0, 8), Vector2i(1, 8), Vector2i(2, 16), Vector2i(4, 16), Vector2i(6, 24), Vector2i(9, 24), Vector2i(12, 8), Vector2i(13, 8),
	Vector2i(14, 8), Vector2i(15, 8), Vector2i(32, 8), Vector2i(33, 8), Vector2i(34, 8),
]

var engine: StringName
var keypad: PackedInt32Array # The window's 16 colours: button icons are blitted with them, whatever the text's ink.
var _keypad_tiles: PackedByteArray
var _glyphs: Dictionary = {}
var _widths: Dictionary = {}
var _images: Dictionary = {}


func _init(assets: Gen3Assets, engine_name: StringName) -> void:
	engine = engine_name
	for style: StringName in CELLS[engine]:
		_glyphs[style] = assets.bytes("font_%s" % style)
		_widths[style] = assets.bytes("font_%s_widths" % style)
	_keypad_tiles = assets.bytes("keypad_tiles") if assets.has("keypad_tiles") else PackedByteArray()
	if assets.has("font_small_map"):
		_map_small(assets.bytes("font_small_map"))


func adopt(style: StringName, sheet: Dictionary) -> void: # A font of [method GameData.world_text_box]'s.
	_glyphs[style] = sheet["glyphs"]
	_widths[style] = sheet["widths"]


func adopt_voices(fonts: Array) -> void: # `FONT_MALE` and `FONT_FEMALE`, the second and third of [method GameData.world_text_box]'s; without them speech is in the normal font.
	for index: int in VOICES.size() if engine == &"firered" and fonts.size() > VOICES.size() else 0:
		adopt(VOICES[index], fonts[index + 1])


func _map_small(map: PackedByteArray) -> void: # `sFontType1Map` pairs Ruby's 8x8 tiles into the 8x16 cells the other fonts store.
	var tiles: PackedByteArray = _glyphs[SMALL]
	var tile_widths: PackedByteArray = _widths[SMALL]
	var glyphs := PackedByteArray()
	var widths := PackedByteArray()
	for at: int in map.size():
		glyphs.append_array(tiles.slice(map[at] * GbaTiles.TILE_BYTES, (map[at] + 1) * GbaTiles.TILE_BYTES))
		if at & 1 == 1:
			widths.append(tile_widths[map[at]])
	_glyphs[SMALL] = glyphs
	_widths[SMALL] = widths


func height(style: StringName = NORMAL) -> int:
	return int(CELLS[engine][_style(style)][2])


func width(text: Variant, style: StringName = NORMAL) -> int: # `GetStringWidth`: the longest line's. A printer's `letterSpacing` counts for Japanese alone.
	var widths: PackedByteArray = _widths[_style(style)]
	var out: int = 0
	var line: int = 0
	for code: int in _codes(text):
		if code == Gen3Text.EOS:
			break
		if code == Gen3Text.NEWLINE:
			out = maxi(out, line)
			line = 0
		elif code >= ADVANCE and code < KEYPAD:
			line = _moved(line, code)
		else:
			line += _advance(widths, code)
	return maxi(out, line)


func draw(target: Image, at: Vector2i, text: Variant, ink: PackedInt32Array, style: StringName = NORMAL, options: Dictionary = {}) -> int: # [param ink] is the text and shadow colours. `line` is the line height, `least` `MIN_LETTER_SPACING`'s narrowest advance. Returns the x after the text.
	var face: StringName = _style(style)
	var widths: PackedByteArray = _widths[face]
	var line: int = int(options.get("line", 16))
	var least: int = int(options.get("least", 0))
	var space: int = int(options.get("space", _advance(widths, 0)))
	var pen: Vector2i = at
	for code: int in _codes(text):
		if code == Gen3Text.EOS:
			break
		if code == Gen3Text.NEWLINE:
			pen = Vector2i(at.x, pen.y + line)
			continue
		if code >= ADVANCE and code < KEYPAD:
			pen.x = at.x + _moved(pen.x - at.x, code)
			continue
		var glyph: Image = _glyph(face, code, ink) if code < ADVANCE else _icon(code - KEYPAD)
		var advance: int = _advance(widths, code) if code != 0 else space
		if glyph != null:
			target.blend_rect(glyph, Rect2i(0, 0, mini(advance, glyph.get_width()), glyph.get_height()), pen) # A cell can hold more than the width it prints.
		pen.x += maxi(advance, least)
	return pen.x


func symbol(target: Image, at: Vector2i, number: int, ink: PackedInt32Array, style: StringName = NORMAL) -> int: # `CHAR_EXTRA_SYMBOL`'s glyphs, the second half of each font.
	var glyph: Image = _glyph(_style(style), 0x100 + number, ink)
	if glyph != null:
		target.blend_rect(glyph, Rect2i(Vector2i.ZERO, glyph.get_size()), at)
	var widths: PackedByteArray = _widths[_style(style)]
	return at.x + (widths[0x100 + number] if widths.size() > 0x100 + number else 0)


func on_plate(plate: Image, data: GameData, type: int) -> Image: # A mod's type: the plate of the one it is like, emptied, with its own name.
	if type == data.type_like(type):
		return plate
	var out: Image = plate.duplicate()
	for y: int in out.get_height():
		if plate.get_pixel(0, y).a != 0:
			out.fill_rect(Rect2i(0, y, out.get_width(), 1), plate.get_pixel(0, y))
	var name: String = data.type_name(type).to_upper()
	while width(name, SMALL) > out.get_width() - 4:
		name = name.left(-1)
	draw_centered(out, Rect2i(0, out.get_height() / 2 - (12 if engine == &"ruby" else 8), out.get_width(), 0), name, PackedInt32Array([Gen3FieldVram.rgba(0x7FFF), Gen3FieldVram.rgba(0x318C)]), SMALL)
	return out


func draw_right(target: Image, right: Vector2i, text: Variant, ink: PackedInt32Array, style: StringName = NORMAL) -> void:
	draw(target, Vector2i(right.x - width(text, style), right.y), text, ink, style)


func draw_centered(target: Image, area: Rect2i, text: Variant, ink: PackedInt32Array, style: StringName = NORMAL) -> void:
	draw(target, area.position + Vector2i(centered(area.size.x, text, style), 0), text, ink, style)


func centered(room: int, text: Variant, style: StringName = NORMAL) -> int: # `GetStringCenterAlignXOffset`; Ruby's `Text_InitWindow_Centered` halves the two apart, which moves an odd text one to the right.
	return room / 2 - width(text, style) / 2 if engine == &"ruby" else (room - width(text, style)) / 2


static func _moved(x: int, code: int) -> int:
	return maxi(x, code - REACH) if code >= REACH else x + code - ADVANCE


func _style(style: StringName) -> StringName:
	return style if _glyphs.has(style) and not (_glyphs[style] as PackedByteArray).is_empty() else (NARROW if style == SHORT and _glyphs.has(NARROW) else NORMAL)


static func _advance(widths: PackedByteArray, code: int) -> int:
	if code >= KEYPAD:
		return KEYPAD_ICONS[code - KEYPAD].y
	return widths[code] if code < widths.size() else 0


func _codes(text: Variant) -> PackedInt32Array: # Glyph numbers: `EXTRA_SYMBOL n` is the second sheet's, an escaped character its own glyph, `CLEAR`s move the pen and other control codes draw nothing.
	var bytes: PackedByteArray = text if text is PackedByteArray else Gen3Text.encode(String(text))
	var out := PackedInt32Array()
	var at: int = 0
	while at < bytes.size():
		var code: int = bytes[at]
		at += 1
		if code == Gen3Text.EXTRA_SYMBOL and at < bytes.size():
			out.append(EXTRA + bytes[at])
			at += 1
		elif code == Gen3Text.KEYPAD_ICON and engine != &"ruby" and at < bytes.size():
			out.append(KEYPAD + mini(bytes[at], KEYPAD_ICONS.size() - 1))
			at += 1
		elif code == Gen3Text.EXT_CTRL_CODE and at < bytes.size():
			if bytes[at] == ESCAPE and at + 1 < bytes.size():
				out.append(bytes[at + 1])
			elif bytes[at] in [CLEAR, CLEAR_TO] and at + 1 < bytes.size():
				out.append((ADVANCE if bytes[at] == CLEAR else REACH) + bytes[at + 1])
			at += int(Gen3Text.EXT_CTRL_CODES[bytes[at]][1]) if bytes[at] < Gen3Text.EXT_CTRL_CODES.size() else 1
		else:
			out.append(code)
	return out


func _icon(icon: int) -> Image: # `DrawKeypadIcon`.
	var key: Array = [&"keypad", icon, keypad]
	if keypad.is_empty() or _keypad_tiles.is_empty():
		return null
	if not _images.has(key):
		var sheet: Image = Gen3Canvas.tiles(_keypad_tiles, keypad, 16)
		var place: Vector2i = KEYPAD_ICONS[icon]
		_images[key] = sheet.get_region(Rect2i(place.x % 16 * 8, place.x / 16 * 8, place.y, 12))
	return _images[key]


func _glyph(style: StringName, code: int, ink: PackedInt32Array) -> Image:
	var key: Array = [style, code, ink[0], ink[1]]
	if not _images.has(key):
		if _images.size() > CACHE_LIMIT:
			_images.clear()
		_images[key] = _render(style, code, ink)
	return _images[key]


func _render(style: StringName, code: int, ink: PackedInt32Array) -> Image: # `CopyGlyphToWindow` stops at the letter's own width, past which some sheets hold leftovers.
	var cell: Array = CELLS[engine][style]
	var bytes: PackedByteArray = _glyphs[style]
	var from: int = code * int(cell[0])
	if from + int(cell[0]) > bytes.size():
		return null
	var size := Vector2i(cell[1], cell[2])
	var pixels := PackedInt32Array()
	pixels.resize(size.x * size.y)
	var drawn: int = size.x if engine == &"ruby" else mini(size.x, _advance(_widths[style], code))
	for y: int in size.y:
		for x: int in drawn:
			var value: int = _wide(bytes, from, size.x, x, y) if int(cell[3]) == 2 else _ruby(bytes, from, x, y)
			if value != 0:
				pixels[y * size.x + x] = ink[value - 1]
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, pixels.to_byte_array())


static func _wide(bytes: PackedByteArray, from: int, columns: int, x: int, y: int) -> int: # Two bits a pixel, big-endian by byte pair: 1 is text and 2 shadow.
	var tile: int = from + (columns * 2 if y >= 8 else 0) + (16 if x >= 8 else 0)
	var value: int = (bytes[tile + (y & 7) * 2 + ((x & 7) >> 2 ^ 1)] >> (6 - (x & 3) * 2)) & 3
	return value if value != 3 else 0


static func _ruby(bytes: PackedByteArray, from: int, x: int, y: int) -> int:
	var value: int = (bytes[from + y * 4 + (x >> 1)] >> ((x & 1) * 4)) & 15
	return 1 if value == RUBY_TEXT else (2 if value == RUBY_SHADOW else 0)
