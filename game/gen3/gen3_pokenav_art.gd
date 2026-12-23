class_name Gen3PokenavArt
extends RefCounted # The PokéNav's backgrounds, headers and option labels, each rendered once.

const LOOKS: Dictionary = { # Palette banks and first tiles of each background, `ink` by the message palette, and `dots` the second pair of the dots' colours.
	&"ruby": {"header": 1, "message": 15, "message_base": 0x280, "outline": 4, "outline_base": 1, "ink": [1, 8], "text": 136, "dots": 3, "spinner": Vector2i(202, -2), "spin": 12, "light": Vector2i(-4, 88)},
	&"emerald": {"header": 0, "message": 1, "message_base": 0, "outline": 2, "outline_base": 0, "ink": [8, 7], "text": 137, "dots": 7, "spinner": Vector2i(204, -4), "spin": 8, "light": Vector2i(0, 88)},
}
const OPTIONS: Dictionary = { # Each label's sheet, first tile, palette run and bank.
	&"ruby": {
		"map": ["options", 0x00, "options_palette", 0], "condition": ["options", 0x20, "options_palette", 0], "trainers": ["options", 0x40, "options_palette", 0],
		"ribbons": ["options", 0x60, "options_palette", 1], "off": ["options", 0x80, "options_palette", 1],
		"party": ["options_condition", 0x00, "options_condition_palette", 0], "search": ["options_condition", 0x20, "options_condition_palette", 0],
		"cancel": ["options_condition", 0x40, "options_condition_palette", 0],
		"cool": ["options_search", 0x00, "options_search_palette", 0], "beauty": ["options_search", 0x20, "options_search_palette", 0],
		"cute": ["options_search", 0x40, "options_search_palette", 0], "smart": ["options_search", 0x60, "options_search_palette", 1],
		"tough": ["options_search", 0x80, "options_search_palette", 1], "back": ["options_search", 0xA0, "options_search_palette", 1],
	},
	&"emerald": {
		"map": ["options", 0x000, "options_palette", 0], "condition": ["options", 0x020, "options_palette", 1], "trainers": ["options", 0x040, "options_palette", 4],
		"ribbons": ["options", 0x060, "options_palette", 2], "off": ["options", 0x080, "options_palette", 3], "party": ["options", 0x0A0, "options_palette", 1],
		"search": ["options", 0x0C0, "options_palette", 1], "cool": ["options", 0x0E0, "options_palette", 4], "beauty": ["options", 0x100, "options_palette", 1],
		"cute": ["options", 0x120, "options_palette", 2], "smart": ["options", 0x140, "options_palette", 0], "tough": ["options", 0x160, "options_palette", 0],
		"cancel": ["options", 0x180, "options_palette", 3], "back": ["options", 0x180, "options_palette", 3],
	},
}
const TITLE_BANKS: Dictionary = {&"ruby": {}, &"emerald": {"main": 3, "condition": 1, "map": 0, "search": 1, "trainers": 4, "party": 1, "cool": 4, "beauty": 1, "cute": 2, "ribbons": 2}}
const TITLE_SHEETS: Dictionary = { # Ruby's titles that share a sheet: which, and their first tile.
	"party": ["title_search", 0x10], "beauty": ["title_search", 0x20], "cute": ["title_search", 0x30], "smart": ["title_kinds", 0], "tough": ["title_kinds", 0x10], "cool": ["title_kinds", 0x20],
}
const TITLES_COLORED: Array[String] = ["trainers", "cool", "smart", "tough"] # Ruby's second palette.
const HELP: Dictionary = { # Ruby's button list, as pieces of `help_map`: where to and what from, in cells.
	"none": [[0, Rect2i(0, 0, 17, 2)]],
	"full": [[0, Rect2i(0, 0, 17, 2)], [0, Rect2i(20, 4, 10, 2)], [7, Rect2i(0, 6, 7, 2)]],
	"zoomed": [[0, Rect2i(0, 0, 17, 2)], [0, Rect2i(10, 4, 10, 2)], [7, Rect2i(0, 6, 7, 2)]],
	"contacts": [[0, Rect2i(0, 0, 17, 2)], [0, Rect2i(0, 2, 10, 2)], [8, Rect2i(0, 6, 7, 2)]],
	"contact": [[0, Rect2i(0, 0, 17, 2)], [8, Rect2i(0, 6, 7, 2)]],
	"mons": [[0, Rect2i(0, 0, 17, 2)], [0, Rect2i(17, 0, 10, 2)], [10, Rect2i(0, 6, 7, 2)]],
	"mon": [[0, Rect2i(0, 0, 17, 2)], [0, Rect2i(10, 2, 10, 2)], [10, Rect2i(0, 6, 7, 2)]],
	"winners": [[0, Rect2i(0, 0, 17, 2)], [0, Rect2i(20, 2, 10, 2)], [10, Rect2i(0, 6, 7, 2)]],
	"ribbons": [[0, Rect2i(0, 0, 17, 2)], [0, Rect2i(0, 2, 10, 2)], [8, Rect2i(0, 6, 7, 2)]],
	"ribbon": [[0, Rect2i(0, 0, 17, 2)], [8, Rect2i(0, 6, 7, 2)]],
	"marking": [[0, Rect2i(0, 0, 17, 2)], [0, Rect2i(0, 4, 10, 2)], [10, Rect2i(0, 6, 7, 2)]],
}
const MARKS: Dictionary = { # Sheet, first tile and size in tiles.
	&"ruby": {"cursor": ["list_tiles", 0, Vector2i(1, 2)], "up": ["arrow_tiles", 0, Vector2i(2, 1)], "down": ["arrow_tiles", 2, Vector2i(2, 1)]},
	&"emerald": {"cursor": ["list_tiles", 0, Vector2i(1, 2)], "up": ["list_tiles", 4, Vector2i(2, 1)], "down": ["list_tiles", 2, Vector2i(2, 1)]},
}
const HELP_ROW: int = 22
const HELP_BAR := Rect2i(8, 176, 128, 16) # Emerald's window: its paper, and a lighter line on top.
const LABEL := Vector2i(128, 16)
const MESSAGE := Rect2i(24, 136, 192, 16)
const LIT: int = 0x7FFF

