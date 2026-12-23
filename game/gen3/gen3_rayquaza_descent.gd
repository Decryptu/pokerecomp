class_name Gen3RayquazaDescent
extends Gen3RayquazaPart # A ray of light comes down through a hole in the clouds, and Rayquaza with it: `RAY_ANIM_DESCENDS`.

enum { WAIT, SETTLE, SHINE, COME, LEAVE }

const COME_TIME: int = 367
const PACES: Array = [[0, 12, 8], [256, 9, 7], [268, 8, 6], [280, 7, 5], [292, 6, 4], [304, 5, 3], [320, 4, 2]] # From which frame, and the frames between two pixels to the left, then down.
const FRONT: Array[Rect2i] = [Rect2i(0, 0, 240, 32), Rect2i(0, 136, 240, 24)] # The rows of the clouds BG1 has too, before Rayquaza.
const LIGHT: Array[int] = [8, 13]
const LIGHT_TOP: int = 25 # The blend set as a line ends is the next one's.
const LIGHT_ROWS: int = 112

var _lit: int = -1 # `revealedLightLine`, below 0 until it starts.
var _age: int = 0
var _pieces: Array[Gen3BattleSprite] = []


func _begin() -> void:
	paint(0, "flight_palette")


func _run() -> void:
	match state:
		WAIT:
			if waited(8):
				fade(0, 16, 0)
		SETTLE:
			if not fading() and waited(10):
				_lit = 0
		SHINE:
			if waited(80):
				_pieces = [
					sprite("descent_rayquaza", SQUARE_64, 0, Vector2i(160, 0), [looped([0, 64], [32])], Vector2i(3, 0)),
					sprite("descent_tail", TALL_32, 0, Vector2i(184, -48), [looped([0, 8], [32])], Vector2i(3, 0)),
				]
		COME: waited(COME_TIME)
		LEAVE:
			if left():
				finish()


func _beside() -> void: # `HBlankCB_RayDescends`, on the first line of the picture.
	if _lit >= 0:
		_lit += 4 if _lit < 40 else (2 if _lit < 80 else 1)


func _move() -> void:
	if _pieces.is_empty():
		return
	var pace: Array = PACES[0]
	for row: Array in PACES:
		if _age >= row[0]:
			pace = row
	for piece: Gen3BattleSprite in _pieces:
		piece.x2 -= int(_age % int(pace[1]) == 0)
		piece.y2 += int(_age % int(pace[2]) == 0)
	_age += 1


func _draw(canvas: Gen3Canvas) -> void:
	var clouds: Image = _layer("descent_map", "descent_tiles")
	canvas.draw(clouds, Vector2i.ZERO)
	draw_sprites(canvas)
	for rows: Rect2i in FRONT:
		canvas.draw(clouds, rows.position, rows)
	if _lit >= 0:
		canvas.add(cached("light", _light), Rect2i(0, LIGHT_TOP, VIEW.size.x, mini(_lit + 1, LIGHT_ROWS)))
	var hole: Image = cached("hole", _hole)
	if not _pieces.is_empty():
		hole = hole.duplicate()
		for shown: Gen3BattleSprite in _pieces:
			var shape: Image = stage.sprite_image(shown)
			hole.blit_rect_mask(Gen3Canvas.solid(shape.get_size(), Gen3Canvas.CLEAR), shape, Rect2i(Vector2i.ZERO, shape.get_size()), shown.position() + shown.center)
	canvas.draw(hole, Vector2i.ZERO)


func _layer(name: String, tiles: String) -> Image:
	return layer(name, tiles, "descent_palette", SCREEN)


func _light() -> Image:
	return Gen3Canvas.glow(_layer("descent_light_map", "descent_light"), LIGHT[0], LIGHT[1])


func _hole() -> Image: # The backdrop, white, is no second target of `BLDCNT`: before it the light is whole from the start.
	var out: Image = Gen3Canvas.solid(Gen3Canvas.SIZE, Gen3FieldVram.rgba(WHITE)).duplicate()
	out.blend_rect(_layer("descent_light_map", "descent_light"), Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), Vector2i.ZERO)
	var clouds: Image = _layer("descent_map", "descent_tiles")
	out.blit_rect_mask(Gen3Canvas.solid(Gen3Canvas.SIZE, Gen3Canvas.CLEAR), clouds, Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), Vector2i.ZERO)
	return out
