class_name Gen4HeartGoldTownMapNotes
extends RefCounted

## The panel of the upper screen that names the place under the map's cursor, tells of it and shows
## a town's streets (`ov101_021EAA0C`): over a wall, for Fly, or in the Pokégear.

const ARCHIVE: StringName = Gen4HeartGoldTownMapBoard.ARCHIVE
enum Member { PICTURE_TILES = 12, PICTURES }
enum Layer { TEXT = 1, CARD, PICTURE }
const KINDS: Dictionary = { ## Tiles and map of the panel, its rows, and how far down it stands; the wall's only names a place.
	&"wall": {"tiles": 68, "map": 69, "rows": Rect2i(0, 8, 32, 6), "name": Rect2i(3, 11, 12, 2), "name_y": 1, "down": 81},
	&"fly": {"tiles": 68, "map": 69, "rows": Rect2i(0, 8, 32, 16), "name": Rect2i(3, 11, 12, 2), "name_y": 0, "down": 0},
	&"gear": {"tiles": 50, "map": 56, "rows": Rect2i(0, 7, 32, 17), "name": Rect2i(3, 12, 12, 2), "name_y": 0, "down": 0},
}
const BANK: int = 273
enum Line { KANTO, JOHTO }
const TEXT_ROW: int = 1
const BOX_AT := Vector2i(23, 11)
const BOX := Vector2i(8, 7)
const PICTURE_AT := Vector2i(24, 11)
const PICTURE: int = 7
const PICTURES_ACROSS: int = 4

var _surface: Gen4Surface
var _data: GameData
var _kind: StringName
var _texts: PackedStringArray
var _card: PackedInt32Array
var _pictures: PackedInt32Array
var _region: Gen4Window
var _name: Gen4Window
var _about: Gen4Window


## [param skin] is the Pokégear's.
func _init(surface: Gen4Surface, data: GameData, kind: StringName, skin: int = 0) -> void:
	_surface = surface
	_data = data
	_kind = kind
	_texts = data.gen4_text(BANK)
	var files: Gen4Files = data.gen4_files()
	var row: Dictionary = KINDS[kind]
	surface.layer(Layer.CARD).load_tiles(files, ARCHIVE, int(row["tiles"]) + skin)
	surface.layer(Layer.PICTURE).load_tiles(files, ARCHIVE, Member.PICTURE_TILES)
	for order: Array in [[Layer.TEXT, 0], [Layer.CARD, 1], [Layer.PICTURE, 2]]:
		surface.set_priority(order[0], order[1])
	_card = Nds2d.screen(files.unpacked(ARCHIVE, int(row["map"]) + skin))["entries"]
	_pictures = Nds2d.screen(files.unpacked(ARCHIVE, Member.PICTURES))["entries"]
	var rows: Rect2i = row["rows"]
	surface.layer(Layer.CARD).copy_map(_card, rows.size.x, rows, rows.position)
	_region = _window(Rect2i(1, 8, 5, 3))
	_name = _window(row["name"])
	_about = _window(Rect2i(1, 14, 28, 4))
	lower(int(row["down"]))


func _window(area: Rect2i) -> Gen4Window:
	var out: Gen4Window = _surface.window(Layer.TEXT, area, TEXT_ROW)
	out.colours(1, 2, 0)
	return out


func lower(dots: int) -> void:
	for number: int in Layer.values():
		_surface.layer(number).position.y = dots


func close() -> void:
	for number: int in Layer.values():
		_surface.drop(number)


static func named(data: GameData, map: int) -> String:
	return String(data.world_map_header(0, map).get("name", ""))


func show_place(place: Dictionary, square: Vector2i) -> void: ## One of [member Gen4HeartGoldTownMapRules.places], or none.
	var region: Gen4HeartGoldTownMapRules.Region = Gen4HeartGoldTownMapRules.region_of(square - Gen4HeartGoldTownMapRules.LOWER)
	var font: Gen4Font = Gen4Font.of(_data)
	_region.fill(0)
	_region.write(font, _texts[Line.JOHTO if region == Gen4HeartGoldTownMapRules.Region.JOHTO else Line.KANTO], 2, 4)
	_name.fill(0)
	_about.fill(0)
	var picture: int = -1
	if not place.is_empty():
		_name.write(font, named(_data, int(place["map"])), 0, int(KINDS[_kind]["name_y"]))
		if _kind != &"wall":
			picture = place["picture"]
			_about.write(font, _texts[int(place["text"])])
	_show_picture(picture)


func _show_picture(number: int) -> void: ## -1 for none.
	_surface.layer(Layer.CARD).copy_map(_card, (KINDS[_kind]["rows"] as Rect2i).size.x, Rect2i(Vector2i(BOX.x if number >= 0 else 0, 0), BOX), BOX_AT)
	if number >= 0:
		var from := Vector2i(number % PICTURES_ACROSS, number / PICTURES_ACROSS) * PICTURE
		_surface.layer(Layer.PICTURE).copy_map(_pictures, 32, Rect2i(from, Vector2i.ONE * PICTURE), PICTURE_AT)
