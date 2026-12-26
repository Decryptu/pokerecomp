class_name Gen4HeartGoldSummaryRibbons
extends RefCounted

## The ribbons of a Pokémon on Johto's summary: nine at a time on the lower screen, with a frame that
## goes over them, two arrows to touch and a flash on the upper screen.

enum Member { CURSOR_COLOURS = 3, CURSOR_CELLS = 6, CURSOR_MOTION = 7, CURSOR = 8 } ## Of [constant Gen4HeartGoldSummaryMarks.OWN].
enum Shared { RIBBON = 70, FLASH = 122, COLOURS = 136 } ## Of the archive both regions have.
enum Row { RIBBONS = 7, CURSOR = 15 }
enum Look { FRAME = 0, UP_PRESSED = 2, DOWN_PRESSED = 3, UP = 4, DOWN = 5 } ## Sequences of the cursor's cells.
const ACROSS: int = 3
const PLACES: int = 9
const FIRST := Vector2i(32, 24)
const APART := Vector2i(32, 40)
const UP_ARROW := Vector2i(128, 32)
const DOWN_ARROW := Vector2i(128, 96)
const FLASH := Vector2i(164, 148)

var owned: Array[int] = [] ## Rows of the ribbon table.
var at := Vector2i.ZERO ## The place of the frame, and the sets of nine scrolled past.
var _marks: Gen4HeartGoldSummaryMarks
var _ribbons: Array[Gen4Sprite] = []
var _cursor: Gen4Sprite
var _up: Gen4Sprite
var _down: Gen4Sprite
var _flash: Gen4Sprite


func _init(marks: Gen4HeartGoldSummaryMarks) -> void:
	_marks = marks
	var files: Gen4Files = marks.data.gen4_files()
	var colours: Gen4Palette = marks.lower.sprite_colours
	colours.load(files, Gen4SummaryMon.ARCHIVE, Shared.COLOURS, Row.RIBBONS, 5)
	colours.load(files, Gen4HeartGoldSummaryMarks.OWN, Member.CURSOR_COLOURS, Row.CURSOR, 1)
	for place: int in PLACES:
		_ribbons.append(marks.add(_cells(0), 0, _spot(place), Row.RIBBONS, 3, 0, marks.lower))
	var cursor: Gen4Cells = Gen4Cells.open(files, Gen4HeartGoldSummaryMarks.OWN, Member.CURSOR, Member.CURSOR_CELLS, Member.CURSOR_MOTION)
	_cursor = marks.add(cursor, Look.FRAME, FIRST, Row.CURSOR, 2, 0, marks.lower)
	_up = marks.add(cursor, Look.UP, UP_ARROW, Row.CURSOR, 2, 0, marks.lower)
	_down = marks.add(cursor, Look.DOWN, DOWN_ARROW, Row.CURSOR, 2, 0, marks.lower)
	_flash = marks.add(marks.cells(Shared.FLASH), 0, FLASH, 2)
	for sprite: Gen4Sprite in [_up, _down, _flash]:
		sprite.speed = 1.0
	hide()


func _cells(number: int) -> Gen4Cells:
	var member: int = int(Gen4SummaryRules.ribbon(_marks.data.gen4_files(), number)["member"])
	return Gen4Cells.open(_marks.data.gen4_files(), Gen4SummaryMon.ARCHIVE, member, Shared.RIBBON + 1, Shared.RIBBON)


static func _spot(place: int) -> Vector2i:
	return FIRST + Vector2i(place % ACROSS, place / ACROSS) * APART


func hide() -> void:
	for sprite: Gen4Sprite in _ribbons + ([_cursor, _up, _down, _flash] as Array[Gen4Sprite]):
		sprite.visible = false


func show_page() -> void: ## The first nine, with nothing on them.
	hide()
	at = Vector2i.ZERO
	_draw()


func _draw() -> void:
	var files: Gen4Files = _marks.data.gen4_files()
	for place: int in PLACES:
		var index: int = at.y * PLACES + place
		_ribbons[place].visible = index < owned.size()
		if _ribbons[place].visible:
			_ribbons[place].show_cells(_cells(owned[index]))
			Gen4SummaryMon.paint(_ribbons[place], Row.RIBBONS + int(Gen4SummaryRules.ribbon(files, owned[index])["row"]))


func look() -> void: ## The frame comes on.
	_cursor.visible = true
	_flash.visible = true
	_flash.play(0, true)
	_show_cursor()


func _show_cursor() -> void:
	_cursor.position = _spot(at.x)
	_up.play(Look.UP)
	_down.play(Look.DOWN)
	_up.visible = at.y > 0
	_down.visible = (at.y + 1) * PLACES < owned.size()


func go(to: Vector2i) -> void:
	var before: int = at.y
	at = to
	if at.y != before:
		_draw()
	_show_cursor()


## `sub_0208AB58`: where [param by], a step along a row, down a column or a set at a time (`Vector2i(0, 3)`), leads
## from [param from]. The frame may stand where there is no ribbon, but no set without any is shown.
static func moved(from: Vector2i, by: Vector2i, most: int) -> Vector2i:
	var more: bool = (from.y + 1) * PLACES < most
	if by.x != 0:
		return Vector2i(from.x + by.x, from.y) if from.x % ACROSS + by.x in range(ACROSS) else from
	if absi(by.y) == ACROSS:
		return Vector2i(from.x, from.y + (int(more) if by.y > 0 else -int(from.y > 0)))
	var place: int = from.x + by.y * ACROSS
	if place in range(PLACES):
		return Vector2i(place, from.y)
	if by.y > 0:
		return Vector2i(place - PLACES, from.y + 1) if more else from
	return Vector2i(place + PLACES, from.y - 1) if from.y > 0 else from


func index() -> int: ## Of the one in the frame, among those owned; there may be none.
	return at.y * PLACES + at.x


func arrow(down: bool) -> Gen4Sprite: ## Null unless it leads somewhere.
	var out: Gen4Sprite = _down if down else _up
	return out if out.visible else null


func press_arrow(down: bool) -> void:
	arrow(down).play(Look.DOWN_PRESSED if down else Look.UP_PRESSED, true)
