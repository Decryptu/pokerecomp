class_name Gen3TradeScreen
extends Gen3Scene # trade.c's `DoInGameTradeScene` (trade_scene.c on FireRed): one Pokémon leaves for the other console and another comes back. The caller has swapped them already.

enum Stage { PLATFORM, ZOOM, CONSOLE, CROSSING }

const MON_AT := Vector2i(120, 60)
const BALL_AT := Vector2i(120, 32)
const LAND_AT := Vector2i(120, 84)
const PLATFORM_FROM: int = 180
const ZOOM_AT := Vector2i(64, 92) # The point of the console's picture under the middle of the screen.
const ZOOM_STEP: int = 0x34
const VIEW: int = 348 # BG1's scroll with the whole console in sight, then with its top at the screen's foot, then beyond it.
const VIEW_LOW: int = 316
const VIEW_AWAY: int = 166
const SIGNAL_VIEW: Array[int] = [80, 412]
const FLASH: Array[int] = [0, 1, 2, 3, 2, 1, 0]
const DEPARTURE: Array[int] = [44, 20, 23] # `SpriteCB_BouncingPokeballDepart`: down and back, the wait, then up and away.
const LANDING: Array[int] = [76, 22, 108]
const BOUNCES: Dictionary = {66: 1, 92: 2, 107: 3}
const CRY: int = 70
const ANIMATED: int = 34
const COLUMN: int = 40
const LIGHT: Array[int] = [16, 4]
const SOUNDS: Dictionary = { # Four bounces after `bounce`.
	&"ruby": {"warp_in": 45, "warp_out": 46, "bounce": 56, "kick": 140, "arrive": 159, "glow": 23, "flash": 204},
	&"firered": {"warp_in": 39, "warp_out": 40, "bounce": 49, "kick": 133, "arrive": 152, "glow": 187, "signal": 188, "flash": 197},
	&"emerald": {"warp_in": 45, "warp_out": 46, "bounce": 56, "kick": 140, "arrive": 159, "glow": 194, "signal": 195, "flash": 204},
}
const ENGINES: Dictionary = { # `flash` is how often the screen flickers before and after, `travel` the light's speed past the view and into it, `lanes` where the two pictures pass, `care` the fanfare's frame and the last message's.
	&"ruby": {"cable": true, "top": 0, "line": 16, "ink": [15, 8, 0], "flash": [9, 9], "column": 128, "travel": [2, 3], "lanes": [60, 180], "care": [4, 240], "songs": [377, 371]},
	&"firered": {"cable": false, "top": 2, "line": 15, "ink": [1, 6, 15], "flash": [3, 9], "column": 120, "travel": [3, 4], "lanes": [40, 200], "care": [10, 250], "songs": [264, 259]},
	&"emerald": {"cable": false, "top": 0, "line": 16, "ink": [1, 6, 15], "flash": [3, 9], "column": 120, "travel": [3, 4], "lanes": [40, 200], "care": [10, 250], "songs": [377, 371]},
}

var sent: Dictionary
var received: Dictionary
var stage: Stage = Stage.PLATFORM
var _assets: Gen3Assets
var _egg: Gen3Assets
var _look: Dictionary
var _noise: Dictionary
var _names: Dictionary
var _box: Gen3SceneBox
var _box_shown: bool = true
var _steps: Array[Callable] = []
var _at: int = 0
var _timer: int = 0 # Frames in this step, 1 on its first.
var _slide: int = PLATFORM_FROM
var _release: Gen3BallRelease
var _mons: Array[Image] = []
var _shown: Array[Vector2i] = [] # Where the two pictures' middles are, while they are out of a ball.
var _ball: Dictionary = {}
var _zoom: int = 0
var _view: int = VIEW
var _plug: int = 0 # Frames the cable's end has been pulled, below 0 on its way in.
var _flash: int = -1
var _signal: PackedInt32Array = []
var _signal_at: int = -1
var _signal_view: int = 0
var _signal_name: String = ""
var _light: int = -1 # Frames the travelling light has glowed.
var _light_y: int = 0
var _crossing: int = -1
var _pass: int = 0
var _steady: int = -1 # The colour the two lights keep while the Pokémon pass.
var _whitened: bool = false
var _column: int = 0
var _column_step: int = 0
var _symbol := Vector2i(-70, 0) # Ruby's Poké Ball behind the cable: its height and its angle.
var _symbol_shown: bool = false
var _animated: int = -1
var _rings: Array[PackedInt32Array] = []


