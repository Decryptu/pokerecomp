class_name Gen5FieldPuzzleGrimsley
extends Gen5FieldPuzzleLeague
## Grimsley's room: the lamps at the door light up, claws let go of the way, and torches burn around him.

const ARCHIVE: StringName = &"gimmick_league_grimsley"
const CLAWS: int = 0
const FIRES: Array[Array] = [[5, 6], [1, 2, 3, 4]] ## Those at the door, then his.
const PLACES: Array[Vector3] = [
	MIDDLE, Vector3(536, 224, 416), Vector3(472, 224, 416), Vector3(568, 224, 336), Vector3(440, 224, 336), Vector3(546, 28, 720), Vector3(462, 28, 720),
]
const LIT: String = "lit"


func enter() -> void:
	furnish(ARCHIVE)
	for index: int in PLACES.size():
		things[index].at = PLACES[index]
	things[CLAWS].shown = true
	for group: int in FIRES.size():
		if bit(kept, LIT, group):
			_burn(group)
	if bit(kept, LIT, 0) and not bit(kept, LIT, 1):
		things[CLAWS].motions[0].finish()


func _burn(group: int) -> void:
	for index: int in FIRES[group]:
		only(index, [2, 3], true)


func league_play_grimsley_group(values: PackedInt32Array) -> void:
	set_bit(kept, LIT, values[0])
	_light(values[0])


func _light(group: int) -> void:
	for index: int in FIRES[group]:
		only(index, [0, 1])
	await played(things[FIRES[group][0]])
	await played(things[FIRES[group][0]], 1)
	_burn(group)


func league_play_grimsley_model0_animation(values: PackedInt32Array) -> void:
	only(CLAWS, [values[0]])
