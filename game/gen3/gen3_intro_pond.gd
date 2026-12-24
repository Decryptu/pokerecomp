class_name Gen3IntroPond
extends Gen3IntroScene # The first scene of intro.c in Ruby, Sapphire and Emerald: drops falling in the pond, GAME FREAK, then the way up through the leaves as something flies past.

const MUSIC: int = 414
const LAYERS := Vector2i(32, 32)
const HEIGHTS: Array[int] = [40, 24, 80] # Where the three nearer layers start, and how fast they come down.
const ENGINES: Dictionary = {
	&"ruby": {"logo": 561, "pan": 741, "speeds": [0x18000, 0x10000, 0xC000], "shadow": 880},
	&"emerald": {"logo": 129, "pan": 562, "speeds": [0xC000, 0x8000, 0x6000], "shadow": 833},
}
const PAN_END: int = 904
const FADE_AT: int = 1008
const END: int = 1027
const LETTERS: Array = [[0, -72], [1, -56], [2, -40], [3, -24], [4, 8], [5, 24], [3, 40], [1, 56], [6, 72]] # GAME FREAK's letters and their places.
const PRESENTS: Array[int] = [0, 1, 2, 3, 2, 4, 5, 3]
const LOGO_Y: int = 44 # The top of the strip the words and the logo are drawn on.
const LOGO_IN: int = 64
const LOGO_HOLD: int = 128
const LETTER_WAITS: Array[int] = [0, 23, 23, 49, 62, 36, 36, 10, 10]
const LETTER_SPEEDS: Array[int] = [-256, -192, -128, -64, 0, 64, 128, 192, 256]
const LETTER_COLORS: Dictionary = {15: 0, 4: 16, 10: 32} # Which of the palette's colours take which row of `letter_fade`.
const COLOR_AT: int = 147
const LEAVE_AT: int = 257
const GROW_AT: int = 273
const GROW_TIME: int = 48
const SPARKLES: Array[Vector2i] = [
	Vector2i(124, 40), Vector2i(102, 30), Vector2i(77, 30), Vector2i(54, 15), Vector2i(148, 9), Vector2i(63, 28),
	Vector2i(93, 40), Vector2i(148, 32), Vector2i(173, 41), Vector2i(94, 20), Vector2i(208, 38),
]
const SPARKLES_AT: int = 561
const SPARKLE_GAP: int = 13
const SPARKLE_TIME: int = 12

var _look: Dictionary
var _drops: Array[Gen3WaterDrop] = []
var _shadow: Dictionary = {}


func _init(game_data: GameData) -> void:
	super(game_data)
	_look = ENGINES[engine]
	shade = 16
	_drops.append(Gen3WaterDrop.new(Vector2i(236, -14), 0x200, 0x78, false))


func _step() -> void:
	counter = clock
	match counter:
		0:
			music(MUSIC)
			fade(0, 16, 0)
		76: _drops[0].cue = 1
		251: _drops[0].cue = 2
		368: _drops.append(Gen3WaterDrop.new(Vector2i(48, 0), 0x400, 0x70, true))
		384: _drops.append(Gen3WaterDrop.new(Vector2i(200, 60), 0x400, 0x80, true))
		FADE_AT: fade(0, 0, 16, WHITE)
		END: finish()
	for drop: Gen3WaterDrop in _drops:
		drop.step()
	if counter == int(_look["shadow"]):
		_shadow = {"at": Vector2i(120 if engine == &"emerald" else 200, 160), "offset": Vector2i.ZERO, "scale": 128, "turn": -24, "way": 0, "age": 0, "far": false}
	elif not _shadow.is_empty():
		_shadow["age"] += 1
		if engine == &"emerald":
			_fly_past()
		else:
			_fly_away()


func _fly_past() -> void: # `SpriteCB_FlygonSilhouette`.
	var way: int = _shadow["way"]
	_shadow["shown"] = _shadow["scale"]
	if _shadow["far"]:
		_shadow["offset"] = Vector2i(sine(way, 34), -cosine(way, 60))
		_shadow["scale"] += 2
		_shadow["way"] += int(int(_shadow["age"]) % 5 == 0)
		return
	_shadow["offset"] = Vector2i(-sine(way, 140), -sine(way, 120))
	_shadow["scale"] += 7
	_shadow["way"] += 3
	if _shadow["at"].x + _shadow["offset"].x <= -16:
		_shadow.merge({"far": true, "at": Vector2i(20, 40), "offset": Vector2i.ZERO, "scale": 512, "way": 16}, true)