func _init(game_data: GameData, given: Dictionary, got: Dictionary, options: Dictionary = {}) -> void: # Options: `trainer`, the other one's name when it is not the Pokémon's own OT.
	super(game_data)
	help_for = Gen3HelpTopics.OFF
	sent = given
	received = got
	_assets = data.gen3_assets(&"trade")
	_egg = data.gen3_assets(&"egg_hatch")
	_look = ENGINES[engine]
	_noise = SOUNDS[engine]
	_names = {2: String(options.get("trainer", received.get("ot_name", ""))), 3: String(sent.get("nickname", "")), 4: String(received.get("nickname", ""))}
	var colors: PackedInt32Array = colors_of("text_palette", ui) if engine == &"ruby" else colors_of("textbox_palette", data.gen3_assets(&"evolution"))
	_box = Gen3SceneBox.plain(self, Rect2i(2, 15, 26, 4), colors, _look["ink"], {"top": Vector2i(0, _look["top"]), "line": _look["line"]})
	_mons = [Gen3Pictures.mon(data, sent), Gen3Pictures.mon(data, received)]
	_shown = [Vector2i(MON_AT.x - PLATFORM_FROM, MON_AT.y + _sunk(sent))]
	_steps = _script()
	if engine == &"ruby":
		fade(0, 16, 0)


func _sunk(mon: Dictionary) -> int: # `gMonFrontPicCoords`' y_offset.
	return _egg.bytes("front_places")[data.gen3_species_id(int(mon["species"])) * 4 + 1]


func _script() -> Array[Callable]: # The states of `DoTradeAnim_Cable` and `DoTradeAnim_Wireless`: each step is called once a frame until it returns true.
	var out: Array[Callable] = [_start, _slide_in, _say_goodbye, _recall, _ball_leaves, _dim.bind(0), _open_console, _brighten, _zoom_out, _flicker.bind(0)]
	if not _look["cable"]:
		out.append(_send_signal)
	out.append_array([_pan_away, _travel_out, _dim.bind(-1), _open_crossing, _cross_in, _whiten, _pass_by, _cross_out, _dim.bind(-1), _return_view, _brighten, _travel_in, _pan_back])
	if not _look["cable"]:
		out.append(_signal_ended)
	out.append_array([_rest, _center, _flicker.bind(1), _zoom_in, _dim.bind(0), _open_platform, _ball_lands, _come_out, _say_thanks, _wait_button, _dim.bind(0), _leave])
	return out


func _step() -> void:
	_timer += 1
	if bool(_steps[_at].call()):
		_at += 1
		_timer = 0
	if _release != null:
		_release.step()
	_step_things()


func _step_things() -> void: # The sprites and tasks that run beside the steps.
	if _light >= 0:
		_light += 1
		if _light % 10 == 0:
			play(_noise["glow"])
	if _flash >= 0:
		_flash += 1
		if _flash % 15 == 0:
			play(_noise["flash"])
	if _plug != 0:
		_plug = move_toward(_plug, 11 if _plug > 0 else -11, 1)
		if absi(_plug) > 10:
			_plug = 0
	if _animated >= 0:
		_animated += 1
	_step_signal()
	_step_column()


