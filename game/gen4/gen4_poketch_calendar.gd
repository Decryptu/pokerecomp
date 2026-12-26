class_name Gen4PoketchCalendar
extends Gen4PoketchApp
## `calendar`: this month, its days marked by touching them. The marks of a month are lost in the next.

const LENGTHS: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
const WEEK: int = 7
const DAYS := Vector2i(4, 5) ## The first day's tile; each has two by two and one between.
const APART: int = 3
const BLANK: int = 130
const PLAIN: int = 131
const MARKED: int = 143
const MONTHS := Rect2i(12, 2, 4, 2)
const DIGITS: int = 96
const SUNDAY_DIGITS: int = 120
const SHEET: int = 12 ## Tiles in a row of the picture.

var _month: int
var _length: int
var _first: int ## The weekday of the first.
var _boxes: Gen4Layer


func open() -> void:
	var now: Dictionary = watch.now()
	_month = now.month
	_length = LENGTHS[_month - 1] + int(_month == 2 and _is_leap(int(now.year)))
	_first = posmod(int(now.weekday) - int(now.day) + 1, WEEK)
	_boxes = paper(111, 110, BEHIND)
	var numbers: Gen4Layer = surface.layer(FRONT)
	numbers.load_tiles(files, Gen4Poketch.ARCHIVE, 111)
	numbers.fill(Rect2i(0, 0, 32, 32), BLANK)
	var month_tile: int = (_month - 1) / 3 * SHEET * 2 + (_month - 1) % 3 * MONTHS.size.x
	numbers.fill(MONTHS, month_tile, SHEET)
	for day: int in range(1, _length + 1):
		_write_day(numbers, day)
		if record.marked(_month, day):
			_draw_box(day)
	add(cells(114, 112, 113), 0, (_place(int(now.day)) + Vector2i.ONE) * Nds2d.TILE)
	for cell: int in WEEK * 6:
		var corner: Vector2i = _spot(cell) * Nds2d.TILE
		buttons.add(corner.x, corner.y, corner.x + 16, corner.y + 16)


static func _is_leap(year: int) -> bool:
	return year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)


static func _spot(cell: int) -> Vector2i:
	return DAYS + Vector2i(cell % WEEK, cell / WEEK) * APART


func _place(day: int) -> Vector2i:
	return _spot(_first + day - 1)


func _write_day(numbers: Gen4Layer, day: int) -> void: ## `DrawCalenderCellNum`
	var at: Vector2i = _place(day)
	var digits_from: int = SUNDAY_DIGITS if at.x == DAYS.x else DIGITS
	for place: int in 2:
		var digit: int = day / 10 if place == 0 else day % 10
		if place == 1 or digit > 0:
			numbers.put_entry(at.x + place, at.y, digits_from + digit)
			numbers.put_entry(at.x + place, at.y + 1, digits_from + digit + SHEET)


func _draw_box(day: int) -> void:
	_boxes.fill(Rect2i(_place(day), Vector2i(2, 2)), MARKED if record.marked(_month, day) else PLAIN)


func step() -> void:
	if not buttons.took(Gen4PoketchButtons.Event.TOUCH):
		return
	var day: int = buttons.button - _first + 1
	if day >= 1 and day <= _length:
		record.mark(_month, day, not record.marked(_month, day))
		_draw_box(day)
