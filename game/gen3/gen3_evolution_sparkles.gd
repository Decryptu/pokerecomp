class_name Gen3EvolutionSparkles
extends RefCounted # evolution_graphics.c: the four showers of sparkles around an evolving Pokémon, each a task the scene waits for.

enum Shower { SPIRAL, ARC, CIRCLE, SPRAY }

const TICKS: Array[int] = [64, 96, 48, 128]
const SETTLE: int = 97 # What the spiral waits for after its last sparkle.
const TOP: Array[int] = [88, 8, 56, 56] # Where each shower's sparkles start.
const SMALLEST: int = 0x3C0 # `sEvoSparkleMatrices`: the first of matrices 20 to 31, each 0x40 larger.
const FULL: int = 11
const CIRCLE_SPEEDS: Dictionary = {0: 4, 32: 8}

var running: bool = false
var flash: bool = false # The spray asks the scene for its flash back from white at tick 32.
var _scene_ref: WeakRef
var _scene: Gen3Scene:
	get: return _scene_ref.get_ref()
var _picture: Image
var _shower: Shower
var _tick: int = 0
var _left: int = 0
var _sparkles: Array[Dictionary] = []


func _init(scene: Gen3Scene, assets: Gen3Assets) -> void:
	_scene_ref = weakref(scene)
	_picture = Gen3Canvas.tiles(assets.bytes("sparkle"), Gen3Canvas.colors(assets.bytes("sparkle_palette")), 1)


func start(shower: Shower) -> void:
	_shower = shower
	_tick = 0
	_left = SETTLE if shower == Shower.SPIRAL else 1
	running = true


func step(rand: Callable) -> void: # [param rand] is `Random`.
	flash = false
	for sparkle: Dictionary in _sparkles:
		_move(sparkle)
	_sparkles = _sparkles.filter(func(sparkle: Dictionary) -> bool: return not sparkle["dead"])
	if not running:
		return
	if _tick < TICKS[_shower]:
		_emit(rand)
		_tick += 1
	elif _left > 0:
		_left -= 1
	else:
		running = false


func _emit(rand: Callable) -> void:
	match _shower:
		Shower.SPIRAL:
			for index: int in 4 if _tick & 7 == 0 else 0:
				_add((_tick & 120) * 2 + index * 64, 48, 0)
		Shower.ARC:
			for index: int in 9 if _tick < 6 else 0:
				_add(index * 16, 8, 0)
		Shower.CIRCLE:
			for index: int in 16 if CIRCLE_SPEEDS.has(_tick) else 0:
				_add(index * 16, 120, int(CIRCLE_SPEEDS[_tick]))
		Shower.SPRAY:
			flash = _tick == 32
			for index: int in 8 if _tick == 0 else 1 if _tick < 50 and _tick != 32 else 0:
				_add(0, 48 + (int(rand.call()) & 63), 3 - int(rand.call()) % 7)


func _add(angle: int, amplitude: int, speed: int) -> void:
	_sparkles.append({"shower": _shower, "angle": angle, "amplitude": amplitude, "speed": speed, "tick": 0, "y": TOP[_shower],
		"at": Vector2i(120, TOP[_shower]), "behind": _shower == Shower.SPRAY, "size": 5 if _shower == Shower.ARC else FULL, "hidden": false, "dead": false})


func _move(sparkle: Dictionary) -> void:
	var tick: int = sparkle["tick"]
	var angle: int = sparkle["angle"]
	var amplitude: int = sparkle["amplitude"]
	var x: int = 120 + Gen3Scene.cosine(angle, amplitude)
	var lift: int = Gen3Scene.sine(angle, amplitude)
	match sparkle["shower"]:
		Shower.SPIRAL:
			sparkle["dead"] = int(sparkle["y"]) <= 8
			sparkle["y"] = 88 - tick * tick / 80
			sparkle["angle"] = angle + 4
			sparkle["amplitude"] = amplitude - (tick & 1)
			sparkle["behind"] = lift / 4 <= 0
			sparkle["size"] = mini(int(sparkle["amplitude"]) / 4, FULL)
			lift /= 4
		Shower.ARC:
			sparkle["dead"] = int(sparkle["y"]) >= 88
			sparkle["y"] = 8 + tick * tick / 5
			sparkle["amplitude"] = 8 + Gen3Scene.sine(tick * 4, 40)
			lift /= 4
		Shower.CIRCLE:
			sparkle["dead"] = amplitude <= 8
			sparkle["amplitude"] = amplitude - int(sparkle["speed"])
			sparkle["angle"] = angle + 4
		Shower.SPRAY:
			sparkle["dead"] = angle >= 128
			sparkle["y"] = int(sparkle["y"]) + (1 if tick & 3 == 0 else 0)
			x = 120 + int(sparkle["speed"]) * tick / 3
			lift = -lift
			sparkle["angle"] = angle + 1
			sparkle["size"] = maxi(FULL - (angle + 1) * 12 / 128, 0)
			sparkle["behind"] = angle < 64
	sparkle["at"] = Vector2i(x, int(sparkle["y"]) + lift)
	sparkle["tick"] = tick + 1


func draw(canvas: Gen3Canvas, behind: bool, white: int) -> void:
	for sparkle: Dictionary in _sparkles:
		if bool(sparkle["behind"]) == behind:
			Gen3Scene.centered(canvas, _sized(int(sparkle["size"]), white), sparkle["at"])


func _sized(size: int, white: int) -> Image:
	return _scene.cached(["sparkle", size, white], func() -> Image:
		var side: int = 8 * 256 / (SMALLEST - size * 0x40)
		return Gen3Canvas.scaled(_scene.tinted("sparkle", _picture, white, Gen3Scene.WHITE), Vector2i(side, side)))
