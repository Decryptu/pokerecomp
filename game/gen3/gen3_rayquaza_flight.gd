class_name Gen3RayquazaFlight
extends Gen3RayquazaPart # Rayquaza seen from behind as it leaves, among puffs of smoke: `RAY_ANIM_TAKES_FLIGHT`.

enum { WAIT, COME, FLOAT, GO }

const MUS_RAYQUAZA_APPEARS: int = 464
const TEXEL := Vector2i(0x7800, 0x1800) # The point of Rayquaza's layer that [constant JOINT] holds as it shrinks.
const JOINT := Vector2i(120, 32)
const FULL: int = 256
const LIFT: int = 12 # Quarters of a pixel.
const FLOAT_TIME: int = 295
const PUFFS: Array[Vector2i] = [ # `sTakesFlight_SmokeCoords`.
	Vector2i(-1, 5), Vector2i(-3, -4), Vector2i(5, -3), Vector2i(-7, 2), Vector2i(-9, -1), Vector2i(1, -5), Vector2i(3, 4), Vector2i(-5, 3), Vector2i(7, -2), Vector2i(9, 1),
]
const PUFFS_AT := Vector2i(120, 80)
const PUFF_ANIM: Array = [[[-64, -64, 0, 1], [32, 32, 0, 14], [256, 256, 0, 0], [Gen3AffineAnim.JUMP, 0]]]
const HALF := Vector3i(Gen3BattleStage.ALPHA, 8, 8)

var _scale: int = 0 # Texels a pixel, in 256ths.
var _shrink: int = 30
var _drop: int = 0
var _drop_speed: int = 7
var _sway: int = LIFT
var _sway_way: int = -1
var _raised: int = 0 # The sway the picture shows.
var _puffs: Array[Gen3BattleSprite] = []
var _haze := Gen3Canvas.new(Gen3Canvas.CLEAR)


func _begin() -> void:
	music(MUS_RAYQUAZA_APPEARS)
	paint(0, "flight_smoke_palette")


func _run() -> void:
	match state:
		WAIT:
			if waited(8):
				fade(0, 16, 0)
		COME: _come()
		FLOAT: _float()
		GO:
			_scale += 16
			_raised = 0
			if not fading():
				finish()


func _come() -> void:
	_scale += _shrink
	_drop += _drop_speed
	if _shrink > 3:
		_shrink -= 3
	_drop_speed = maxi(_drop_speed - 1, 0)
	if _scale >= FULL:
		_scale = FULL
		state = FLOAT


func _float() -> void:
	timer += 1
	_raised = _sway >> 2
	_sway += _sway_way
	if absi(_sway) == LIFT:
		_sway_way = -_sway_way
		if timer > FLOAT_TIME:
			state = GO
			fade(6, 0, 16)


func _beside() -> void: # `Task_TakesFlight_CreateSmoke`.
	if clock & 3 == 0 and _puffs.size() < PUFFS.size():
		var at: Vector2i = PUFFS_AT + PUFFS[_puffs.size()] * 4
		_puffs.append(sprite("flight_smoke", WIDE_32, 0, at, [still(0)], Vector2i(2, 0), {"affine_mode": Gen3BattleSprite.AFFINE_DOUBLE, "affine": PUFF_ANIM}))


func _move() -> void:
	for index: int in _puffs.size():
		var puff: Gen3BattleSprite = _puffs[index]
		var gone: Vector2i = PUFFS[index] * puff.data[0]
		puff.x2 = gone.x
		puff.y2 = gone.y
		puff.data[0] = (puff.data[0] + 1) & 15


func _draw(canvas: Gen3Canvas) -> void:
	canvas.draw(layer("flight_map", "flight_tiles", "flight_palette", SCREEN), Vector2i.ZERO)
	_draw_puffs()
	canvas.draw(_haze.image, Vector2i.ZERO)
	canvas.draw_zoomed(cached("rayquaza", _rayquaza), TEXEL, JOINT + Vector2i(0, _drop + _raised), _scale, VIEW)


func _draw_puffs() -> void: # Translucent sprites hide one another: only the clouds show through them.
	_haze.image.fill(Color.TRANSPARENT)
	for puff: Gen3BattleSprite in stage.back_to_front():
		var shown: Image = stage.sprite_image(puff, HALF)
		_haze.image.blit_rect_mask(shown, shown, Rect2i(Vector2i.ZERO, shown.get_size()), puff.position() + puff.center)


func _rayquaza() -> Image:
	return Gen3Canvas.tilemap8(assets.bytes("flight_rayquaza"), assets.bytes("flight_rayquaza_map"), colors_of("flight_palette", assets), MAP)
