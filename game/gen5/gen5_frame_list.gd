class_name Gen5FrameList
extends RefCounted

## `frame_list.c`: framed rows that a page scrolls by buttons, by the bar at their side, by dragging
## them or with a flick, on the lower screen and, if asked, further up over the upper one.
##
## [param how] has `count`, `visible`, `at` and `height` in tiles, `wide` the tiles of a row, `plane` its background,
## `lit` the colours under the cursor, `across` the pixels where the pen finds a row, `bar`, `up` and `down` the areas
## of the rest, `draw` (item, window) and `moved` (item), and for a list that goes on above `upper` (y), which
## answers how much of a row there and of what is behind it is seen, in sixteenths. `riders` (item, above) answers
## the sprites that go with a row, each placed from the row's top, and `pushed` is `lit` while a page flashes it.

enum Told { NONE, SHOWN, MOVED, SCROLLED, PAGED_UP, PAGED_DOWN, TOP, BOTTOM, FIRST, LAST, RAILED, DRAGGED, CHOSEN }
enum State { READY, SCROLLING, RAIL, DRAG, RESTING }

const NOBODY: int = -1
const SPEEDS: Array[int] = [24, 12, 8, 6, 4, 3] ## Pixels each vertical blank, the quickest first.
const SLOWEST: int = 5
const REPEATS_A_SPEED: int = 4
const FLICK_ROWS: Array[int] = [32, 24, 16, 10, 6, 4]
const FLICK_LENGTHS: Array[Array] = [ ## How far the pen has to go for each speed, by how long it was on its last row.
	[16, 8, 6, 4, 4, 4], [32, 16, 8, 6, 4, 1], [64, 40, 32, 16, 8, 1], [96, 80, 64, 48, 32, 1], [112, 96, 80, 64, 48, 1], [128, 112, 96, 80, 64, 1],
]
const HELD_BLANKS: int = 5
const CAUGHT_BLANKS: int = 3
const FLICK_AGAIN: int = 16
const PRINTING: int = 2 ## Vertical blanks that a row which comes in takes to be written, and all waits.
const REST: int = 8
const SHORT_REST: int = 4
const KNOB: int = 8
const RAIL_ROOM: int = 32
const MOVE_SOUND: StringName = &"SEQ_SE_SELECT1"
const DRAG_SOUND: StringName = &"SEQ_SE_SYS_06"

var cursor: int = 0 ## A row of the screen.
var scroll: int = 0 ## The item in the first of them.
var by_pen: bool = false ## The cursor is out of sight then.
var idle: bool = true ## The step began with nothing of its own to do: the page may look at the pad.
var how: Dictionary
var blink: Gen5Blink ## Of the colours under the cursor.
var windows: Array[Dictionary] = [{}, {}] ## By item, on the lower screen and on the upper one.
var riders: Array[Dictionary] = [{}, {}] ## The same, their sprites.
var _page: Gen4Page
var _state: State = State.READY
var _after: State = State.READY
var _speed: int = 0
var _rows: int = 0 ## Still to scroll by.
var _blanks: int = 0 ## Until the row on its way has come.
var _printing: int = 0
var _slip: int = 0 ## How far the rows are from where they belong.
var _loud: bool = false
var _rest: int = 0
var _repeats: int = 0
var _pen: int = NOBODY ## Its height at this vertical blank,
var _pen_last: int = NOBODY ## the last one a drag took note of,
var _pen_from: int = NOBODY ## and the one that it is measured from.
var _grip: int = 0 ## The row that the pen has hold of.
var _strayed: bool = false ## The pen is on another row than that.
var _drift: int = 0
var _pen_blanks: int = 0
var _pulled: bool = false ## The rows are following the pen.
var _flicking: bool = false
var _pace: int = 0 ## Of [constant SPEEDS], that a flick is at.
var _caught: bool = false ## The pen is down on a list that a flick moves,
var _sent_on: bool = false ## or has just left it with a flick of its own.
var _on_rail: bool = false


