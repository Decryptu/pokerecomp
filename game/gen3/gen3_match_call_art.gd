class_name Gen3MatchCallArt
extends RefCounted # Trainer's Eyes' and MATCH CALL's frame, text rows, Poké Balls and call window, each rendered once.

const LOOKS: Dictionary = { # Text corners, the page's `lines` and each ink's palette, text and shadow; `paper` is what lies under the rows.
	&"ruby": {
		"bank": 3, "base": 0, "paper": ["palette", 5], "row": Vector2i(97, 0), "name": 75, "style": Gen3Font.NORMAL, "ink": ["list_palette", 1, 8], "lines": 97,
		"field": ["field_palette", 1, 5], "bar": ["name_palette", 1, 15, 14], "bar_area": Rect2i(97, 0, 135, 16),
		"left": ["list_palette", 1, 8], "place": Rect2i(0, 40, 88, 16), "status": [80, 72, 80, 88, 104, 120],
	},
	&"emerald": {
		"bank": 2, "base": 0x80, "paper": ["list_palette", 1], "row": Vector2i(112, 1), "name": 69, "style": Gen3Font.NARROW, "ink": ["list_palette", 2, 3], "lines": 106,
		"field": ["list_palette", 4, 5], "bar": ["list_palette", 4, 2, 5], "bar_area": Rect2i(104, 0, 128, 16),
		"left": ["palette", 2, 3], "place": Rect2i(0, 41, 88, 16), "status": [86, 73, 86, 89, 105, 121],
	},
}
const RUBY_PIECES: Array = [["map_place", 4, 4], ["map_status", 8, 10]] # First row and rows of twelve cells laid over `map`.
const RUBY_BALL: Array[int] = [0, 2]
const EMERALD_BALL: Array[int] = [0, 1]
const PIECE_CELLS: int = 12
const ROW := Vector2i(136, 16)
const CALL := Rect2i(1, 12, 28, 4) # `sCallMsgBoxWindowTemplate`, in cells.
const OPTION := Vector2i(16, 73)
const FIELDS: Array[String] = ["strategy", "", "pokemon", "", "introduction", "", ""] # A page's lines: a heading, or the next line of its text.

var look: Dictionary
var _engine: StringName
var _box: Gen3MenuBox
var _assets: Gen3Assets
var _pictures: Dictionary = {}
var _colors: Dictionary = {}


func _init(data: GameData, box: Gen3MenuBox) -> void:
	_box = box
	_engine = box.engine
	look = LOOKS[_engine]
	_assets = data.gen3_assets(&"match_call")


func color(row: Array, index: int = 1) -> int: # [param row] is a palette's name and colours in it.
	if not _colors.has(row[0]):
		_colors[row[0]] = Gen3Canvas.colors(_assets.bytes(row[0]), true)
	return _colors[row[0]][row[index]]


func ink(row: Array, from: int = 1) -> PackedInt32Array:
	return PackedInt32Array([color(row, from), color(row, from + 1)])


func _made(key: String, render: Callable) -> Image:
	if not _pictures.has(key):
		_pictures[key] = render.call()
	return _pictures[key]


func frame() -> Image: # The borders and the left column, clear where the rows show.
	return _made("frame", _frame)


func _frame() -> Image:
	var map: PackedByteArray = _assets.bytes("map").duplicate()
	for piece: Array in RUBY_PIECES if _engine == &"ruby" else []:
		var cells: PackedByteArray = _assets.bytes(piece[0])
		for row: int in int(piece[2]):
			for column: int in PIECE_CELLS:
				map.encode_u16(((int(piece[1]) + row) * 32 + column) * 2, cells.decode_u16((row * PIECE_CELLS + column) * 2))
	return Gen3Canvas.tilemap(_assets.bytes("tiles"), map, Gen3Canvas.colors(_assets.bytes("palette")), Vector2i(30, 20), {"stride": 32, "bank": look["bank"], "base": look["base"]})


func row(contact: Dictionary) -> Image: # A title and a name, as the list has them.
	return _made("row_%s_%s" % [contact["title"], contact["name"]], _row.bind(contact, ink(look["ink"]), 0))


func bar(contact: Dictionary) -> Image: # The same at the top of their page.
	return _made("bar_%s_%s" % [contact["title"], contact["name"]], _row.bind(contact, ink(look["bar"], 2), color(look["bar"])))


func _row(contact: Dictionary, colors: PackedInt32Array, paper: int) -> Image:
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, ROW)
	var area: Rect2i = look["bar_area"]
	var left: int = (look["row"] as Vector2i).x - area.position.x if paper != 0 else 0
	if paper != 0:
		canvas.fill(Rect2i(Vector2i.ZERO, area.size), paper)
	var at := Vector2i(left, (look["row"] as Vector2i).y)
	var end: int = _box.font.draw(canvas.image, at, contact["title"], colors, look["style"])
	_box.font.draw(canvas.image, Vector2i(maxi(end, left + int(look["name"])), at.y), contact["name"], colors, look["style"])
	return canvas.image