func _step_signal() -> void: # `Task_AnimateWirelessSignal`.
	if _signal_at < 0:
		return
	if _signal[_signal_at] == 0 and (_signal_at == 0 or _signal[_signal_at - 1] != 0):
		play(_noise["signal"])
	_signal_at += 1
	if _signal_at == _signal.size():
		_signal_at = -1


func _step_column() -> void: # `Task_OpenCenterWhiteColumn` and `Task_CloseCenterWhiteColumn`.
	if _column_step == 0:
		return
	_column = clampi(_column + _column_step, 0, COLUMN)
	if _column == 0 or _column == COLUMN:
		_column_step = 0


func _dim(delay: int) -> bool:
	if _timer == 1:
		fade(delay, 0, 16)
	return _timer > 1 and not fading()


func _brighten() -> bool:
	if _timer == 1:
		fade(-1, 16, 0)
	_drift(1)
	return _timer > 1 and not fading()


func _start() -> bool:
	if fading():
		return false
	music(_look["songs"][0])
	return true


func _slide_in() -> bool:
	_slide = maxi(_slide - 3, 0)
	_shown[0].x = MON_AT.x - _slide
	return _slide == 0 and _timer > PLATFORM_FROM / 3


func _say(text: String) -> void:
	_box_shown = true
	_box.start(filled(_assets.bytes(text), _names), 0)


func _say_goodbye() -> bool:
	if _timer == 1:
		_say("sent")
		if not _look["cable"]:
			cry(int(sent["species"]))
	return _timer == 81


func _recall() -> bool:
	if _timer == 1:
		_say("bye")
		_release = Gen3BallRelease.new(self, _mons[0], BALL_AT, _shown[0], {"recall": true, "delay": 20})
		_shown = []
	if not _release.done:
		return false
	_pass = _release.lift
	_release = null
	_ball = {"at": BALL_AT, "white": 0, "wide": 256}
	return true


func _bounce(at: int) -> int: # `sTradeBallVerticalVelocityTable`.
	return _assets.bytes("bounce").decode_s8(at)


func _ball_leaves() -> bool:
	_ball["clock"] = _timer
	if _timer <= DEPARTURE[0]:
		_ball["at"].y += _bounce(_timer - 1)
		if _timer == LANDING[1] + 1:
			play(_noise["bounce"])
		if _timer == DEPARTURE[0]:
			play(_noise["kick"])
		return false
	var after: int = _timer - DEPARTURE[0]
	_ball["white"] = mini(after * 2, 16)
	if after > DEPARTURE[1]:
		_ball["wide"] = maxi(256 - 8 * (after - DEPARTURE[1]), 96)
		_ball["at"].y -= _bounce(after - DEPARTURE[1] - 1)
	if after < DEPARTURE[1] + DEPARTURE[2]:
		return false
	_ball = {}
	return true


func _open_console() -> bool:
	stage = Stage.ZOOM
	_box_shown = false
	_zoom = 0x400
	return true


func _zoom_out() -> bool:
	if _zoom > 0x100:
		_zoom -= ZOOM_STEP
		return false
	stage = Stage.CONSOLE
	_view = VIEW
	return true


func _flicker(which: int) -> bool: # The console's screen flashes, twenty frames after it came into sight.
	var start: int = 21 if which == 0 else 1
	if _timer == start:
		_flash = 0
	if _timer < start + int(_look["flash"][which]) * FLASH.size() * 2:
		return false
	_flash = -1
	if which == 1:
		stage = Stage.ZOOM
		_zoom = 0x80
		play(_noise["arrive"])
	return true


func _radiate(name: String) -> void:
	_signal_name = name
	_signal = PackedInt32Array()
	var steps: PackedByteArray = _assets.bytes("signal_steps")
	for row: int in steps.size() / 2:
		if steps[row * 2 + 1] == 0xFF:
			break
		for count: int in steps[row * 2 + 1] + 1:
			_signal.append(steps[row * 2])
	_signal_at = 0 if not _signal.is_empty() else -1


