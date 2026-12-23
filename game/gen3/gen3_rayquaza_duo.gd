class_name Gen3RayquazaDuo
extends Gen3RayquazaPart # Groudon and Kyogre face to face in the storm: `RAY_ANIM_DUO_FIGHT` when the options ask for the `full` scene, else the slower `RAY_ANIM_DUO_FIGHT_PRE`, which nothing follows.

const SE_DOWNPOUR: int = 83
const SE_DOWNPOUR_STOP: int = 84
const SE_THUNDER: int = 87
const LOOKS: Dictionary = { # `every` is the frames between two steps, `breath` and `paddle` a picture's, `winds` what each band of clouds gains a frame. The rest are the task's cues: `end` with its fade's delay.
	false: {"groudon": Vector2i(88, 72), "kyogre": Vector2i(136, 96), "every": 32, "breath": 30, "paddle": 36, "winds": [448, 384, 320, 256, 192, 128],
		"thunder": [64], "held": 144, "long": 148, "pan": -1, "end": 328, "delay": 0},
	true: {"groudon": Vector2i(98, 72), "kyogre": Vector2i(126, 96), "every": 8, "breath": 20, "paddle": 24, "winds": [768, 640, 512, 384, 256, 128],
		"thunder": [32, 112], "held": 216, "long": 220, "pan": 380, "end": 412, "delay": 2},
}
const BANDS: Array[int] = [24, 48, 64, 76, 84, 88, 92]
const GROUDON_STOP: int = 72
const KYOGRE_STOP: int = 152
const ARMS: Array = [[Vector2i(0, 0), Vector2i(0, 0)], [Vector2i(-1, 0), Vector2i(-1, 0)], [Vector2i(-1, 1), Vector2i(-2, 1)], [Vector2i(-1, 0), Vector2i(-1, 0)]] # The shoulder's and the claw's places by the head's picture.
const SWELL: Array[int] = [0, 1, 2, 1] # Kyogre's height by its fin's picture.
const LAGGING: Array[int] = [6, 7, 8, 9] # The pieces the cartridge forgets on the third.
const FIN: int = 6
const KYOGRE: Array = [ # Each 32x16 piece's place, its pictures and its depth.
	[Vector2i(0, 0), [0], 1], [Vector2i(32, 0), [8], 1], [Vector2i(0, 16), [16], 1], [Vector2i(32, 16), [24], 1], [Vector2i(0, 32), [32], 1], [Vector2i(32, 32), [40], 1],
	[Vector2i(-32, 32), [48, 64, 80, 64], 2], [Vector2i(0, 32), [56, 72, 88, 72], 2], [Vector2i(48, 32), [96, 104, 112, 104], 0],
]
const SLIDE: int = 8
const SKY_SLIDE: int = 4
const SKY_FAR: int = 128

var _look: Dictionary
var _groudon: Array[Gen3BattleSprite] = []
var _kyogre: Array[Gen3BattleSprite] = []
var _rain := Vector2i.ZERO
var _blown: int = -1
var _beat: int = 0
var _pan: int = 0 # Frames the view has been going up.
var _leaving: bool = false


func _begin() -> void:
	_look = LOOKS[bool(options.get("full", false))]
	paint(0, "duo_groudon_palette")
	paint(1, "duo_kyogre_palette")
	var head: Vector2i = _look["groudon"]
	var breath: Array = [_look["breath"]]
	_groudon = [
		sprite("duo_groudon", SQUARE_64, 0, head, [looped([0, 64, 128, 64], breath)], Vector2i(2, 3)),
		sprite("duo_groudon", SQUARE_64, 0, head + Vector2i(-32, 32), [looped([192, 256, 320, 256], breath)], Vector2i(2, 3)),
		sprite("duo_shoulder", SQUARE_32, 0, head + Vector2i(-13, 29), [still(0)]),
		sprite("duo_claw", WIDE_64, 0, head + Vector2i(21, 42), [still(0)], Vector2i(2, 1)),
	]
	var at: Vector2i = _look["kyogre"]
	var paddle: Array = [_look["paddle"]]
	for piece: Array in KYOGRE:
		var tiles: Array = piece[1]
		_kyogre.append(sprite("duo_kyogre", WIDE_32, 1, at + piece[0], [looped(tiles, paddle) if tiles.size() > 1 else still(tiles[0])], Vector2i(2, piece[2])))
	_kyogre.append(sprite("duo_pectoral", FLAT_16, 1, at + Vector2i(72, 36), [looped([0, 2, 4, 2], paddle)]))
	_kyogre.append(sprite("duo_dorsal", SQUARE_32, 1, at + Vector2i(64, 24), [still(0)], Vector2i(2, 1)))
	if options.get("full", false):
		music(0)
	fade(0, 16, 0)
	play(SE_DOWNPOUR)


