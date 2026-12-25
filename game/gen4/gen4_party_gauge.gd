class_name Gen4PartyGauge
extends RefCounted

## One side's row of Poké Balls over its arrow, for the Pokémon it has left (`party_gauge.c`).

enum Ball { NONE, WELL, FAINTED, AILING }

const ARCHIVE: StringName = &"batt_obj"
const SHEETS: Dictionary = {&"diamond": 276, &"platinum": 340, &"heartgold": 340} ## Its cells and animation are the two members after.
const COLOURS: Dictionary = {&"diamond": 74, &"platinum": 110, &"heartgold": 110}
const SEQUENCES: Array = [[6, 3, 5, 4], [6, 0, 2, 1]] ## By [enum Ball], ours then theirs.
const ARROWS: Array[int] = [8, 7]
const ARROW_FROM: Array[int] = [352, -96]
const ARROW_TO: Array[int] = [224, 32]
const HEIGHTS: Array[int] = [120, 56]
const LIFTED: int = 36 ## How much higher in double battles against two trainers.
const BALL_UP: int = 6
const BALL_FROM: Array[int] = [276, -20]
const BALL_TO: Array[int] = [162, 94]
const SPACING: int = 16
const TIGHT: int = 15 ## While they roll past where they belong.
const PAST: int = 6
const WAITS: Vector2i = Vector2i(3, 5) ## Steps a slot, and before the first.
const PACE: int = 18
const ROLL_BACK: int = 6
const LEAVE: int = 12
const ARROW_LEAVE: int = 4
const LEAVE_WAIT: int = 4
const FADE: int = 16
const ORDERS := Vector2i(10, 8) ## The arrow's, and a ball's.
const SOUNDS: Dictionary = {&"arrow": &"SEQ_SE_DP_TB_START", &"ball": &"SEQ_SE_DP_TB_KON", &"empty": &"SEQ_SE_DP_TB_KARA"}

var side: int ## 0 ours, 1 theirs.
var starting: bool
var arrow: Gen4Sprite
var balls: Array[Gen4Sprite] = []
var _page: Gen4Page
var _kinds: Array = []
var _step: int = 0
var _waits: Array[int] = []
var _arrived: int = 0
var _phase: StringName = &"in"
var _fade: int = FADE


func _init(page: Gen4Page, which: int, kinds: Array, at_start: bool, high: bool, row: int) -> void:
	_page = page
	side = which
	starting = at_start
	_kinds = kinds
	var family: StringName = Gen4Layout.family(page.data.id)
	var sheet: int = SHEETS[family]
	page.top.sprite_colours.load(page.files, ARCHIVE, COLOURS[family], row, 1)
	var cells: Gen4Cells = Gen4Cells.open(page.files, ARCHIVE, sheet, sheet + 1, sheet + 2)
	var y: int = HEIGHTS[side] - (LIFTED if high else 0)
	arrow = page.top.sprite(cells, ARROWS[side], Vector2i(ARROW_FROM[side], y), 0, ORDERS.x)
	arrow.row = row
	for slot: int in kinds.size():
		var ball: Gen4Sprite = page.top.sprite(cells, SEQUENCES[side][kinds[slot]], Vector2i(BALL_FROM[side], y - BALL_UP), 0, ORDERS.y)
		ball.row = row
		ball.speed = 0.0
		balls.append(ball)
		_waits.append(WAITS.x * slot + WAITS.y if starting else 0)
	page.sound(SOUNDS[&"arrow"])


func _way() -> int:
	return -1 if side == 0 else 1


func hide(at_start: bool) -> void:
	starting = at_start
	_phase = &"out"
	_step = 0
	for slot: int in _waits.size():
		_waits[slot] = WAITS.x * slot + LEAVE_WAIT


func moving() -> bool:
	return _phase != &"rest" and _phase != &"gone"


func gone() -> bool:
	return _phase == &"gone"


func step() -> void:
	match _phase:
		&"in":
			_come_in()
		&"back":
			_roll_back()
		&"out":
			_go_out()


func _slide(what: Gen4Sprite, goal: int, pace: int) -> bool:
	what.position.x = move_toward(what.position.x, goal, pace)
	return int(what.position.x) == goal


func _come_in() -> void:
	var there: bool = _slide(arrow, ARROW_TO[side], PACE)
	for slot: int in balls.size():
		if _waits[slot] > 0:
			_waits[slot] -= 1
			there = false
			continue
		var goal: int = BALL_TO[side] - _way() * slot * SPACING
		if starting:
			goal = BALL_TO[side] - _way() * slot * TIGHT + _way() * PAST
			balls[slot].advance(1.0)
		if int(balls[slot].position.x) == goal:
			continue
		if not _slide(balls[slot], goal, PACE):
			there = false
		elif starting and side == 0:
			_page.sound(SOUNDS[&"empty" if int(_kinds[slot]) == Ball.NONE else &"ball"])
	if not there:
		return
	_phase = &"back" if starting else &"rest"
	if starting:
		for slot: int in balls.size():
			balls[slot].play(SEQUENCES[1 - side][_kinds[slot]])


func _roll_back() -> void:
	var there: bool = true
	for slot: int in balls.size():
		there = _slide(balls[slot], BALL_TO[side] - _way() * slot * SPACING, ROLL_BACK) and there
		balls[slot].advance(1.0)
	if there:
		_phase = &"rest"
		for ball: Gen4Sprite in balls:
			ball.set_frame(0)


func _go_out() -> void:
	_step += 1
	if starting and _step <= LEAVE_WAIT:
		return
	_fade -= 1
	arrow.modulate.a = float(_fade) / FADE
	if starting:
		arrow.position.x += _way() * ARROW_LEAVE
	for slot: int in balls.size():
		balls[slot].modulate.a = arrow.modulate.a
		if starting and _step > _waits[slot]:
			balls[slot].position.x += _way() * LEAVE
			balls[slot].advance(1.0)
	if _fade <= 0:
		close()


func close() -> void:
	_phase = &"gone"
	for sprite: Gen4Sprite in balls + [arrow]:
		sprite.queue_free()
	balls.clear()