func _send_signal() -> bool:
	if _timer == 1:
		_signal_view = SIGNAL_VIEW[0]
		_radiate("signal_send")
	return _signal_at < 0


func _pan_away() -> bool:
	_view -= 1
	if _view == 328 and _look["cable"]:
		_plug = 1
	return _view == VIEW_LOW


func _drift(direction: int) -> void: # `sub_804C0F8`: Ruby's Poké Ball turns as it comes down with the light and goes up again.
	if stage != Stage.CONSOLE or not _look["cable"]:
		return
	_symbol_shown = true
	if direction == 0 and _view < 266:
		_symbol += Vector2i(1, 64)
	elif direction == 1 and _symbol.x > -64:
		_symbol += Vector2i(-1, 64)


func _travel_out() -> bool:
	if _timer == 1:
		_light = 0
		_light_y = 80
		return false
	if _view > VIEW_AWAY:
		_view -= int(_look["travel"][0])
	else:
		_light_y -= 2
	_drift(0)
	return _light_y < -8


func _open_crossing() -> bool:
	if _timer == 1:
		stage = Stage.CROSSING
		_light = -1
		_crossing = 0
		fade(-1, 16, 0)
		return false
	_crossing += 3
	if fading():
		return false
	play(_noise["warp_out"])
	return true


func _cross_in() -> bool:
	_crossing += 3
	if _crossing < 90:
		return false
	_steady = _crossing
	_column_step = 5
	return true


func _whiten() -> bool:
	_whitened = _timer != 2 or not _look["cable"]
	return _timer == 3


func _pass_by() -> bool:
	if _timer > 1:
		_pass -= 3
		if _pass < -160 and _pass >= -163:
			play(_noise["warp_in"])
	if _pass < -222:
		_shown = []
		_steady = -1
		_column_step = -5
		_whitened = not _look["cable"]
		return true
	_shown = [Vector2i(_look["lanes"][0], 192 + _pass), Vector2i(_look["lanes"][1], -32 + 3 * (_timer - 1))]
	return false


func _cross_out() -> bool:
	_crossing += 3
	if _crossing < 222:
		return false
	_crossing = -1
	return true


func _return_view() -> bool:
	stage = Stage.CONSOLE
	_view = VIEW_AWAY
	_light = 0
	_light_y = -20
	return true


func _travel_in() -> bool:
	_drift(1)
	_light_y += int(_look["travel"][1])
	return _light_y == 64


func _pan_back() -> bool:
	_drift(1)
	if not _look["cable"]:
		_signal_view = SIGNAL_VIEW[1] + 3 * _timer
		if _timer == 10:
			_radiate("signal_receive")
	_view = mini(_view + (2 if _look["cable"] else 3), VIEW_LOW + 1)
	if _view <= VIEW_LOW:
		return false
	_view = VIEW_LOW
	_light = -1
	return true


func _signal_ended() -> bool:
	return _signal_at < 0


func _rest() -> bool:
	return _timer == 11


func _center() -> bool:
	_view = mini(_view + 1, VIEW)
	if _view == 328 and _look["cable"]:
		_plug = -1
	return _timer > VIEW - VIEW_LOW


func _zoom_in() -> bool:
	_symbol_shown = false
	if _zoom >= 0x400:
		_zoom = 0x400
		return true
	_zoom += ZOOM_STEP
	return false


func _open_platform() -> bool:
	if _timer == 1:
		stage = Stage.PLATFORM
		_slide = 0
	elif _timer == 2:
		fade(0, 16, 0)
	return _timer > 2 and not fading()


