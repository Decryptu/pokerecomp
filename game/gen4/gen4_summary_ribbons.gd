class_name Gen4SummaryRibbons
extends RefCounted

## The ribbons of a Pokémon on Sinnoh's summary, and the frame that goes over them.

enum Member { ARROW = 41, RIBBON = 70, CURSOR = 120, FLASH = 122, CURSOR_CELLS = 125, COLOURS = 136 }
const PLACES: int = 12 ## Ribbons a page shows; eight stay when one is looked at.
const FIRST := Vector2i(132, 56)
const APART := Vector2i(32, 40)
const UP_ARROW := Vector2i(180, 32)
const DOWN_ARROW := Vector2i(180, 120)
const FLASH := Vector2i(8, 132)

var owned: Array[int] = [] ## Rows of the ribbon table.
var at := Vector2i.ZERO ## The place of the cursor, and the rows scrolled past.
var _marks: Gen4SummaryMarks
var _ribbons: Array[Gen4Sprite] = []
var _cursor: Gen4Sprite
var _up: Gen4Sprite
var _down: Gen4Sprite
var _flash: Gen4Sprite


func _init(marks: Gen4SummaryMarks) -> void:
	_marks = marks
	var files: Gen4Files = marks.data.gen4_files()
	for place: int in PLACES:
		_ribbons.append(marks.add(_cells(0), 0, _spot(place), Gen4SummaryMarks.Row.SHARED, 3))
	_cursor = marks.add(Gen4Cells.open(files, Gen4SummaryMarks.ARCHIVE, Member.CURSOR, Member.CURSOR_CELLS, Member.CURSOR_CELLS + 1), 0, FIRST, 2, 2)
	_up = marks.add(marks.cells(Member.ARROW), 1, UP_ARROW, 1)
	_down = marks.add(marks.cells(Member.ARROW), 0, DOWN_ARROW, 1)
	_flash = marks.add(marks.cells(Member.FLASH), 0, FLASH, 2)
	for sprite: Gen4Sprite in [_up, _down, _flash]:
		sprite.speed = 1.0
	hide()


func _cells(number: int) -> Gen4Cells:
	var member: int = int(Gen4SummaryRules.ribbon(_marks.data.gen4_files(), number)["member"])
	return Gen4Cells.open(_marks.data.gen4_files(), Gen4SummaryMarks.ARCHIVE, member, Member.RIBBON + 1, Member.RIBBON)


static func _spot(place: int) -> Vector2i:
	return FIRST + Vector2i(place % Gen4SummaryRules.RIBBONS_ACROSS, place / Gen4SummaryRules.RIBBONS_ACROSS) * APART


func hide() -> void:
	for sprite: Gen4Sprite in _ribbons + ([_cursor, _up, _down, _flash] as Array[Gen4Sprite]):
		sprite.visible = false


func show_page() -> void: ## The first twelve, with nothing on them.
	hide()
	at = Vector2i.ZERO
	_marks.surface.sprite_colours.load(_marks.data.gen4_files(), Gen4SummaryMarks.ARCHIVE, Member.COLOURS, Gen4SummaryMarks.Row.SHARED, 5)
	_draw(PLACES)


func _draw(places: int) -> void:
	var files: Gen4Files = _marks.data.gen4_files()
	for place: int in PLACES:
		var index: int = at.y * Gen4SummaryRules.RIBBONS_ACROSS + place
		_ribbons[place].visible = place < places and index < owned.size()
		if _ribbons[place].visible:
			_ribbons[place].show_cells(_cells(owned[index]))
			Gen4SummaryMarks.paint(_ribbons[place], Gen4SummaryMarks.Row.SHARED + int(Gen4SummaryRules.ribbon(files, owned[index])["row"]))


func look() -> void: ## The frame comes on.
	_cursor.visible = true
	_flash.visible = true
	_flash.play(0, true)
	_show_cursor()


func move(by: Vector2i) -> bool: ## Whether that led to another.
	var before: Vector2i = at
	at = Gen4SummaryRules.ribbon_moved(at, by, owned.size())
	_show_cursor()
	return at != before


func _show_cursor() -> void:
	_cursor.position = _spot(at.x)
	_draw(Gen4SummaryRules.RIBBONS_ACROSS * 2)
	_up.visible = at.y > 0
	_down.visible = (at.y + 2) * Gen4SummaryRules.RIBBONS_ACROSS < owned.size()


func index() -> int: ## Of the one in the frame, among those owned.
	return at.y * Gen4SummaryRules.RIBBONS_ACROSS + at.x
