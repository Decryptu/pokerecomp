class_name Gen3KantoTitle
extends Gen3Scene # title_screen.c on FireRed and LeafGreen: a band of light over the Pokémon, its three flashes, the strips sliding in, then flames or leaves under the logo.

enum Phase { BAND, REVEAL, RUN, CRY, RESTART }

const MUSIC: int = 278
const RUN_TIME: int = 2700 # `Task_TitleScreenTimer`.
const PALE: int = 30 | 30 << 5 | 31 << 10
const CLEAR_SAVE: Array[int] = [PokeButton.B, PokeButton.SELECT, PokeButton.UP]
const GRAYS: Array[int] = [0, 5, 11, 16, 21, 27, 31] # `sRoundedDownGrayscaleMap`, by fives.
const SLIDE: int = 24
const SLASH_WAIT: int = 540
const SLASH_LIGHT: int = 13
const STREAKS: Array[int] = [40, 80, 110, 60, 90, 70, 100, 50]
const SEED: int = 30840
const SPECIES: Dictionary = {RomRegistry.FIRERED: 6, RomRegistry.LEAFGREEN: 3}

var phase: Phase = Phase.BAND
var _assets: Gen3Assets
var _band: int = 128
var _state: int = 0
var _count: int = 0
var _gray: bool = true
var _logo_shown: bool = false
var _border: int = 0 # The columns of the strips behind that show, and how far right the words' strip still is; it is black until it slides.
var _words: int = 0
var _words_black: bool = true
var _slide: int = -1
var _blend: Dictionary = {} # `BlendPalettesGradually` on the Pokémon's palette.
var _blink: int = 0
var _blinked: bool = false
var _slash := Vector2i(-32, 27)
var _slash_wait: int = SLASH_WAIT
var _spawn_wait: int = 0
var _spawn_left: int = 0
var _spawn_shift: int = 0
var _seed: int = SEED
var _sparks: Array[Dictionary] = []
var _streaks: Array[Dictionary] = []
var _ended: bool = false
var _lettered: bool = true


func _init(game_data: GameData) -> void:
	super(game_data)
	_assets = data.gen3_assets(&"title")
	tints[&"mon"] = [16, BLACK]
	music(MUSIC)


func _step() -> void:
	if phase < Phase.RUN and (hit(PokeButton.A) or hit(PokeButton.B) or hit(PokeButton.START)):
		_settle()
		return
	match phase:
		Phase.BAND:
			_band -= 4
			if _band < 0:
				phase = Phase.REVEAL
		Phase.REVEAL: _step_reveal()
		Phase.RUN: _step_run()
		Phase.CRY: _step_cry()
		Phase.RESTART:
			if not fading():
				finish({"action": "restart"})
	_step_slide()
	_step_blend()
	if phase >= Phase.RUN:
		_step_moving()


func help_context() -> int: # `SetTitleScreenScene_Run` turns the HELP system on.
	return Gen3HelpTopics.Context.TITLE if phase >= Phase.RUN else 0


func _settle() -> void: # `LoadMainTitleScreenPalsAndResetBgs`.
	phase = Phase.RUN
	_band = -1
	_slide = -1
	_blend = {}
	_gray = false
	_logo_shown = true
	_border = Gen3Canvas.SIZE.x
	_words = 0
	_words_black = false
	_fader.reset_fade()
	tints.clear()


func strip_lettering() -> void:
	_settle()
	_lettered = false
	_logo_shown = false


func _advance(ready: bool) -> bool:
	if ready:
		_state += 1
		_count = 0
	return ready


func _step_reveal() -> void: # `SetTitleScreenScene_FadeIn`.
	_count += 1
	match _state:
		0:
			if _advance(_count > 11):
				tint([&"mon"], 9, 16, 0, BLACK)
		1: _advance(not fading())
		2:
			if _advance(_count > 36):
				_slide = 0
				_start_blend(5, 1, 16)
		3, 5:
			if _advance(_blend.is_empty()):
				_start_blend(5, 15, 0)
		4:
			if _advance(_count > 20):
				_start_blend(5, 1, 16)
		6:
			if _advance(_count > 20):
				_start_blend(4, 0, 16)
		7:
			if _advance(_blend.is_empty()):
				_gray = false
				_logo_shown = true
				tint([&"logo"], 1, 16, 0, PALE)
				_start_blend(1, 15, 0, 1)
		8:
			if _blend.is_empty() and not fading():
				phase = Phase.RUN


func _start_blend(by: int, from: int, to: int, delay: int = 0) -> void:
	_blend = {"by": by, "level": from, "to": to, "delay": delay, "wait": 0}
	tints[&"mon"] = [from, PALE]


func _step_blend() -> void:
	if _blend.is_empty():
		return
	if int(_blend["wait"]) > 0:
		_blend["wait"] -= 1
		return
	_blend["wait"] = _blend["delay"]
	tints[&"mon"] = [_blend["level"], PALE]
	if _blend["level"] == _blend["to"]:
		_blend = {}
	else:
		_blend["level"] = move_toward(int(_blend["level"]), int(_blend["to"]), int(_blend["by"]))


