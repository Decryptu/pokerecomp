class_name Gen3BallRelease
extends RefCounted # pokeball.c's `SpriteCB_PokeballReleaseMon` and `SpriteCB_TradePokeball`, for a scene that has no battle: the ball, its sparks and the Pokémon in between.

const SE_BALL_OPEN: int = 15
const SE_BALL_TRADE: Dictionary = {&"ruby": 60, &"firered": 53, &"emerald": 60}
const BALL_COLOR: int = 31 | 22 << 5 | 30 << 10 # `gBallOpenFadeColors[BALL_POKE]`.
const SPARKS: int = 16
const SPARK_END: int = 50
const SPARK_FRAMES: Array[int] = [0, 1, 2, 0, 2, 1] # `sAnim_RegularBall`, whose fourth frame is flipped.
const OPENING: Array[int] = [1, 1, 1, 1, 1, 2, 2, 2, 2, 2]
const CLOSING: Array[int] = [1, 1, 1, 1, 1, 0, 0, 0, 0, 0]
const EMERGE: Array[int] = [40, 18, 12] # The affine script's first scale, its step and its frames.
const FLIGHT: int = 128
const TRADE_TIMER: int = 11
const TRADE_LIFT: int = 96

var done: bool = false
var clock: int = 0 # Frames since the ball appeared.
var mon_visible: bool = false
var white: int = 0 # How far the scene behind is faded to white.
var _scene_ref: WeakRef
var _scene: Gen3Scene:
	get: return _scene_ref.get_ref()
var _mon: Image
var _key: Variant
var _at: Vector2i
var _goal: Vector2i
var _recall: bool
var _delay: int
var _opened: int = -1 # Frames since the ball opened.
var _closed: int = -1
var _scale: int = 256
var _place: Vector2i
var lift: int = 0
var _tint: int = 0


func _init(scene: Gen3Scene, mon: Image, at: Vector2i, goal: Vector2i, options: Dictionary = {}) -> void: # Options: `recall` for the way back in, `delay` before the ball opens.
	_scene_ref = weakref(scene)
	_mon = mon
	_key = mon.get_instance_id()
	_at = at
	_goal = goal
	_recall = bool(options.get("recall", false))
	_delay = int(options.get("delay", 32))
	_place = goal if _recall else at
	mon_visible = _recall


func step() -> void:
	clock += 1
	if _delay > 0:
		_delay -= 1
		return
	_opened += 1
	if _opened == 0:
		_scene.play(SE_BALL_OPEN)
		mon_visible = true
	_flash()
	if _recall:
		_return()
	else:
		_emerge()


func _flash() -> void: # `LaunchBallFadeMonTaskForPokeball`: the scene to white and back while the ball's colour leaves the Pokémon.
	white = clampi(_opened if _opened <= 17 else 34 - _opened, 0, 16)
	_tint = clampi(34 - _opened, 0, 16)


func _emerge() -> void:
	_scale = mini(EMERGE[0] + EMERGE[1] * mini(_opened, EMERGE[2]), 256)
	var flown: int = mini(maxi(_opened - 1, 0) * 4, FLIGHT)
	_place = _at + (_goal - _at) * flown / FLIGHT
	if _opened > 0 and flown < FLIGHT:
		_place -= Vector2i.ONE * (Gen3ObjectEvents.SINE[flown] / 8)
	done = flown == FLIGHT and _tint == 0 and _opened * 2 > SPARK_END + SPARKS * 2


func _return() -> void:
	if _opened == TRADE_TIMER:
		_scene.play(int(SE_BALL_TRADE[_scene.engine]))
	_scale = maxi(256 - 2 * mini(_opened, 18) - 16 * maxi(_opened - 18, 0), 0)
	if _closed >= 0:
		_closed += 1
		done = _closed >= CLOSING.size()
	elif _scale <= 16:
		mon_visible = false
		_closed = 0
	else:
		lift = -(_opened * TRADE_LIFT) >> 8


func draw(canvas: Gen3Canvas) -> void:
	if mon_visible:
		var picture: Image = _scene.tinted(["ball", _key], _mon, _tint, BALL_COLOR)
		if _scale != 256:
			picture = Gen3Canvas.scaled(picture, Vector2i.ONE * maxi(64 * _scale >> 8, 1))
		Gen3Scene.centered(canvas, picture, _place + Vector2i(0, lift))
	var frame: int = _ball_frame()
	if frame >= 0:
		var sheet: Image = _scene.cached("ball", func() -> Image:
			return Gen3Canvas.tiles(_scene.shared.bytes("ball"), Gen3Canvas.colors(_scene.shared.bytes("ball_palette")), 2))
		canvas.draw(sheet, _at - Vector2i(8, 8), Rect2i(0, frame * 16, 16, 16))
	_draw_sparks(canvas)


func _ball_frame() -> int:
	if _opened < 0:
		return 0
	if _closed >= 0:
		return CLOSING[mini(_closed, CLOSING.size() - 1)]
	if _opened < OPENING.size():
		return OPENING[_opened]
	return OPENING[-1] if _recall else -1


func _draw_sparks(canvas: Gen3Canvas) -> void: # `PokeBallOpenParticleAnimation`: one a frame, each circling outward from above the ball.
	for index: int in SPARKS if _opened >= 0 else 0:
		var age: int = _opened - index - 1
		if age < 0 or age * 2 >= SPARK_END:
			continue
		var angle: int = (index & 7) * 32
		var at: Vector2i = _at + Vector2i(Gen3Scene.sine(angle, age * 2), Gen3Scene.cosine(angle, age * 2) - 5)
		var frame: int = SPARK_FRAMES[age % SPARK_FRAMES.size()]
		canvas.draw(_spark(frame, age % SPARK_FRAMES.size() == 3), at - Vector2i(4, 4))


func _spark(frame: int, flipped: bool) -> Image:
	return _scene.cached(["spark", frame, flipped], func() -> Image:
		var picture: Image = Gen3Canvas.tiles(_scene.shared.bytes("particles"), Gen3Canvas.colors(_scene.shared.bytes("particles_palette")), 1, frame, 1)
		return Gen3Canvas.flipped(picture) if flipped else picture)
