class_name Gen4VoltorbFlipView
extends RefCounted

## What Voltorb Flip shows (`voltorb_flip.c`): the cards, their marks and the numbers beside them on the lower screen,
## the coins and the lessons on the upper one.

enum Member {
	COLOURS, TOP_COLOURS, TILES, TOP_TILES, BOARD_MAP, COINS_MAP = 6, HINT_MAP, HOW_MAP, MEMO_MAP,
	SPRITE_COLOURS, SPRITES, CELLS, MOTIONS, TOP_SPRITE_COLOURS, TOP_SPRITES, TOP_CELLS, TOP_MOTIONS,
}
enum Lesson { HOW, HINT, MEMO }
enum Turn { ONE, REVEAL, CLEAR } ## One card, all that are still hidden, or all of them back, a column after another.
enum Dark { ALL, GROUND } ## All but the text box, or only the cards while the buttons are on the memo.
enum Purse { OWN, ROUND }
enum Motion { FOUND, BLAST, QUIT, QUIT_PRESSED, MEMO = 5, MEMO_PRESSED, MARKED = 8, UNMARKED = 12, BACK = 16, BACK_PRESSED, CURSOR, PANEL_IN = 20, PANEL_OUT }
const ARCHIVE: StringName = &"voltorb_flip"
const BANK: int = 39
const CARDS_LAYER: int = 0
const LABELS: int = 1
const MARKS: int = 2
const TALK: int = 3
const TOP_GROUND: int = 0
const TOP_WORDS: int = 1
const WORDS_ROW: int = 12
const TOP_BUTTON_ROW: int = 13
const BUTTON_ROW: int = 14
const BRIGHT := Vector2i(15, 1) ## Ink and shadow.
const DARK := Vector2i(1, 2)
const MEMO_LABEL := Rect2i(25, 4, 6, 6)
const QUIT_LABEL := Rect2i(25, 21, 6, 2)
enum Entry { TITLE, CATCHWORD, FOUND, OVER, OWN_COINS, ROUND_COINS, OPEN_MEMO, CLOSE_MEMO, QUIT, HINT, TOUCH_MEMO, IF_FLIPPED, IF_QUIT, IF_VOLTORB }
const COUNTS: Array[Array] = [ ## An entry, where in tiles, its colours and how far down it starts.
	[Entry.TITLE, Rect2i(1, 1, 30, 2), BRIGHT, 0], [Entry.CATCHWORD, Rect2i(1, 3, 30, 2), BRIGHT, 0],
	[Entry.FOUND, Rect2i(13, 6, 18, 3), BRIGHT, 4], [Entry.OVER, Rect2i(13, 10, 18, 3), BRIGHT, 4],
	[Entry.OWN_COINS, Rect2i(1, 14, 19, 4), DARK, 0], [Entry.ROUND_COINS, Rect2i(1, 19, 19, 4), DARK, 0],
]
const LESSONS: Array[Array] = [ ## A map and its texts, those with a button's look first.
	[Member.HOW_MAP, [[Entry.QUIT, Rect2i(1, 15, 7, 2)], [Entry.IF_FLIPPED, Rect2i(1, 5, 30, 6)], [Entry.IF_QUIT, Rect2i(10, 14, 21, 4)], [Entry.IF_VOLTORB, Rect2i(10, 19, 21, 4)]]],
	[Member.HINT_MAP, [[Entry.HINT, Rect2i(1, 17, 30, 6)]]],
	[Member.MEMO_MAP, [[Entry.OPEN_MEMO, Rect2i(2, 7, 6, 6)], [Entry.TOUCH_MEMO, Rect2i(1, 15, 30, 8)]]],
]
const PURSES: Array[Vector2i] = [Vector2i(21, 14), Vector2i(21, 19)]
const DIGIT: int = 0xA0 ## The first of a coin digit's eight tiles.
const BOMBS: int = 203 ## The digits beside the board: of Voltorb, two tiles high, and of points.
const POINTS: int = 1
const TILES_ACROSS: int = 32
const HIDDEN: int = 23 ## A card's tiles: its back, the back and the side while it turns, and its faces.
const HIDDEN_TURNED: int = 0x77
const EDGE: int = 26
const FACE_APART: int = 3
const MARK_AT: Array[Vector2i] = [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 2)]
const MARK_TILE: int = 0x21
const TURN_SOUND: StringName = &"SEQ_SE_GS_PANERU_MEKURU"
const DARKEST: Array[int] = [8, 6] ## Sixteenths,
const DARKER: Array[int] = [2, 6] ## and how many a step brings.
const PANEL_MARKS: Array[Array] = [[Vector2i(200, 80), 0], [Vector2i(224, 80), 3], [Vector2i(200, 104), 2], [Vector2i(224, 104), 1]] ## Where each mark is chosen, and which of the pictures it has.