func _init(page: Gen4Page, setup: Dictionary) -> void:
	_page = page
	how = setup


func open(item: int) -> void: ## With the cursor on [param item].
	var last: int = most()
	scroll = item if item >= int(how.visible) else 0
	cursor = 0 if scroll > 0 else item
	if item > last:
		scroll = last
		cursor = item - last
	refresh()


func moving() -> bool:
	return _state != State.READY


func rows() -> int:
	return mini(how.visible, how.count)


func most() -> int: ## It can be scrolled to.
	return maxi(0, int(how.count) - int(how.visible))


func item() -> int:
	return scroll + cursor


func refresh() -> void: ## Every row drawn anew.
	for above: int in 2:
		for number: int in windows[above].keys():
			drop(number, above)
	_place()
	_light()
	(how.moved as Callable).call(item())


func refresh_riders() -> void:
	for above: int in 2:
		for number: int in windows[above]:
			_drop_riders(number, above)
			_mount(number, above)
	_place()


func drop(number: int, above: int) -> void:
	(windows[above][number] as Node).free()
	windows[above].erase(number)
	_drop_riders(number, above)


func _drop_riders(number: int, above: int) -> void:
	for rider: Gen4Sprite in riders[above].get(number, []):
		rider.free()
	riders[above].erase(number)


func _mount(number: int, above: int) -> void:
	if how.has("riders"):
		var own: Array = (how.riders as Callable).call(number, above == 1)
		for rider: Gen4Sprite in own:
			rider.set_meta(&"at", rider.position)
		riders[above][number] = own


func y_of(number: int, above: bool = false) -> int:
	var height: int = int(how.height) * Nds2d.TILE
	return (how.at as Vector2i).y * Nds2d.TILE + (number - scroll) * height + _slip + (Gen4Surface.SIZE.y if above else 0)


func _place() -> void:
	for above: int in 2 if how.has("upper") else 1:
		var shown: Dictionary = windows[above]
		var height: int = int(how.height) * Nds2d.TILE
		for number: int in shown.keys():
			if y_of(number, above == 1) <= -height or y_of(number, above == 1) >= Gen4Surface.SIZE.y:
				drop(number, above)
		var first: int = scroll - (Gen4Surface.SIZE.y / height + 1) * above - 1
		for number: int in range(maxi(0, first), mini(how.count, first + Gen4Surface.SIZE.y / height + 3)):
			var y: int = y_of(number, above == 1)
			if y > -height and y < Gen4Surface.SIZE.y:
				if not shown.has(number):
					shown[number] = _window(number, above == 1)
					_mount(number, above)
				(shown[number] as Gen4Window).position = Vector2i((how.at as Vector2i).x * Nds2d.TILE, y)
				for rider: Gen4Sprite in riders[above].get(number, []):
					rider.position = Vector2i(rider.get_meta(&"at")) + Vector2i(0, y)
					if above == 1:
						rider.parts = how.upper.call(y)
				if above == 1:
					(shown[number] as Gen4Window).parts = how.upper.call(y)


func _window(number: int, above: bool) -> Gen4Window:
	var screen: Gen4Surface = _page.top if above else _page.bottom
	var out := Gen4Window.new(Vector2i(how.wide, how.height))
	out.palette = screen.colours
	out.z_index = Gen4Surface.plane(how.plane, 1)
	screen.add_child(out)
	(how.draw as Callable).call(number, out)
	out.set_meta(&"row", out.row)
	return out


func light(on: bool) -> void: ## `FrameList_SetRowPalette`, for a page that flashes the row of the cursor.
	var window: Gen4Window = windows[0].get(item())
	if window != null:
		window.row = int(how.get("pushed", how.lit)) if on else int(window.get_meta(&"row"))


func _light() -> void: ## The row of the cursor alone, while there is one.
	for number: int in windows[0]:
		var window: Gen4Window = windows[0][number]
		window.row = int(how.lit) if number == item() and not by_pen and _state in [State.READY, State.RESTING] else int(window.get_meta(&"row"))


