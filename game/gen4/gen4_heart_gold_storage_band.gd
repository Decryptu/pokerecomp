class_name Gen4HeartGoldStorageBand
extends RefCounted

## The band of six boxes in small, or of four wallpapers, on Johto's touch screen: a page at a time
## between two arrows, over it the name of the one looked at. It slides in from above, or opens over
## the party when one of it is stored.

const BOXES: int = 6
const PAPERS: int = 4
const FIRST := Vector2i(43, 59) ## The middle of the first box, and of the first wallpaper.
const APART := Vector2i(34, 46)
const NAME_X: Array[int] = [80, 96, 112, 144, 160, 176] ## By the box's column.
const ARROWS: Array[int] = [12, 244]
const HIGH: int = 27 ## Where the small pictures stand; the wallpapers' a tile lower.
const LOWER: int = 84
const NAME_UP: int = -19 ## From there.
const POINTER_UP: int = -7
enum Motion { FRAME = 0, LEFT = 1, LEFT_PRESSED, RIGHT, RIGHT_PRESSED, NAME, POINTER, SHORT_NAME }
const HAND: Array[int] = [66, 67, 68]
const BOX: int = 70
const PAPER: int = 74
const PAPER_CELLS: Array[int] = [76, 77]
const THUMB: int = 32
const COLOURS: Array[int] = [71, 75]
const ROW: int = 6
const FONT_ROW: int = 1 ## Of the hand's colours.
const BOX_GROUND: int = 8 ## The numbers a wallpaper's own colour takes the place of.
const PAPER_GROUND: int = 30
const GROUND: int = 16
const LOCKED: int = 40
const DOTS := Vector2i(10, 11)
const BODY: Array[int] = [14, 15, 5, 2, 13, 12, 6, 11, 10, 9] ## By `MON_COLOR_*`, in the second row of the wallpapers' colours.
const BODY_FIRST: int = 32
const NAME_SIZE := Vector2i(20, 2)
const NAME_MIDDLE: int = 56
const COUNT_MIDDLE: int = 132
const COUNT_WORD: int = 24
const PAPER_WORDS: int = 35
const LOCKED_WORD: int = 59

var storage: Gen4Storage
var data: GameData
var surface: Gen4Surface
var at: int = 0 ## The box or the wallpaper looked at.
var papers: bool = false
var offered: bool = false ## Whether the one looked at was chosen, to be opened.
var box: int = 0 ## Whose wallpaper is being chosen.
var _y: int = 0
var _sprites: Array[Gen4Sprite] = [] ## The two arrows, the frame, the name's band, its words and the pointer.
var _thumbs: Array[Gen4Sprite] = []
var _hand: Gen4Cells
var _small: Dictionary = {}


func _init(boxes: Gen4Storage, screen: Gen4Surface) -> void:
	storage = boxes
	data = boxes.data
	surface = screen
	var files: Gen4Files = data.gen4_files()
	_hand = Gen4Cells.open(files, &"box", HAND[0], HAND[1], HAND[2])
	surface.sprite_colours.load(files, &"box", COLOURS[0], ROW, 1)
	surface.sprite_colours.load(files, &"box", COLOURS[1], ROW + 1, 2)


func is_open() -> bool:
	return not _sprites.is_empty()


func a_page() -> int:
	return PAPERS if papers else BOXES


func column() -> int:
	return at % a_page()


func open(first: int, of_papers: bool, y: int) -> void:
	close()
	at = first
	offered = false
	papers = of_papers
	_y = y
	for motion: Motion in [Motion.LEFT, Motion.RIGHT, Motion.FRAME, Motion.SHORT_NAME if papers else Motion.NAME]:
		_sprites.append(surface.sprite(_hand, motion, Vector2i.ZERO, 0, 40))
	_sprites.append(surface.sprite(_hand, Motion.POINTER, Vector2i.ZERO, 0, 38))
	_sprites.append(surface.sprite(_hand, Motion.POINTER, Vector2i.ZERO, 0, 36))
	for index: int in a_page():
		_thumbs.append(surface.sprite(_thumb(index), 0, Vector2i.ZERO, 0, 44))
	_write()


func close() -> void:
	for sprite: Gen4Sprite in _sprites + _thumbs:
		sprite.free()
	_sprites = []
	_thumbs = []


func move_to(y: int) -> void: ## With the panel it lies on.
	_y = y
	_stand()