func _run() -> void:
	_rain += Vector2i(4, -8)
	if fading():
		return
	if _leaving:
		finish()
		return
	if timer in _look["thunder"]:
		play(SE_THUNDER)
		flash(0, 0)
	elif timer == _look["held"]:
		play(SE_THUNDER)
		flash(0, 16)
	elif timer == _look["long"]:
		flash(4, 0)
	elif timer == _look["end"]:
		play(SE_DOWNPOUR_STOP)
		fade(_look["delay"], 0, 16)
		_leaving = true
	timer += 1


func _panning() -> bool:
	return _look["pan"] >= 0 and timer > _look["pan"]


func _beside() -> void:
	if not _panning():
		_blown += 1
		return
	_pan += 1
	for duo: Array in [_groudon, _kyogre]:
		if duo[0].y <= Gen3Canvas.SIZE.y:
			for piece: Gen3BattleSprite in duo:
				piece.y += SLIDE


func _move() -> void:
	_beat += 1
	if _beat % int(_look["every"]) == 0:
		_close_in(_groudon, GROUDON_STOP, -1)
		_close_in(_kyogre, KYOGRE_STOP, 1)
	var arms: Array = ARMS[_groudon[0].anim.cmd_index]
	for index: int in 2:
		_groudon[2 + index].x2 = arms[index].x
		_groudon[2 + index].y2 = arms[index].y
	var pose: int = _kyogre[FIN].anim.cmd_index
	for index: int in _kyogre.size():
		if pose != 2 or index not in LAGGING:
			_kyogre[index].y2 = SWELL[pose]


static func _close_in(pieces: Array[Gen3BattleSprite], stop: int, step: int) -> void:
	if pieces[0].x != stop:
		for piece: Gen3BattleSprite in pieces:
			piece.x += step


func _draw(canvas: Gen3Canvas) -> void:
	var sky: Image = lit("duo_back_map", "duo_tiles", "duo_palette")
	canvas.draw_wrapped(sky, Vector2i(0, -mini(_pan * SKY_SLIDE, SKY_FAR)))
	if _pan == 0:
		for band: int in BANDS.size() - 1:
			var gone: int = (int(_look["winds"][band]) * _blown & 0xFFFF) >> 8
			canvas.draw_wrapped(sky, Vector2i(gone, 0), Rect2i(0, BANDS[band], VIEW.size.x, BANDS[band + 1] - BANDS[band]))
	draw_sprites(canvas)
	var rain: Image = lit("duo_rain_map", "duo_tiles", "duo_palette")
	canvas.draw_wrapped(thinned("rain", rain, maxi(16 - _pan, 0)), _rain)
	if _pan > 0:
		_draw_rain_on_duo(canvas, rain)


func _draw_rain_on_duo(canvas: Gen3Canvas, rain: Image) -> void: # `BLDCNT` blends the rain into the clouds alone: before the two it stays whole.
	var shapes := Gen3Canvas.new(Gen3Canvas.CLEAR)
	draw_sprites(shapes)
	var drops := Gen3Canvas.new(Gen3Canvas.CLEAR)
	drops.draw_wrapped(rain, _rain)
	canvas.image.blend_rect_mask(drops.image, shapes.image, Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), Vector2i.ZERO)
