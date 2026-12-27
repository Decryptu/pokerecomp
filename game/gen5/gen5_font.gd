class_name Gen5Font
extends Gen4Font

## One of the `font` archive's five, in Nintendo's own format: a cell tells its letter's room on the
## left, its width and how far it moves the pen, then has two bits a pixel for ink, shadow and paper.

enum { NORMAL, SMALL, MEDIUM, NUMBERS, SIGNS }
enum Colours { TALK = 5, SYSTEM = 6, WINDOW = 7 } ## The members with the text's palettes; the last is written in white.
const INFORMATION: int = 0x18
const CELL_HEADER: int = 3
const NO_GLYPH: int = 0xFFFF
enum Mapping { DIRECT, TABLE, PAIRS }

var line: int = 0 ## Rows of a letter.
var _cell := Vector2i.ZERO
var _cell_bytes: int = 0
var _maps: int = 0
var _numbers: Dictionary[int, int] = {}


static func of(data: GameData, number: int = NORMAL) -> Gen4Font:
	var key: String = "%s %d" % [data.directory, number]
	if not _open.has(key):
		_open[key] = parse(data.gen4_files().member(&"font", number))
	return _open[key]


static func parse(file: PackedByteArray) -> Gen4Font:
	var out := Gen5Font.new()
	if file.size() < INFORMATION + 20:
		return out
	var glyphs: int = file.decode_u32(INFORMATION + 8)
	out._file = file
	out.line = file[INFORMATION + 1]
	out._cell = Vector2i(file[glyphs], file[glyphs + 1])
	out._cell_bytes = file.decode_u16(glyphs + 2)
	out._start = glyphs + 8
	out._glyphs = (file.decode_u32(glyphs - 4) - 16) / out._cell_bytes
	out._maps = file.decode_u32(INFORMATION + 16)
	return out


static func colours_of(data: GameData, member: Colours) -> PackedByteArray:
	return Nds2d.palette(data.gen4_files().unpacked(&"font", member))


func glyph_of(character: String) -> int:
	var code: int = character.unicode_at(0)
	if not _numbers.has(code):
		var number: int = _mapped(code)
		if number == NO_GLYPH:
			number = _mapped("?".unicode_at(0))
		_numbers[code] = number if number < _glyphs else 0
	return _numbers[code]


func _mapped(code: int) -> int: ## Goes through the file's maps, each of a run of characters.
	var at: int = _maps
	while at > 0 and at + 12 <= _file.size():
		var first: int = _file.decode_u16(at)
		if code >= first and code <= _file.decode_u16(at + 2):
			var found: int = _in_map(at + 12, _file.decode_u16(at + 4), code, first)
			if found != NO_GLYPH:
				return found
		at = _file.decode_u32(at + 8)
	return NO_GLYPH


func _in_map(at: int, method: int, code: int, first: int) -> int:
	match method:
		Mapping.DIRECT:
			return _file.decode_u16(at) + code - first
		Mapping.TABLE:
			return _file.decode_u16(at + (code - first) * 2)
	for index: int in _file.decode_u16(at):
		if _file.decode_u16(at + 2 + index * 4) == code:
			return _file.decode_u16(at + 4 + index * 4)
	return NO_GLYPH


func width(character: String) -> int:
	var at: int = _start + glyph_of(character) * _cell_bytes + 2
	return _file[at] if at < _file.size() else 0


func _draw(number: int, colours: PackedByteArray) -> Image:
	var at: int = _start + number * _cell_bytes
	var left: int = maxi(_file.decode_s8(at), 0) if at < _file.size() else 0
	var wide: int = maxi(_file[at + 1], 1) if at < _file.size() else 1
	var out := PackedByteArray()
	out.resize((left + wide) * _cell.y)
	for y: int in _cell.y:
		for x: int in mini(wide, _cell.x):
			var bit: int = (y * _cell.x + x) * 2
			var byte: int = at + CELL_HEADER + bit / 8
			if byte < _file.size():
				out[y * (left + wide) + left + x] = colours[_file[byte] >> (6 - bit % 8) & 3]
	return Image.create_from_data(left + wide, _cell.y, false, Image.FORMAT_R8, out)