func _ball_lands() -> bool:
	if _timer == 1:
		_ball = {"at": Vector2i(BALL_AT.x, -8), "turns": 3}
	_ball["clock"] = _timer
	_ball["white"] = maxi(16 - (_timer - 1) / 2, 0)
	_ball["wide"] = clampi(96 + 8 * (_timer - 6), 96, 256)
	var after: int = _timer - 21 + LANDING[1] - 1
	if _timer <= 21:
		_ball["at"].y += 4
		if _timer == 21:
			play(_noise["bounce"])
		return false
	if BOUNCES.has(after):
		play(int(_noise["bounce"]) + int(BOUNCES[after]))
	_ball["at"].y += _bounce(after)
	return after == LANDING[2] - 1


func _come_out() -> bool:
	if _timer == 1:
		_ball = {}
		_release = Gen3BallRelease.new(self, _mons[1], LAND_AT, MON_AT + Vector2i(0, _sunk(received)), {"delay": 20})
	elif _timer == 2:
		_say("came")
	if engine == &"ruby":
		return _timer == 2
	if _timer == 63 if engine == &"firered" else (_release.done and _animated < 0):
		cry(int(received["species"]))
		_animated = 0 if engine == &"emerald" else ANIMATED
	return _animated >= 0 and _timer > 63 + CRY


func _say_thanks() -> bool:
	if _timer == int(_look["care"][0]):
		fanfare(_look["songs"][1])
	if _timer < int(_look["care"][1]):
		return false
	_say("care")
	return true


func _wait_button() -> bool:
	return _timer > 62 and hit(PokeButton.A)


func _leave() -> bool:
	finish({})
	return true


func picture() -> Image:
	var white: bool = _whitened and stage == Stage.CROSSING
	var canvas := Gen3Canvas.new(Gen3FieldVram.rgba(WHITE if white and _look["cable"] else data.gen3_assets(&"evolution").bytes("textbox_palette").decode_u16(0)))
	match stage:
		Stage.PLATFORM: canvas.draw(map_image("platform_map", "platform_tiles", _palette(), Vector2i(32, 20), {"assets": _egg}), Vector2i(-_slide, 0))
		Stage.ZOOM: _draw_zoom(canvas)
		Stage.CONSOLE: _draw_console(canvas)
		Stage.CROSSING:
			if _look["cable"]:
				canvas.draw(cached("cable", func() -> Image:
					return Gen3Canvas.tilemap(_egg.bytes("platform_tiles"), _assets.bytes("cable_map"), _palette(), Vector2i(32, 20))), Vector2i.ZERO)
			elif white and _column > 0:
				canvas.fill(Rect2i(120 - _column, 0, _column * 2, 160), Gen3FieldVram.rgba(WHITE))
	if _box_shown:
		canvas.draw(battle_box(), Vector2i.ZERO)
		_box.draw(canvas)
	_draw_things(canvas)
	return shaded(canvas)


func _palette() -> PackedInt32Array: # The scene's background colours: the message box's, then the console's.
	var colors: PackedInt32Array = colors_of("textbox_palette", data.gen3_assets(&"evolution")).slice(0, 16)
	colors.resize(16)
	colors.append_array(colors_of("platform_palette", _egg))
	return colors


func _draw_zoom(canvas: Gen3Canvas) -> void: # `DoBgAffineSet`, [constant ZOOM_AT] staying under the middle of the screen.
	var source: Image = cached("zoom", func() -> Image: return Gen3Canvas.tilemap8(_assets.bytes("zoom_tiles"), _assets.bytes("zoom_map"), _palette(), Vector2i(16, 16)))
	var step: float = (0x8000 / _zoom) / 256.0
	var corner: Vector2 = Vector2(ZOOM_AT) - Vector2(Gen3Canvas.SIZE) * step / 2.0
	var area: Rect2i = Rect2i(Vector2i(corner.floor()), Vector2i((Vector2(Gen3Canvas.SIZE) * step).ceil()) + Vector2i.ONE).intersection(Rect2i(Vector2i.ZERO, source.get_size()))
	canvas.draw(Gen3Canvas.scaled(source.get_region(area), Vector2i(Vector2(area.size) / step)), Vector2i((Vector2(area.position) - corner) / step))


