class_name Gen4BattleTransition
extends RefCounted

## What is seen between the field and a battle (`EncounterEffect_Start`): plays over the top screen
## of a page and the 3D scene behind it, a [method step] a frame. As it ends both screens are left
## black, or white, and the camera is where it was.

var done: bool = false
var _effect: Gen4TransitionEffect


## [param kind] is `ENCEFF_CUTIN_*`, HeartGold's own number there, as [method Gen4FieldChallenge.of] tells it, or a look of [Gen5Transition];
## [param battle] what the battle will be made from (see [Gen4BattleSetup]).
func _init(page: Gen4Page, kind: int, battle: Dictionary = {}) -> void:
	_effect = _made(page, kind, battle)
	_effect.start(kind)


static func _made(page: Gen4Page, kind: int, battle: Dictionary) -> Gen4TransitionEffect:
	var family: StringName = Gen4Layout.family(page.data.id)
	if family == &"":
		return Gen4Code.of(&"gen5/gen5_transition").of(page, kind, battle)
	if Gen4TransitionChampion.has(family, kind):
		return Gen4TransitionChampion.new(page, battle)
	if family == &"heartgold":
		return _made_in_johto(page, kind, battle)
	if kind in Gen4TransitionTrainer.Kind.values():
		return Gen4TransitionTrainer.new(page, battle)
	if family == &"diamond" and kind >= Gen4TransitionPortrait.LEADERS and kind <= Gen4TransitionPortrait.LAST:
		return Gen4TransitionPortrait.new(page, battle)
	if kind >= Gen4TransitionLeader.FIRST and kind <= Gen4TransitionLeader.LAST:
		return Gen4TransitionLeader.new(page, battle)
	return Gen4TransitionWild.new(page, battle)


static func _made_in_johto(page: Gen4Page, kind: int, battle: Dictionary) -> Gen4TransitionEffect: ## The rows of `ov01_022068C4`.
	if Gen4TransitionTrainer.JOHTO.has(kind):
		return Gen4TransitionTrainer.new(page, battle)
	if kind >= Gen4TransitionLeader.FIRST and kind <= Gen4TransitionLeader.JOHTO_LAST:
		return Gen4TransitionLeader.new(page, battle)
	if kind >= Gen4TransitionRocket.FIRST and kind <= Gen4TransitionRocket.LAST:
		return Gen4TransitionRocket.new(page, battle)
	if kind == Gen4TransitionWild.JOHTO_MYTHICAL or kind in Gen4TransitionWild.JOHTO_LEGENDARY:
		return Gen4TransitionWild.new(page, battle)
	return Gen4TransitionJohto.new(page, battle)


func step() -> void:
	if done:
		return
	_effect.step()
	if _effect.done:
		done = true
		_effect.finish()
