class_name Gen3HoennTitle
extends Gen3Scene # title_screen.c on Ruby, Sapphire and Emerald: the logo under its shines, the version banner, then the legendary behind drifting light.

enum Phase { OPEN, SHINE, BANNER, RUN, LEAVE }

const MUSIC: int = 413
const MUSIC_LENGTH: int = 5993 # The frames MUS_TITLE plays, after which the opening returns.
const SKIPS: Array[int] = [PokeButton.A, PokeButton.B, PokeButton.START, PokeButton.SELECT]
const CLEAR_SAVE: Array[int] = [PokeButton.B, PokeButton.SELECT, PokeButton.UP]
const SHINE_TIME: int = 256
const BANNER_TIME: int = 144
const LOGO_LEFT: int = 29
const BANNER := Vector2i(66, 66)
const SHINE_Y: int = 36
const PAD: int = 8
const SHINE_GREEN: int = 24 | 31 << 5 | 12 << 10
const ENGINES: Dictionary = { # `shines` by the count left, as `[first x, speed, flashes the backdrop, shows]`. `outline` is the logo colour that flashes with it.
	&"ruby": {"glow": 8, "shines": {160: [[0, 4, true, true]], 64: [[0, 4, true, true]]}, "rise": 40, "fade": 64, "wait": 24, "hold": 2, "press": [72, 3], "copyright": 40, "light": [15, 16], "drift": 2, "cloud_tiles": "legend_tiles"},
	&"emerald": {"glow": 12, "shines": {176: [[0, 4, true, false], [0, 8, false, true], [-80, 8, false, true]], 64: [[0, 4, true, true]]}, "rise": 64, "fade": 64, "wait": 0, "hold": 1, "press": [48, 5], "copyright": 48, "light": [6, 15], "drift": 4, "cloud_tiles": "cloud_tiles"},
}
const OUTLINES: Dictionary = {RomRegistry.RUBY: 21, RomRegistry.SAPPHIRE: 26}

var phase: Phase = Phase.OPEN
var _assets: Gen3Assets
var _look: Dictionary
var _count: int = SHINE_TIME
var _drop: int = 32 # The logo's rows still to climb.
var _ticks: int = 0
var _backdrop: int = BLACK
var _shines: Array[Dictionary] = []
var _palette := PackedInt32Array()
var _wave: Array[int] = []
var _legend: Image
var _legend_glow: int = -1
var _answer: String = "start"
var _lettered: bool = true


func _init(game_data: GameData) -> void:
	super(game_data)
	_assets = data.gen3_assets(&"title")
	_look = ENGINES[engine]
	_palette = Gen3Canvas.colors(_assets.bytes("logo_palette") + _assets.bytes("legend_palette"))
	for line: int in 256:
		_wave.append(int(Gen3Trig.SINE[line * 4 & 255]) * 4 / 256)
	music(MUSIC)
	fade(1, 16, 0, WHITE)


func strip_lettering() -> void:
	_lettered = false
	phase = Phase.RUN
	shade = 0
	_fader.reset_fade()


func _step() -> void:
	match phase:
		Phase.OPEN:
			if not fading():
				_shine([0, 4, false, true])
				phase = Phase.SHINE
		Phase.SHINE: _step_shine()
		Phase.BANNER: _step_banner()
		Phase.RUN: _step_run()
		Phase.LEAVE:
			if not fading():
				finish({"action": _answer})
	for shine: Dictionary in _shines:
		_move_shine(shine)
	_shines = _shines.filter(func(shine: Dictionary) -> bool: return not shine["over"])


func _skipped() -> bool:
	return pressed.any(func(button: int) -> bool: return button in SKIPS)


func _shine(row: Array) -> void: # `StartPokemonLogoShine`.
	_shines.append({"x": row[0], "speed": row[1], "flashes": row[2], "shows": row[3], "level": 0, "over": false})


func _move_shine(shine: Dictionary) -> void:
	var x: int = shine["x"]
	if x >= 272:
		shine["over"] = true
		_backdrop = BLACK
		return
	if shine["flashes"]:
		var level: int = clampi(int(shine["level"]) + (2 if x < 120 else -2), 0, 31)
		shine["level"] = level
		_backdrop = SHINE_GREEN if engine == &"emerald" and x in [132, 136, 140, 144] else level * 0x421
	shine["x"] = x + int(shine["speed"])


