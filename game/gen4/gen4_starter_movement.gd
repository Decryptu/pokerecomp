class_name Gen4StarterMovement
extends RefCounted

## `ChooseStarterMovement`: whole numbers on their way from one set to another, in so many steps.

var now := PackedInt32Array() ## Where they are.
var running: bool = false
var _from := PackedInt32Array()
var _to := PackedInt32Array()
var _steps: int = 1
var _count: int = 0
var _pace: int = 1


func start(from: PackedInt32Array, to: PackedInt32Array, steps: int, first: int = 0) -> void: ## The first [method step] shows [param first] of the [param steps].
	_from = from
	_to = to
	_steps = steps
	_count = first
	_pace = 1
	now = from.duplicate()
	running = true


func back(pace: int) -> void: ## `StartOtherPreviewMovement`: from the end, so many times as fast.
	_pace = -pace
	_count = mini(_count, _steps - pace)
	running = true


func step() -> void:
	if not running:
		return
	for index: int in now.size():
		now[index] = _from[index] + (_to[index] - _from[index]) * _count / _steps
	running = _count >= 0 and _count < _steps
	_count += _pace
