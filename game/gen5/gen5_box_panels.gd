class_name Gen5BoxPanels
extends Gen4SlidingPanels

## All that slides over Unova's box screen: the menu's six buttons, the party's panel or the Battle
## Box's, the markings, the list of boxes; and the window that its messages are in.

enum Board { MENU, PARTY = 6, MARKS, LIST, BUTTON }
enum Word {
	SWITCH = 31, WALLPAPER, NAME, QUIT, THEMES, BACK = 66, PREVIOUS, NEXT, PARTY, BOX_LIST, BATTLE_BOX,
	SUMMARY = 74, HELD_ITEMS, MARKING, RELEASE, WITHDRAW, DEPOSIT, CANCEL, MOVE, CONFIRM = 84, DISMISS, BAG = 92, GIVE, MOVE_ITEM, YES = 110, NO,
}
enum Room { LINE, TALL, NARROW, PROMPT }
const PLACES: Array[Array] = [
	[1, Vector2i(11, 3), Vector2i(21, 2), Vector2i(32, 2)],
	[1, Vector2i(11, 3), Vector2i(21, 5), Vector2i(32, 5)],
	[1, Vector2i(11, 3), Vector2i(21, 8), Vector2i(32, 8)],
	[1, Vector2i(11, 3), Vector2i(21, 11), Vector2i(32, 11)],
	[1, Vector2i(11, 3), Vector2i(21, 14), Vector2i(32, 14)],
	[1, Vector2i(11, 3), Vector2i(21, 17), Vector2i(32, 17)],
	[1, Vector2i(11, 15), Vector2i(2, 6), Vector2i(2, 24)],
	[1, Vector2i(11, 15), Vector2i(21, 5), Vector2i(21, 24)],
	[1, Vector2i(11, 21), Vector2i(21, 0), Vector2i(32, 0)],
	[0, Vector2i(12, 3), Vector2i(0, 21), Vector2i(0, 24)],
]
const ROOMS: Array[Rect2i] = [Rect2i(1, 21, 30, 2), Rect2i(1, 19, 30, 4), Rect2i(1, 19, 18, 4), Rect2i(1, 21, 19, 2)]
const MAPS: Dictionary[Board, int] = {Board.PARTY: 9, Board.MARKS: 10, Board.LIST: 11}
const BATTLE_MAP: int = 8
const LEFT := Vector2i(2, 6)
const RIGHT := Vector2i(21, 6)
const BELOW: int = 24
const MENU_ROWS: int = 6
const TILES: int = 12
const FRAME: int = 62
const FRAME_COLOURS: int = 63
const FIRST_FRAME: int = 1000
const PLAIN: int = 12 ## Rows of the screen's colours; the next one is a pressed button's.
const INSIDE: int = 4
const TEXT := Vector2i(15, 12)
const ARROW: int = 32 ## In `app_menu`, with its colours before it.
const ARROW_TILE: int = 9
const ARROW_CLEAR: int = 5
const ARROW_INKS := Vector2i(26, 10) ## The first of the two, there and here.
const BACKS: Array[Word] = [Word.QUIT, Word.BACK, Word.CANCEL, Word.DISMISS]
const CONFIRM := Rect2i(0, 9, 11, 3)
const DISMISS := Rect2i(0, 12, 11, 3)

var words: PackedStringArray
var window: Gen5Window ## What is being said.
var _font: Gen4Font
var _arrow: PackedByteArray


func _init(screen: Gen4Surface, game_data: GameData, ticker: Gen4StorageClock, all_words: PackedStringArray, battle: bool) -> void:
	super(screen, game_data, ticker)
	var files: Gen4Files = data.gen4_files()
	frame_first = FIRST_FRAME
	words = all_words
	_font = Gen5Font.of(data)
	_tiles = Nds2d.characters(files.unpacked(&"box", TILES))["pixels"]
	_frame = Nds2d.characters(files.unpacked(&"box", FRAME))["pixels"]
	_arrow = Nds2d.characters(files.unpacked(Gen5Common.ARCHIVE, ARROW))["pixels"]
	surface.colours.load(files, &"box", FRAME_COLOURS, PLAIN, 2)
	for row: int in 2:
		surface.colours.put(Nds2d.palette(files.unpacked(Gen5Common.ARCHIVE, ARROW - 1)), (PLAIN + row) * Gen4Palette.ROW + ARROW_INKS.y, 2, ARROW_INKS.x if row == 0 else ARROW_INKS.y)
	_make(PLACES)
	for board: Board in MAPS:
		_put_map(windows[board], BATTLE_MAP if board == Board.PARTY and battle else MAPS[board])
	_button(windows[Board.MARKS], Word.CONFIRM, CONFIRM)
	_button(windows[Board.MARKS], Word.DISMISS, DISMISS)


func _button(on: Gen4Window, word: Word, area: Rect2i) -> void:
	_frame_button(on, area, PLAIN, INSIDE, 3)
	if word in BACKS:
		for tile: int in 2:
			_put_arrow(on, ARROW_TILE + tile, (area.position + Vector2i(area.size.x - 3 + tile, 1)) * Nds2d.TILE)
	on.colours(PLAIN << 4 | TEXT.x, PLAIN << 4 | TEXT.y, 0)
	var middle: int = (area.position.x * 2 + area.size.x) * Nds2d.TILE / 2
	on.write(_font, words[word], middle - _font.text_width(words[word]) / 2, area.position.y * Nds2d.TILE + 4)


func _put_arrow(on: Gen4Window, tile: int, at: Vector2i) -> void:
	for index: int in Nds2d.TILE_PIXELS:
		var ink: int = _arrow[tile * Nds2d.TILE_PIXELS + index]
		if ink != ARROW_CLEAR:
			on.fill_rect(Rect2i(at + Vector2i(index % Nds2d.TILE, index / Nds2d.TILE), Vector2i.ONE), PLAIN << 4 | ink)


func menu(entries: Array[Word]) -> void: ## From the bottom up.
	for index: int in MENU_ROWS:
		var entry: int = index - MENU_ROWS + entries.size()
		windows[index].fill(0)
		if entry >= 0:
			_button(windows[index], entries[entry], Rect2i(Vector2i.ZERO, PLACES[index][SIZE]))


func slide_menu(shown: bool) -> void:
	for index: int in MENU_ROWS:
		go(index, shown)


func drop_menu() -> void: ## Away at once.
	for index: int in MENU_ROWS:
		set_at(index, PLACES[index][AWAY])


func button(word: Word) -> void: ## In the corner, at once.
	_button(windows[Board.BUTTON], word, Rect2i(Vector2i.ZERO, PLACES[Board.BUTTON][SIZE]))
	set_at(Board.BUTTON, PLACES[Board.BUTTON][SHOWN])


func hide_button() -> void:
	set_at(Board.BUTTON, PLACES[Board.BUTTON][AWAY])


func party_at() -> Vector2i: ## [constant LEFT], [constant RIGHT] or somewhere on the way.
	return at(Board.PARTY)


func say(text: String, room: Room = Room.LINE) -> void:
	unsay()
	window = Gen5Window.open(surface, data, 0, ROOMS[room], Gen5Font.Colours.TALK)
	window.z_index = 2
	window.dress_up(data, Gen5Window.Edge.SYSTEM)
	window.fill(Gen4Font.PAPER)
	var lines: PackedStringArray = text.split("\n")
	for line: int in lines.size():
		window.write(_font, lines[line], 0, line * Gen4Font.HEIGHT)


func unsay() -> void:
	if window != null:
		Gen4Talk.drop(window)
		window = null
