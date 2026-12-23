class_name Gen3IntroPresents
extends Gen3IntroScene # FireRed and LeafGreen's GAME FREAK scene: a star crosses the opening band, its sparks gather into the name, and the logo and PRESENTS follow.

const MUSIC: int = 321
const BAND := Rect2i(0, 32, 240, 96)
const STAR_AT: int = 8
const SMALL_AT: int = 38 # When the name's small sparks start, when its large ones do, and what comes after them.
const BIG_AT: int = 130
const NAME_AT: int = 171
const NAME_STEPS: int = 48
const LOGO_AT: int = 319
const LOGO_STEPS: int = 16
const PRESENTS_AT: int = 352
const LEAVE_AT: int = 443
const LEAVE_STEPS: int = 20
const END: int = 504
const SPOTS: Array[Vector2i] = [
	Vector2i(72, 80), Vector2i(136, 74), Vector2i(168, 80), Vector2i(120, 80), Vector2i(104, 86),
	Vector2i(88, 74), Vector2i(184, 74), Vector2i(56, 86), Vector2i(152, 86),
]
const SMALL_GAP: int = 7
const BIG_GAP: int = 10
const BIG_CEL: int = 8
const SEED: int = 354128453
const FLICKER: int = 90
const SPARK_TIME: int = 120
const SPAN := Vector2i(52, 188) # How far the name's sparks hop, by steps of 26.
const HOP: int = 26

var _star := Vector2i(248, 55)
var _dust: Array[Dictionary] = []
var _seed: int = SEED
var _rise: int = 0
var _sparks: Array[Dictionary] = []


func _step() -> void:
	if clock == STAR_AT:
		play(MUSIC)
	elif clock > STAR_AT and _star.x >= -8:
		_step_star()
	for grain: Dictionary in _dust:
		grain["age"] += 1
	_dust = _dust.filter(func(grain: Dictionary) -> bool: return grain["age"] <= SPARK_TIME)
	for spark: Dictionary in _sparks:
		_step_spark(spark)
	_sparks = _sparks.filter(func(spark: Dictionary) -> bool: return spark["left"] >= -50 and (spark["left"] >= 0 or not spark["again"]))
	var index: int = (clock - SMALL_AT) / SMALL_GAP - 1
	if clock > SMALL_AT and (clock - SMALL_AT) % SMALL_GAP == 0 and index < SPOTS.size() * 2:
		var spot: Vector2i = SPOTS[index % SPOTS.size()]
		_sparks.append({"x": spot.x, "y": spot.y * 16, "age": 0, "left": SPARK_TIME, "back": false, "again": index >= SPOTS.size()})
	if clock == END:
		finish()


func _step_star() -> void: # `SpriteCB_Star`, which drops a grain of dust on seven frames of eight.
	_star += Vector2i(-6, 1)
	var age: int = clock - STAR_AT
	if age % 8 == 0:
		return
	_seed = (_seed * 1103515245 + 24691) & 0xFFFFFFFF
	var speed := Vector2i((_seed >> 16 & 7) + 2, _rise)
	_rise = _rise + 1 if _rise < 3 else -3
	var from: Vector2i = _star + Vector2i(0, _bob(age)) + speed
	if from.x > 0 and from.x < 240:
		_dust.append({"from": from, "speed": speed, "age": 0})


func _bob(age: int) -> int:
	return Gen3Trig.sine(age * 3 + 64) >> 5


func _step_spark(spark: Dictionary) -> void: # `SpriteCB_SparklesSmall_Name`.
	spark["age"] += 1
	spark["left"] -= 1
	if spark["left"] < 0:
		spark["y"] += 4
		return
	spark["y"] += 1
	if int(spark["y"]) >> 4 > 86:
		spark["y"] = 74 * 16
	if spark["age"] < 16:
		return
	spark["age"] = 0
	spark["x"] += -HOP if spark["back"] else HOP
	if spark["x"] > SPAN.y or spark["x"] < SPAN.x:
		spark["x"] = (SPAN.x if spark["back"] else SPAN.y) * 2 - int(spark["x"])
		spark["back"] = not spark["back"]


static func _blend(passed: int, steps: int) -> Vector2i: # `StartBlendTask` from nothing to all, whose two halves move by turns.
	if passed >= steps * 2:
		return Vector2i(16, 0)
	var delta: int = 4096 / steps
	return Vector2i(((passed + 1) / 2 * delta) >> 8, (4096 - passed / 2 * delta) >> 8)


func picture() -> Image:
	var canvas := Gen3Canvas.new(backdrop("gf_palette"))
	if clock <= 2:
		return canvas.image
	canvas.draw(layer("gf_map", "gf_tiles", "gf_palette", Vector2i(32, 20)), Vector2i.ZERO)
	_draw_name(canvas)
	for index: int in SPOTS.size():
		var age: int = clock - BIG_AT - index * BIG_GAP
		if age >= 0 and age < BIG_CEL * 4:
			centered(canvas, cel("spark_big", "spark_palette", 4, age / BIG_CEL * 16, 16), SPOTS[index * 4 % SPOTS.size()])
	for spark: Dictionary in _sparks:
		centered(canvas, _spark(int(spark["age"]) / 4 % 4), Vector2i(spark["x"], int(spark["y"]) >> 4))
	for grain: Dictionary in _dust:
		var age: int = grain["age"]
		if age <= FLICKER or age & 1 == 0:
			centered(canvas, _spark(age / 4 % 4), ((grain["from"] as Vector2i) * 32 + (grain["speed"] as Vector2i) * age) / 32)
	if clock >= STAR_AT and _star.x >= -8:
		centered(canvas, cel("star", "star_palette", 2), _star + Vector2i(0, _bob(clock - STAR_AT)))
	var open: int = mini((clock - 2) * 8, BAND.size.y / 2)
	canvas.fill(Rect2i(0, 0, 240, 80 - open), backdrop("gf_palette"))
	canvas.fill(Rect2i(0, 80 + open, 240, 80 - open), backdrop("gf_palette"))
	return canvas.image


func _spark(index: int) -> Image:
	return cel("spark_small", "spark_palette", 1, index, 1)


func _draw_name(canvas: Gen3Canvas) -> void:
	if clock < NAME_AT or clock >= LEAVE_AT + LEAVE_STEPS * 2:
		return
	var words: Image = cached(["words", clock >= PRESENTS_AT], func() -> Image:
		var strip := Gen3Canvas.new(Gen3Canvas.CLEAR, BAND.size)
		if clock >= PRESENTS_AT:
			strip.draw(cel("gf_logo", "logo_palette", 4), Vector2i(104, 38 - BAND.position.y))
			strip.draw(cel("presents", "logo_palette", 8), Vector2i(88, 104 - BAND.position.y))
		strip.draw(cel("gf_text", "logo_palette", 18), Vector2i(48, 72 - BAND.position.y))
		return strip.image)
	var light := Vector2i(16, 0)
	if clock >= LEAVE_AT:
		light = Vector2i(16, 16) - _blend(clock - LEAVE_AT, LEAVE_STEPS)
	elif clock < NAME_AT + NAME_STEPS * 2:
		light = _blend(clock - NAME_AT, NAME_STEPS)
	if clock >= LOGO_AT and clock < PRESENTS_AT:
		var logo: Vector2i = _blend(clock - LOGO_AT, LOGO_STEPS)
		Gen3Light.mix(canvas.image, cel("gf_logo", "logo_palette", 4), Vector2i(104, 38), logo.x, logo.y)
	Gen3Light.mix(canvas.image, words, BAND.position, light.x, light.y)
