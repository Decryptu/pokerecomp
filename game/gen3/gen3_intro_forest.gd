class_name Gen3IntroForest
extends Gen3IntroBand # FireRed and LeafGreen's grass parting, then the forest where Gengar and Nidorino face each other, from afar and up close.

enum Sight { GRASS, WIDE, CLOSE }

const MUSIC: int = 277
const CEL: int = 0x8000 # A picture of the band's, 128 rows of a layer apart, in 256ths of a row.

var _sight: Sight = Sight.GRASS
var _grass := {"timer": 0, "cel": 0, "y": 0, "pull": 0}
var _sky := {"timer": 0, "cel": 0}
var _parting: bool = false
var _pan: int = 0 # Frames of the wide view, then of the close one.
var _close: int = 0


func _init(game_data: GameData) -> void:
	super(game_data)
	whiten()
	acts = [appear, _faded_in, _part, appear, faded, _look, _stare]


func _faded_in() -> bool:
	if fading():
		return false
	music(MUSIC)
	return true


func _part() -> bool:
	_parting = timer >= 20
	if timer < 30:
		return false
	_sight = Sight.WIDE
	whiten()
	return true


func _look() -> bool:
	if timer < 60:
		return false
	_sight = Sight.CLOSE
	return true


func _stare() -> bool:
	return timer > 60


func _move() -> void:
	match _sight:
		Sight.GRASS: _move_grass()
		Sight.WIDE: _pan += 1
		Sight.CLOSE: _close += 1


func _move_grass() -> void: # `Scene1_Task_AnimateGrass` and `Scene1_Task_BgZoom`.
	_grass["timer"] += 1
	if _grass["timer"] > 5:
		_grass["timer"] = 0
		_grass["cel"] = (int(_grass["cel"]) + 1) % 3
		_grass["y"] = int(_grass["cel"]) * CEL
	if not _parting:
		return
	_grass["pull"] += 0x120
	_grass["y"] -= _grass["pull"]
	_sky["timer"] += 1
	if _sky["timer"] > 3:
		_sky["timer"] = 0
		_sky["cel"] = mini(int(_sky["cel"]) + 1, 2)


func _draw(canvas: Gen3Canvas) -> void:
	if _sight == Sight.GRASS:
		canvas.draw_wrapped(scene_layer("sky1", "sky1_palette", 2, 64), Vector2i(0, int(_sky["cel"]) * 128), BAND)
		canvas.draw_wrapped(scene_layer("grass1", "grass1_palette", 1, 64), Vector2i(0, int(_grass["y"]) >> 8), BAND)
		return
	var far: bool = _sight == Sight.WIDE
	canvas.draw_wrapped(scene_layer("forest", "forest_palette", 1, 64), Vector2i(-_pan * 0xE0 >> 8, 0 if far else 256), BAND)
	if far:
		centered(canvas, cel("gengar_far", "gengar_palette", 8), Vector2i(72, 80))
		centered(canvas, cel("nidorino_far", "nidorino_palette", 8), Vector2i(168, 80))
		canvas.draw_wrapped(scene_layer("plants", "forest_palette", 1), Vector2i(_pan * 0x110 >> 8, 0), BAND)
		return
	canvas.draw_wrapped(scene_layer("gengar_close", "gengar_palette", 5), Vector2i(0, 0x1CE00 + _close * 0x20 >> 8), BAND)
	canvas.draw_wrapped(scene_layer("nidorino_close", "nidorino_close_palette", 6), Vector2i(0, 0x2800 - _close * 0x24 >> 8), BAND)