func _fly_away() -> void: # The Eon Pokémon's, which leans as it goes.
	var way: int = _shadow["way"]
	if way < 80:
		_shadow["offset"] = Vector2i(-sine(way, 140), -sine(way, 120))
		_shadow["far"] = way > 64
	_shadow["shown"] = [_shadow["turn"], _shadow["scale"]]
	_shadow["scale"] += 8 if _shadow["scale"] < 256 else 32
	_shadow["turn"] = mini(int(_shadow["turn"]) + 1, 24)
	if way < 64:
		_shadow["way"] += 2
	elif int(_shadow["age"]) & 3 == 0:
		_shadow["way"] += 1


func _rise(index: int) -> int: # `BG0VOFS` and the two behind it.
	var passed: int = clampi(counter - int(_look["pan"]) + 1, 0, PAN_END - int(_look["pan"]))
	return ((HEIGHTS[index] << 16) - passed * int(_look["speeds"][index])) >> 16


func picture() -> Image:
	var canvas := Gen3Canvas.new(backdrop("pond_palette"))
	canvas.draw(_pond(3), Vector2i.ZERO)
	if not _shadow.is_empty() and _shadow["far"]:
		_draw_shadow(canvas)
	for index: int in [2, 1, 0]:
		if index == 0 and engine == &"emerald":
			_draw_sparkles(canvas)
		canvas.draw(_pond(index), Vector2i(0, -_rise(index)))
	if not _shadow.is_empty() and not _shadow["far"]:
		_draw_shadow(canvas)
	for index: int in range(_drops.size() - 1, -1, -1):
		_draw_drop(canvas, _drops[index])
	if engine == &"emerald":
		_draw_letters(canvas)
	else:
		_draw_words(canvas)
	return shaded(canvas)


func _pond(index: int) -> Image:
	return layer("pond_map%d" % index, "pond_tiles", "pond_palette", LAYERS)


func _draw_shadow(canvas: Gen3Canvas) -> void:
	var sprite: Image = cel("shadow", "shadow_palette", 8)
	var at: Vector2i = _shadow["at"] + _shadow["offset"]
	if engine == &"emerald":
		grown(canvas, sprite, at, _shadow.get("shown", 256))
	elif _shadow.has("shown"):
		var turn: int = _shadow["shown"][0]
		var scale: int = _shadow["shown"][1]
		var wide: Image = Image.create_empty(sprite.get_width() * 2, sprite.get_height() * 2, false, Image.FORMAT_RGBA8)
		wide.blit_rect(sprite, Rect2i(Vector2i.ZERO, sprite.get_size()), sprite.get_size() / 2)
		var across: int = cosine(turn, scale)
		var along: int = sine(turn, scale)
		centered(canvas, Gen3Trig.transformed(wide, [across, along, -along, across]), at)


func _draw_drop(canvas: Gen3Canvas, drop: Gen3WaterDrop) -> void:
	for index: int in range(drop.rings.size() - 1, -1, -1):
		var ring: Dictionary = drop.rings[index]
		if ring["scale"] > 0:
			grown(canvas, _ring(ring["palette"]), drop.at + drop.offset, ring["scale"]) # The offset it fell with, which it was moved by once already.
	if drop.phase == Gen3WaterDrop.Phase.RINGS:
		return
	for part: int in [2, 1, 0]:
		var matrix: Array[int] = []
		matrix.assign(drop.matrices[part])
		centered(canvas, cached(["drop", part, matrix], func() -> Image:
			return Gen3Trig.transformed(cel("drops", "drops_palette", 4, [0, 16, 24][part], 16), matrix)), drop.at + drop.offset)


func _ring(shift: int) -> Image: # Its palettes are the drop's own, moved [param shift] colours down.
	return cached(["ring", shift], func() -> Image:
		var own: PackedInt32Array = colors_of("drops_palette", assets, true)
		var colors := PackedInt32Array()
		for index: int in 16:
			colors.append(Gen3Canvas.CLEAR if index == 0 else own[index - shift] if index >= shift else Gen3FieldVram.rgba(BLACK))
		return Gen3Canvas.tiles(assets.bytes("drops"), colors, 8, 48, 32))


func _light(step: int) -> Vector2i: # A row of `gTitleScreenAlphaBlend`.
	var alpha: int = data.gen3_assets(&"title").bytes("alpha").decode_u16(clampi(step, 0, 31) * 2)
	return Vector2i(alpha & 31, alpha >> 8 & 31)


