class_name Gen3PokenavMonArt
extends RefCounted # How the PokéNav writes a Pokémon, `NAME♂/Lv5`, and the frame of its lists of them.

const INKS: Dictionary = { # Palette, letters and shadow: in a list, by the graph, and over the ribbons.
	&"ruby": {
		"list": [["list_ink", 1, 8], ["text_palette", 12, 13], ["text_palette", 10, 11]],
		"page": [["palette", 1, 8], ["text_palette", 12, 13], ["text_palette", 10, 11]],
		"ribbon": [["text_palette", 1, 5], ["text_palette", 12, 13], ["text_palette", 10, 11]],
	},
	&"emerald": {
		"list": [["list_ink", 2, 3], ["list_ink", 5, 6], ["list_ink", 7, 8]],
		"page": [["text_palette", 8, 9], ["text_palette", 4, 5], ["text_palette", 6, 7]],
		"ribbon": [["text_palette", 2, 3], ["text_palette", 5, 6], ["text_palette", 7, 8]],
	},
}
const LOOKS: Dictionary = { # Where the gender and the level go, the count's right edge, the list's palette bank, its colour behind the rows and the left box's ink.
	&"ruby": {"gender": 63, "level": 70, "gap": 1, "count": 128, "bank": 3, "paper": ["list_palette", 5], "box": ["list_ink", 1, 8]},
	&"emerald": {"gender": 60, "level": 66, "gap": 0, "count": 126, "bank": 1, "paper": ["list_ink", 1], "box": ["list_palette", 2, 3]},
}
const LV: int = 0x34 # Ruby's "Lv" is a letter,
const LV_2: int = 5 # Emerald's an extra symbol.
const ROW := Vector2i(136, 16)
const BOX := Rect2i(0, 5, 9, 4) # Ruby's box for the numbers, in cells.

var look: Dictionary
var _engine: StringName
var _box: Gen3MenuBox
var _assets: Gen3Assets
var _mons: Gen3PokenavMons
var _pictures: Dictionary = {}
var _colors: Dictionary = {}


func _init(assets: Gen3Assets, box: Gen3MenuBox, mons: Gen3PokenavMons) -> void:
	_box = box
	_engine = box.engine
	look = LOOKS[_engine]
	_assets = assets
	_mons = mons


func color(run: String, index: int) -> int:
	if not _colors.has(run):
		_colors[run] = Gen3Canvas.colors(_assets.bytes(run), true)
	return _colors[run][index]


func ink(row: Array) -> PackedInt32Array:
	return PackedInt32Array([color(row[0], row[1]), color(row[0], row[2])])


func made(key: String, render: Callable) -> Image:
	if not _pictures.has(key):
		_pictures[key] = render.call()
	return _pictures[key]


func row(entry: Dictionary, place: String, count: int = -1) -> Image: # [param place] is one of [constant INKS]; [param count] follows the level.
	return made("row_%d_%d_%s" % [entry["box"], entry["slot"], place], _row.bind(entry["mon"], INKS[_engine][place], count, place != "page"))


func _row(mon: Dictionary, inks: Array, count: int, named: bool) -> Image:
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, ROW)
	var top: int = int(_engine == &"emerald")
	var font: Gen3Font = _box.font
	var plain: PackedInt32Array = ink(inks[0])
	var gender: String = _mons.gender(mon, named and _engine == &"emerald")
	font.draw(canvas.image, Vector2i(0, top), String(mon["nickname"]), plain)
	if gender != "":
		font.draw(canvas.image, Vector2i(look["gender"], top), gender, ink(inks[1 if gender == "♂" else 2]))
	var x: int = font.draw(canvas.image, Vector2i(look["level"], top), "/", plain) + int(look["gap"])
	if _engine == &"ruby":
		x = font.draw(canvas.image, Vector2i(x, top), PackedByteArray([LV]), plain)
	else:
		x = font.symbol(canvas.image, Vector2i(x, top), LV_2, plain)
	font.draw(canvas.image, Vector2i(x, top), str(int(mon["level"])), plain)
	if count >= 0:
		font.draw_right(canvas.image, Vector2i(look["count"], top), str(count), plain)
	return canvas.image


func frame() -> Image: # A list's borders, clear where the rows show.
	return made("frame", _frame)


func _frame() -> Image:
	var map: PackedByteArray = with_box(_assets.bytes("list_map"), "list_box") if _engine == &"ruby" else _assets.bytes("list_map")
	return Gen3Canvas.tilemap(_assets.bytes("list_tiles"), map, Gen3Canvas.colors(_assets.bytes("list_palette")), Vector2i(30, 20), {"stride": 32, "bank": look["bank"]})


func with_box(map: PackedByteArray, name: String, area: Rect2i = BOX) -> PackedByteArray: # `sub_8095C8C`: the numbers' box, or another, over [param map].
	var out: PackedByteArray = map.duplicate()
	var cells: PackedByteArray = _assets.bytes(name)
	for cell: int in area.get_area():
		out.encode_u16(((area.position.y + cell / area.size.x) * 32 + area.position.x + cell % area.size.x) * 2, cells.decode_u16(cell * 2))
	return out
