class_name Gen4NamingKeys
extends RefCounted

## The naming screen's keyboard (`naming_screen.c`): what each place of a page holds, where the
## cursor goes from there, which place the pen is on, and the picture of a page.

const TABLE: StringName = &"table/naming_keys" ## From `sCharCodesJpMisc1` to the end of `sCharCodesLower2`.
const COLUMNS: int = 13
const ROWS: int = 6 ## The buttons first, then five of characters.
const SKIP: int = 0xD004 ## `NMS_CONTROL_SKIP` and the `NMS_BUTTON_*`, which no character has the code of.
const UPPER: int = 0xE002 ## The first page's button; the other two follow it.
const LOWER: int = 0xE003
const OTHERS: int = 0xE004
const BACK: int = 0xE007
const OK: int = 0xE008
const BUTTONS: Array[int] = [UPPER, UPPER, LOWER, LOWER, OTHERS, OTHERS, SKIP, SKIP, BACK, BACK, BACK, OK, OK]
const PAGES: Array = [ ## `sCharCodes`, each row by its offset in the table.
	[0x8E, 0xAA, 0xC6, 0x3A, 0x72], [0xFE, 0x11A, 0x26A, 0x16E, 0x232], [0x1A6, 0x1DE, 0x1FA, 0x216, 0x24E],
]
const NUMBERS: int = 4 ## The page of a friend's code: ten figures, five in a row, and none of the tabs.
const NUMBERS_ROW: int = 5
const ZERO: int = 0x121
const BLANK: int = 1 ## `CHAR_WIDE_SPACE`
const BACK_COLUMN: int = 8
const OK_PLACE := Vector2i(12, 0)
const NOWHERE := Vector2i(-1, -1)
const TILES := Vector2i(26, 12)
const KEY := Vector2i(16, 19)
const TEXT_Y: int = 4
const FILLS: Array = [[4, 3], [7, 6], [13, 12], [10, 9], [10, 9]] ## `sCharsBgColor` and `sCharsAltBgColor`, the board's two colours.
const INK := Vector2i(14, 15)
const FIRST_KEY := Vector2i(28, 88) ## `sTouchHitboxes`: the first character's corner, and the buttons' own boxes.
const BUTTON_BOXES: Array = [[25, 31, 0], [57, 31, 2], [89, 31, 4], [157, 32, 8], [197, 32, 11]] ## Left, how far right, column.
const BUTTONS_Y := Vector2i(60, 82)

var page: int = 0
var at := Vector2i(0, 1)
var _table: PackedByteArray


func _init(table: PackedByteArray) -> void:
	_table = table


func key(place: Vector2i) -> int: ## A character's code, or one of the buttons.
	if place.y == 0:
		return SKIP if page == NUMBERS and place.x < BACK_COLUMN else BUTTONS[place.x]
	if page == NUMBERS:
		var figure: int = (place.y - 1) * NUMBERS_ROW + place.x
		return ZERO + figure if place.x < NUMBERS_ROW and figure < 10 else BLANK
	var from: int = int(PAGES[page][place.y - 1]) + place.x * 2
	return _table.decode_u16(from) if from + 1 < _table.size() else SKIP


func current() -> int:
	return key(at)


func move(way: Vector2i) -> void: ## `NamingScreen_MoveCursor`: round every edge, past a button's other columns.
	var before: int = current()
	at = _wrapped(at + way)
	while current() == SKIP or current() == before and before >= UPPER:
		at = _wrapped(at + way)


static func _wrapped(place: Vector2i) -> Vector2i:
	return Vector2i(posmod(place.x, COLUMNS), posmod(place.y, ROWS))


static func under(pen: Vector2i) -> Vector2i: ## The boxes share their edges, which go to the first of the two.
	if pen.y >= BUTTONS_Y.x and pen.y <= BUTTONS_Y.y:
		for box: Array in BUTTON_BOXES:
			if pen.x >= int(box[0]) and pen.x <= int(box[0]) + int(box[1]):
				return Vector2i(box[2], 0)
	var inside: Vector2i = pen - FIRST_KEY
	if inside.x < 0 or inside.y < 0 or inside.x > COLUMNS * KEY.x or inside.y > (ROWS - 1) * KEY.y:
		return NOWHERE
	return Vector2i(maxi(inside.x - 1, 0) / KEY.x, maxi(inside.y - 1, 0) / KEY.y + 1)


func draw(window: Gen4Window, font: Gen4Font) -> void: ## `NamingScreen_InitializeCharsGraphics`.
	window.fill(FILLS[page][0])
	window.colours(INK.x, INK.y, 0)
	for row: int in ROWS - 1:
		var line: String = ""
		for column: int in COLUMNS:
			line += Gen4Text.character(key(Vector2i(column, row + 1)))
			if (column + row) % 2 == 1:
				window.fill_rect(Rect2i(Vector2i(column, row) * KEY, KEY), FILLS[page][1])
		print_spaced(window, font, line, Vector2i(0, row * KEY.y + TEXT_Y), KEY.x)


static func print_spaced(window: Gen4Window, font: Gen4Font, text: String, from: Vector2i, spacing: int) -> void: ## `NamingScreen_PrintChars`: each character in the middle of its own [param spacing] pixels.
	for index: int in text.length():
		window.put_glyph(font, text[index], from + Vector2i(index * spacing + (spacing - font.width(text[index])) / 2, 0))
