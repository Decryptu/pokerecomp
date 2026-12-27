class_name Gen5SceneryFade
extends RefCounted

## The colours of a battle's models on their way to another one (`BattleViewEffect_UpdateTexPaletteFade`).

const WHOLE: float = 16.0

var running: bool = false
var _bodies: Array[Gen4ModelBody]
var _level: int = 0
var _goal: int = 0
var _wait: int = 0
var _pause: int = 0
var _colour: Vector3i


func _init(bodies: Array[Gen4ModelBody]) -> void:
	_bodies = bodies


func start(from: int, to: int, wait: int, colour: Vector3i) -> void: ## Levels of 16, and five bits a part.
	_level = from
	_goal = to
	_wait = wait
	_pause = 0
	_colour = colour
	running = true


func tick() -> void:
	if not running:
		return
	if _pause > 0:
		_pause -= 1
		return
	_pause = _wait
	for body: Gen4ModelBody in _bodies:
		body.tint(Vector4(_colour.x, _colour.y, _colour.z, _level / WHOLE))
	running = _level != _goal
	_level += signi(_goal - _level)