func _draw_console(canvas: Gen3Canvas) -> void:
	var console: Image = cached("console", func() -> Image: return Gen3Canvas.tilemap(_egg.bytes("platform_tiles"), _assets.bytes("console_map"), _palette(), Vector2i(32, 64)))
	if _symbol_shown:
		var turned: Image = _turned_symbol()
		canvas.draw(turned, Vector2i(120, _symbol.x) - turned.get_size() / 2)
	if _signal_at >= 0:
		canvas.draw(_ring_picture(_signal[_signal_at]), Vector2i.ZERO)
		Gen3Light.mix(canvas.image, console, Vector2i(0, -_view), LIGHT[0], LIGHT[1])
	else:
		canvas.draw(console, Vector2i(0, -_view))
	if _plug != 0:
		var end: Image = cached("plug", func() -> Image: return Gen3Canvas.tiles(_assets.bytes("cable_end"), colors_of("console_palette", _assets), 2))
		centered(canvas, end, Vector2i(128, 65 + _plug - signi(_plug)))


func _turned_symbol() -> Image: # The eight bits of the angle that the BIOS turns by.
	var angle: int = (_symbol.y >> 8) & 255
	return cached(["symbol", angle], func() -> Image:
		var source: Image = cached("symbol", func() -> Image: return Gen3Canvas.tilemap8(_assets.bytes("symbol_tiles"), _assets.bytes("symbol_map"), _palette(), Vector2i(16, 16)))
		return _turned(source, angle))


static func _turned(source: Image, angle: int) -> Image: # A square picture turned about its middle by 256ths.
	var side: int = source.get_width()
	var from: PackedInt32Array = source.get_data().to_int32_array()
	var out := PackedInt32Array()
	out.resize(from.size())
	var across := Vector2i(cosine(angle, 256), sine(angle, 256))
	for y: int in side:
		var at: Vector2i = Vector2i(side, side) * 128 - across * (side / 2) + Vector2i(-across.y, across.x) * (y - side / 2)
		for x: int in side:
			var texel := Vector2i(at.x >> 8, at.y >> 8)
			if texel.x >= 0 and texel.y >= 0 and texel.x < side and texel.y < side:
				out[y * side + x] = from[texel.y * side + texel.x]
			at += across
	return Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, out.to_byte_array())


func _ring_picture(index: int) -> Image: # The signal under one of its sixteen palettes: only the lit rings differ from the black behind them.
	var pixels := PackedInt32Array()
	pixels.resize(Gen3Canvas.SIZE.x * Gen3Canvas.SIZE.y)
	if _rings.is_empty():
		_find_rings()
	var top: int = _signal_view if _signal_view < 256 else _signal_view - 512
	var colors: PackedInt32Array = colors_of(_signal_name, _assets)
	for color: int in range(1, 16) if index < 16 else []:
		var paint: int = colors[index * 16 + color]
		if paint == colors[index * 16 + 0] or paint == Gen3FieldVram.rgba(0):
			continue
		for place: int in _rings[color]:
			var at: int = place - top * Gen3Canvas.SIZE.x
			if at >= 0 and at < pixels.size():
				pixels[at] = paint
	return Image.create_from_data(Gen3Canvas.SIZE.x, Gen3Canvas.SIZE.y, false, Image.FORMAT_RGBA8, pixels.to_byte_array())


func _find_rings() -> void: # The signal's pixels by palette index, as places in rows as wide as the screen.
	var palette := PackedInt32Array()
	palette.resize(64)
	for color: int in 16:
		palette[48 + color] = color
	var words: PackedInt32Array = Gen3Canvas.tilemap(_assets.bytes("signal_tiles"), _assets.bytes("signal_map"), palette, Vector2i(30, 32), {"stride": 32}).get_data().to_int32_array()
	_rings.resize(16)
	for at: int in words.size():
		if words[at] != 0:
			_rings[words[at]].append(at)


