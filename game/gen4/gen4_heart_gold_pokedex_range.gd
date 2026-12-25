class_name Gen4HeartGoldPokedexRange
extends Gen4HeartGoldPokedexQuery

## The two pages of Johto's search with a ruler, for the least and the most a species is high or weighs
## (`PokedexApp_MainSeq_38` to `_50`): plates drawn by the pen, or sent along by arrows that go faster
## the longer they are held. [member asked] is `&"form"` once it is left.

const Asked := Gen4HeartGoldPokedexOrder.Asked
const LAST: int = Gen4HeartGoldPokedexOrder.LAST
enum { MOST, LEAST, OK, CANCEL }
const MAPS: Array[int] = [65, 66] ## Of the heights and of the weights, as all that follows.
const LINES: Array[int] = [20, 19]
const TITLES: Array[Array] = [[2, 3, 1, 5, 2, 2], [2, 1, 1, 6, 2, 2]]
const FIRST_TITLE: int = 29
const VALUES: Array[Array] = [[[2, 19, 1, 7, 2, 2], [2, 10, 1, 7, 2, 2]], [[2, 19, 1, 9, 2, 2], [2, 8, 1, 9, 2, 2]]] ## The most, then the least.
const PLATE_SHAPES: Array[Array] = [[67, 68], [41, 42]]
const PLATE_ROWS: Array[int] = [68, 132]
const DIGIT_ROWS: Array[int] = [64, 136]
const DIGITS: Array[Array] = [[-20, -12, 4, 12], [-20, -12, -4, 4, 20]]
const FIRST_DIGIT: int = 43
const POINTER_ROWS: Array[int] = [60, 132]
const POINTER_SHAPES: Array[int] = [62, 62, 35, 35]
const ZERO: int = 52 ## Where on the screen the ruler starts.
const BARS: Array[Rect2i] = [Rect2i(26, 46, 204, 28), Rect2i(26, 118, 204, 28)]
const ARROW_BOXES: Array[Rect2i] = [Rect2i(230, 49, 16, 22), Rect2i(10, 49, 16, 22), Rect2i(230, 121, 16, 22), Rect2i(10, 121, 16, 22)] ## Right and left of the most, then of the least.
const ARROWS: Array[Vector2i] = [Vector2i(238, 60), Vector2i(18, 60), Vector2i(238, 132), Vector2i(18, 132)]
enum Arrow { RIGHT = 53, LEFT = 56 } ## The pressed one follows each, then the one that leads nowhere.
const NEIGHBOURS: Array[Array] = [[2, 1, 0, 0], [0, 130, 1, 1], [1, 0, 3, 3], [1, 0, 2, 2]]
const PACES: Array[int] = [1, 8, 16, 32]
const PACE: int = 8 ## Steps after which a held arrow goes faster.
const WORDS: Array[int] = [39, 0, 40]

var _which: int ## 0 for heights, 1 for weights.
var _least: int ## Its [enum Gen4HeartGoldPokedexOrder.Asked]; the most follows.
var _before: Array[int]
var _steps: Array[Vector2i]
var _values: Array[Gen4Window] = []
var _plates: Array[Gen4Sprite] = []
var _digits: Array[Array] = [[], []]
var _arrows: Array[Gen4Sprite] = []
var _drawn: int = -1 ## The plate under the pen, and where it was.
var _was: int = 0
var _pressed: int = -1
var _held: int = 0


func _init(page: Gen4HeartGoldPokedexPage, weights: bool) -> void:
	super(page)
	_which = int(weights)
	_least = Asked.LIGHTEST if weights else Asked.SHORTEST
	_before = order.wanted.duplicate()
	_steps = Gen4HeartGoldPokedexOrder.steps(data.gen4_files())
	cursor = Gen4HeartGoldPokedexCursor.new(BARS + ([Gen4HeartGoldPokedexCursor.OK_BOX, Gen4HeartGoldPokedexCursor.CANCEL_BOX] as Array[Rect2i]), NEIGHBOURS)


func open() -> void:
	set_up(LINES[_which], Strip.PAGE, WORDS)
	bottom.background(2, Gen4HeartGoldPokedexCriteria.TILES, MAPS[_which], 2)
	bottom.print_in(TITLES[_which], bottom.say(FIRST_TITLE + _which), int(TITLES[_which][3]) * Nds2d.TILE / 2)
	for at: Vector2i in ARROWS:
		_arrows.append(bottom.button(Arrow.RIGHT, at, 35, 2))
	for end: int in 2:
		_values.append(bottom.window(VALUES[_which][end]))
		_plates.append(bottom.button(PLATE_SHAPES[_which][end], Vector2i(ZERO, PLATE_ROWS[end]), 30, 2))
		for across: int in DIGITS[_which]:
			_digits[end].append(bottom.button(FIRST_DIGIT, Vector2i(ZERO + across, DIGIT_ROWS[end]), 20, 2, 0))
		_show(end)
	_point()


func _asked_at(end: int) -> int:
	return _least + int(end == MOST)


