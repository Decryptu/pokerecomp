class_name Gen5Takes
extends RefCounted

## Where a shoot of Pokéstar Studios stands, on the upper screen: a strip of film for its turns, and the clapper before each (`btlv_clact.c`).

const MEMBERS := Vector4i(0x22B, 0x22C, 0x22D, 0x22A) ## Characters, cells, motion and colours, in the sequels' `batt_obj`.
const PIECES: int = 22
const PIECE: int = 8
const TOP: int = 16
const FEWEST: int = 10
const FIRST_PIECE := Vector2i(3, 4) ## Before any turn is over, and after.
const TO_COME: int = 0
const GONE: int = 1
const NOW: int = 2
const LAST_PIECE: int = 5
const NOTHING: int = 17
const CLAPPER: Array[int] = [21, 20] ## Its words in front.
const MIDDLE := Vector2i(128, 96)
const FIRST_SCENE: int = 0xC9
const WORDS := Vector2i(8, 2) ## In tiles,
const WORDS_AT: int = 52 ## from this one on.
const INKS := Vector3i(7, 8, 15)

var _page: Gen4Page
var _strip: Array[Gen4Sprite] = []
var _clapper: Array[Gen4Sprite] = []


func _init(page: Gen4Page) -> void:
	_page = page
	var files: Gen4Files = page.data.gen4_files()
	var colours := Gen4Palette.new()
	colours.put(Nds2d.palette(files.unpacked(&"batt_obj", MEMBERS.w)))
	var cells: Gen4Cells = _cells()
	for index: int in PIECES:
		_strip.append(page.top.sprite(cells, 0, Vector2i(index * PIECE, TOP), 0, CLAPPER.size()))
	for index: int in CLAPPER.size():
		_clapper.append(page.top.sprite(cells, CLAPPER[index], MIDDLE, 0, index))
		_clapper[index].visible = false
	for sprite: Gen4Sprite in _strip + _clapper:
		sprite.palette = colours
	count(FEWEST, 0)


func _cells() -> Gen4Cells:
	return Gen4Cells.open(_page.data.gen4_files(), &"batt_obj", MEMBERS.x, MEMBERS.y, MEMBERS.z)


func count(turns: int, turn: int) -> void:
	for index: int in PIECES:
		var piece: int = NOTHING
		if index == 0:
			piece = FIRST_PIECE.x if turn == 0 else FIRST_PIECE.y
		elif index <= turns:
			piece = GONE if index <= turn else NOW if index == turn + 1 else TO_COME
		elif index == turns + 1:
			piece = LAST_PIECE
		_strip[index].play(piece)


func clap(turn: int) -> void:
	var words := Gen4Window.new(WORDS)
	words.colours(INKS.x, INKS.y, INKS.z)
	words.fill(INKS.z)
	var font: Gen4Font = Gen5Font.of(_page.data)
	var text: String = _page.data.gen4_names(&"battle_shoot")[FIRST_SCENE + turn]
	words.write(font, text, WORDS.x * Nds2d.TILE / 2 - font.text_width(text) / 2)
	var tiles: PackedByteArray = Nds2d.image_to_tiles(words.pixels)
	var cells: Gen4Cells = _cells()
	var from: int = WORDS_AT * Nds2d.TILE_PIXELS
	cells.pixels = cells.pixels.slice(0, from) + tiles + cells.pixels.slice(from + tiles.size())
	words.free()
	for index: int in CLAPPER.size():
		_clapper[index].show_cells(cells, CLAPPER[index])
		_clapper[index].visible = true


func busy() -> bool:
	return _clapper[0].visible


func tick() -> void: ## A sixtieth of a second.
	for sprite: Gen4Sprite in _strip + _clapper:
		sprite.advance(1.0)
	if _clapper[1].finished():
		for sprite: Gen4Sprite in _clapper:
			sprite.visible = false
