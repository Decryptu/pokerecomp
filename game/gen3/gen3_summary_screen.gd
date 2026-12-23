class_name Gen3SummaryScreen
extends Gen3MenuScreen # Stub.


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	fade_in(func() -> void:
		if PokeButton.B in pressed:
			leave({}))
