class_name Gen5MusicalStage
extends RefCounted

## A Musical while it is on (`sta_acting.c`): where its performers, lights and curtain are, whom one looks at, and the props in the performers' hands.

signal heard(id: StringName)
signal sang(id: int) ## 0: nothing any more.
signal appealed(place: int)
signal props_offered(on: bool) ## The player's.

enum When { IN_ITS_SOLO, AFTER_ANOTHER, AT_ITS_TIME }

const NOBODY: int = -1
const OPEN: int = 0xE0
const WIDTH: int = 256 ## That the stage has more than the screen.
const BY_HAND: int = 2
const SPEED: int = 4
const HALF: int = 128
const LIT_FOR: int = 180
const HANDS: Array[int] = [7, 8]
const NEVER: int = 0
const IN_SOLO: int = 0xFFFD ## Of [member Gen5MusicalPerformer.habit], or about when it happens.
const NOW_AND_THEN: int = 0xFFFE
const OFTEN: int = 0xFFFF
const CHANCES: Dictionary[int, int] = {NOW_AND_THEN: 25, OFTEN: 50}
const LOVED: int = 7 ## Points.
const CHEERS: Array[Array] = [[70, &"SEQ_SE_MSCL_09"], [30, &"SEQ_SE_MSCL_10"], [1, &"SEQ_SE_MSCL_11"]]

var performers: Array[Gen5MusicalPerformer] = []
var own: int
var each: Array ## Points of a prop, by kind.
var curtain: int = 0
var scroll: int = HALF - 1
var heads_for: int = HALF
var led: bool = false ## A script scrolls.
var fixed: bool = false
var lights: Dictionary[int, Vector3] = {}
var lit: int = NOBODY ## Who is in the limelight, for a prop.
var cheered: Array[int] = [] ## Whom the audience looks at,
var gazed_at: int = NOBODY ## or which light.
var looks_again: bool = false ## For one [method tick].
var _opened: bool = false
var _focus: int = NOBODY
var _stale: bool = true
var _lit_for: int = 0
var _lit_hand: int = 0
var _lit_counts: bool = false
var _asked: Dictionary[int, int] = {} ## Whose prop of which hand is to be used,
var _soon: Dictionary[int, Vector2i] = {} ## or will be, in so many frames.


func _init(cast: Array[Gen5MusicalPerformer], own_place: int, points: Array) -> void:
	performers = cast
	own = own_place
	each = points


func tick(way: int = 0) -> void: ## Before the scripts' turn; [param way] is the player's.
	_scroll(way)
	_use_props()


func settle() -> void: ## After it.
	looks_again = _stale
	if _stale:
		_look()
	_stale = false


func light(number: int, at: Vector3) -> void:
	lights[number] = at
	_stale = true


func put_out(number: int) -> void:
	lights.erase(number)
	_stale = true


func focus(place: int) -> void:
	_focus = place
	_stale = true


func appeal(place: int) -> void:
	heard.emit(&"SEQ_SE_MSCL_20")
	appealed.emit(place)


func points_of(place: int) -> int:
	return performers[place].points + performers[place].bonus


func best() -> int: ## The last of those with the most points.
	var points: Array = range(performers.size()).map(points_of)
	return points.rfind(points.max())


func applaud() -> void:
	var least: int = range(performers.size()).map(points_of).min()
	for row: Array in CHEERS:
		if least >= row[0]:
			heard.emit(row[1])
			return


func _look() -> void:
	gazed_at = NOBODY
	if lit != NOBODY:
		cheered = [lit]
	elif _focus != NOBODY:
		cheered = [_focus]
	elif lights.size() == 1:
		cheered = []
		gazed_at = lights.keys()[0]
	else:
		var most: int = points_of(best())
		cheered.assign(range(performers.size()).filter(func(place: int) -> bool: return points_of(place) == most))


func _scroll(way: int) -> void:
	if way != 0:
		heads_for = clampi(heads_for + way * BY_HAND, 0, WIDTH)
	elif not led and not fixed and _opened:
		var followed: int = lit if lit != NOBODY else _focus if _focus != NOBODY else own
		heads_for = clampi(int((lights[gazed_at] if gazed_at != NOBODY and lights.has(gazed_at) else performers[followed].at).x) - HALF, 0, WIDTH)
	scroll = int(move_toward(scroll, heads_for, SPEED))
	_opened = _opened or curtain == OPEN


func use(place: int, hand: int) -> void:
	_asked[place] = hand


func is_using(place: int) -> bool:
	return performers[place].used != null or _asked.has(place)


func _use_props() -> void:
	for place: int in _soon.keys():
		_soon[place].x -= 1
		if _soon[place].x == 0:
			use(place, _soon[place].y)
			_soon.erase(place)
	var hands: Dictionary[int, int] = _asked.duplicate()
	for place: int in hands:
		performers[place].use(hands[place])
		_asked.erase(place)
		tempt(When.AFTER_ANOTHER, place)
	if not hands.is_empty():
		_lit_counts = lit == NOBODY
		_lit_for = LIT_FOR
		lit = hands.keys().pick_random()
		_lit_hand = hands[lit]
		_stale = true
	if _lit_for > 0:
		_lit_for -= 1
		if _lit_for == 0:
			_leave_limelight()


func _leave_limelight() -> void:
	if _lit_counts:
		var points: int = each[performers[lit].kind_at(_lit_hand)]
		performers[lit].bonus += points
		performers[lit].liked.append(_lit_hand)
		heard.emit(&"SEQ_SE_MSCL_10" if points >= LOVED else &"SEQ_SE_MSCL_11")
	lit = NOBODY
	_stale = true


func tempt(why: When, about: int = NOBODY) -> void: ## The others to use a prop of theirs (`StageActing_SetNpcItemTiming`).
	for place: int in performers.size():
		var hands: Array = HANDS.filter(performers[place].has_ready)
		if place != own and not is_using(place) and not _soon.has(place) and not hands.is_empty():
			var frames: int = _frames_to(why, performers[place].habit, place == about)
			if frames > 0:
				_soon[place] = Vector2i(frames, hands.pick_random())


static func _frames_to(why: When, habit: int, itself: bool) -> int: ## 0: it does not.
	match why:
		When.IN_ITS_SOLO:
			return randi_range(30, 59) if habit == IN_SOLO and itself else 0
		When.AFTER_ANOTHER:
			return randi_range(60, 119) if randi_range(0, 99) < CHANCES.get(habit, 0) else 0
	return maxi(habit + randi_range(-60, 60), 0) if habit != NEVER and habit < IN_SOLO else 0
