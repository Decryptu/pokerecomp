class_name Gen3KeyRepeat
extends RefCounted # `ReadKeys`' `newAndRepeatedKeys`: a held button counts as pressed again after [member start] frames, then every [constant CONTINUE].

const CONTINUE: int = 5
const DEFAULT_START: int = 40

var start: int = DEFAULT_START # `gKeyRepeatStartDelay`, which some pages shorten.
var _held: Array[int] = []
var _counter: int = DEFAULT_START


func _init(start_delay: int = DEFAULT_START) -> void:
	start = start_delay
	_counter = start_delay


func step(held: Array[int], pressed: Array[int]) -> Array[int]: # The pressed buttons, with the held ones on a frame they repeat.
	var same: bool = not held.is_empty() and held == _held
	_held = held.duplicate()
	if not same:
		_counter = start
		return pressed
	_counter -= 1
	if _counter > 0:
		return pressed
	_counter = CONTINUE
	return held.duplicate()
