class_name Gen5MissionMeter
extends RefCounted
## The time left and the score of a Funfest Mission, over the land while nothing else goes on (`field_fmission_info.c`).

const ARCHIVE: StringName = &"field_fmission_info"
enum Motion { DIGIT = 1, COLON, SCORE = 4, CLOCK, SCORE_UP, TIME_UP, FLASH, UNIT }
const COLOURS_ROW: int = 5
const PLANE: int = 1
const SLIDE: int = 8
const FROM := Vector2i(-24, 48) ## How far away the upper and the lower ones come from.
const MARKED_FOR: int = 60
const LAST_SECONDS: int = 10
const TICK: StringName = &"SEQ_SE_DECIDE5"
const RISEN: StringName = &"SEQ_SE_SW_FES_04"
const SCORE_AT := Vector2i(44, 172)
const TIME_AT: Array[Vector2i] = [Vector2i(204, 4), Vector2i(212, 4), Vector2i(225, 4), Vector2i(233, 4)]
const DIGITS: int = 4
const DIGIT_WIDE: int = 8

var _page: Gen5FieldPage
var _cells: Gen4Cells
var _parts: Array[Gen4Sprite] = []
var _places: Array[Vector2i] = []
var _score: Array[Gen4Sprite] = []
var _time: Array[Gen4Sprite] = []
var _risen: Array[Gen4Sprite] = [] ## The marks of a point more,
var _longer: Array[Gen4Sprite] = [] ## and of more time.
var _marked := Vector2i.ZERO ## Steps that they still stay.
var _slides: int = 0
var _seconds: int = -1
var _known := Vector2i.ZERO ## Points and added seconds that were marked.


func _init(page: Gen5FieldPage) -> void:
	_page = page
	_cells = Gen4Cells.open(page.files, ARCHIVE, 1, 2, 3)


func step() -> void:
	var mission: Gen5Funfest = _page.field.funfest
	var shown: bool = mission.running() and mission.on.since >= 0 and _page.field.idle()
	if shown and _parts.is_empty():
		_show(mission.on)
	elif not shown:
		hide()
	if shown:
		_mark(Vector2i(int(mission.on.score), int(mission.on.gained)))
		_tell_score(int(mission.on.score))
		_tell_time(mission.seconds_left())
		_slide()


func hide() -> void:
	for sprite: Gen4Sprite in _parts:
		Gen4Talk.drop(sprite)
	for list: Array in [_parts, _places, _score, _time, _risen, _longer]:
		list.clear()
	_marked = Vector2i.ZERO


func _show(mission: Dictionary) -> void:
	_page.top.sprite_colours.load(_page.files, ARCHIVE, 0, COLOURS_ROW, 1)
	_slides = SLIDE
	_seconds = -1
	_put(Motion.SCORE, Vector2i(0, 168), 2)
	_put(Motion.UNIT + int(mission.unit), Vector2i(80, 180), 1)
	_put(Motion.CLOCK, Vector2i(176, 0), 2)
	_put(Motion.COLON, Vector2i(219, 4), 1, true)
	for index: int in DIGITS:
		_score.append(_put(Motion.DIGIT, SCORE_AT + Vector2i(index * DIGIT_WIDE, 0), 1))
		_time.append(_put(Motion.DIGIT, TIME_AT[index], 1))
	_risen.assign([_put(Motion.FLASH, Vector2i(40, 172), 0, true), _put(Motion.SCORE_UP, Vector2i(104, 180), 2)])
	_longer.assign([_put(Motion.FLASH, Vector2i(208, 4), 0, true), _put(Motion.TIME_UP, Vector2i(104, 4), 2)])


func _put(motion: int, at: Vector2i, order: int, moves: bool = false) -> Gen4Sprite:
	var out: Gen4Sprite = _page.top.sprite(_cells, motion, at, PLANE, order)
	out.row = COLOURS_ROW
	out.speed = Gen4Sprite.SPEED if moves else 0.0
	_parts.append(out)
	_places.append(at)
	return out


func _slide() -> void:
	_slides = maxi(_slides - 1, 0)
	for index: int in _parts.size():
		var from: int = FROM.y if _places[index].y >= Gen4Surface.SIZE.y / 2 else FROM.x
		_parts[index].position = _places[index] + Vector2i(0, from * _slides / SLIDE)


func _mark(now: Vector2i) -> void:
	_marked = (_marked - Vector2i.ONE).max(Vector2i.ZERO)
	if now.x > _known.x:
		_page.sound(RISEN)
		_marked.x = MARKED_FOR
	if now.y > _known.y:
		_marked.y = MARKED_FOR
	_known = now
	for sprite: Gen4Sprite in _risen:
		sprite.visible = _marked.x > 0
	for sprite: Gen4Sprite in _longer:
		sprite.visible = _marked.y > 0


func _tell_score(score: int) -> void:
	var digits: String = str(score).lpad(DIGITS)
	for index: int in DIGITS:
		_score[index].visible = digits[index] != " "
		_score[index].set_frame(int(digits[index]))


func _tell_time(seconds: int) -> void:
	if seconds == _seconds:
		return
	if _seconds >= 0 and seconds in range(1, LAST_SECONDS + 1):
		_page.sound(TICK)
	_seconds = seconds
	var digits: String = "%02d%02d" % [seconds / 60 % 60, seconds % 60]
	for index: int in DIGITS:
		_time[index].set_frame(int(digits[index]))
