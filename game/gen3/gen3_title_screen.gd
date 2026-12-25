class_name Gen3TitleScreen
extends Gen3Screen # The title screen. [member result]'s `action` is `start`, `clear_save` for B, SELECT and UP held together, or `restart` once the music has run out, after which the engine shows its opening again.

var song: int = 0 # [method backdrop]'s, for its caller to play.
var _scene: Gen3Scene


func _init(data: GameData) -> void:
	_scene = Gen3KantoTitle.new(data) if Gen3FieldInput.ENGINES[data.id] == &"firered" else Gen3HoennTitle.new(data)


static func backdrop(game_data: GameData) -> Gen3TitleScreen: # The launcher's: settled, never over, and without its lettering.
	var out := Gen3TitleScreen.new(game_data)
	out._scene.call(&"strip_lettering")
	out.song = out._scene.take_sounds()[0]["id"]
	return out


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
