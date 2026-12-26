class_name Gen4Font
extends RefCounted

## One of the cartridge's fonts (`font_manager.c`): a glyph is up to sixteen pixels square, two
## bits a pixel for ink, shadow and paper.

enum { SYSTEM, MESSAGE, SUBSCREEN, UNOWN }
const BUTTONS: int = -1 ## What the battle's touch buttons are written in: [constant SUBSCREEN], or HeartGold's own.
const BUTTONS_HEARTGOLD: int = 4
const HEIGHT: int = 16 ## Every font's `maxLetterHeight`, which is what a new line moves by.
const INK: int = 1 ## The colour numbers `sFontAttributes` prints in unless told otherwise.
const SHADOW: int = 2
const PAPER: int = 15
const TEXT_COLOURS: Dictionary = {&"heartgold": 7} ## The member with the text's palette; the others have one font fewer.
const TEXT_COLOURS_ELSEWHERE: int = 6
const COLUMN: String = "{CURSOR_X "
const BEFORE_COLUMN: int = 12 ## The cursor's room, which every row has besides.

static var _open: Dictionary = {}

var _file: PackedByteArray
var _glyphs: int = 0
var _start: int = 0
var _widths: int = 0
var _tiles := Vector2i.ONE
var _drawn: Dictionary = {}


static func of(data: GameData, number: int = SYSTEM) -> Gen4Font:
	if number == BUTTONS:
		number = BUTTONS_HEARTGOLD if Gen4Layout.family(data.id) == &"heartgold" else SUBSCREEN
	var key: String = "%s %d" % [data.directory, number]
	if not _open.has(key):
		_open[key] = parse(data.gen4_files().member(&"font", number))
	return _open[key]


static func parse(file: PackedByteArray) -> Gen4Font:
	var out := Gen4Font.new()
	if file.size() < 16:
		return out
	out._file = file
	out._start = file.decode_u32(0)
	out._widths = file.decode_u32(4)
	out._glyphs = file.decode_u32(8)
	out._tiles = Vector2i(file[14], file[15])
	return out


static func text_colours(data: GameData) -> PackedByteArray: ## `Font_LoadTextPalette`'s sixteen.
	return Nds2d.palette(data.gen4_files().unpacked(&"font", TEXT_COLOURS.get(Gen4Layout.family(data.id), TEXT_COLOURS_ELSEWHERE)))


static func battle_colours(data: GameData) -> PackedByteArray: ## The next member's, for text on the battlefield: with those of the marks [method Gen4Window.indicator] makes.
	return Nds2d.palette(data.gen4_files().unpacked(&"font", int(TEXT_COLOURS.get(Gen4Layout.family(data.id), TEXT_COLOURS_ELSEWHERE)) + 1))


func glyph_of(character: String) -> int:
	var code: int = Gen4Text.code(character)
	return code - 1 if code > 0 and code <= _glyphs else Gen4Text.code("?") - 1


func width(character: String) -> int:
	var at: int = _widths + glyph_of(character)
	return _file[at] if at < _file.size() else 0


func text_width(text: String, spacing: int = 0) -> int: ## `Font_CalcStringWidth`, of the widest line.
	var widest: int = 0
	for line: String in text.split("\n"):
		var across: int = 0
		for character: String in Gen4Text.plain(line):
			across += width(character) + spacing
		widest = maxi(widest, across - spacing)
	return widest


func row_width(text: String) -> int: ## `Font_CalcStringWidthWithCursorControl`, of a menu's row whose second column a `CURSOR_X` begins.
	var mark: int = text.rfind(COLUMN)
	if mark < 0:
		return text_width(text)
	return int(text.substr(mark + COLUMN.length()).get_slice("}", 0)) - BEFORE_COLUMN + text_width(text.substr(mark))


func glyph(character: String, ink: int = INK, shadow: int = SHADOW, paper: int = PAPER) -> Array: ## The indexed picture and its mask.
	var number: int = glyph_of(character)
	var key: int = number << 24 | ink << 16 | shadow << 8 | paper
	if not _drawn.has(key):
		var image: Image = _draw(number, PackedByteArray([0, ink, shadow, paper]))
		_drawn[key] = [image, Gen4Window.mask(image)]
	return _drawn[key]


func _draw(number: int, colours: PackedByteArray) -> Image:
	var size: Vector2i = _tiles * Nds2d.TILE
	var out := PackedByteArray()
	out.resize(size.x * size.y)
	var at: int = _start + number * 16 * _tiles.x * _tiles.y
	for tile: int in _tiles.x * _tiles.y:
		var corner := Vector2i(tile % _tiles.x, tile / _tiles.x) * Nds2d.TILE
		for y: int in Nds2d.TILE:
			var bits: int = _file[at + 1] << 8 | _file[at] if at + 1 < _file.size() else 0
			at += 2
			for x: int in Nds2d.TILE:
				out[(corner.y + y) * size.x + corner.x + x] = colours[bits >> (14 - x * 2) & 3]
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, out)
