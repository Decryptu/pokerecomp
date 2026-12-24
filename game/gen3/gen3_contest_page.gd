class_name Gen3ContestPage
extends Gen3MenuScreen # A page of a contest: a queue of steps, one a frame, as the cartridge's tasks take them.

var contest: Gen3Contest
var _steps: Array[Callable] = [] # What is left to do. A step that answers false runs again.
var _count: int = 0


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	vocabulary = &"contest"
	contest = screen_options["contest"]


func finish(answer: Dictionary = {}) -> void:
	super(answer)
	_steps.clear()


func _run() -> void:
	var step: Callable = _steps.pop_front()
	var done: Variant = step.call()
	if done is bool and not done:
		_steps.push_front(step)
	else:
		_count = 0


func _then(steps: Array[Callable]) -> void: # What comes next, before what was waiting.
	steps.append_array(_steps)
	_steps = steps


func _wait(frames: int) -> bool:
	_count += 1
	return _count >= frames


func _nothing() -> bool:
	return false
