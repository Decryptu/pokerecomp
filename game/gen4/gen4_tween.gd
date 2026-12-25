class_name Gen4Tween
extends RefCounted

## A number on its way somewhere (`LinearInterpolationTaskS32` and its kin in `encounter_effect.c`).
## The first [method step] still answers where it starts, and the one after the last says it is there.

enum Kind { WHOLE, STRAIGHT, CURVED }
const ONE: int = NdsFixed.ONE

var value: int
var done: bool = false
var _kind: Kind
var _from: int
var _way: int ## The distance, or the rate a curve starts with.
var _bend: int = 0
var _steps: int
var _step: int = 0


func _init(kind: Kind, from: int, way: int, steps: int) -> void:
	_kind = kind
	_from = from
	_way = way
	_steps = steps
	value = from


static func whole(from: int, to: int, steps: int) -> Gen4Tween: ## `LinearInterpolationTaskS32_Init`
	return Gen4Tween.new(Kind.WHOLE, from, to - from, steps)


static func straight(from: float, to: float, steps: int) -> Gen4Tween: ## `LinearInterpolationTaskFX32_Init`; [member value] counts in 4096ths, here and in [method curved].
	return Gen4Tween.new(Kind.STRAIGHT, fixed(from), fixed(to) - fixed(from), steps)


static func curved(from: float, to: float, rate: float, steps: int) -> Gen4Tween: ## `QuadraticInterpolationTaskFX32_Init`: [param rate] a step at first.
	var out := Gen4Tween.new(Kind.CURVED, fixed(from), fixed(rate), steps)
	var rest: int = fixed(to) - out._from - NdsFixed.times(out._way, steps * ONE)
	out._bend = NdsFixed.over(NdsFixed.times(rest, 2 * ONE), steps * steps * ONE)
	return out


static func fixed(number: float) -> int: ## `FX32_CONST`
	return int(number * ONE + (0.5 if number > 0.0 else -0.5))


func step() -> bool:
	match _kind:
		Kind.WHOLE:
			value = _from + _way * _step / _steps
		Kind.STRAIGHT:
			value = _from + NdsFixed.over(_way * _step, _steps * ONE)
		Kind.CURVED:
			var bent: int = NdsFixed.over(NdsFixed.times(_bend, _step * _step * ONE), 2 * ONE)
			value = _from + NdsFixed.times(_way, _step * ONE) + bent
	done = _step == _steps
	_step = mini(_step + 1, _steps)
	return done


func at() -> float: ## [member value] out of 4096ths.
	return float(value) / ONE
