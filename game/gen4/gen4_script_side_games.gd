class_name Gen4ScriptSideGames
extends Gen4ScriptCommands
## The script commands of HeartGold's own games and puzzles.

const PICTURES: int = 4 ## `ALPH_PUZZLE_MAX`


func cmd_alph_puzzle(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return ask(context, {"kind": "screen", "screen": "alph_puzzle", "picture": values[0] if values[0] < PICTURES else 0})


func cmd_open_alph_hidden_room(context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Only reads what is written on the wall.
	return ask(context, {"kind": "carving", "wall": values[0]})


func cmd_casino_game(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## A machine and a city, for the slot machines that were here: Voltorb Flip is the same at both counters.
	return ask(context, {"kind": "screen", "screen": "voltorb_flip"})