var look: Dictionary
var _engine: StringName
var _assets: Gen3Assets
var _font: Gen3Font
var _marks_palette: PackedByteArray
var _pictures: Dictionary = {}


func _init(data: GameData, box: Gen3MenuBox) -> void:
	_engine = box.engine
	look = LOOKS[_engine]
	_assets = data.gen3_assets(&"pokenav")
	_marks_palette = _assets.bytes("list_palette")
	_font = box.font


func header(help: String) -> Image: # The bar over everything, 192 rows tall, and the button list in the last two.
	return _made("header_%s" % help, _header.bind(help))


func message(name: String) -> Image:
	return _made("message_%s" % name, _message.bind(name))


func outline() -> Image:
	return _made("outline", _tilemap.bind("outline", 20))


func dots(step: int, steps: int) -> Image: # The moving backdrop, [param step] of [param steps] from the main menu's colours to the condition's.
	return _made("dots_%d" % step, _dots.bind(step, steps))


func title(name: String, sub: bool = false, zoomed: bool = false) -> Array[Image]: # Its two sprites.
	var out: Array[Image] = []
	for half: int in 2:
		out.append(_made("title_%s_%d_%d" % [name, half, int(zoomed)], _title.bind(name, sub, half * (2 if zoomed else 1))))
	return out


func draw_title(canvas: Gen3Canvas, name: String, sub: bool, way: float, top: int) -> void: # [param way] from out of the picture, 0, to its place, 1.
	var width: int = 32 if sub else 64
	var left: int = floori((way - 1.0) * (112 if sub else 128))
	if _engine == &"emerald" and left + width / 2 < -16:
		return
	var pieces: Array[Image] = title(name, sub)
	for half: int in 2:
		canvas.draw(pieces[half], Vector2i(left + half * width, top))