func _show(end: int, across: int = -1) -> void:
	var step_at: int = order.wanted[_asked_at(end)]
	var x: int = across if across >= 0 else ZERO + step_at
	_plates[end].position.x = x
	var shown: Array[int] = digits(_which == 1, _steps[step_at])
	for index: int in shown.size():
		var digit: Gen4Sprite = _digits[end][index]
		digit.visible = shown[index] >= 0
		digit.position.x = x + int(DIGITS[_which][index])
		if digit.visible:
			digit.play(FIRST_DIGIT + shown[index])
	Gen4HeartGoldPokedexCriteria.put(bottom, _values[end], Gen4HeartGoldPokedexCriteria.value(bottom, order, _asked_at(end)), int(VALUES[_which][end][3]) * Nds2d.TILE / 2)
	_show_arrow(end * 2, Arrow.RIGHT, step_at == LAST)
	_show_arrow(end * 2 + 1, Arrow.LEFT, step_at == 0)


func _show_arrow(index: int, shape: int, dead: bool) -> void:
	_arrows[index].play(shape + (2 if dead else 0))


static func digits(weights: bool, step_of: Vector2i) -> Array[int]: ## `ov18_021F38F0`, `ov18_021F39C4`: those of a plate, -1 for one that is not shown.
	if weights:
		var whole: String = "%05d" % Gen4HeartGoldPokedexCriteria.tenths_of_pounds(step_of.y)
		var first: int = 0
		while first < 3 and whole[first] == "0":
			first += 1
		var out: Array[int] = []
		for index: int in whole.length():
			out.append(int(whole[index]) if index >= first else -1)
		return out
	var inches: int = Gen4HeartGoldPokedexCriteria.inches(step_of.x)
	var feet: int = inches / 12
	return [feet / 10 if feet >= 10 else -1, feet % 10, inches % 12 / 10, inches % 12 % 10]


func _point() -> void:
	var at: Vector2i = cursor.boxes[cursor.at].get_center()
	if cursor.at in [MOST, LEAST]:
		at = Vector2i(int(_plates[cursor.at].position.x), POINTER_ROWS[cursor.at])
	point(POINTER_SHAPES[cursor.at], at)


func step(pad: Gen4Pad) -> void:
	if _pressed >= 0:
		_wait_for_arrow()
	elif _drawn >= 0:
		_draw(pad)
	else:
		_choose(pad)
	_point()


func _choose(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.START):
		_leave(true)
		return
	var arrow: int = _arrow_under(pad)
	if arrow >= 0:
		cursor.at = arrow / 2
		_press(arrow)
		return
	_held = 0
	var chosen: int = cursor.step(pad)
	if cursor.moved:
		_sound.call(&"SEQ_SE_GS_ZKN03")
	if chosen in [OK, CANCEL, Gen4HeartGoldPokedexCursor.CANCELLED]:
		_leave(chosen == OK)
	elif chosen >= 0 and cursor.by_pen:
		_drawn = chosen
		_was = order.wanted[_asked_at(chosen)]


func _arrow_under(pad: Gen4Pad) -> int:
	if cursor.at in [MOST, LEAST]:
		if pad.down(PokeButton.RIGHT):
			return cursor.at * 2
		if pad.down(PokeButton.LEFT):
			return cursor.at * 2 + 1
	return ARROW_BOXES.find_custom(func(box: Rect2i) -> bool: return pad.touch != Gen4Pad.NO_TOUCH and box.has_point(pad.touch))


func _press(arrow: int) -> void:
	var limits: Vector2i = _limits(arrow / 2)
	var now: int = order.wanted[_asked_at(arrow / 2)]
	if now == (limits.y if arrow % 2 == 0 else limits.x):
		return
	_sound.call(&"SEQ_SE_GS_ZKN04")
	_pressed = arrow
	_arrows[arrow].play((Arrow.RIGHT if arrow % 2 == 0 else Arrow.LEFT) + 1, true)


func _limits(end: int) -> Vector2i: ## Neither end passes the other.
	return Vector2i(order.wanted[_least], LAST) if end == MOST else Vector2i(0, order.wanted[_least + 1])


func _wait_for_arrow() -> void: ## `ov18_021EAD74`
	if not _arrows[_pressed].finished():
		return
	var end: int = _pressed / 2
	var limits: Vector2i = _limits(end)
	_held = mini(_held + 1, PACE * (PACES.size() - 1))
	var by: int = PACES[_held / PACE] * (1 if _pressed % 2 == 0 else -1)
	order.wanted[_asked_at(end)] = clampi(order.wanted[_asked_at(end)] + by, limits.x, limits.y)
	_pressed = -1
	_show(end)


func _draw(pad: Gen4Pad) -> void: ## `PokedexApp_MainSeq_40` and `_41`
	var wanted: int = _asked_at(_drawn)
	if pad.touch == Gen4Pad.NO_TOUCH:
		if order.wanted[_least] > order.wanted[_least + 1]:
			order.wanted[wanted] = _was
		_show(_drawn)
		_drawn = -1
		return
	var now: int = clampi(pad.touch.x - ZERO, 0, LAST)
	if now != order.wanted[wanted]:
		_sound.call(&"SEQ_SE_GS_ZKN03")
		order.wanted[wanted] = now
		_show(_drawn)


func _leave(kept: bool) -> void:
	_sound.call(&"SEQ_SE_GS_ZKN04" if kept else &"SEQ_SE_GS_GEARCANCEL")
	if not kept:
		order.wanted = _before
	light_part(0 if kept else 2, func() -> void: asked = &"form")
