class_name Gen4HeartGoldStoragePanels
extends RefCounted

## All that slides over Johto's box screen: the party's panel, the one of the markings, the bands of the
## boxes and wallpapers, and the buttons. Each is a picture made once, of the cartridge's tiles and
## words, its rows of colours in the numbers of its pixels.

enum Board { BOXES, PAPERS, PARTY, MARKS, MENU, MENU_2, MENU_3, MENU_4, MENU_5, SEE_PARTY, SEE_LIST, BACK, CLOSE, BIG, CHANGE, SUMMARY }
enum Word { WALLPAPER = 26, NAME, PARTY = 60, MOVE, RETURN, CHANGE_BOX, SORT_ITEMS, SUMMARY, HELD_ITEMS, MARKING, RELEASE, WITHDRAW, DEPOSIT, EXIT, CONFIRM, CANCEL, SWITCH, EXIT_LIST, EXIT_PARTY, BIG_CHANGE_BOX, BIG_WALLPAPER, BIG_DEPOSIT, BAG, GIVE }
enum { LAYER, SIZE, SHOWN, AWAY }
const PLACES: Array[Array] = [ ## The background, then in tiles the size and the two ends of the way.
	[1, Vector2i(32, 6), Vector2i(0, 0), Vector2i(0, -6)],
	[1, Vector2i(32, 7), Vector2i(0, 0), Vector2i(0, -7)],
	[1, Vector2i(11, 18), Vector2i(2, 6), Vector2i(2, 24)],
	[0, Vector2i(11, 18), Vector2i(21, 6), Vector2i(21, 24)],
	[0, Vector2i(11, 3), Vector2i(21, 5), Vector2i(32, 5)],
	[0, Vector2i(11, 3), Vector2i(21, 8), Vector2i(32, 8)],
	[0, Vector2i(11, 3), Vector2i(21, 11), Vector2i(32, 11)],
	[0, Vector2i(11, 3), Vector2i(21, 14), Vector2i(32, 14)],
	[0, Vector2i(11, 3), Vector2i(21, 17), Vector2i(32, 17)],
	[1, Vector2i(11, 3), Vector2i(0, 21), Vector2i(0, 24)],
	[1, Vector2i(11, 3), Vector2i(12, 21), Vector2i(12, 24)],
	[1, Vector2i(8, 3), Vector2i(24, 21), Vector2i(24, 24)],
	[1, Vector2i(8, 3), Vector2i(24, 21), Vector2i(24, 24)],
	[0, Vector2i(11, 6), Vector2i(21, 8), Vector2i(32, 8)],
	[1, Vector2i(17, 3), Vector2i(0, 21), Vector2i(0, 24)],
	[1, Vector2i(17, 3), Vector2i(0, 21), Vector2i(0, 24)],
]
const MAPS: Dictionary = {Board.BOXES: 11, Board.PAPERS: 13, Board.PARTY: 9, Board.MARKS: 10}
const PARTY_FOOT: int = 8 ## The party's panel with a button at its foot.
const LOWER_BAND: int = 12
const LOWER_BAND_AT := Rect2i(0, 6, 32, 7)
const RIGHT: int = 21 ## The column of the party's panel beside a list of boxes.
const MENU_ROWS: int = 5
const ARCHIVE: StringName = &"box"
const TILES: int = 14
const FRAME: int = 64
const FRAME_FIRST: int = 1000 ## Maps number the frame's tiles from here.
const PLAIN: int = 12 ## Rows of the screen's colours; the next one is a pressed button's.
const RED: int = 2
const PAPER: int = 4
const RED_TILES: Array[int] = [87, 88, 107, 91, 92, 105, 89, 90, 106]
const Y_TILES: Array[int] = [61, 62, 63, 97, 104, 93, 94, 95, 101, 103, 125, 126, 127, 100, 102]
const TEXT_Y: int = 4
const FOOT := Rect2i(1, 14, 9, 4) ## Of the party's panel, in tiles, and of the markings' the second.
const CONFIRM := Rect2i(1, 10, 9, 4)
const FOOT_TEXT_Y: int = 8
const FOOT_INK: int = 0x19
const MARK_SET: int = 43
const MARK_UNSET: int = 11
const PRESSED: int = 4
const PRESSED_AFTER: int = 2

var data: GameData
var surface: Gen4Surface
var clock: Gen4StorageClock
var windows: Array[Gen4Window] = []
var words: PackedStringArray
var lower: Gen4Window ## The band as it opens over the party.
var _tiles: PackedByteArray
var _frame: PackedByteArray