func list_mark(name: String) -> Image: # The list's `cursor` and its `up` and `down` arrows.
	return _made("mark_%s" % name, _list_mark.bind(name))


func color_marks(palette: PackedByteArray) -> void: # Ruby's search has them in colours of its own.
	_marks_palette = palette


func _list_mark(name: String) -> Image:
	var row: Array = MARKS[_engine][name]
	var size: Vector2i = row[2]
	return Gen3Canvas.tiles(_assets.bytes(row[0]), Gen3Canvas.colors(_marks_palette), size.x, row[1], 2)


func spinner(ticks: int) -> Image:
	var turn: int = ticks / int(look["spin"]) % 8
	return _made("spinner_%d" % turn, _sprite.bind("spinner", Vector2i(4, 4), turn * 16))


func light() -> Image:
	return _made("light", _sprite.bind("light", Vector2i(4, 2), 0))


func label(name: String, glow: int = 0) -> Image: # [param glow] sixteenths toward white.
	return _made("label_%s_%d" % [name, glow], _label.bind(name, glow))


func ghost(name: String, front: int, back: int) -> Array[Image]: # `BLDALPHA`'s two weights in sixteenths, as a shade over what is behind and the label over that.
	var alpha: float = clampf(front / 16.0, 0.0, 1.0)
	var shade: float = 1.0 - minf(back / 16.0 / maxf(1.0 - alpha, 0.001), 1.0)
	var out: Array[Image] = []
	for part: int in 2:
		out.append(_made("ghost_%s_%d_%d_%d" % [name, front, back, part], _ghost.bind(name, shade if part == 0 else alpha, part == 0)))
	return out


func _made(key: String, render: Callable) -> Image:
	if not _pictures.has(key):
		_pictures[key] = render.call()
	return _pictures[key]


func _tilemap(name: String, rows: int) -> Image:
	var bank: int = look[name]
	var map: PackedByteArray = _assets.bytes(name + "_map")
	return Gen3Canvas.tilemap(
		_assets.bytes(name + "_tiles"), map, Gen3Canvas.colors(_assets.bytes(name + "_palette")), Vector2i(30, rows),
		{"stride": 32, "bank": bank, "base": look.get(name + "_base", 0)}
	)


func _header(help: String) -> Image:
	if _engine == &"emerald":
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
		canvas.image = _tilemap("header", 24)
		var palette: PackedInt32Array = Gen3Canvas.colors(_assets.bytes("header_palette"), true)
		canvas.fill(HELP_BAR, palette[4])
		canvas.fill(Rect2i(HELP_BAR.position, Vector2i(HELP_BAR.size.x, 1)), palette[5])
		if help != "":
			_font.keypad = palette
			_font.draw(canvas.image, HELP_BAR.position + Vector2i(0, 1), _assets.bytes("text_help_%s" % help), PackedInt32Array([palette[1], palette[2]]))
		return canvas.image
	var map: PackedByteArray = _assets.bytes("header_map").duplicate()
	var pieces: PackedByteArray = _assets.bytes("help_map")
	for piece: Array in HELP.get(help, []):
		var from: Rect2i = piece[1]
		for cell: int in from.get_area():
			var at := Vector2i(cell % from.size.x, cell / from.size.x)
			var to: int = ((HELP_ROW + at.y) * 32 + int(piece[0]) + at.x) * 2
			var source: int = ((from.position.y + at.y) * 32 + from.position.x + at.x) * 2
			map.encode_u16(to, pieces.decode_u16(source))
	return Gen3Canvas.tilemap(_assets.bytes("header_tiles"), map, Gen3Canvas.colors(_assets.bytes("header_palette")), Vector2i(30, 24), {"stride": 32, "bank": look["header"]})


