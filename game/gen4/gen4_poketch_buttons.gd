class_name Gen4PoketchButtons
extends RefCounted
## The areas of the lower screen the pen presses (`poketch_button.c`). [method step] tells of one button a step, the
## first with news; [member button], [member event] and [member pen] stay as they were until the next.

enum Event { NONE, TOUCH, DRAG, TAP, DOUBLE_TAP, TIMER, LATER_TIMER, REPEAT } ## `DRAG`: the pen slid off it.
enum Pen { UP, DOWN, SAME } ## What became of the pen over the button.
enum Stage { IDLE, PRESSED, LIFTED, AGAIN, SPENT }

class Zone:
	extends RefCounted

	var area: Rect2i
	var radius: int = 0 ## Of a circle about [member area]'s position.
	var stage: Stage = Stage.IDLE
	var under: bool = false
	var time: int = 0
	var timers: Array[int] = [0, 0] ## Steps after which it tells of being held, 0 for never.
	var repeat: int = 0
	var double_tap: int = 0 ## Steps a second tap may take, during which the first is not told.

	func holds(pen: Vector2i) -> bool:
		return area.has_point(pen) if radius == 0 else (pen - area.position).length_squared() < radius * radius

	func turn(to: Stage) -> void:
		stage = to
		time = 0


var button: int = 0
var event: Event = Event.NONE
var pen: Pen = Pen.SAME
var _buttons: Array[Zone] = []


func add(left: int, top: int, right: int, bottom: int) -> Zone: ## The right and bottom edges are not part of it.
	var out := Zone.new()
	out.area = Rect2i(left, top, right - left, bottom - top)
	_buttons.append(out)
	return out


func add_circle(centre: Vector2i, radius: int) -> Zone:
	var out := Zone.new()
	out.area = Rect2i(centre, Vector2i.ZERO)
	out.radius = radius
	_buttons.append(out)
	return out


func spend(index: int) -> void: ## `PoketchButtonManager_ResetButtonState`: deaf until the pen leaves it.
	_buttons[index].turn(Stage.SPENT)


func under(index: int) -> bool:
	return _buttons[index].under


func take() -> Event: ## [member event], which is then forgotten.
	var out: Event = event
	event = Event.NONE
	return out


func took(what: Event) -> bool: ## The same, only if it is [param what].
	if event != what:
		return false
	event = Event.NONE
	return true


func step(pad: Gen4Pad) -> bool: ## `PoketchButtonManager_Update`: whether there was news.
	var told: bool = false
	for index: int in _buttons.size():
		var one: Zone = _buttons[index]
		var before: bool = one.under
		one.under = pad.touch != Gen4Pad.NO_TOUCH and (before or pad.touched) and one.holds(pad.touch)
		var news: Event = _step_button(one, pad)
		if not told and (news != Event.NONE or one.under != before):
			told = true
			button = index
			event = news
			pen = Pen.SAME if one.under == before else (Pen.DOWN if one.under else Pen.UP)
	return told


func _step_button(one: Zone, pad: Gen4Pad) -> Event:
	match one.stage:
		Stage.IDLE:
			if one.under and pad.touched:
				one.turn(Stage.PRESSED)
				return Event.TOUCH
		Stage.PRESSED:
			return _hold(one, pad)
		Stage.LIFTED:
			one.time += 1
			if one.time > one.double_tap:
				one.turn(Stage.IDLE)
				return Event.TAP
			if one.under and pad.touched:
				one.turn(Stage.AGAIN)
				return Event.DOUBLE_TAP
		_:
			if not one.under:
				one.turn(Stage.IDLE)
	return Event.NONE


func _hold(one: Zone, pad: Gen4Pad) -> Event:
	one.time += 1
	if one.under:
		for index: int in one.timers.size():
			if one.timers[index] == one.time:
				return Event.TIMER + index as Event
		if one.repeat != 0 and one.time >= one.repeat:
			one.time = 0
			return Event.REPEAT
	elif pad.touch != Gen4Pad.NO_TOUCH:
		one.turn(Stage.IDLE)
		return Event.DRAG
	elif one.double_tap != 0:
		one.stage = Stage.LIFTED
	else:
		one.turn(Stage.IDLE)
		return Event.TAP
	return Event.NONE