var heard: StringName = &"" ## What the last [method step_turn] sounded like.
var hand: Gen4Sprite
var picker: Gen4Sprite
var _data: GameData
var _top: Gen4Surface
var _bottom: Gen4Surface
var _ground := Gen4Palette.new(Gen4Palette.ROW) ## The cards', which darken alone.
var _plain: PackedByteArray
var _plain_sprites: PackedByteArray
var _memo_label: Gen4Window
var _top_words: Array[Gen4Window] = []
var _burst: Gen4Sprite
var _memo_button: Gen4Sprite
var _quit_button: Gen4Sprite
var _panel: Gen4Sprite
var _panel_marks: Array[Gen4Sprite] = []
var _back: Gen4Sprite
var _pointers: Array[Gen4Sprite] = [] ## Of the lesson about the memo.
var _name: String
var _turn: Turn
var _turned: int = 0
var _tick: int = 0
var _turn_step: int = 0
var _column: int = 0
var _kind: Dark = Dark.ALL
var _is_dark: bool = false
var _shade: int = 0
var _shade_goal: int = 0


func _init(data: GameData, top: Gen4Surface, bottom: Gen4Surface, player: String) -> void:
	_data = data
	_top = top
	_bottom = bottom
	_name = player
	var files: Gen4Files = data.gen4_files()
	for number: int in Gen4Surface.LAYERS:
		bottom.set_priority(number, Gen4Surface.LAYERS - 1 - number)
	top.set_priority(TOP_GROUND, 1)
	top.set_priority(TOP_WORDS, 0)
	var words: int = Gen4Font.TEXT_COLOURS[&"heartgold"]
	bottom.colours.load(files, ARCHIVE, Member.COLOURS)
	bottom.colours.load(files, &"font", words + 1, WORDS_ROW, 1)
	bottom.colours.load(files, &"font", words + 2, BUTTON_ROW, 1)
	top.colours.load(files, ARCHIVE, Member.TOP_COLOURS)
	top.colours.load(files, &"font", words, WORDS_ROW, 1)
	top.colours.load(files, &"font", words + 2, TOP_BUTTON_ROW, 1)
	_plain = bottom.colours.bytes.duplicate()
	bottom.layer(CARDS_LAYER).palette = _ground
	bottom.layer(CARDS_LAYER).load_tiles(files, ARCHIVE, Member.TILES)
	bottom.layer(CARDS_LAYER).load_map(files, ARCHIVE, Member.BOARD_MAP)
	bottom.layer(MARKS).load_tiles(files, ARCHIVE, Member.TILES)
	top.layer(TOP_GROUND).load_tiles(files, ARCHIVE, Member.TOP_TILES)
	_open_sprites(files)
	_paint()
	_memo_label = bottom.window(LABELS, MEMO_LABEL, BUTTON_ROW)
	_write(_memo_label, Entry.OPEN_MEMO, DARK, 0, Gen4Font.BUTTONS)
	_write(bottom.window(LABELS, QUIT_LABEL, BUTTON_ROW), Entry.QUIT, DARK, 0, Gen4Font.BUTTONS)
	show_counts()


