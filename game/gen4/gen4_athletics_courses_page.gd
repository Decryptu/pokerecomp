class_name Gen4AthleticsCoursesPage
extends Gen4AthleticsPage

## The Solidarity Room's screen (overlay 99): the best of each of the five courses, its medal sliding in as it is chosen.

const DIGITS_BIG: Array[int] = [21, 20, 22, 23]
const FIRST_MAPS := Vector2i(63, 69)
const FAR: int = 256
const BUTTONS: Array[Vector2i] = [Vector2i(208, 16), Vector2i(240, 48), Vector2i(208, 80), Vector2i(240, 112), Vector2i(208, 144), RETURN_AT]
const BUTTON_REACH: int = 16
const RETURN: int = 5 ## The place after the courses.
const TEAM_AT: Array[Vector2i] = [Vector2i(96, 64), Vector2i(56, 104), Vector2i(136, 104)]
const TEAM_ORDERS: Array[int] = [2, 1, 1]
const TOTAL_AT := Vector2i(120, 152)
const SHADED: int = 15 ## Sixteenths of what lies over the medal.
const TOP_TOTAL_AT := Vector2i(208, 149)
const SPARKS: Array[Vector2i] = [Vector2i(128, 56), Vector2i(40, 96), Vector2i(128, 152)] ## Behind the medal's rim.
const FIRST_SPARK: int = 10
const ICONS_AT: Array[Vector2i] = [Vector2i(16, 128), Vector2i(24, 152), Vector2i(32, 176)]
const PLACES: int = 3
const PACE := Vector2i(2, 4) ## Of a held button: every two steps, after four.
enum Box { TITLE, MEDAL, RETURN, COURSE, NEXT, EVENTS, SCORES = 8, BONUS = 11, BONUS_SCORE, POINTS, TEAM }
enum Entry { RETURN, POINTS, TITLE, COURSE, MEDAL, FOR_ONE, FOR_TWO, BONUS, SCORE, NO_SCORE, EVENT }
const WINDOWS: Array[Array] = [
	[0, 0, 0, 14, 2], [0, 0, 22, 14, 2], [0, 25, 21, 6, 2], [6, 7, 0, 18, 2], [6, 2, 2, 28, 2], [6, 3, 6, 14, 2], [6, 3, 8, 14, 2], [6, 3, 10, 14, 2],
	[6, 22, 6, 8, 2], [6, 22, 8, 8, 2], [6, 22, 10, 8, 2], [6, 7, 12, 14, 2], [6, 22, 12, 8, 2], [6, 26, 22, 6, 2], [6, 4, 16, 12, 2], [6, 5, 19, 12, 2], [6, 6, 22, 12, 2],
]

var _at: int = 0
var _forward: bool = false
var _drawing: bool = true ## The course is drawn on the next step.
var _sliding: bool = false
var _plates: Array[Gen4Layer] = []
var _shades: Array[Gen4LayerShade] = []
var _cursor: Gen4Sprite
var _team: Array[Gen4Sprite] = []
var _total: Array[Gen4Sprite] = []
var _sparks: Array[Gen4Sprite] = []
var _top_total: Array[Gen4Sprite] = []
var _icons: Array[Gen4Sprite] = []


func _dress() -> void:
	bottom.colours.load(files, GRAPHICS, 30)
	bottom.colours.load(files, GRAPHICS, 36, 15, 1)
	top.colours.load(files, GRAPHICS, 33)
	top.colours.load(files, GRAPHICS, 39, 15, 1)
	ground(0, 0)
	ground(1, 3, 31, 32)
	ground(3, 1, 37, 38)
	ground(4, 3, 34, 35)
	ground(6, 0)
	ground(7, 1, 40, 41)
	for row: Array in [[2, 62, 3], [5, 68, 7]]:
		var plate: Gen4Layer = ground(row[0], 2, row[1])
		plate.resize(64, 32)
		_plates.append(plate)
		_shades.append(Gen4LayerShade.new(ground(row[2], 1), plate, SHADED))
	windows(WINDOWS)
	put(Box.TITLE, say(Entry.TITLE), 1)
	centre(Box.RETURN, say(Entry.RETURN), Gen4Font.BUTTONS)
	put(Box.BONUS, say(Entry.BONUS))
	_open_sprites()


func _open_sprites() -> void:
	_cursor = piece(bottom, MARKS, Mark.CURSOR, BUTTONS[0], 3, 2)
	for course: int in Gen4Athletics.COURSES:
		var grade: int = athletics.grade(course)
		if athletics.total(course) > 0:
			piece(bottom, MEDALS, course, BUTTONS[course], 3, 2, course)
		if grade > 0:
			piece(bottom, MARKS, grade * 3 - 1 + course % 2, BUTTONS[course], 3, 1)
	for index: int in Gen4Athletics.TEAM:
		_team.append(bottom.sprite(Gen4Pics.icon(data, 0), 0, TEAM_AT[index], 0, TEAM_ORDERS[index]))
		_total.append(piece(bottom, DIGITS_BIG, 0, TOTAL_AT - Vector2i(index * STAR_STEP, 0), 0, 1))
		_top_total.append(piece(top, DIGITS, 0, TOP_TOTAL_AT - Vector2i(index * STAR_STEP * 2, 0), 0, 1))
		_icons.append(icon(top, ICONS_AT[index], 0, 1, true))
		_sparks.append(piece(bottom, DIGITS_BIG, FIRST_SPARK + index, SPARKS[index]))
	_show_plate(false)


