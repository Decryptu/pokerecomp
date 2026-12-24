class_name Gen3TitleScreen
extends Gen3Screen # The title screen. [member result]'s `action` is `start`, `clear_save` for B, SELECT and UP held together, or `restart` once the music has run out, after which the engine shows its opening again.

var _scene: Gen3Scene


func _init(data: GameData) -> void:
	_scene = Gen3KantoTitle.new(data) if Gen3FieldInput.ENGINES[data.id] == &"firered" else Gen3HoennTitle.new(data)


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
