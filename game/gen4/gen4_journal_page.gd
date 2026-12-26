class_name Gen4JournalPage
extends Gen4Page

## The Journal, opened from the bag or before a game nobody played for two days goes on: a page a day, the
## newest first (`journal_controller.c`).

const ARCHIVE: StringName = &"f_note_gra"
const SCENE: int = 67
const FADE_STEPS: int = 6
const TURN: StringName = &"SEQ_SE_DP_MEKURU3"
const TEXT_ROW: int = 15
const HEADING := Vector2i(16, 16)
const BODY := Vector2i(32, 32)
const WEEKDAY_GAP: int = 12
const COLUMNS: int = 32
const NONE: int = 0xFF
const GONE: int = 8
## A page on its way over its left edge: which of its columns is seen in each of the screen's.
const TURNING: Array[Array] = [
	[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31],
	[0, 1, 2, 3, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 25, 26, 27, 28, 29, 30, 31],
	[0, 1, 2, 3, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 25, 26, 27, 28, 29, 30, 31],
	[0, 1, 2, 3, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 28, 29, 30, 31],
	[0, 1, 2, 3, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19],
	[0, 1, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19],
	[14, 15, 16, 17, 18, 19, 20, 21],
	[28, 29, 30, 31],
	[],
]
enum Phase { READ, BACK, ON }

var journal: Gen4Journal
var number: int = 0
var _lines: Gen4JournalLines
var _sheets: Array[Sheet] = []
var _phase: Phase = Phase.READ
var _clock: int = 0


class Sheet: ## A page of paper on background 2 or 3 and its text on background 0 or 1.
	var screen: Gen4Surface
	var paper: Gen4Layer
	var text: Gen4Window
	var layers: Vector2i
	var _whole: PackedInt32Array
	var _written: Image

	func _init(page: Gen4JournalPage, which: int) -> void:
		screen = page.top
		layers = Vector2i(which, which + 2)
		var girl: int = page.journal.state.gender
		paper = screen.layer(layers.y)
		paper.load_tiles(page.files, ARCHIVE, 2 + girl)
		paper.load_map(page.files, ARCHIVE, girl)
		_whole = paper.entries.duplicate()
		text = screen.window(layers.x, Rect2i(0, 0, COLUMNS, 24), TEXT_ROW)
		text.colours(1, 2, 0)
		_written = text.pixels.duplicate()

	func write(page: Gen4JournalPage) -> void:
		var font: Gen4Font = Gen4Font.of(page.data)
		var day: Dictionary = page.journal.page(page.number)
		text.show_pixels(Image.create(COLUMNS * Nds2d.TILE, 192, false, Image.FORMAT_R8))
		if page.journal.written(page.number):
			var heading: Array[String] = page._lines.heading(day)
			text.write(font, heading[0], HEADING.x, HEADING.y)
			text.write(font, heading[1], HEADING.x + font.text_width(heading[0]) + WEEKDAY_GAP, HEADING.y)
			var rows: Dictionary[int, String] = page._lines.rows(day)
			for row: int in rows:
				text.write(font, rows[row], BODY.x, BODY.y + row * Gen4JournalLines.ROW)
		_written = text.pixels.duplicate()

	func tint(row: int) -> void:
		paper.repaint(Rect2i(0, 0, COLUMNS, COLUMNS), row)

	func turned(step: int) -> void: ## 0 lies flat and [constant GONE] is out of sight.
		var columns: Array = TURNING[step]
		var shown: Image = Image.create(COLUMNS * Nds2d.TILE, 192, false, Image.FORMAT_R8)
		for column: int in COLUMNS:
			var from: int = columns[column] if column < columns.size() else NONE
			for y: int in COLUMNS:
				paper.put_entry(column, y, _whole[y * COLUMNS + from] if from != NONE else 0)
			if from != NONE:
				shown.blit_rect(_written, Rect2i(from * Nds2d.TILE, 0, Nds2d.TILE, 192), Vector2i(column * Nds2d.TILE, 0))
		text.show_pixels(shown)

	func put_behind(other: Sheet) -> void:
		for sheet: Sheet in [other, self]:
			var under: int = int(sheet == self) * 2
			screen.set_priority(sheet.layers.x, under)
			screen.set_priority(sheet.layers.y, under + 1)


func _init(game_data: GameData, state: Gen4State) -> void:
	super(game_data)
	journal = Gen4Journal.new(state)
	_lines = Gen4JournalLines.new(data, state)
	top.colours.load(files, ARCHIVE, 4 + state.gender)
	top.colours.put(Gen4Font.text_colours(data), TEXT_ROW * Gen4Palette.ROW)
	_sheets = [Sheet.new(self, 0), Sheet.new(self, 1)]
	_sheets[1].put_behind(_sheets[0])
	_sheets[0].write(self)
	sounds.append({"kind": "scene", "scene": SCENE})
	fade(DARK, 0, FADE_STEPS)


func step(pad: Gen4Pad) -> void:
	match _phase:
		Phase.READ: _read(pad)
		Phase.BACK: _turn_back()
		Phase.ON: _turn_on()


func _read(pad: Gen4Pad) -> void: ## `JournalController_HandleInput`
	if pad.hit(PokeButton.LEFT):
		_turn(-1)
	elif pad.hit(PokeButton.A) or pad.hit(PokeButton.RIGHT):
		_turn(1)
	elif pad.hit(PokeButton.B) and number > 0:
		_turn(-1)
	elif pad.hit(PokeButton.B) or pad.hit(PokeButton.START):
		leave()


func _turn(by: int) -> void:
	if not journal.written(number + by):
		return
	number += by
	_phase = Phase.BACK if by < 0 else Phase.ON
	_clock = 0
	if by < 0:
		_sheets[1].tint(number)
	_sheets[1].write(self)
	sound(TURN)


## The page in front goes, and the newer one was under it. Priorities change at once and maps only with the next
## picture, so the last strip of the page is never seen.
func _turn_back() -> void:
	_sheets[0].turned(_clock)
	_sheets[0].tint(number + 1)
	_clock += 1
	if _clock == GONE:
		_sheets[0].put_behind(_sheets[1])
	elif _clock > GONE:
		_sheets[0].turned(0)
		_done()


func _turn_on() -> void: ## The older page comes over the one in front.
	_sheets[1].turned(GONE - _clock)
	_sheets[1].tint(number)
	if _clock == 1:
		_sheets[0].put_behind(_sheets[1])
	_clock += 1
	if _clock > GONE:
		_done()


func _done() -> void:
	_sheets.reverse()
	_phase = Phase.READ