func _draw_words(canvas: Gen3Canvas) -> void: # `CreateGameFreakLogo` in Ruby and Sapphire: all of it comes and goes at once.
	var passed: int = counter - int(_look["logo"])
	var out: int = passed - LOGO_IN - LOGO_HOLD
	if passed < 0 or out > LOGO_IN:
		return
	var words: Image = cached("words", func() -> Image:
		var strip := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(240, 64))
		centered(strip, cel("drops", "logo_palette", 4, 128, 32), Vector2i(120, 76 - LOGO_Y))
		for row: Array in LETTERS:
			centered(strip, _letter(row[0]), Vector2i(120 + int(row[1]), 76 - LOGO_Y))
		for index: int in PRESENTS.size():
			strip.draw(cel("drops", "logo_palette", 1, 112 + PRESENTS[index], 1), Vector2i(88 + index * 8, 88 - LOGO_Y))
		return strip.image)
	var light: Vector2i = _light((LOGO_IN - 1 - passed) / 2 if out < 0 else (out + 1) / 2)
	Gen3Light.mix(canvas.image, words, Vector2i(0, LOGO_Y), light.x, light.y)


func _letter(index: int) -> Image:
	return cel("drops", "logo_palette", 2, 80 + index * 4, 4)


func _shades() -> int: # The row of `letter_fade` the words are at, which runs down and up once, or -1 before it.
	var turn: int = (counter - COLOR_AT) / 3
	return -1 if counter < COLOR_AT else absi(9 - turn) - int(turn > 9) if turn < 20 else 9


func _word(name: String, first: int, columns: int, count: int) -> Image: # `SpriteCB_LogoLetter`'s changes to the logo's palette.
	var row: int = _shades()
	return cached([name, first, row], func() -> Image:
		var colors: PackedInt32Array = colors_of("logo_palette", assets).duplicate()
		var turns: PackedInt32Array = colors_of("letter_fade", assets, true)
		for index: int in LETTER_COLORS:
			if row >= 0:
				colors[index] = turns[int(LETTER_COLORS[index]) + row]
		return Gen3Canvas.tiles(assets.bytes("drops"), colors, columns, first, count))


func _draw_letters(canvas: Gen3Canvas) -> void: # Emerald's: the letters spring up, turn from shade to shade with the logo behind them, then fly apart.
	var grow: int = counter - GROW_AT
	if grow > GROW_TIME:
		return
	var strip := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(240, 64))
	for index: int in LETTERS.size():
		var age: int = counter + 1 - LETTER_WAITS[index]
		if age < 0:
			continue
		var size: int = 128 + mini(age, 16) * 16 - clampi(age - 16, 0, 8) * 16
		var x: int = 120 + int(LETTERS[index][1])
		if grow >= 0:
			size = 256 + grow * 8
			x += grow * LETTER_SPEEDS[index] / 256
		grown(strip, _word("letter", 80 + int(LETTERS[index][0]) * 4, 2, 4), Vector2i(x, 76 - LOGO_Y), 0x10000 / size)
	var entered: int = counter - int(_look["logo"])
	var logo := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(64, 128)) if entered >= 0 else null
	if logo != null:
		grown(logo, _word("logo", 128, 4, 32), Vector2i(32, 64), 0x10000 / (256 + maxi(grow, 0) * 2))
	var light: Vector2i = _light((LOGO_IN - 2 - entered) / 2 if entered < LOGO_IN else (counter - LEAVE_AT + 2) / 2)
	if logo != null:
		Gen3Light.mix(canvas.image, logo.image, Vector2i(88, 10), light.x, light.y)
	if grow >= 0:
		Gen3Light.mix(canvas.image, strip.image, Vector2i(0, LOGO_Y), light.x, light.y)
	else:
		canvas.draw(strip.image, Vector2i(0, LOGO_Y))


func _draw_sparkles(canvas: Gen3Canvas) -> void: # `Task_CreateSparkles`: one after another, each where the leaves will have come down to.
	var passed: int = counter - SPARKLES_AT
	if passed < 0 or passed >= SPARKLES.size() * SPARKLE_GAP or passed % SPARKLE_GAP >= SPARKLE_TIME:
		return
	var index: int = passed / SPARKLE_GAP
	var born: int = index * SPARKLE_GAP
	if born < 120:
		centered(canvas, cel("sparkle", "lightning_palette", 2, passed % SPARKLE_GAP / 2 % 5 * 4, 4), SPARKLES[index] + Vector2i(0, (born + 2) / 2))
