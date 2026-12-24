class_name Gen3IntroBand
extends Gen3IntroScene # A scene of FireRed and LeafGreen's opening behind the band the GAME FREAK scene opened: acts that follow one another, each called once a frame until it is done.

const BAND := Rect2i(0, 32, 240, 96)

var timer: int = 0 # The frames the act has lasted.
var acts: Array[Callable] = []


func _step() -> void:
	timer += 1
	if acts[0].call():
		acts.pop_front()
		timer = 0
		if acts.is_empty():
			finish()
			return
	_move()


func _move() -> void: # What goes on whatever the act.
	pass


func _draw(_canvas: Gen3Canvas) -> void:
	pass


func whiten() -> void: # `BlendPalettes(PALETTES_ALL & ~1, 16, RGB_WHITE)`, which leaves the bars black.
	tints[&"view"] = [16, WHITE]


func appear() -> bool:
	if timer < 3:
		return false
	tint([&"view"], -2, 16, 0, WHITE)
	return true


func faded() -> bool:
	return not fading()


func scene_layer(name: String, palette: String, bank: int, rows: int = 32) -> Image:
	return layer(name + "_map", name + "_tiles", palette, Vector2i(32, rows), {"bank": bank})


func picture() -> Image:
	var canvas := Gen3Canvas.new(backdrop("gf_palette"))
	_draw(canvas)
	var view: Array = tints.get(&"view", [0, WHITE])
	canvas.fade(view[0], view[1])
	canvas.fill(Rect2i(0, 0, 240, BAND.position.y), backdrop("gf_palette"))
	canvas.fill(Rect2i(0, BAND.end.y, 240, 160 - BAND.end.y), backdrop("gf_palette"))
	return canvas.image