func _init(screen: Gen4Surface, game_data: GameData, ticker: Gen4StorageClock) -> void:
	surface = screen
	data = game_data
	clock = ticker
	words = data.gen4_text(Gen4Storage.TEXTS[&"heartgold"])
	_tiles = Nds2d.characters(data.gen4_files().unpacked(ARCHIVE, TILES))["pixels"]
	_frame = Nds2d.characters(data.gen4_files().unpacked(ARCHIVE, FRAME))["pixels"]
	for place: Array in PLACES:
		windows.append(_window(place[LAYER], Rect2i(place[AWAY], place[SIZE])))
	for panel: Board in MAPS:
		_put_map(windows[panel], MAPS[panel])
	button(Board.CLOSE, Word.EXIT)
	button(Board.CHANGE, Word.CHANGE_BOX)
	_draw_summary()


func _window(layer: int, area: Rect2i) -> Gen4Window:
	var out: Gen4Window = surface.window(layer, area, 0)
	out.fill(0)
	return out


func _put_map(window: Gen4Window, member: int) -> void:
	var map: Dictionary = Nds2d.screen(data.gen4_files().unpacked(ARCHIVE, member))
	var wide: int = map["width"]
	var entries: PackedInt32Array = map["entries"]
	for index: int in entries.size():
		_put(window, entries[index], Vector2i(index % wide, index / wide))


func _put(window: Gen4Window, entry: int, spot: Vector2i) -> void:
	var number: int = entry & 0x3FF
	var source: PackedByteArray = _tiles if number < FRAME_FIRST else _frame
	var from: int = (number if number < FRAME_FIRST else number - FRAME_FIRST) * Nds2d.TILE_PIXELS
	var pixels: PackedByteArray = source.slice(from, from + Nds2d.TILE_PIXELS)
	for index: int in pixels.size():
		if pixels[index] != 0:
			pixels[index] |= entry >> 12 << 4
	var tile: Image = Image.create_from_data(Nds2d.TILE, Nds2d.TILE, false, Image.FORMAT_R8, pixels)
	if entry & 0x400 != 0:
		tile.flip_x()
	if entry & 0x800 != 0:
		tile.flip_y()
	window.put_image(tile, spot * Nds2d.TILE)


func _write(window: Gen4Window, word: Word, area: Rect2i, y: int, ink: int, shadow: int) -> void: ## In the middle of [param area], in tiles.
	var font: Gen4Font = Gen4Font.of(data, Gen4Font.BUTTONS_HEARTGOLD)
	window.colours(ink, shadow, 0)
	var lines: PackedStringArray = words[word].split("\n")
	var wide: int = 0
	for line: String in lines:
		wide = maxi(wide, font.text_width(line))
	for line: int in lines.size():
		window.write(font, lines[line], area.position.x * Nds2d.TILE + area.size.x * Nds2d.TILE / 2 - wide / 2, area.position.y * Nds2d.TILE + y + line * Gen4Font.HEIGHT)


func button(panel: Board, word: Word) -> void: ## `ov14_021F5950`
	var window: Gen4Window = windows[panel]
	var size: Vector2i = PLACES[panel][SIZE]
	window.fill(0)
	window.fill_rect(Rect2i(Vector2i.ONE * Nds2d.TILE, (size - Vector2i(2, 2)) * Nds2d.TILE), PLAIN << 4 | PAPER)
	for y: int in size.y:
		for x: int in size.x:
			var part := Vector2i(int(x > 0) + int(x == size.x - 1), y if y == 0 else 3 if y == size.y - 1 else 1)
			if part.x != 1 or part.y == 0 or part.y == 3:
				_put(window, PLAIN << 12 | FRAME_FIRST + part.y * 3 + part.x, Vector2i(x, y))
	_write(window, word, Rect2i(Vector2i.ZERO, size), (size.y * Nds2d.TILE - words[word].split("\n").size() * Gen4Font.HEIGHT) / 2, PLAIN << 4 | 14, PLAIN << 4 | 15)


func red(panel: Board, word: Word) -> void: ## `ov14_021F5C94`
	var size: Vector2i = PLACES[panel][SIZE]
	for index: int in size.x * size.y:
		var x: int = index % size.x
		_put(windows[panel], RED << 12 | RED_TILES[index / size.x * 3 + int(x > 0) + int(x == size.x - 1)], Vector2i(x, index / size.x))
	_write(windows[panel], word, Rect2i(Vector2i.ZERO, size), TEXT_Y, RED << 4 | 9, RED << 4 | 10)


func _draw_summary() -> void: ## `ov14_021F6408`
	var size: Vector2i = PLACES[Board.SUMMARY][SIZE]
	for index: int in size.x * size.y:
		var x: int = index % size.x
		_put(windows[Board.SUMMARY], RED << 12 | Y_TILES[index / size.x * 5 + (4 if x == size.x - 1 else mini(x, 3))], Vector2i(x, index / size.x))
	_write(windows[Board.SUMMARY], Word.SUMMARY, Rect2i(Vector2i.ZERO, size), TEXT_Y, RED << 4 | 9, RED << 4 | 10)


func party_foot(word: Word) -> void:
	_put_map(windows[Board.PARTY], PARTY_FOOT)
	_write(windows[Board.PARTY], word, FOOT, FOOT_TEXT_Y, FOOT_INK, FOOT_INK + 1)