func _open_sprites(files: Gen4Files) -> void:
	_bottom.sprite_colours.load(files, ARCHIVE, Member.SPRITE_COLOURS)
	_top.sprite_colours.load(files, ARCHIVE, Member.TOP_SPRITE_COLOURS)
	_plain_sprites = _bottom.sprite_colours.bytes.duplicate()
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.SPRITES, Member.CELLS, Member.MOTIONS)
	var plain: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.SPRITES, Member.CELLS, Member.MOTIONS).one_row()
	hand = _sprite(plain, Motion.CURSOR, Vector2i.ZERO, 1)
	picker = _sprite(plain, Motion.CURSOR, Vector2i.ZERO, 1)
	_burst = _sprite(cells, Motion.FOUND, Vector2i.ZERO, 0)
	_burst.z_index = Gen4Surface.depth(1, 0)
	_memo_button = _sprite(cells, Motion.MEMO, Gen4VoltorbFlipCursor.BUTTONS_AT[0], 2, true)
	_quit_button = _sprite(cells, Motion.QUIT, Gen4VoltorbFlipCursor.BUTTONS_AT[1], 2, true)
	_panel = _sprite(cells, Motion.PANEL_IN, Vector2i(Gen4Surface.SIZE / 2), 5)
	for row: Array in PANEL_MARKS:
		_panel_marks.append(_sprite(cells, Motion.UNMARKED + int(row[1]), row[0], 4))
	_back = _sprite(cells, Motion.BACK, Vector2i(224, 128), 3)
	var pointer: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.TOP_SPRITES, Member.TOP_CELLS, Member.TOP_MOTIONS)
	for at: Vector2i in [Vector2i(72, 56), Vector2i(136, 40)]:
		_pointers.append(_top.sprite(pointer, 0, at))
		_pointers[-1].speed = Gen4Sprite.SPEED
	_pointers[1].advance(32.0)


func _sprite(cells: Gen4Cells, motion: int, at: Vector2i, order: int, shown: bool = false) -> Gen4Sprite:
	var out: Gen4Sprite = _bottom.sprite(cells, motion, at, Gen4Surface.LAYERS - 1, order)
	out.speed = Gen4Sprite.SPEED
	out.visible = shown
	return out


func _write(window: Gen4Window, entry: Entry, inks: Vector2i, y: int, font: int = Gen4Font.SYSTEM, slots: Dictionary = {}) -> void:
	window.fill(0)
	window.colours(inks.x, inks.y, 0)
	window.write(Gen4Font.of(_data, font), Gen4Text.filled(_data.gen4_text(BANK)[entry], slots), 0, y)


# --- The upper screen ------------------------------------------------------------------------------------------

func show_counts() -> void: ## With "Lv. 1", whichever it is: the cartridge writes the level again only between two rounds.
	_clear_top(Member.COINS_MAP)
	for row: Array in COUNTS:
		_top_words.append(_top.window(TOP_WORDS, row[1], WORDS_ROW))
		_write(_top_words[-1], row[0], row[2], row[3], Gen4Font.SYSTEM, {0: _name if row[0] == Entry.OWN_COINS else "1"})


func show_level(level: int) -> void:
	_write(_top_words[0], Entry.TITLE, BRIGHT, 0, Gen4Font.SYSTEM, {0: level})


func show_lesson(lesson: Lesson) -> void:
	_clear_top(LESSONS[lesson][0])
	for row: Array in LESSONS[lesson][1]:
		var button: bool = row[0] == Entry.QUIT or row[0] == Entry.OPEN_MEMO
		_top_words.append(_top.window(TOP_WORDS, row[1], TOP_BUTTON_ROW if button else WORDS_ROW))
		_write(_top_words[-1], row[0], DARK, 0, Gen4Font.BUTTONS if button else Gen4Font.SYSTEM)
	for pointer: Gen4Sprite in _pointers:
		pointer.visible = lesson == Lesson.MEMO


