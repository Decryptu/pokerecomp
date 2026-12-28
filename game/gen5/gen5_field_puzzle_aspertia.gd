class_name Gen5FieldPuzzleAspertia
extends Gen5FieldPuzzle
## Aspertia City as the story begins: what the wind blows past the one who waits, and the strip that the Champion comes home to.

const ARCHIVE: StringName = &"gimmick_aspertia_city"
const HOME := Vector3(744, 16, 12216)


func enter() -> void:
	lay(ARCHIVE)
	for season: int in things.size():
		place(season, HOME, false)


func plugin14_start_aspertia_season_animations(_values: PackedInt32Array) -> void:
	only(field.season(), range(things[0].motions.size()))


func plugin14_load_aspertia_bg3_picture(_values: PackedInt32Array) -> void:
	narrow()