func _answer(pad: Gen4Pad) -> void:
	if _chosen(pad) and not _sliding:
		turn_back()


func step(pad: Gen4Pad) -> void:
	_slide()
	if _drawing:
		_drawing = false
		_sliding = true
		_draw_course()
	for shade: Gen4LayerShade in _shades:
		shade.follow()
	pad.repeat_every(PACE.x, PACE.y)
	super(pad)


func _slide() -> void:
	if not _sliding:
		return
	var at: int = _plates[0].scroll.x
	at = at >> 2 if at >> 2 != at else 0
	for plate: Gen4Layer in _plates:
		plate.scroll.x = at
	for index: int in PLACES:
		_team[index].position = Vector2(TEAM_AT[index] - Vector2i(at, 0))
		_total[index].position = Vector2(TOTAL_AT - Vector2i(index * STAR_STEP + at, 0))
	_sliding = at != 0


func _show_plate(on: bool) -> void:
	for sprite: Gen4Sprite in _team + _total + _sparks:
		sprite.visible = on


func _draw_course() -> void:
	var course: int = mini(_at, RETURN - 1)
	var record: Dictionary = athletics.course(course)
	for plate: int in _plates.size():
		if record.is_empty():
			_plates[plate].clear()
			continue
		_plates[plate].load_map(files, GRAPHICS, FIRST_MAPS[plate] + course)
		_plates[plate].scroll.x = -FAR if _forward else FAR
	put(Box.MEDAL, say(Entry.MEDAL, {0: medal_name(course)}), 1)
	centre(Box.COURSE, say(Entry.COURSE, {0: course_name(course)}))
	if athletics.reached_goals():
		var grade: int = athletics.grade(course)
		centre(Box.NEXT, say(Entry.FOR_ONE + grade) if grade < 2 else "")
	_write_scores(course, record)
	_show_record(record)


func _write_scores(course: int, record: Dictionary) -> void:
	var rest: int = int(record.get("total", 0))
	for index: int in Gen4Athletics.TEAM:
		var event: int = Gen4Athletics.EVENTS_OF[course][index]
		put(Box.EVENTS + index, say(Entry.EVENT, {0: str(index + 1), 1: event_name(event)}))
		put(Box.SCORES + index, say(Entry.NO_SCORE) if record.is_empty() else say(Entry.SCORE, {0: padded(int(record["scores"][index]), PLACES)}))
		rest -= 0 if record.is_empty() else int(record["scores"][index])
		put(Box.TEAM + index, "" if record.is_empty() else species_name(int(record["mons"][index]["species"])))
	put(Box.BONUS_SCORE, say(Entry.NO_SCORE) if record.is_empty() else say(Entry.SCORE, {0: padded(rest, PLACES)}))
	put(Box.POINTS, "" if record.is_empty() else say(Entry.POINTS))


func _show_record(record: Dictionary) -> void:
	_show_plate(not record.is_empty())
	var left: int = int(record.get("total", 0))
	for index: int in PLACES:
		_top_total[index].visible = not record.is_empty()
		_icons[index].visible = not record.is_empty()
		_top_total[index].play(left % 10)
		_total[index].play(left % 10)
		left /= 10
		if record.is_empty():
			continue
		var mon: Dictionary = record["mons"][index]
		picture(_team[index], int(mon["species"]), int(mon["form"]), int(mon["gender"]), int(mon["shiny"]) != 0, int(mon["personality"]))
		if _plates[0].scroll.x != 0:
			_team[index].position.x = TEAM_AT[index].x - _plates[0].scroll.x
			_total[index].position.x = TOTAL_AT.x - index * STAR_STEP - _plates[0].scroll.x
		change_icon(_icons[index], int(mon["species"]), int(mon["form"]))


func _chosen(pad: Gen4Pad) -> bool: ## Whether it is time to go back.
	var was: int = _at
	if pad.hit(PokeButton.B):
		return true
	if pad.touched:
		if pad.touched_in(RETURN_AREA):
			_at = RETURN
			_point(was)
			return true
		_touch(pad.touch)
	elif pad.again(PokeButton.RIGHT) or pad.again(PokeButton.DOWN):
		_go(1)
	elif pad.again(PokeButton.LEFT) or pad.again(PokeButton.UP):
		_go(-1)
	elif pad.hit(PokeButton.A) and _at == RETURN:
		return true
	_point(was)
	return false


func _touch(at: Vector2i) -> void:
	for course: int in Gen4Athletics.COURSES:
		if BUTTONS[course].distance_squared_to(at) < BUTTON_REACH * BUTTON_REACH:
			_forward = course > _at
			_at = course
			_cursor.play(Mark.CURSOR_TOUCHED)
			sound(SOUND)
			return


func _go(by: int) -> void:
	if clampi(_at + by, 0, RETURN) != _at:
		_at += by
		_forward = by > 0
		sound(SOUND)


func _point(was: int) -> void: ## Where the cursor is now, and the course drawn anew for another.
	if _at == was:
		return
	_cursor.position = Vector2(BUTTONS[_at])
	if _at == RETURN:
		_cursor.play(Mark.RETURN)
	elif _cursor.sequence != Mark.CURSOR_TOUCHED:
		_cursor.play(Mark.CURSOR)
	if was != RETURN or _at != RETURN - 1:
		_show_plate(false)
		_drawing = true
