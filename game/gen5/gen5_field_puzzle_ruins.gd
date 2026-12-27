class_name Gen5FieldPuzzleRuins
extends Gen5FieldPuzzle
## The door of the Underground Ruins in Black 2 and White 2, which opens and shuts, and the drawing on the ground before
## it, by which of the statues' chambers lies behind.

const ARCHIVE: StringName = &"gimmick_underground_ruins"
const DOOR := Vector3(208, 0, 32)
const DRAWING := Vector3(224, 0, 112)


func enter() -> void:
	lay(ARCHIVE)
	place(0, DOOR).rest()
	for index: int in range(1, things.size()):
		place(index, DRAWING, index == things.size() - 1)


func plugin16_show_ruins_model(values: PackedInt32Array) -> void:
	for index: int in range(1, things.size()):
		things[index].shown = index == values[0] + 1


func plugin16_set_ruins_anim_frame(values: PackedInt32Array) -> void:
	things[0].rest(values[0] == 1)


func plugin16_play_ruins_anim(values: PackedInt32Array) -> void: ## On from where it stands.
	var motion: Gen5Thing.Motion = things[0].motions[0]
	var picture: float = motion.at
	motion.start(false, 1.0 if values[0] == 1 else -1.0)
	motion.at = picture