func marks(markings: int) -> void: ## The six as they are being chosen, and the panel's two buttons.
	_put_map(windows[Board.MARKS], MAPS[Board.MARKS])
	_write(windows[Board.MARKS], Word.CONFIRM, CONFIRM, FOOT_TEXT_Y, FOOT_INK, FOOT_INK + 1)
	_write(windows[Board.MARKS], Word.CANCEL, FOOT, FOOT_TEXT_Y, FOOT_INK, FOOT_INK + 1)
	for mark: int in Gen4StorageMenu.MARKINGS:
		_put(windows[Board.MARKS], 1 << 12 | mark + (MARK_SET if markings >> mark & 1 != 0 else MARK_UNSET), Vector2i(3 + mark % 2 * 4, 2 + mark / 2 * 3))


func menu(entries: Array[Word]) -> void: ## From the bottom up; [constant Word.MOVE] is the red one.
	for index: int in MENU_ROWS:
		var entry: int = index - (MENU_ROWS - entries.size())
		var panel: Board = (Board.MENU + index) as Board
		if entry < 0:
			windows[panel].fill(0)
		elif entries[entry] == Word.MOVE:
			red(panel, Word.MOVE)
		else:
			button(panel, entries[entry])


func slide_menu(shown: bool) -> void:
	for index: int in MENU_ROWS:
		go((Board.MENU + index) as Board, shown)


func drop_menu() -> void: ## `ov14_021E83F4`: away at once.
	for index: int in MENU_ROWS:
		set_at((Board.MENU + index) as Board, PLACES[Board.MENU + index][AWAY])
	set_at(Board.CLOSE, PLACES[Board.CLOSE][AWAY])


func go(panel: Board, shown: bool, moved: Callable = Callable()) -> void:
	slide(panel, PLACES[panel][SHOWN if shown else AWAY], moved)


func slide(panel: Board, to: Vector2i, moved: Callable = Callable()) -> void: ## A tile a tick, [param moved] being told after each.
	var window: Gen4Window = windows[panel]
	var from: Vector2i = at(panel)
	var way: Vector2i = to - from
	var ticks: int = maxi(absi(way.x), absi(way.y))
	if ticks > 0:
		clock.play(ticks, func(tick: int) -> void:
			window.position = (from + way * tick / ticks) * Nds2d.TILE
			if moved.is_valid():
				moved.call())


func set_at(panel: Board, spot: Vector2i) -> void:
	windows[panel].position = spot * Nds2d.TILE


func at(panel: Board) -> Vector2i: ## In tiles.
	return Vector2i(windows[panel].position) / Nds2d.TILE


func is_shown(panel: Board) -> bool:
	return at(panel) != PLACES[panel][AWAY]


func press(panel: Board, part: Rect2i = Rect2i()) -> void: ## `ov14_021E5F4C`: it takes the colours of the row beside its own for a moment.
	var area := Rect2i(part.position * Nds2d.TILE, part.size * Nds2d.TILE) if part.has_area() else Rect2i(Vector2i.ZERO, windows[panel].pixels.get_size())
	_recolour(windows[panel], area)
	await clock.steps(PRESSED / Gen4StorageClock.TICKS)
	_recolour(windows[panel], area)
	await clock.steps(PRESSED_AFTER / Gen4StorageClock.TICKS)


func _recolour(window: Gen4Window, area: Rect2i) -> void:
	var part: Image = window.pixels.get_region(area)
	var pixels: PackedByteArray = part.get_data()
	for index: int in pixels.size():
		if pixels[index] != 0:
			pixels[index] ^= 1 << 4
	window.put_image(Image.create_from_data(area.size.x, area.size.y, false, Image.FORMAT_R8, pixels), area.position)


func open_lower(open: bool) -> void: ## `ov14_021E96C8`: from its middle outwards, over the party.
	if open:
		lower = _window(PLACES[Board.BOXES][LAYER] - 1, LOWER_BAND_AT)
		_put_map(lower, LOWER_BAND)
	var window: Gen4Window = lower
	var picture: Image = window.pixels.duplicate()
	var tall: int = LOWER_BAND_AT.size.y
	for half: int in range(tall / 2 + 1) if open else range(tall / 2, -1, -1):
		window.fill(0)
		if half > 0 or open:
			var rows: int = (half * 2 + 1) * Nds2d.TILE
			var above: int = (half + 1) * Nds2d.TILE
			var wide: int = picture.get_width()
			window.put_image(picture.get_region(Rect2i(0, 0, wide, above)), Vector2i(0, (tall / 2 - half) * Nds2d.TILE))
			if half > 0:
				window.put_image(picture.get_region(Rect2i(0, picture.get_height() - rows + above, wide, rows - above)), Vector2i(0, (tall / 2 + 1) * Nds2d.TILE))
		await clock.stepped
	if not open:
		window.free()
		lower = null
