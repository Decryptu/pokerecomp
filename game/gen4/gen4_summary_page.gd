class_name Gen4SummaryPage
extends Gen4Page

## Sinnoh's Pokémon summary (`applications/pokemon_summary_screen`).

var state: Gen4State
var how: Dictionary = {} ## `list` in place of the party, `at`, and `move`, one that wants the place of another.


func _init(game_data: GameData, game_state: Gen4State, options: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	how = options