func _step_shine() -> void: # `Task_TitleScreenPhase1`.
	if _skipped():
		_open_banner()
		_count = 0
	elif _count == 0:
		_open_banner()
	else:
		for row: Array in _look["shines"].get(_count, []):
			_shine(row)
		_count -= 1


func _open_banner() -> void:
	phase = Phase.BANNER
	_count = BANNER_TIME
	_shines.clear()
	_backdrop = BLACK


func _step_banner() -> void: # `Task_TitleScreenPhase2`.
	if _skipped():
		_count = 0
	if _count > 0:
		_count -= 1
	else:
		phase = Phase.RUN
	if _count & 1 == 0 and _drop > 0:
		_drop -= 1


func _step_run() -> void:
	if hit(PokeButton.A) or hit(PokeButton.START):
		_leave("start")
		fade_music(4)
		fade(0, 0, 16, WHITE)
	elif CLEAR_SAVE.all(func(button: int) -> bool: return button in held):
		_leave("clear_save")
	elif clock >= MUSIC_LENGTH and _lettered:
		_leave("restart")
		fade(0, 0, 16, WHITE)
	else:
		_drop = 0
		_ticks += 1


func _leave(answer: String) -> void:
	_answer = answer
	phase = Phase.LEAVE


func picture() -> Image:
	var behind: bool = phase >= Phase.RUN
	var canvas := Gen3Canvas.new(Gen3FieldVram.rgba(_backdrop))
	if behind:
		canvas.image.blit_rect(_light_layer(), Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), Vector2i.ZERO)
	if not _lettered:
		return canvas.image
	var at := Vector2i(LOGO_LEFT, _drop)
	canvas.draw(_logo(), at)
	if _backdrop != BLACK and OUTLINES.has(data.id):
		canvas.image.blend_rect_mask(Gen3Canvas.solid(Vector2i(256, 256), Gen3FieldVram.rgba(_backdrop)), _outline(), Rect2i(0, 0, 256, 160), at)
	for shine: Dictionary in _shines:
		if shine["shows"]:
			_draw_shine(canvas, int(shine["x"]) - 32, at)
	if phase >= Phase.BANNER:
		_draw_banner(canvas)
	if behind:
		var row: Array = _look["press"]
		if _ticks & 16:
			canvas.draw(_strip(0, int(row[1]) * 4), Vector2i(row[0], 104))
		canvas.draw(_strip(int(row[1]) * 4, 20), Vector2i(_look["copyright"], 144))
	return shaded(canvas)


func _logo() -> Image:
	return cached("logo", func() -> Image:
		return Gen3Canvas.tilemap8(_assets.bytes("logo_tiles"), _assets.bytes("logo_map"), _palette, Vector2i(32, 32)))


func _outline() -> Image:
	return cached("outline", func() -> Image:
		var only := PackedInt32Array()
		only.resize(256)
		only[OUTLINES[data.id]] = -1
		return Gen3Canvas.tilemap8(_assets.bytes("logo_tiles"), _assets.bytes("logo_map"), only, Vector2i(32, 32)))


func _draw_shine(canvas: Gen3Canvas, x: int, logo_at: Vector2i) -> void: # The object window's shape of the logo, brightened.
	var bright: Image = tinted("logo", _logo(), _look["glow"], WHITE)
	var shape: Image = cached("shine", func() -> Image: return Gen3Canvas.tiles(_assets.bytes("shine"), Gen3Canvas.colors(_assets.bytes("press_start_palette")), 8))
	var part: Image = Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	part.blit_rect(bright, Rect2i(Vector2i(x, SHINE_Y) - logo_at, Vector2i(64, 64)), Vector2i.ZERO)
	canvas.image.blend_rect_mask(part, shape, Rect2i(0, 0, 64, 64), Vector2i(x, SHINE_Y))


