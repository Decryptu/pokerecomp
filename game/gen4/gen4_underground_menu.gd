class_name Gen4UndergroundMenu
extends Gen4SinnohStartMenu
## The START menu of Sinnoh's Underground (`underground/menus.c`): what the player carries, and the way up.

const FIRST_LINE: int = 121
const PLAYER_LINE: int = 125
const ROWS: Array[StringName] = [&"traps", &"spheres", &"goods", &"treasures", &"trainer", &"go_up", &"exit"]


func _init(page: Gen4Page, state: Gen4State, from: StringName) -> void:
	_pictures = [9, 10, 8, 7]
	_closers = [PokeButton.B, PokeButton.X]
	super(page, state, ROWS, from)


func _texts(data: GameData, state: Gen4State) -> Dictionary:
	var out: Dictionary = {}
	for index: int in ROWS.size():
		out[ROWS[index]] = Gen4Underground.text(data, Gen4Underground.Text.COMMON, FIRST_LINE + index)
	out[ROWS[PLAYER_LINE - FIRST_LINE]] = state.player_name
	return out
