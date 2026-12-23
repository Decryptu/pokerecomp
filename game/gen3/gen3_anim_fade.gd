class_name Gen3AnimFade
extends RefCounted # `BeginHardwarePaletteFade`: a fade through the brightness register.

var active: bool = false
var _stage: Gen3BattleStage
var _delay: int = 0
var _left: int = 0
var _level: int = 0
var _to: int = 0
var _resets: bool = false


func _init(stage: Gen3BattleStage) -> void:
	_stage = stage


func begin(targets: int, delay: int, from: int, to: int, resets: bool) -> void: # [param targets] as `BLDCNT` holds them.
	_stage.set_blend(targets & 0x3F, targets >> 6 & 3)
	_stage.brightness = from
	_delay = delay
	_left = delay
	_level = from
	_to = to
	_resets = resets
	active = true


func step() -> void: # `UpdateHardwarePaletteFade`.
	if not active:
		return
	if _left > 0:
		_left -= 1
		return
	_left = _delay
	if _level == _to:
		active = false
		if _resets:
			_stage.reset_blend()
		return
	_level += signi(_to - _level)
	_stage.brightness = _level
