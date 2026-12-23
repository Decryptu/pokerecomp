class_name Gen3IntroCopyright
extends Gen3IntroScene # `SetUpCopyrightScreen`: the notice, out of white and into black.

const HOLD: int = 140


func _init(game_data: GameData) -> void:
	super(game_data)
	fade(0, 16, 0, WHITE)


func _step() -> void:
	if clock == HOLD:
		fade(0, 0, 16)
	elif clock > HOLD and not fading():
		finish()


func picture() -> Image:
	var canvas := Gen3Canvas.new(backdrop("copyright_palette"))
	canvas.draw(layer("copyright_map", "copyright_tiles", "copyright_palette", Vector2i(30, 20), {"stride": 32}), Vector2i.ZERO)
	return shaded(canvas)