func _clear_top(map: int) -> void:
	for window: Gen4Window in _top_words:
		window.free()
	_top_words.clear()
	_top.layer(TOP_GROUND).load_map(_data.gen4_files(), ARCHIVE, map)
	for pointer: Gen4Sprite in _pointers:
		pointer.visible = false


func show_coins(purse: Purse, coins: int) -> void:
	for place: int in 5:
		var tile: int = DIGIT + coins % 10 * 2
		_top.layer(TOP_GROUND).fill(Rect2i(PURSES[purse] + Vector2i(8 - place * 2, 0), Vector2i(2, 4)), tile, TILES_ACROSS)
		coins /= 10


# --- The board -------------------------------------------------------------------------------------------------

func show_lines(game: Gen4VoltorbFlip) -> void: ## `VoltorbFlip_PrintBoardVoltorbsAndPoints`, which takes all marks away.
	var layer: Gen4Layer = _bottom.layer(MARKS)
	layer.clear()
	for index: int in Gen4VoltorbFlip.SIDE:
		for line: Gen4VoltorbFlip.Line in [Gen4VoltorbFlip.Line.ROWS, Gen4VoltorbFlip.Line.COLUMNS]:
			var at: Vector2i = Vector2i(22, 1 + index * 4) if line == Gen4VoltorbFlip.Line.ROWS else Vector2i(2 + index * 4, 21)
			layer.put_entry(at.x, at.y, POINTS + game.sums[line][index] / 10)
			layer.put_entry(at.x + 1, at.y, POINTS + game.sums[line][index] % 10)
			layer.fill(Rect2i(at + Vector2i(1, 1), Vector2i(1, 2)), BOMBS + game.voltorbs[line][index], TILES_ACROSS)


static func _corner(card: int) -> Vector2i: ## In tiles.
	return Vector2i(card % Gen4VoltorbFlip.SIDE, card / Gen4VoltorbFlip.SIDE) * 4 + Vector2i.ONE


func show_mark(card: int, mark: int, on: bool) -> void:
	var at: Vector2i = _corner(card) + MARK_AT[mark]
	_bottom.layer(MARKS).put_entry(at.x, at.y, MARK_TILE + mark if on else 0)


func turn(how: Turn, card: int = 0) -> void:
	_turn = how
	_turned = card
	_tick = 0
	_turn_step = 0
	_column = 0 if how == Turn.CLEAR else Gen4VoltorbFlip.SIDE
	if how == Turn.ONE:
		_bottom.layer(MARKS).fill(Rect2i(_corner(card), Vector2i(3, 3)), 0)
	elif how == Turn.REVEAL:
		_bottom.layer(MARKS).fill(Rect2i(1, 1, 20, 20), 0)


func step_turn(game: Gen4VoltorbFlip) -> bool: ## True once the cards lie still.
	heard = &""
	if _tick % 3 != 0:
		var cards: Array = range(Gen4VoltorbFlip.CARDS).filter(func(card: int) -> bool: return _turns(game, card))
		for card: int in cards:
			_draw_card(card, game.cards[card])
		if _turn_step == 0 and not cards.is_empty():
			heard = TURN_SOUND
		_turn_step = (_turn_step + 1) % 4
		if _turn_step == 0:
			_column += 1
			if _column >= Gen4VoltorbFlip.SIDE:
				return true
	_tick += 1
	return false


func _turns(game: Gen4VoltorbFlip, card: int) -> bool:
	match _turn:
		Turn.ONE: return card == _turned
		Turn.REVEAL: return game.flipped[card] == 0
	return card % Gen4VoltorbFlip.SIDE == _column


