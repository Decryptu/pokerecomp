class_name Gen5Fade
extends RefCounted

## Colours of a battle on their way to another one (`BattleViewEffectTool_PaletteFade`, `palette_fade.c`):
## levels of 16, and five bits a part.

const WHOLE: int = 16
const PALETTES: int = 2 ## The least that the fades of whole palettes, which show their first level at once, go by.

var running: bool = false
var level: int = 0
var towards := Vector3i.ZERO
var _show: Callable ## Called with it at each new level.
var _least: int
var _goal: int = 0
var _pace: int = 0
var _wait: int = 0
var _pause: int = 0


func _init(show: Callable, least: int = 1) -> void:
	_show = show
	_least = least


static func colour_of(bits: int) -> Vector3i:
	return Vector3i(bits & 31, bits >> 5 & 31, bits >> 10 & 31)


func start(from: int, to: int, wait: int, colour: Vector3i) -> void: ## With [param wait] below 0 by more than one a tick.
	level = from
	towards = colour
	_goal = to
	_wait = maxi(wait, 0)
	_pace = (_least - mini(wait, 0)) * (-1 if from > to else 1)
	_pause = 0
	running = true
	if _least == PALETTES:
		_pause = _wait
		_go_on()


func tick() -> void:
	if not running:
		return
	if _pause > 0:
		_pause -= 1
		return
	_pause = _wait
	_go_on()


func _go_on() -> void:
	_show.call(self)
	if level == _goal:
		running = false
		return
	level += _pace
	if (level - _goal) * signi(_pace) >= 0:
		level = _goal


func blend(colours: PackedByteArray) -> PackedByteArray:
	return blended(colours, towards, level)


static func blended(from: PackedByteArray, to: Vector3i, sixteenths: int) -> PackedByteArray: ## `BlendColors`
	if sixteenths == 0:
		return from
	var out: PackedByteArray = from.duplicate()
	for index: int in out.size():
		if index & 3 != 3:
			var five: int = out[index] >> 3
			five += (to[index & 3] - five) * sixteenths >> 4
			out[index] = five << 3 | five >> 2
	return out


static func vectors(colours: PackedByteArray, count: int) -> PackedVector3Array: ## For a shader.
	var out := PackedVector3Array()
	for index: int in count:
		out.append(Vector3(colours[index * 4], colours[index * 4 + 1], colours[index * 4 + 2]) / 255.0 if index * 4 + 2 < colours.size() else Vector3.ZERO)
	return out