func line(index: int, lines: Array) -> Image: # Row [param index] of the page: its heading, or the text under it.
	if FIELDS[index] != "":
		return _made("field_%d" % index, _line.bind(_assets.bytes("text_%s" % FIELDS[index]), ink(look["field"])))
	var text: PackedByteArray = lines[FIELDS.slice(0, index).count("")]
	return _made("line_%s" % text.hex_encode(), _line.bind(text, ink(look["ink"])))


func _line(text: PackedByteArray, colors: PackedInt32Array) -> Image:
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, ROW)
	_box.font.draw(canvas.image, Vector2i(0, (look["row"] as Vector2i).y), text, colors, look["style"])
	return canvas.image


func place(name: PackedByteArray) -> Image:
	return _made("place_%s" % name.hex_encode(), func() -> Image:
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, (look["place"] as Rect2i).size)
		_box.font.draw_centered(canvas.image, Rect2i(Vector2i.ZERO, canvas.image.get_size()), name, ink(look["left"]), look["style"])
		return canvas.image)


func status(registered: int, battles: int) -> Image: # The two counts, over the whole picture.
	return _made("status_%d_%d" % [registered, battles], func() -> Image:
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
		var spots: Array = look["status"]
		var values: Array = [_assets.bytes("text_registered"), str(registered), _assets.bytes("text_battles"), str(battles)]
		for index: int in values.size():
			var y: int = spots[[1, 3, 4, 5][index]]
			if _engine == &"emerald" and index % 2 == 0:
				_box.font.draw(canvas.image, Vector2i(2, y), values[index], ink(look["left"]), look["style"])
			else:
				_box.font.draw_right(canvas.image, Vector2i(spots[0], y), values[index], ink(look["left"]), look["style"])
		return canvas.image)


func options(names: Array[String]) -> Image:
	return _made("options_%d" % names.size(), func() -> Image:
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
		for index: int in names.size():
			_box.font.draw(canvas.image, OPTION + Vector2i(0, index * 16), _assets.bytes("text_%s" % names[index]), ink(look["left"]), look["style"])
		return canvas.image)


func option_cursor() -> Image:
	return _made("option_cursor", func() -> Image: return Gen3Canvas.tiles(_assets.bytes("option_cursor_tiles"), Gen3Canvas.colors(_assets.bytes("option_cursor_palette")), 1))


func ball(glow: int) -> Image: # Beside whoever wants a battle; on Emerald [param glow] sixteenths toward its second palette.
	return _made("ball_%d" % glow, _ball.bind(glow))


func _ball(glow: int) -> Image:
	var bytes: PackedByteArray = _assets.bytes("ball_palette")
	var colors: PackedInt32Array = Gen3Canvas.colors(bytes)
	if _engine == &"emerald":
		var second: PackedInt32Array = Gen3Canvas.colors(bytes.slice(0x20), true)
		for index: int in range(1, 16):
			colors[index] = _mixed(colors[index], second[index], glow)
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(8, 16))
	for half: int in 2:
		var tile: int = (RUBY_BALL if _engine == &"ruby" else EMERALD_BALL)[half]
		canvas.image.blit_rect(Gen3Canvas.tiles(_assets.bytes("ball_tiles"), colors, 1, tile, 1), Rect2i(0, 0, 8, 8), Vector2i(0, half * 8))
	return canvas.image


static func _mixed(from: int, to: int, sixteenths: int) -> int:
	var out: int = 0xFF000000
	for shift: int in [0, 8, 16]:
		var start: int = (from >> shift) & 0xFF
		out |= ((start + (((to >> shift) & 0xFF) - start) * sixteenths / 16) & 0xFF) << shift
	return out


func call_window() -> Image:
	return _made("call_window", func() -> Image:
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
		draw_call_frame(canvas, _assets, CALL, color(["call_palette", 1]))
		return canvas.image)


static func draw_call_frame(canvas: Gen3Canvas, assets: Gen3Assets, area: Rect2i, paper: int) -> void: # `DrawMatchCallTextBoxBorder`, whose eight tiles leave the middle out.
	var tiles: PackedByteArray = assets.bytes("call_frame_tiles")
	var sheet: PackedByteArray = tiles.slice(0, 4 * 32) + tiles.slice(3 * 32)
	canvas.frame(Gen3Canvas.tiles(sheet, Gen3Canvas.colors(assets.bytes("call_frame_palette")), 9), area, paper)
