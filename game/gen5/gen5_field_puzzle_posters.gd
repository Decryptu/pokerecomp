class_name Gen5FieldPuzzlePosters
extends Gen5FieldPuzzle
## The theater of Pokéstar Studios: the posters of the player's last four films hang before it.

const MODEL: StringName = &"gimmick_pokewood_poster_model"
const PICTURES: StringName = &"gimmick_pokewood_poster" ## Colours and a picture for each kind of film.
const TEXTURE: String = "c15_poster%d"
const PLACE := Vector3(728, 16, 288)
const SIDE: int = 8


func enter() -> void:
	build(MODEL, 0).at = PLACE
	var posters: Array = Gen5Studio.new(field.files, field.state).record.posters
	for index: int in posters.size():
		var film: int = (int(posters[index]) - 1) * 2
		if film >= 0:
			var plate: Dictionary = Gen5Plate.pictured(field.files, PICTURES, Vector2i(film + 1, film), SIDE, Rect2i(0, 0, SIDE, SIDE))
			things[0].painted[TEXTURE % (index + 1)] = plate
