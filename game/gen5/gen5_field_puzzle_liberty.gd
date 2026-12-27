class_name Gen5FieldPuzzleLiberty
extends Gen5FieldPuzzle
## Liberty Garden in Black and White: the ship that Team Plasma came in, until the island is free of them.

const ARCHIVE: StringName = &"bridge_model"
const PLACE := Vector3(5160, 8, 12280)
const GONE: String = "gone" ## In [member lasting].


func enter() -> void:
	lay(ARCHIVE)
	place(0, PLACE, not lasting.get(GONE, false)).play(0, true)


func save_flag_set(_values: PackedInt32Array) -> void:
	lasting[GONE] = true
