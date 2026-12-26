class_name Gen4FieldPuzzleJohtoCianwood
extends Gen4FieldPuzzleJohto
## Cianwood Gym's waterfall over Chuck (`cianwood.c`), which the winch shuts off for as long as one stays: `shut`.

const FALLS: int = 173
const SHUTTING: int = 174 ## The model whose animations the falls play then.
const WINCH: int = 175
const FALLS_TAG: int = PROP
const WINCH_TAG: int = PROP + 1
const SHUTS: PackedInt32Array = [0, 1, 2, 3]
const LOOKS_AT := Vector3(50.0, 0.0, 58.0) ## Units from the player.
const PAN: int = 24


func enter() -> void:
	field.props.hold(field.ground, [FALLS], FALLS_TAG)
	field.props.hold(field.ground, [WINCH], WINCH_TAG)
	if kept.get("shut", false):
		field.props.play_all(FALLS_TAG, SHUTS, SHUTTING, true)
		field.props.leave_at_end(WINCH_TAG, 0)


func can_shut() -> bool: ## `CianwoodGymmick_ActivateWinch`
	return not kept.get("shut", false)


func work(_which: int = 0) -> void: ## `Task_CianwoodGymmick_LiftWinchCutscene`
	kept["shut"] = true
	await _look(Vector3.ZERO, LOOKS_AT)
	field.props.play_all(FALLS_TAG, SHUTS, SHUTTING)
	field.props.play(WINCH_TAG, 0)
	await field.ticked
	while not field.props.finished(WINCH_TAG):
		await field.ticked
	await _look(LOOKS_AT, Vector3.ZERO)


func _look(from: Vector3, to: Vector3) -> void:
	for frame: int in range(1, PAN + 1):
		await field.ticked
		field.put({"kind": "camera_shift", "by": Vector3i(from.lerp(to, float(frame) / PAN) * Gen4Object.UNIT)})
