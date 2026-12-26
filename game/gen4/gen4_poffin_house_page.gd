class_name Gen4PoffinHousePage
extends Gen4Page

## Cooking alone at the Poffin House (`poffin_berry_selection`): a Berry out of the bag, the kitchen, and again.
## Nothing is seen of this page itself.

var state: Gen4State
var _idle: bool = true


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	state = game_state
	fade(DARK, DARK)


func step(_pad: Gen4Pad) -> void:
	if _idle:
		_idle = false
		_choose()


func _choose() -> void:
	open(Gen4BagPage.for_game(data, state, {"mode": Gen4BagRules.Mode.BERRY, "poffins": Gen4Poffins.of(state).size()}), _cook)


func _cook(answer: Dictionary) -> void:
	if answer.get("action", &"") == &"use":
		Gen4Bag.remove(data, state, answer["item"], 1)
		open(Gen4PoffinKitchenPage.new(data, state, {"item": answer["item"]}), _go_on)
	elif answer.get("action", &"") == &"tag":
		open(Gen4BerryTagPage.new(data, state, answer["item"], 2), func(_shown: Dictionary) -> void: _idle = true)
	else:
		_go_on({"again": not answer.is_empty()})


func _go_on(answer: Dictionary) -> void:
	_idle = answer["again"]
	if not _idle:
		finish()