func _draw_things(canvas: Gen3Canvas) -> void:
	if _flash > 0:
		var cel: int = FLASH[(_flash - 1) / 2 % FLASH.size()]
		canvas.draw(_flash_picture(cel), Vector2i(88, 64))
	if _light >= 0 and stage == Stage.CONSOLE:
		_draw_light(canvas)
	if _crossing >= 0:
		centered(canvas, _spark(0, _steady if _steady >= 0 else _crossing), Vector2i(111, 170 - _crossing))
		centered(canvas, _spark(0, _steady if _steady >= 0 else _crossing), Vector2i(129, _crossing - 10))
	if _release != null:
		canvas.fade(_release.white, WHITE)
		_release.draw(canvas)
	for index: int in _shown.size():
		centered(canvas, _mon(index), _shown[index])
	if _animated >= 0 and _animated < ANIMATED and _release.done:
		centered(canvas, cached("second", func() -> Image: return Gen3Pictures.mon(data, received, false, 1)), MON_AT + Vector2i(0, _sunk(received)))
	if not _ball.is_empty():
		_draw_ball(canvas)


func _mon(index: int) -> Image:
	if index == 1 or stage != Stage.CROSSING or _assets.bytes("one_sided")[data.gen3_species_id(int(sent["species"]))] != 0:
		return _mons[index]
	return cached("flipped", func() -> Image: return Gen3Canvas.flipped(_mons[0]))


func _flash_picture(cel: int) -> Image:
	return cached(["flash", cel], func() -> Image:
		var out: Image = Gen3Canvas.tiles(_assets.bytes("flash"), colors_of("console_palette", _assets), 8, cel * 32, 32)
		out.rotate_180()
		return out)


func _spark(cel: int, clock_at: int) -> Image: # `SpriteCB_LinkMonShadow` keeps changing one of the light's colours.
	var glow: int = _assets.bytes("glimmer").decode_u16(clock_at / (3 if stage == Stage.CROSSING else 1) % 12 * 2)
	return cached(["spark", cel, glow], func() -> Image:
		var colors: PackedInt32Array = colors_of("light_palette", _assets).duplicate()
		colors[2] = Gen3FieldVram.rgba(glow)
		var out: Image = Gen3Canvas.tiles(_assets.bytes("spark"), colors, 2, cel * 8, 8)
		out.rotate_180()
		return out)


func _draw_light(canvas: Gen3Canvas) -> void: # Ruby's is half clear over the cable.
	var at := Vector2i(_look["column"], _light_y)
	var beat: int = _light % 10
	var side: int = 32 * (256 - 10 * (beat + 1 if beat < 5 else 9 - beat)) / 256
	var glow: Image = cached(["glow", side], func() -> Image:
		return Gen3Canvas.scaled(Gen3Canvas.tiles(_assets.bytes("glow"), colors_of("light_palette", _assets), 4), Vector2i(side, side)))
	centered(canvas, thinned(["glow", side], glow, 12) if _look["cable"] else glow, at)
	centered(canvas, _spark(1, _light), at)


func _draw_ball(canvas: Gen3Canvas) -> void:
	var turn: int = int(_ball["clock"]) / 3 if _ball.has("clock") else 0
	var cel: int = turn % 12 if turn < 12 * int(_ball.get("turns", 2)) else 0
	var picture: Image = cached(["trade_ball", cel], func() -> Image: return Gen3Canvas.tiles(_assets.bytes("ball"), colors_of("ball_palette", _assets), 2, cel * 4, 4))
	picture = tinted(["trade_ball", cel], picture, _ball["white"], WHITE)
	if int(_ball["wide"]) < 256:
		picture = Gen3Canvas.scaled(picture, Vector2i(16 * int(_ball["wide"]) / 256, 16))
	centered(canvas, picture, _ball["at"])
