class_name Gen5List
extends Gen4List

## Generation 5's list of choices: the same rows and the same way of moving, a line of its own
## height, and a small drawn arrow instead of a letter for its cursor.

const ROWS: int = 6 ## That scripts show at once.
const LINE: int = 14
const TALL_LINE: int = 15
const CONFIRM_LINE: int = 16
const YES_NO := Rect2i(24, 10, 7, 4)
const YES_NO_FIRST: int = 3
const SHOWN_AFTER: int = 20 ## Steps before the cursor comes and a button counts.
const ARROW: Array[String] = ["", "111", "11111", "111111", "111111", "111112", "11122", "222"] ## Pixels in ink and shadow, from the second column.

var wait: int = 0


func _init(target: Gen4Window, with_font: Gen4Font, entries: Array, visible: int = ROWS, from: Vector2i = Vector2i.ZERO) -> void:
	super(target, with_font, entries, visible, from)
	cursor = ""
	text_x = 13
	header_x = 0
	line = LINE


static func width_of(font: Gen4Font, entries: Array) -> int: ## In tiles, `CalculationListMenuWidth`.
	var widest: int = 0
	for row: Array in entries:
		widest = maxi(widest, font.text_width(row[0]))
	return ceili((widest + 16) / 8.0)


static func height_of(count: int, high: int = LINE) -> int:
	var rows_high: int = mini(count, ROWS) * high + maxi(TALL_LINE - high, 0)
	var out: int = ceili(rows_high / 8.0)
	return out + 1 if count > ROWS and out * 8 - rows_high < 6 else out


func draw() -> void:
	super()
	if wait > 0 or shown == 0:
		return
	var corner := Vector2i(cursor_x + 3, first_y + at * line + 2)
	for y: int in ARROW.size():
		for x: int in ARROW[y].length():
			window.fill_rect(Rect2i(corner + Vector2i(x, y), Vector2i.ONE), window.ink if ARROW[y][x] == "1" else window.shadow)


func step(pad: Gen4Pad) -> int:
	if wait > 0:
		wait -= 1
		if wait == 0:
			draw()
		moved = false
		return NOTHING
	return super(pad)