func set_cursor(row: int) -> void:
	cursor = row
	_light()
	(how.moved as Callable).call(item())


func show_cursor(on: bool) -> void:
	by_pen = not on
	_light()


func knob(from: int) -> int: ## Where the knob of the bar goes, that was at [param from].
	var area: Rect2i = how.bar
	if _on_rail and _pen != NOBODY:
		return clampi(_pen, area.position.y + KNOB / 2, area.end.y - KNOB / 2)
	var start: int = _knob_at(scroll)
	var end: int = area.end.y if scroll == most() else _knob_at(scroll + 1)
	return from if from >= start and from < end else start


func _knob_at(first: int) -> int:
	var area: Rect2i = how.bar
	return area.position.y + (area.size.y - KNOB) * first / maxi(1, most()) + KNOB / 2


# --- Each vertical blank ------------------------------------------------------------------------------------

func step(pad: Gen4Pad) -> Told: ## Two of them.
	var before: int = _pen
	var now: int = pad.touch.y if pad.touch != Gen4Pad.NO_TOUCH else NOBODY
	_pen = (before + now) / 2 if before != NOBODY and now != NOBODY else now
	var told: Told = _blank(pad, true)
	idle = told == Told.NONE
	if told in [Told.NONE, Told.SHOWN, Told.MOVED, Told.SCROLLED, Told.RAILED, Told.DRAGGED]:
		_pen = now
		var later: Told = _blank(pad, false)
		told = later if idle else told
	_place()
	_light()
	if blink != null:
		blink.step()
	return told


func _blank(pad: Gen4Pad, first: bool) -> Told:
	match _state:
		State.READY:
			var told: Told = _touched(pad) if first else Told.NONE
			return told if told != Told.NONE else _keyed(pad, first)
		State.SCROLLING:
			return Told.SCROLLED if _scroll_on(pad) else Told.NONE
		State.RAIL:
			return Told.RAILED if _follow_rail(pad) else Told.NONE
		State.DRAG:
			return Told.DRAGGED if _follow_pen(_row_under(pad)) else Told.NONE
	if first and not by_pen and pad.hit(PokeButton.A):
		return Told.CHOSEN
	_rest -= 1
	if _rest < 0:
		_state = State.READY
	return Told.NONE


func _row_under(pad: Gen4Pad) -> int:
	var across: Vector2i = how.across
	var y: int = pad.touch.y - (how.at as Vector2i).y * Nds2d.TILE
	var row: int = y / (int(how.height) * Nds2d.TILE)
	return row if pad.touch.x >= across.x and pad.touch.x < across.y and y >= 0 and row < int(how.visible) else NOBODY


func _touched(pad: Gen4Pad) -> Told:
	if not pad.touched:
		return Told.NONE
	var row: int = _row_under(pad)
	if row != NOBODY:
		by_pen = true
		if row >= rows():
			return Told.NONE
		cursor = row
		_moved()
		_take_hold()
		_page.sound(DRAG_SOUND)
		return Told.DRAGGED
	if (how.get("bar", Rect2i()) as Rect2i).has_point(pad.touch) and most() > 0:
		by_pen = true
		_state = State.RAIL
		_on_rail = true
		_page.sound(DRAG_SOUND)
		return Told.RAILED
	for way: StringName in [&"up", &"down"]:
		if (how.get(way, Rect2i()) as Rect2i).has_point(pad.touch):
			by_pen = true
			return _turn_page(-1 if way == &"up" else 1, _rest)
	return Told.NONE


