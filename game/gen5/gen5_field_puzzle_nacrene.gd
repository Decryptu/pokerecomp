class_name Gen5FieldPuzzleNacrene
extends Gen5FieldPuzzle
## The Nacrene Gym of Black and White: the bookcase that hides the stairs to the leader.

const PLACE := Vector3(208, 0, 152)


func enter() -> void:
	lay(&"gym_model")
	place(0, PLACE)
	if kept.get("moved", false):
		things[0].motions[0].finish()


func nacrene_gym_set_progress(values: PackedInt32Array) -> void:
	kept["open"] = values[0] != 0
	kept["moved"] = values[0] != 0


func nacrene_gym_set_open(_values: PackedInt32Array) -> void:
	kept["open"] = true


func nacrene_gym_is_open(_values: PackedInt32Array) -> int:
	return int(kept.get("open", false))


func nacrene_gym_move(_values: PackedInt32Array) -> void:
	things[0].play(0)
	await played(things[0])
	kept["moved"] = true
