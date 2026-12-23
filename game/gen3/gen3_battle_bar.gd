class_name Gen3BattleBar
extends RefCounted # `struct BattleBarInfo`: an HP or experience bar moving from one value to another a frame at a time.

const FRACTION: int = 256 # Bars shorter in points than in pixels count in 24.8 fixed point.

var most: int = 1
var old: int = 0
var received: int = 0
var pixels: int = 48
var step_size: int = 1
var moving: bool = false
var _value: int = 0


func start(maximum: int, from: int, to: int, length: int) -> void: # `SetBattleBarStruct`; an experience bar crosses its length in as many frames as pixels.
	most = maxi(maximum, 1)
	old = from
	received = from - to
	pixels = length
	_value = from * FRACTION if most < pixels else from
	moving = true
	step_size = 1


func pace() -> void: # `GetScaledExpFraction`.
	var fraction: int = absi(old * pixels / most - clampi(old - received, 0, most) * pixels / most)
	step_size = absi(received / maxi(fraction, 1))


func step() -> int: # `CalcNewBarValue`: the value to show, or -1 once it has arrived.
	var target: int = clampi(old - received, 0, most)
	var fine: bool = most < pixels
	if _value == (target * FRACTION if fine else target):
		moving = false
		return -1
	var delta: int = most * FRACTION / pixels if fine else step_size
	var goal: int = target * FRACTION if fine else target
	_value = mini(_value + delta, goal) if received < 0 else maxi(_value - delta, goal)
	if not fine:
		return _value
	return _value >> 8 if received < 0 else (_value + FRACTION - 1) >> 8


func filled() -> int: # `CalcBarFilledPixels`.
	var out: int = _value * pixels / most >> 8 if most < pixels else _value * pixels / most
	return 1 if out == 0 and clampi(old - received, 0, most) > 0 else clampi(out, 0, pixels)