func _message(name: String) -> Image:
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
	canvas.image = _tilemap("message", 20)
	var palette: PackedInt32Array = Gen3Canvas.colors(_assets.bytes("message_palette"), true)
	var ink := PackedInt32Array([palette[look["ink"][0]], palette[look["ink"][1]]])
	if _engine == &"emerald":
		canvas.fill(MESSAGE, palette[6])
	var text: PackedByteArray = _assets.bytes("text_%s" % name)
	_font.draw(canvas.image, Vector2i(MESSAGE.position.x + (MESSAGE.size.x - _font.width(text)) / 2, look["text"]), text, ink)
	return canvas.image


func _dots(step: int, steps: int) -> Image:
	var palette: PackedByteArray = _assets.bytes("dots_palette").duplicate()
	for color: int in [1, 2]:
		var from: int = palette.decode_u16(color * 2)
		var to: int = palette.decode_u16((int(look["dots"]) + color - 1) * 2)
		var mixed: int = 0
		for shift: int in [0, 5, 10]:
			var start: int = (from >> shift) & 31
			mixed |= (start + (((to >> shift) & 31) - start) * step / steps) << shift
		palette.encode_u16(color * 2, mixed)
	var first: int = _assets.bytes("dots_map").decode_u16(0) & 0x3FF
	var tile: Image = Gen3Canvas.tiles(_assets.bytes("dots_tiles"), Gen3Canvas.colors(palette), 1, first, 1)
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(Gen3Canvas.SIZE.x + 8, Gen3Canvas.SIZE.y))
	canvas.draw_wrapped(tile, Vector2i.ZERO, Rect2i(Vector2i.ZERO, canvas.image.get_size()))
	return canvas.image


func _title(name: String, sub: bool, piece: int) -> Image:
	var bank: int = int((TITLE_BANKS[_engine] as Dictionary).get(name, 0))
	var palette: PackedInt32Array = Gen3Canvas.colors(_assets.bytes("title_colors" if _engine == &"ruby" and name in TITLES_COLORED else "title_palette"))
	var size := Vector2i(4, 2) if sub else Vector2i(8, 4)
	if _engine == &"ruby" and not sub and name != "map" and piece == 1:
		size.x = 4
	var sheet: Array = TITLE_SHEETS.get(name, []) if _engine == &"ruby" else []
	var tiles: PackedByteArray = _assets.bytes("title_" + name if sheet.is_empty() else sheet[0])
	return Gen3Canvas.tiles(tiles, palette, size.x, (0 if sheet.is_empty() else int(sheet[1])) + piece * (8 if sub else 32), size.x * size.y, bank)


func _sprite(name: String, size: Vector2i, first: int) -> Image:
	return Gen3Canvas.tiles(_assets.bytes(name + "_tiles"), Gen3Canvas.colors(_assets.bytes(name + "_palette")), size.x, first, size.x * size.y)


func _label(name: String, glow: int, palette := PackedInt32Array()) -> Image: # Four 32x16 sprites in a row.
	var row: Array = OPTIONS[_engine][name]
	var colors: PackedInt32Array = palette
	if colors.is_empty():
		colors = Gen3Canvas.colors(_assets.bytes(row[2]))
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, LABEL)
	for part: int in 4:
		canvas.image.blit_rect(Gen3Canvas.tiles(_assets.bytes(row[0]), colors, 4, int(row[1]) + part * 8, 8, row[3]), Rect2i(0, 0, 32, 16), Vector2i(part * 32, 0))
	if glow > 0:
		var white: Image = Gen3Canvas.solid(LABEL, (Gen3FieldVram.rgba(LIT) & 0xFFFFFF) | (glow * 16 << 24))
		canvas.image.blend_rect_mask(white, canvas.image.duplicate(), Rect2i(Vector2i.ZERO, LABEL), Vector2i.ZERO)
	return canvas.image


func _ghost(name: String, alpha: float, black: bool) -> Image:
	var colors: PackedInt32Array = Gen3Canvas.colors(_assets.bytes(OPTIONS[_engine][name][2]))
	for index: int in colors.size():
		if colors[index] != Gen3Canvas.CLEAR:
			colors[index] = (0 if black else colors[index] & 0xFFFFFF) | (roundi(alpha * 255.0) << 24)
	return _label(name, 0, colors)