func _step_slide() -> void: # `Task_TitleScreen_SlideWin0`.
	if _slide < 0:
		return
	_slide += 1
	if _slide <= 11:
		_border = mini((_slide - 1) * SLIDE, Gen3Canvas.SIZE.x)
	elif _slide == 22:
		_words_black = false
		_words = Gen3Canvas.SIZE.x
	elif _slide > 22:
		_words = maxi(_words - SLIDE, 0)
		if _words == 0:
			_slide = -1


func _step_run() -> void:
	if CLEAR_SAVE.all(func(button: int) -> bool: return button in held):
		finish({"action": "clear_save"})
	elif hit(PokeButton.A) or hit(PokeButton.START):
		phase = Phase.CRY
		_count = 0
		cry(SPECIES[data.id])
	elif clock >= RUN_TIME and _lettered:
		phase = Phase.RESTART
		fade_music(10)
		fade(3, 0, 16)


func _step_cry() -> void:
	_count += 1
	if _count <= 91 or _slash_moving():
		return
	if not _ended:
		_ended = true
		fade(0, 0, 16, WHITE)
		fade_music(4)
	elif not fading():
		finish({"action": "start"})


func _step_moving() -> void:
	_blink += 1
	if _blink >= (30 if _blinked else 60):
		_blink = 0
		_blinked = not _blinked
	_step_slash()
	if data.id == RomRegistry.FIRERED:
		_step_flames()
	else:
		_step_leaves()


func _slash_moving() -> bool:
	return _slash.x > -32


func _step_slash() -> void:
	if _slash_moving() or _slash_wait <= 0:
		_slash.x += 9
		if _slash.x == 67:
			_slash.y -= 7
		elif _slash.x == 148:
			_slash.y += 7
		if _slash.x > 272:
			_slash = Vector2i(-32, _slash.y)
			_slash_wait = SLASH_WAIT
	elif phase == Phase.RUN:
		_slash_wait -= 1


func _rand() -> int: # `TitleScreen_rand`.
	_seed = (_seed * 0x41C64E6D + 24691) & 0xFFFFFFFF
	return _seed >> 16


func _step_flames() -> void: # `Task_FlameSpawner`: sixteen every eighteen frames.
	for spark: Dictionary in _sparks:
		spark["age"] += 1
		spark["at"] += Vector2i(-int(spark["speed"].x), spark["speed"].y)
	_sparks = _sparks.filter(func(spark: Dictionary) -> bool: return spark["age"] < 57 and spark["at"].x >= -128 and spark["at"].y >= 256)
	_spawn_left += 1
	if _spawn_left < _spawn_wait:
		return
	_spawn_left = 0
	_spawn_wait = 18
	_rand()
	var speed := _flame_speed()
	var y: int = _rand() % 3 + 116
	var x: int = _rand() % 240
	if _rand() % 16 >= 8:
		_add_spark(Vector2i(x, y), speed)
	for index: int in 15:
		_add_spark(Vector2i(_spawn_shift + _assets.bytes("flame_places")[index], y), speed)
		speed = _flame_speed()
	_spawn_shift = (_spawn_shift + 1) & 3


func _flame_speed() -> Vector2i:
	var x: int = _rand() % 4 - 2
	return Vector2i(x, _rand() % 8 - 16)


func _add_spark(at: Vector2i, speed: Vector2i) -> void:
	_sparks.append({"at": at * 16, "speed": speed, "age": 0})


func _step_leaves() -> void: # `Task_LeafSpawner`, and four streaks from the start.
	if _streaks.is_empty():
		for index: int in 4:
			_streaks.append({"x": 256 + 40 * index, "row": index})
	for streak: Dictionary in _streaks:
		streak["x"] -= 7
		if streak["x"] < -16:
			streak["x"] = 256
			streak["row"] = (int(streak["row"]) + 1) % STREAKS.size()
	for spark: Dictionary in _sparks:
		spark["age"] += 1
		spark["at"] += Vector2i(-int(spark["speed"].x), spark["speed"].y)
	_sparks = _sparks.filter(func(spark: Dictionary) -> bool: return spark["at"].x >= -128 and spark["at"].y >= 256 and spark["at"].y < 201 * 16)
	_spawn_left += 1
	if _spawn_left < _spawn_wait:
		return
	_spawn_left = 0
	_spawn_wait = _rand() % 6 + 6
	var kind: int = _rand() % 30
	var speed: int = 16 if kind < 6 else 24 if kind < 12 else 48
	var rise: int = _rand() % 4 - 2
	_add_spark(Vector2i(240, _rand() % 88 + 32), Vector2i(speed, rise))


