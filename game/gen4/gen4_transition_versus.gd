class_name Gen4TransitionVersus
extends RefCounted

## The two letters between a player and a trainer (`ov5_021E5128`): three outlines that close in
## one after another, then the letters themselves.

const MEMBERS: Dictionary[StringName, Array] = {&"diamond": [52, 53, 54], &"platinum": [52, 53, 54], &"heartgold": [60, 61, 62]}
const STEPS: int = 6
const EVERY: int = 3

var _sprites: Array[Gen4Sprite] = []
var _sizes: Array[Gen4Tween] = []
var _started: int = 0
var _wait: int = 0


func _init(effect: Gen4TransitionEffect, at: Vector2, row: int) -> void:
	var members: Array = MEMBERS[effect.family]
	for number: int in 4:
		var letters: Gen4Sprite = effect.sprite(members, int(members[0]) - 1, at, false, row, 0, 10 + number)
		letters.play(1 if number < 3 else 0)
		_sprites.append(letters)
		_sizes.append(Gen4Tween.straight(2.0 if number < 3 else 1.0, 1.0, STEPS))


func step() -> bool: ## `ov5_021E51B4`: whether they are all there.
	var over: bool = _started == _sprites.size()
	if not over:
		_wait -= 1
		if _wait <= 0:
			_wait = EVERY
			_started += 1
	for number: int in _started:
		over = _sizes[number].step() and over
		_sprites[number].scale = Vector2.ONE * _sizes[number].at()
		_sprites[number].visible = true
	return over