func _keyed(pad: Gen4Pad, first: bool) -> Told:
	var again: bool = [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT].any(func(key: int) -> bool: return pad.down(key))
	if first and by_pen and (again and not pad.pressed.is_empty() or [PokeButton.A, PokeButton.L, PokeButton.R].any(pad.hit)):
		by_pen = false
		return _rest_with(Told.SHOWN, REST)
	if not again:
		_repeats = 0
	for way: int in [-1, 1]:
		if pad.down(PokeButton.UP if way < 0 else PokeButton.DOWN):
			by_pen = false
			return _go(way)
	for way: int in [-1, 1]:
		if pad.down(PokeButton.LEFT if way < 0 else PokeButton.RIGHT):
			by_pen = false
			return _turn_page(way, SHORT_REST)
	if first and pad.hit(PokeButton.A):
		return Told.CHOSEN
	for way: int in [-1, 1]:
		if first and pad.hit(PokeButton.L if way < 0 else PokeButton.R):
			by_pen = false
			return _jump(way)
	return Told.NONE


func _go(way: int) -> Told:
	if cursor + way >= 0 and cursor + way < rows():
		cursor += way
		return _rest_with(Told.MOVED, REST)
	if _room(way) == 0:
		return Told.NONE
	_rest = 0
	_repeats = mini(_repeats + 1, REPEATS_A_SPEED * SLOWEST)
	_start(way * SPEEDS[SLOWEST - _repeats / REPEATS_A_SPEED], 1, State.RESTING)
	return Told.SCROLLED


func _turn_page(way: int, rest: int) -> Told:
	var last: int = 0 if way < 0 else rows() - 1
	var room: int = _room(way)
	if room == 0:
		if cursor == last:
			return Told.NONE
		cursor = last
		return _rest_with(Told.TOP if way < 0 else Told.BOTTOM, rest)
	if room < rows():
		cursor = last
	_rest = rest
	_start(way * SPEEDS[0], mini(room, rows()), State.RESTING, false)
	_page.sound(MOVE_SOUND)
	return Told.PAGED_UP if way < 0 else Told.PAGED_DOWN


func _jump(way: int) -> Told:
	var last: int = 0 if way < 0 else rows() - 1
	if cursor == last and _room(way) == 0:
		return Told.NONE
	cursor = last
	scroll = 0 if way < 0 else most()
	refresh()
	_page.sound(MOVE_SOUND)
	return Told.FIRST if way < 0 else Told.LAST


func _rest_with(told: Told, blanks: int) -> Told:
	_page.sound(MOVE_SOUND)
	_rest = blanks
	_state = State.RESTING
	if blink != null:
		blink.turn = 0
	_moved()
	return told


func _moved() -> void:
	(how.moved as Callable).call(item())


func _room(way: int) -> int:
	return scroll if way < 0 else most() - scroll


# --- On its way ---------------------------------------------------------------------------------------------

func _start(speed: int, count: int, after: State, loud: bool = true) -> void:
	_speed = speed
	_rows = count
	_blanks = 0
	_after = after
	_loud = loud
	_state = State.SCROLLING


func _scroll_on(pad: Gen4Pad) -> bool:
	if _printing > 0:
		_printing -= 1
		return true
	if _after == State.DRAG and _flicking:
		_watch(_row_under(pad))
	if _blanks == 0:
		if _rows == 0 and not _pull_further(_row_under(pad)) or _after == State.DRAG and not _slow_down(_row_under(pad)):
			_pen_last = _pen
			_pen_from = _pen
			_pulled = false
			_caught = false
			_state = _after
			return false
		_next_row()
	_slip -= _speed
	_blanks -= 1
	return true


func _next_row() -> void:
	var way: int = signi(_speed)
	_blanks = int(how.height) * Nds2d.TILE / absi(_speed)
	_rows -= 1
	scroll += way
	_slip += way * int(how.height) * Nds2d.TILE
	_printing = PRINTING
	_moved()
	if _loud:
		_page.sound(DRAG_SOUND if _after in [State.RAIL, State.DRAG] else MOVE_SOUND)


func _pull_further(row: int) -> bool: ## A drag goes on without a stop where the pen has gone on.
	if row == NOBODY or not _pulled or (row - _grip) * _drift >= 0:
		return false
	_pulled = false
	_rows = mini(absi(_grip - row), _room(_speed))
	_grip = row
	return _rows > 0