func picture() -> Image:
	var canvas := Gen3Canvas.new()
	canvas.image.blit_rect(_map("border", 14, false), Rect2i(0, 0, _border, 160), Vector2i.ZERO)
	_draw_sparks(canvas)
	if _words_black:
		canvas.draw(tinted("words", _map("text", 15, false), 16, BLACK), Vector2i.ZERO)
	else:
		canvas.draw(_map("text", 15, _blinked) if _lettered else cached("strips", _strips), Vector2i(_words, 0))
	var mon: Image = _mon()
	var faded: Array = tints.get(&"mon", [0, PALE])
	canvas.draw(tinted(["mon", _gray], mon, faded[0], faded[1]), Vector2i.ZERO)
	if phase == Phase.BAND:
		_draw_band(canvas, mon)
	if _logo_shown:
		_draw_logo(canvas)
	return shaded(canvas)


func _map(name: String, bank: int, blinked: bool) -> Image:
	return cached([name, blinked], func() -> Image:
		var colors := PackedInt32Array()
		colors.resize(256)
		var own: PackedInt32Array = colors_of("mon_palette" if name == "mon" else "text_palette", _assets)
		for index: int in 16:
			colors[bank * 16 + index] = own[6 if blinked and index in range(1, 6) else index]
		return Gen3Canvas.tilemap(_assets.bytes(name + "_tiles"), _assets.bytes(name + "_map"), colors, Vector2i(32, 20)))


func _strips() -> Image: # The words' strip in the colours its rows open with.
	var out: Image = _map("text", 15, false).duplicate()
	for y: int in out.get_height():
		out.fill_rect(Rect2i(0, y, out.get_width(), 1), out.get_pixel(0, y))
	return out


func _mon() -> Image:
	if not _gray:
		return _map("mon", 13, false)
	return cached("gray", func() -> Image:
		var colors := PackedInt32Array()
		colors.resize(13 * 16)
		var palette: PackedByteArray = _assets.bytes("mon_palette")
		for index: int in 16:
			var color: int = palette.decode_u16(index * 2)
			var gray: int = ((color & 31) * 76 + (color >> 5 & 31) * 151 + (color >> 10 & 31) * 29) >> 8
			gray = GRAYS[mini(gray, 31) / 5]
			colors.append(Gen3FieldVram.rgba(gray * 0x421) if index > 0 else Gen3Canvas.CLEAR)
		return Gen3Canvas.tilemap(_assets.bytes("mon_tiles"), _assets.bytes("mon_map"), colors, Vector2i(32, 20)))


func _draw_band(canvas: Gen3Canvas, mon: Image) -> void: # `UpdateScanlineEffectRegBuffer`: the Pokémon's rows, whiter the nearer they are to the band.
	for y: int in range(maxi(_band - 15, 0), mini(_band + 16, 160)):
		var light: int = 15 - absi(y - _band)
		var row: Image = Gen3Canvas.solid(Vector2i(256, 160), light * 0x11 << 24 | 0xFFFFFF)
		canvas.image.blend_rect_mask(row, mon, Rect2i(0, y, 240, 1), Vector2i(0, y))


func _draw_logo(canvas: Gen3Canvas) -> void:
	var logo: Image = cached("logo", func() -> Image:
		return Gen3Canvas.tilemap8(_assets.bytes("logo_tiles"), _assets.bytes("logo_map"), Gen3Canvas.colors(_assets.bytes("logo_palette")), Vector2i(32, 20), true))
	canvas.draw(tinted("logo", logo, tints.get(&"logo", [0])[0], PALE), Vector2i.ZERO)
	if _slash_moving():
		var at: Vector2i = _slash - Vector2i(32, 32)
		var shape: Image = cached("slash", func() -> Image: return Gen3Canvas.tiles(_assets.bytes("shine"), colors_of("text_palette", _assets), 8))
		var part: Image = Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
		part.blit_rect(tinted("logo", logo, SLASH_LIGHT, WHITE), Rect2i(at, Vector2i(64, 64)), Vector2i.ZERO)
		canvas.image.blend_rect_mask(part, shape, Rect2i(0, 0, 64, 64), at)


func _draw_sparks(canvas: Gen3Canvas) -> void:
	if not _streaks.is_empty():
		var streak_picture: Image = cached("streak", func() -> Image: return Gen3Canvas.tiles(_assets.bytes("streak"), colors_of("sparks_palette", _assets), 4))
		for streak: Dictionary in _streaks:
			centered(canvas, streak_picture, Vector2i(streak["x"], STREAKS[streak["row"]]))
	for spark: Dictionary in _sparks:
		var age: int = spark["age"]
		var at: Vector2i = spark["at"]
		var cel: int = (age + 3) / 6 if data.id == RomRegistry.FIRERED else age / 8 % 11
		centered(canvas, cached(["spark", cel], func() -> Image:
			return Gen3Canvas.tiles(_assets.bytes("sparks"), colors_of("sparks_palette", _assets), 2, cel * 4, 4)), Vector2i(at.x >> 4, at.y >> 4))