func _draw_card(card: int, face: int) -> void:
	var turned: int = HIDDEN_TURNED - face * FACE_APART
	var pictures: Array = [HIDDEN_TURNED, EDGE, turned, HIDDEN - face * FACE_APART]
	if _turn == Turn.CLEAR:
		pictures = [turned, EDGE, HIDDEN_TURNED, HIDDEN]
	_bottom.layer(CARDS_LAYER).fill(Rect2i(_corner(card), Vector2i(3, 3)), pictures[_turn_step], TILES_ACROSS)


func burst(card: int, blast: bool) -> void:
	_burst.position = _corner(card) * Nds2d.TILE + Vector2i(12, 12)
	_burst.visible = true
	_burst.play(Motion.BLAST if blast else Motion.FOUND, true)


# --- The memo --------------------------------------------------------------------------------------------------

func press_memo() -> void:
	_memo_button.play(Motion.MEMO_PRESSED, true)


func press_quit() -> void:
	_quit_button.play(Motion.QUIT_PRESSED, true)


func press_back() -> void:
	_back.play(Motion.BACK_PRESSED, true)


func pressed() -> bool: ## `ov122_021E7F70` still says no.
	return not (_quit_button.finished() and _memo_button.finished() and _back.finished())


func open_memo(on: bool) -> void:
	if on:
		_panel.visible = true
	else:
		show_panel_marks(null, 0, false)
	_panel.play(Motion.PANEL_IN if on else Motion.PANEL_OUT, true)
	_write(_memo_label, Entry.CLOSE_MEMO if on else Entry.OPEN_MEMO, DARK, 0, Gen4Font.BUTTONS)


func memo_moves() -> bool:
	return not _panel.finished()


func put_memo_away() -> void:
	_panel.visible = false


func show_panel_marks(game: Gen4VoltorbFlip, card: int, with_back: bool) -> void: ## None without a [param game].
	for mark: int in _panel_marks.size():
		_panel_marks[mark].visible = game != null
		if game != null:
			_panel_marks[mark].play((Motion.MARKED if game.marked(card, mark) else Motion.UNMARKED) + int(PANEL_MARKS[mark][1]), true)
	_back.visible = game != null and with_back


# --- Light -----------------------------------------------------------------------------------------------------

func darken(kind: Dark) -> void:
	if not _is_dark:
		_is_dark = true
		_start_shade(kind, 0, DARKEST[kind])


func lighten(kind: Dark) -> void:
	_is_dark = false
	_start_shade(kind, DARKEST[kind], 0)


func _start_shade(kind: Dark, from: int, to: int) -> void:
	_kind = kind
	_shade = from
	_shade_goal = to


func step_shade() -> void:
	if _shade != _shade_goal:
		_shade = int(move_toward(_shade, _shade_goal, DARKER[_kind]))
		_paint()


func _paint() -> void:
	var others: int = _shade if _kind == Dark.ALL else 0
	_put_shaded(_ground, _plain, 0, Gen4Palette.ROW, _shade)
	_put_shaded(_bottom.colours, _plain, 0, 1, _shade)
	_put_shaded(_bottom.colours, _plain, 1, Gen4Palette.ROW - 1, others)
	_put_shaded(_bottom.colours, _plain, BUTTON_ROW * Gen4Palette.ROW, Gen4Palette.ROW, others)
	_put_shaded(_bottom.sprite_colours, _plain_sprites, 0, Gen4Palette.WIDTH, others)
	_ground.flush()


static func _put_shaded(palette: Gen4Palette, plain: PackedByteArray, first: int, count: int, sixteenths: int) -> void: ## `G2_SetBlendBrightness`
	var out: PackedByteArray = plain.slice(first * 4, (first + count) * 4)
	for index: int in out.size():
		if index & 3 != 3:
			var from: int = out[index] >> 3
			from -= from * sixteenths >> 4
			out[index] = from << 3 | from >> 2
	palette.put(out, first)
