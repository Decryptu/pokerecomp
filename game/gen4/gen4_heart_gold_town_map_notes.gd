class_name Gen4HeartGoldTownMapNotes
extends RefCounted

## The panel of the upper screen that names the place under the map's cursor, tells of it, shows a town's
## streets and what was noted down (`ov101_021EAA0C`): over a wall, for Fly, or in the Pokégear.

const ARCHIVE: StringName = Gen4HeartGoldTownMapBoard.ARCHIVE
enum Member { SPRITE_COLOURS = 0, SIGN_CHARACTERS = 4, SIGN_CELLS, SIGN_ANIMATIONS, PICTURE_TILES = 12, PICTURES }
enum Layer { TEXT = 1, CARD, PICTURE }
enum Look { SIGNS, WAITING } ## Sequences.
const KINDS: Dictionary = { ## Tiles and map of the panel, its rows, how far down it stands, the row its sprites' colours go to and where it says that somebody waits; the wall's only names a place.
	&"wall": {"tiles": 68, "map": 69, "rows": Rect2i(0, 8, 32, 6), "name": Rect2i(3, 11, 12, 2), "name_y": 1, "down": 81},
	&"fly": {"tiles": 68, "map": 69, "rows": Rect2i(0, 8, 32, 16), "name": Rect2i(3, 11, 12, 2), "name_y": 0, "down": 0, "row": 0, "waiting": 96},
	&"gear": {"tiles": 50, "map": 56, "rows": Rect2i(0, 7, 32, 17), "name": Rect2i(3, 12, 12, 2), "name_y": 0, "down": 0, "row": Gen4HeartGoldPokegearCard.SPRITE_ROW, "waiting": 104},
}
const BANK: int = 273
enum Line { KANTO, JOHTO }
const TEXT_ROW: int = 1
const BOX_AT := Vector2i(23, 11)
const BOX := Vector2i(8, 7)
const PICTURE_AT := Vector2i(24, 11)
const PICTURE: int = 7
const PICTURES_ACROSS: int = 4
const WORDS: Array[Rect2i] = [Rect2i(5, 18, 11, 5), Rect2i(18, 18, 11, 5)] ## Two over one another in each.
const WORD_AT := Vector2i(4, 2)
const SIGN_AT := Vector2i(32, 155)
const APART := Vector2i(104, 21)
const WAITING_X: int = 16

var _surface: Gen4Surface
var _data: GameData
var _state: Gen4State
var _memos: Gen4HeartGoldMemos
var _book: Gen4HeartGoldPhoneBook
var _kind: StringName
var _texts: PackedStringArray
var _card: PackedInt32Array
var _pictures: PackedInt32Array
var _region: Gen4Window
var _name: Gen4Window
var _about: Gen4Window
var _words: Array[Gen4Window] = []
var _signs: Array[Gen4Sprite] = []
var _waiting: Gen4Sprite ## Somebody there wants a battle, or holds something for the player.


## [param skin] is the Pokégear's.
func _init(surface: Gen4Surface, data: GameData, state: Gen4State, kind: StringName, skin: int = 0) -> void:
	_surface = surface
	_data = data
	_state = state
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
	if kind != &"wall":
		_open_memos(files, int(row["row"]))
	lower(int(row["down"]))


func _open_memos(files: Gen4Files, row: int) -> void:
	_memos = Gen4HeartGoldMemos.new(_state)
	_book = Gen4HeartGoldPhoneBook.new(_data)
	_surface.sprite_colours.load(files, ARCHIVE, Member.SPRITE_COLOURS, row, Gen4Palette.ROW - row)
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.SIGN_CHARACTERS, Member.SIGN_CELLS, Member.SIGN_ANIMATIONS).one_row()
	for index: int in Gen4HeartGoldMemos.SLOTS:
		_signs.append(_surface.sprite(cells, Look.SIGNS, Vector2i.ZERO))
	_waiting = _surface.sprite(cells, Look.WAITING, Vector2i.ZERO)
	for sprite: Gen4Sprite in _signs + ([_waiting] as Array[Gen4Sprite]):
		sprite.row = row
		sprite.visible = false
	for area: Rect2i in WORDS:
		_words.append(_window(area))
		_words[-1].colours(3, 4, 0)


func _window(area: Rect2i) -> Gen4Window:
	var out: Gen4Window = _surface.window(Layer.TEXT, area, TEXT_ROW)
	out.colours(1, 2, 0)
	return out


func lower(dots: int) -> void:
	for number: int in Layer.values():
		_surface.layer(number).position.y = dots
	for index: int in _signs.size():
		_signs[index].position = SIGN_AT + Vector2i(index % 2, index / 2) * APART + Vector2i(0, dots)
	if _waiting != null:
		_waiting.position = Vector2i(WAITING_X, int(KINDS[_kind]["waiting"]) + dots)


func close() -> void:
	if _waiting != null:
		for sprite: Gen4Sprite in _signs + ([_waiting] as Array[Gen4Sprite]):
			sprite.queue_free()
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
	if _memos != null:
		_show_memos(int(place.get("map", -1)))


func _show_memos(map: int) -> void: ## -1 for no place.
	_waiting.visible = map >= 0 and _book.awaits(_state, map)
	for window: Gen4Window in _words:
		window.fill(0)
	for index: int in _signs.size():
		var number: int = _memos.read(map, Gen4HeartGoldMemos.Kind.SIGN, index)
		_signs[index].visible = number != Gen4HeartGoldMemos.NONE
		_signs[index].set_frame(maxi(number, 0))
		var word: int = _memos.read(map, Gen4HeartGoldMemos.Kind.WORD, index)
		if word != Gen4HeartGoldMemos.NONE:
			_words[index % 2].write(Gen4Font.of(_data), Gen4Words.word(_data, word), WORD_AT.x, WORD_AT.y + index / 2 * APART.y)


func _show_picture(number: int) -> void: ## -1 for none.
	_surface.layer(Layer.CARD).copy_map(_card, (KINDS[_kind]["rows"] as Rect2i).size.x, Rect2i(Vector2i(BOX.x if number >= 0 else 0, 0), BOX), BOX_AT)
	if number >= 0:
		var from := Vector2i(number % PICTURES_ACROSS, number / PICTURES_ACROSS) * PICTURE
		_surface.layer(Layer.PICTURE).copy_map(_pictures, 32, Rect2i(from, Vector2i.ONE * PICTURE), PICTURE_AT)
