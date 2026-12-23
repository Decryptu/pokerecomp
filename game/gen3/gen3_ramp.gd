class_name Gen3Ramp
extends RefCounted # A task that moves one number a step at a time, as the scenes' `BLDALPHA` and palette fades do.

var value: int = 0
var done: bool = true
var _goal: int = 0
var _step: int = 1
var _delay: int = 0
var _timer: int = 0
var _before: int = 0


func start(from: int, to: int, delay: int = 0, before: int = 0, step: int = 1) -> void: # [param before] frames first, then [param step] every [param delay] + 1.
	value = from
	done = false
	_goal = to
	_step = step
	_delay = delay
	_timer = delay
	_before = before


func tick() -> void:
	if done:
		return
	if _before > 0:
		_before -= 1
	elif value == _goal:
		done = true
	elif _timer > 0:
		_timer -= 1
	else:
		_timer = _delay
		value = move_toward(value, _goal, _step)
