class_name Gen4MoveWaves
extends RefCounted

## Waves that run down the lines of the screen (`ScreenScrollManager_ScrollX`).

const PARTS: int = 100 ## Of a line, in a pace.
const LINES: int = 192

var _first: int
var _last: int
var _pace: int
var _at: int = 0
var _shape := PackedInt32Array()


func _init(first: int, last: int, degrees: int, reach: int, pace: int) -> void: ## [param degrees] a line, [param reach] in pixels, [param pace] in [constant PARTS].
	_first = maxi(first, 0)
	_last = mini(last, LINES - 1)
	_pace = pace
	var turn: int = Gen4MoveMotion.angle(degrees)
	for line: int in LINES:
		_shape.append(Gen4MoveMotion.times(Gen4MoveMotion.sine(line * turn & Gen4MoveMotion.TURN - 1), reach * Gen4MoveMotion.ONE) >> 12)


func step(lines: PackedInt32Array) -> PackedInt32Array: ## [param lines] with the waves added.
	var from: int = _at / PARTS
	for line: int in range(_first, _last + 1):
		lines[line] += _shape[(from + line - _first) % LINES]
	_at = posmod(_at + _pace, LINES * PARTS)
	return lines


static func none() -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(LINES)
	return out
