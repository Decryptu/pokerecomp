class_name Gen5Meter
extends RefCounted

## A bar on its way from one value to another. One with fewer points than pixels goes a pixel at a time
## and counts in 256ths (`BattleViewGauge_StepGauge`).

const FINE: int = 256

var most: int = 1
var goal: int = 0
var pixels: int
var moving: bool = false
var _from: int = 0
var _at: int = 0


func _init(across: int) -> void:
	pixels = across


func put(value: int, limit: int) -> void:
	most = maxi(limit, 1)
	goal = value
	_from = value
	_at = value * _unit()
	moving = false


func _unit() -> int:
	return FINE if most < pixels else 1


func go(value: int) -> void:
	_from = goal
	goal = clampi(value, 0, most)
	_at = _from * _unit()
	moving = true


func falls() -> bool:
	return goal < _from


func pace() -> int: ## That of a bar that goes a pixel at a time, however many points it has.
	return maxi(absi(goal - _from) / maxi(absi(_from * pixels / most - goal * pixels / most), 1), 1)


func step(by: int = 1) -> bool: ## Whether it still moves.
	var end: int = goal * _unit()
	if _at == end:
		moving = false
		return false
	if _unit() != 1:
		by = most * FINE / pixels
	_at = maxi(_at - by, end) if _at > end else mini(_at + by, end)
	return true


func value() -> int: ## What is written beside it.
	return ceili(_at / float(_unit())) if falls() else _at / _unit()


func filled() -> int:
	return maxi(_at * pixels / most / _unit(), int(goal > 0))


func third() -> int: ## `HPGauge_GetColor`: 0 green, 1 yellow, 2 red.
	var now: int = _at / _unit()
	if now * 2 > most:
		return 0
	return 1 if now * FINE > most * FINE / 5 else 2
