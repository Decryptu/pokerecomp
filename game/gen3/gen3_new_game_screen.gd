class_name Gen3NewGameScreen
extends Gen3Screen # NEW GAME, up to the first map: Birch's speech or Oak's. Options: `text_speed`. [member result] is `{"player_name": String, "gender": int, "rival_name": String}`, the last empty outside FireRed and LeafGreen.

var _scene: Gen3Scene


func _init(data: GameData, options: Dictionary = {}) -> void:
	var oak: bool = Gen3FieldInput.ENGINES[data.id] == &"firered"
	_scene = Gen3OakSpeech.new(data, options) if oak else Gen3BirchSpeech.new(data, options)


func frame(held: Array[int], pressed: Array[int]) -> void:
	if finished:
		return
	_scene.frame(held, pressed)
	sounds.append_array(_scene.take_sounds())
	if _scene.finished:
		finish(_scene.result)


func nested() -> Gen3Screen:
	return _scene


func picture() -> Image:
	return _scene.picture()