func _draw_banner(canvas: Gen3Canvas) -> void: # The two halves of the version's name, coming down as they come in.
	var banner: Image = cached("banner", func() -> Image:
		var map := PackedByteArray()
		for cell: int in 64:
			map.append(cell / 16 * 8 + cell % 8 + (32 if cell % 16 >= 8 else 0))
		var colors: PackedInt32Array = colors_of("version_palette", _assets) if _assets.has("version_palette") else _palette
		return Gen3Canvas.tilemap8(_assets.bytes("version"), map, colors, Vector2i(16, 4)))
	var passed: int = BANNER_TIME - _count
	if phase != Phase.BANNER:
		canvas.draw(banner, BANNER - Vector2i(0, 16))
		return
	passed -= int(_look["wait"])
	if passed <= 0:
		return
	var step: int = maxi(int(_look["fade"]) - passed, 0) / int(_look["hold"])
	var alpha: int = _assets.bytes("alpha").decode_u16(step * 2)
	var y: int = BANNER.y - 16 - maxi(int(_look["rise"]) - passed, 0)
	Gen3Light.mix(canvas.image, banner, Vector2i(BANNER.x, y), alpha & 31, alpha >> 8 & 31)


func _strip(first: int, count: int) -> Image:
	return cached(["strip", first], func() -> Image:
		return Gen3Canvas.tiles(_assets.bytes("press_start"), colors_of("press_start_palette", _assets), count, first, count))


func _glow() -> int: # `UpdateLegendaryMarkingColor`, which looks every fourth frame.
	var tick: int = _ticks & 0xFC
	if engine == &"emerald":
		var strength: int = cosine(tick, 128) + 128
		return (31 - (strength * 31 >> 8)) | (31 - (strength * 22 >> 8)) << 5 | 12 << 10
	var level: int = tick >> 2 & 31
	if tick & 128:
		level = 31 - level
	return level if data.id == RomRegistry.SAPPHIRE else level << 10


func _light_layer() -> Image: # The legendary with the moving layer's light added, row by waving row.
	var glow: int = _glow()
	if glow != _legend_glow:
		_legend_glow = glow
		_legend = _paint_legend(Gen3FieldVram.rgba(glow))
	var out: Image = _legend.duplicate()
	var share: Array = _look["light"]
	var light: Image = Gen3Light.lit(cached("clouds", _clouds), share[0], share[1])
	var scroll: int = _ticks / int(_look["drift"])
	var line: int = 0
	while line < Gen3Canvas.SIZE.y:
		var shift: int = _wave[(line + _ticks) & 255]
		var from: int = (line + scroll) & 255
		var rows: int = 1
		while line + rows < Gen3Canvas.SIZE.y and from + rows < 256 and _wave[(line + rows + _ticks) & 255] == shift:
			rows += 1
		out.blend_rect(light, Rect2i(PAD + shift, from, Gen3Canvas.SIZE.x, rows), Vector2i(0, line))
		line += rows
	return Gen3Light.seen(out)


func _paint_legend(glow: int) -> Image:
	var canvas := Gen3Canvas.new()
	canvas.draw(map_image("legend_map", "legend_tiles", _palette, Vector2i(30, 20), {"assets": _assets, "stride": 32}), Vector2i.ZERO)
	var marks: Image = cached("marks", func() -> Image:
		var only := PackedInt32Array()
		only.resize(256)
		only[14 * 16 + 15] = -1
		return Gen3Canvas.tilemap(_assets.bytes("legend_tiles"), _assets.bytes("legend_map"), only, Vector2i(30, 20), {"stride": 32}))
	canvas.image.blend_rect_mask(Gen3Canvas.solid(Gen3Canvas.SIZE, glow), marks, Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), Vector2i.ZERO)
	return Gen3Light.levels(canvas.image)


func _clouds() -> Image:
	var map: Image = Gen3Canvas.tilemap(_assets.bytes(_look["cloud_tiles"]), _assets.bytes("cloud_map"), _palette, Vector2i(32, 32))
	var out: Image = Image.create_empty(256 + PAD * 2, 256, false, Image.FORMAT_RGBA8)
	for x: int in [PAD - 256, PAD, PAD + 256]:
		out.blit_rect(map, Rect2i(0, 0, 256, 256), Vector2i(x, 0))
	return out
