class_name Gen5GameScreen
extends Gen4GameScreen
## A Generation 5 slot in the window: [Gen4GameScreen] with this generation's parts.


func _make_state(saved: Dictionary = {}) -> Gen4State:
	return Gen5State.new(_data.id) if saved.is_empty() else Gen5State.from_dict(saved)


func _make_game(state: Gen4State) -> Gen4Game:
	return Gen5Game.new(_data, state)


func _make_boot(state: Gen4State) -> Gen4Page:
	return Gen5Boot.new(_data, state)


func _make_audio() -> Gen4Audio:
	return Gen5Audio.new()
