class_name Gen5FieldPuzzleStriaton
extends Gen5FieldPuzzle
## The Striaton Gym of Black and White: nine buttons in the floor and the three curtains that the right ones draw.

const BUTTONS: int = 9
const CURTAINS: int = 3
const FIRST_BUTTON: int = 9 * 12 ## In the table of places.
const DRAWN: String = "drawn"


func enter() -> void:
	var spots: PackedByteArray = table(&"striaton_places")
	lay(&"gym_model_2")
	for index: int in BUTTONS:
		place(index, spot(spots, FIRST_BUTTON + index * 12))
	for index: int in CURTAINS:
		place(BUTTONS + index, spot(spots, index * 12))
		if bit(kept, DRAWN, index):
			things[BUTTONS + index].motions[0].finish()


func striaton_gym_set_progress(values: PackedInt32Array) -> void: ## A bit for each curtain.
	kept[DRAWN] = values[0]


func striaton_gym_press(values: PackedInt32Array) -> void:
	things[values[0]].motions[0].finish()


func striaton_gym_release(values: PackedInt32Array) -> void:
	things[values[0]].motions[0].rest()


func striaton_gym_draw_curtain(values: PackedInt32Array) -> void:
	var curtain: Gen5Thing = things[BUTTONS + values[0]]
	curtain.play(0)
	await played(curtain)
	set_bit(kept, DRAWN, values[0])