func _slow_down(row: int) -> bool: ## Whether what a drag or a flick began goes on by one more row.
	if not _flicking:
		cursor = clampi(cursor - signi(_speed), 0, rows() - 1)
		return true
	if _sent_on:
		_sent_on = false
		_flick()
	if _caught and _pen_blanks == CAUGHT_BLANKS:
		cursor = row if row != NOBODY else cursor
		_take_hold()
		_moved()
		return false
	if _rows == 1 and _pace < SPEEDS.size():
		_pace += 1
		if _pace < SPEEDS.size():
			_speed = signi(_speed) * SPEEDS[_pace]
			_rows = mini(FLICK_ROWS[_pace], _room(_speed))
	return true


func _watch(row: int) -> void: ## The pen that comes down on moving rows stops them, or sends them on.
	if not _caught:
		if row != NOBODY and not _sent_on:
			cursor = mini(row, rows() - 1)
			_caught = true
			_pen_blanks = 0
			_pen_last = _pen
			_pen_from = _pen
	elif row != NOBODY:
		if _pen_blanks < CAUGHT_BLANKS:
			_pen_last = _pen
			_pen_blanks += 1
	elif absi(_pen_from - _pen_last) >= FLICK_AGAIN:
		_drift = _pen_from - _pen_last
		_pen_blanks = 0
		_caught = false
		_sent_on = true


# --- The bar and the pen ------------------------------------------------------------------------------------

func _follow_rail(pad: Gen4Pad) -> bool:
	var area: Rect2i = how.bar
	if not area.grow_individual(0, RAIL_ROOM, 0, RAIL_ROOM).has_point(pad.touch):
		_on_rail = false
		_state = State.READY
		return false
	var goal: int = clampi(_pen - area.position.y - KNOB / 2, 0, area.size.y - KNOB) * most() / (area.size.y - KNOB)
	var away: int = mini(absi(scroll - goal), int(how.visible) + 1)
	if away > 0:
		var way: int = signi(goal - scroll)
		scroll = goal - way * away
		_start(way * SPEEDS[0], away, State.RAIL)
	return true


func _take_hold() -> void: ## Of the row of the cursor.
	_grip = cursor
	_strayed = false
	_flicking = false
	_pen_blanks = 0
	_pen_last = _pen
	_pen_from = _pen
	_state = State.DRAG


func _follow_pen(row: int) -> bool:
	if row == NOBODY:
		var strayed: bool = _strayed
		_strayed = false
		if strayed:
			return _flick()
		_drift = _pen_from - _pen_last
		_pen_blanks = 0
		if _flick():
			return true
		_flicking = false
		_state = State.READY
		return false
	if not _strayed:
		if row != _grip:
			_drift = _grip - row
			_pen_blanks = 0
			_strayed = true
		_pen_from = _pen_last
		_pen_last = _pen
	elif _pen_blanks == HELD_BLANKS:
		_pen_blanks = 0
		_strayed = false
		_pulled = _pull_to(row)
	else:
		_pen_last = _pen
		_pen_blanks += 1
	return true


func _pull_to(row: int) -> bool: ## Slowly to the next row, quicker the further it is.
	var away: int = _grip - row
	if away == 0 or away * _drift < 0 or _room(away) == 0:
		return false
	_flicking = false
	_start(signi(away) * SPEEDS[maxi(0, 4 - absi(away))], mini(absi(away), _room(away)), State.DRAG)
	_grip = row
	return true


func _flick() -> bool:
	var way: int = _pen_from - _pen_last
	if way == 0 or way * _drift < 0 or _room(way) == 0:
		return false
	for pace: int in SPEEDS.size():
		if absi(way) >= int(FLICK_LENGTHS[_pen_blanks][pace]):
			_pace = pace
			_start(signi(way) * SPEEDS[pace], mini(FLICK_ROWS[pace], _room(way)), State.DRAG)
			_flicking = true
			_pen_blanks = 0
			return true
	return false