func _stand() -> void:
	var step: int = APART[int(papers)]
	var first: int = FIRST[int(papers)]
	var name_x: int = first + column() * step if papers else NAME_X[column()]
	for index: int in ARROWS.size():
		_sprites[index].position = Vector2(ARROWS[index], _y)
	var open_one: int = storage.wallpaper(box) if papers else storage.current
	_sprites[2].visible = open_one / a_page() == at / a_page()
	_sprites[2].position = Vector2(first + open_one % a_page() * step, _y)
	_sprites[3].position = Vector2(name_x, _y + NAME_UP)
	_sprites[4].position = _sprites[3].position
	_sprites[5].position = Vector2(first + column() * step, _y + POINTER_UP)
	for index: int in _thumbs.size():
		_thumbs[index].position = Vector2(first + index * step, _y)


func turn(way: int) -> void: ## A page on or back, round both ends.
	_sprites[int(way > 0)].play(Motion.RIGHT_PRESSED if way > 0 else Motion.LEFT_PRESSED, true)
	offered = false
	at = posmod(at + way * a_page(), Gen4Storage.WALLPAPERS + Gen4Storage.GIFTS if papers else Gen4State.BOXES)
	refresh()


func point_at(place: int) -> void: ## One of the page.
	at = at - column() + place
	offered = false
	_write()


func refresh() -> void: ## All that is on it, after boxes have changed.
	_small.clear()
	for index: int in _thumbs.size():
		_thumbs[index].show_cells(_thumb(index))
	_write()


func paper_name() -> String:
	var words: PackedStringArray = data.gen4_text(Gen4Storage.TEXTS[&"heartgold"])
	return words[PAPER_WORDS + at if _has(at) else LOCKED_WORD]


func _has(paper: int) -> bool:
	return paper < Gen4Storage.WALLPAPERS or paper in storage.gifts()


func _write() -> void:
	var window := Gen4Window.new(NAME_SIZE)
	window.fill(0)
	window.colours(FONT_ROW << 4 | 1, FONT_ROW << 4 | 2, 0)
	var font: Gen4Font = Gen4Font.of(data)
	if papers:
		window.write_centred(font, paper_name())
	else:
		var name: String = storage.name_of(at)
		var count: String = Gen4Text.filled(data.gen4_text(Gen4Storage.TEXTS[&"heartgold"])[COUNT_WORD], {0: str(storage.count(at)), 1: str(Gen4State.BOX_SLOTS)})
		window.write(font, name, NAME_MIDDLE - font.text_width(name) / 2)
		window.write(font, count, COUNT_MIDDLE - font.text_width(count) / 2)
	var size: Vector2i = NAME_SIZE * Nds2d.TILE
	_sprites[4].show_cells(Gen4Cells.picture(window.pixels.get_data(), size.x, size.y))
	window.free()
	_stand()


func _thumb(index: int) -> Gen4Cells:
	var number: int = at - column() + index
	var key: int = -1 - number if papers else number
	if not _small.has(key):
		_small[key] = _paper_thumb(number) if papers else _box_thumb(number)
	return _small[key]


func _ground(paper: int) -> int:
	return GROUND + paper if _has(paper) else LOCKED


func _painted(pixels: PackedByteArray, ground: int, paper: int) -> PackedByteArray: ## `ov14_021F46B0`
	var out: PackedByteArray = pixels.duplicate()
	for index: int in out.size():
		if out[index] == ground:
			out[index] = _ground(paper)
		if out[index] != 0:
			out[index] += ROW * Gen4Palette.ROW
	return out


func _paper_thumb(paper: int) -> Gen4Cells:
	var files: Gen4Files = data.gen4_files()
	var out: Gen4Cells = Gen4Cells.open(files, &"box", PAPER, PAPER_CELLS[0], PAPER_CELLS[1])
	out.pixels = _painted(out.pixels, PAPER_GROUND, paper)
	return out


func _box_thumb(box: int) -> Gen4Cells: ## `ov14_021F4A64`: a dot for each Pokémon in the colour of its body.
	var tiles: PackedByteArray = Nds2d.characters(data.gen4_files().unpacked(&"box", BOX))["pixels"]
	var image: Image = Nds2d.tiles_to_image(_painted(tiles, BOX_GROUND, storage.wallpaper(box)), THUMB / Nds2d.TILE)
	for slot: int in Gen4State.BOX_SLOTS:
		var mon: Dictionary = storage.mon(Vector2i(box, slot))
		if not mon.is_empty():
			var spot: Vector2i = DOTS + Vector2i(slot % Gen4Storage.COLUMNS, slot / Gen4Storage.COLUMNS) * 2
			image.fill_rect(Rect2i(spot, Vector2i(2, 2)), Color8(ROW * Gen4Palette.ROW + BODY_FIRST + BODY[Gen4StorageIcons.body_of(data, mon)], 0, 0))
	return Gen4Cells.picture(image.get_data(), THUMB, THUMB)
