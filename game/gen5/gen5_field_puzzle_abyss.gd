class_name Gen5FieldPuzzleAbyss
extends Gen5FieldPuzzle
## The water that moves over the Abyssal Ruins (`UnderwaterEffect`), from when a script of theirs starts it, and how far
## the player has come inside, which the voices there go by.

const ARCHIVE: StringName = &"underwater_effect"
const MIDDLE := Vector3(256, 0, 256)
const MODELS: Array[Array] = [[1, [2, 0]], [3, [4]], [5, [6]]] ## Each with its animations.


func ruins_start_underwater_effect(_values: PackedInt32Array) -> void:
	if not things.is_empty():
		return
	for row: Array in MODELS:
		var thing: Gen5Thing = build(ARCHIVE, row[0], row[1])
		thing.at = MIDDLE
		thing.play_all(true)


func ruins_get_step_counter(_values: PackedInt32Array) -> int:
	return field.strides.ruins_steps()
