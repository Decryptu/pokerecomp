class_name Gen5BoxCard
extends RefCounted

## The upper screen of Unova's boxes: all there is to know about the Pokémon under the hand.

const ARCHIVE: StringName = &"box"
const MAP: int = 5
const TILES: int = 6
const COLOURS: int = 7
const EMPTY: int = 192 ## Rows of pixels down to the map's other part, without any box.
const TEXT_ROW: int = 15
const PICTURE := Vector2i(200, 56)
const PICTURE_ROW: int = 3
const TYPES: Array[Vector2i] = [Vector2i(88, 56), Vector2i(122, 56)]
const MARKS_AT := Vector2i(200, 103)
const MARKS_ROW: int = 5
const SHINY := Vector2i(160, 103)
const CURED := Vector2i(168, 103)
const POKERUS := Vector2i(116, 104)
const POKERUS_ROW: int = 6
const SPECIES := Vector2i(8, 48) ## Of the texts.
const NICKNAME := Vector2i(8, 80)
const LEVEL := Vector2i(88, 80)
const GENDER := Vector2i(72, 80)
const NUMBER := Vector2i(8, 32)
const NATURE := Vector2i(16, 112)
const ABILITY := Vector2i(16, 144)
const ITEM := Vector2i(16, 176)
const MOVES := Vector2i(152, 128)
const LABELS: Array[Array] = [[Word.MOVES, Vector2i(152, 112)], [Word.NATURE, Vector2i(8, 96)], [Word.ABILITY, Vector2i(8, 128)], [Word.ITEM, Vector2i(8, 160)]]
const MARKS: int = 6
const MOST_MOVES: int = 4
enum Word { MALE = 95, FEMALE = 96, NATURE = 100, ABILITY, ITEM, NONE = 105, UNKNOWN = 106, LEVEL = 107, NUMBER = 108, MOVES = 109 }
const NORMAL := Vector2i(1, 2)
const BLUE := Vector2i(5, 6)
const RED := Vector2i(3, 4)

var _page: Gen4Page
var _data: GameData
var _state: Gen5State
var _words: PackedStringArray
var _font: Gen4Font
var _window: Gen4Window
var _title: String
var _sprites: Array[Gen4Sprite] = []


func _init(page: Gen4Page, state: Gen5State, words: PackedStringArray, title: String) -> void:
	_page = page
	_data = page.data
	_state = state
	_words = words
	_title = title
	_font = Gen5Font.of(_data)
	var files: Gen4Files = _data.gen4_files()
	var screen: Gen4Surface = page.top
	screen.colours.load(files, ARCHIVE, COLOURS)
	screen.colours.put(Gen5Font.colours_of(_data, Gen5Font.Colours.TALK), TEXT_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
	screen.layer(1).resize(32, 64)
	screen.layer(1).load_tiles(files, ARCHIVE, TILES)
	screen.layer(1).put_map(Nds2d.screen(files.unpacked(ARCHIVE, MAP))["entries"], 32)
	Gen5Common.load_colours(_data, screen.sprite_colours, Gen5Common.Icons.TYPE, 0)
	Gen5Common.load_colours(_data, screen.sprite_colours, Gen5Common.Icons.MARKS, MARKS_ROW)
	Gen5Common.load_colours(_data, screen.sprite_colours, Gen5Common.Icons.POKERUS, POKERUS_ROW)
	_window = screen.window(0, Rect2i(0, 0, 32, 24), TEXT_ROW)
	show({})


func show(mon: Dictionary) -> void: ## An empty one leaves the title alone.
	for sprite: Gen4Sprite in _sprites:
		sprite.free()
	_sprites.clear()
	_window.fill(0)
	_window.colours(NORMAL.x, NORMAL.y, 0)
	_window.write(_font, _title, 8, 8)
	_page.top.layer(1).scroll.y = EMPTY if mon.is_empty() else 0
	if mon.is_empty():
		return
	var picture: Array = Gen5Pics.still(_data, mon)
	_page.top.sprite_colours.put(picture[1], PICTURE_ROW * Gen4Palette.ROW)
	_put(picture[0], 0, PICTURE, PICTURE_ROW)
	for label: Array in LABELS:
		_write(_words[label[0]], label[1])
	_write(Gen5SummaryView.name_of(_data, mon), NICKNAME)
	var item: int = int(mon["item"])
	_write(String(_data.item(item)["name"]) if item != 0 else _words[Word.NONE], ITEM)
	_show_marks(mon)
	if not bool(mon["egg"]):
		_show_known(mon)
		return
	for at: Vector2i in [NATURE, ABILITY, MOVES]:
		_write(_words[Word.UNKNOWN], at)


func _show_known(mon: Dictionary) -> void: ## What an Egg does not tell.
	_write(String(_data.species(int(mon["species"]))["name"]), SPECIES)
	_write(_words[Word.LEVEL] + str(int(mon["level"])), LEVEL)
	var gender: int = Gen4Mon.gender(_data, mon)
	if gender != Gen4Mon.GENDERLESS:
		var female: bool = gender == Gen4Mon.GENDER_FEMALE
		_write(_words[Word.FEMALE if female else Word.MALE], GENDER, RED if female else BLUE)
	var number: int = Gen5SummaryInfo.dex_number(_data, _state, int(mon["species"]))
	if number >= 0:
		_write(_words[Word.NUMBER] + "%03d" % number, NUMBER)
	_write(_data.gen4_names(&"nature_names")[int(mon["nature"])], NATURE)
	_write(_data.gen4_names(&"ability_names")[int(mon["ability"])], ABILITY)
	var moves: Array = mon["moves"]
	for index: int in MOST_MOVES:
		_write(Gen4Records.move_name(_data, int(moves[index]) if index < moves.size() else 0), MOVES + Vector2i(0, index * Gen4Font.HEIGHT))
	var types: Array = Gen4Mon.types(_data, mon)
	for index: int in 1 if types[0] == types[1] else 2:
		_put(Gen5Common.cells(_data, Gen5Common.Icons.TYPE, int(types[index])), 0, TYPES[index], Gen5Common.type_row(_data, int(types[index])))


func _show_marks(mon: Dictionary) -> void:
	var cells: Gen4Cells = Gen5Common.cells(_data, Gen5Common.Icons.MARKS)
	for mark: int in MARKS:
		_put(cells, mark * 2 + (int(mon["markings"]) >> mark & 1), MARKS_AT + Vector2i(mark * Nds2d.TILE, 0), MARKS_ROW)
	if Gen4Mon.is_shiny(mon) and not bool(mon["egg"]):
		_put(cells, Gen5SummaryView.Mark.SHINY, SHINY, MARKS_ROW)
	if int(mon["pokerus"]) & 15 != 0:
		_put(Gen5Common.cells(_data, Gen5Common.Icons.POKERUS), 0, POKERUS, POKERUS_ROW)
	elif Gen4SummaryRules.is_cured(mon):
		_put(cells, Gen5SummaryView.Mark.CURED, CURED, MARKS_ROW)


func _write(text: String, at: Vector2i, inks: Vector2i = NORMAL) -> void:
	_window.colours(inks.x, inks.y, 0)
	_window.write(_font, text, at.x, at.y)


func _put(cells: Gen4Cells, sequence: int, at: Vector2i, row: int) -> void:
	var sprite: Gen4Sprite = _page.top.sprite(cells, sequence, at, 1, 10)
	sprite.row = row
	_sprites.append(sprite)
