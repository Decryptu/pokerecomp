class_name Gen3BlackWipe
extends RefCounted # `InitBlackWipe` and `UpdateBlackWipe`: a line drawn one step at a time, along which a transition blackens the field.

var at := Vector2i.ZERO
var _end := Vector2i.ZERO
var _turn := Vector2i.ONE
var _far := Vector2i.ZERO
var _rest: int = 0


func begin(from: Vector2i, to: Vector2i) -> void:
	at = from
	_end = to
	_far = (to - from).abs()
	_turn = Vector2i(-1 if to.x < from.x else 1, -1 if to.y < from.y else 1)
	_rest = 0


func step() -> bool: # True once both ends are reached, neither of which is ever passed.
	if _far.x > _far.y:
		at.x += _turn.x
		_rest += _far.y
		if _rest > _far.x:
			at.y += _turn.y
			_rest -= _far.x
	else:
		at.y += _turn.y
		_rest += _far.x
		if _rest > _far.y:
			at.x += _turn.x
			_rest -= _far.y
	var reached: int = 0
	if (at.x - _end.x) * _turn.x >= 0:
		at.x = _end.x
		reached += 1
	if (at.y - _end.y) * _turn.y >= 0:
		at.y = _end.y
		reached += 1
	return reached == 2
