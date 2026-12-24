class_name Gen3BattleTransition
extends Gen3Screen # battle_transition.c: how the field leaves before a battle. Options: `picture`, the field's last one; `ground`, the same without its people; `transition`, a name of [constant STEPS]; `gender`, `random`.

const STEPS: Dictionary = { # Each effect's `TransitionStateFunc`s. One that answers true hands the frame on to the next.
	"blur": [&"_blur", &"_await_fade"], "swirl": [&"_swirl_start", &"_swirl"], "shuffle": [&"_shuffle_start", &"_shuffle"],
	"big_pokeball": [&"_ball_start", &"_weave_in", &"_weave_over", &"_weave_settle", &"_close_circle"],
	"pokeballs_trail": [&"_trail_start", &"_trail"], "clockwise_wipe": [&"_clock_start", &"_clock_top_right", &"_clock_right", &"_clock_bottom", &"_clock_left", &"_clock_top_left", &"_black"],
	"ripple": [&"_ripple"], "wave": [&"_wave_start", &"_wave", &"_black"], "slice": [&"_slice_start", &"_slice", &"_black"],
	"white_bars_fade": [&"_bars_start", &"_bars", &"_bars_white", &"_bars_black"], "grid_squares": [&"_grid_start", &"_grid", &"_grid_end"],
	"angled_wipes": [&"_angled_start", &"_angled_next", &"_angled", &"_angled_end", &"_angled_wait"],
	"mugshot": [&"_mugshot_start", &"_banner", &"_opponent_slide", &"_await_opponent", &"_await_player", &"_whiten", &"_mugshot_white", &"_mugshot_black", &"_black"],
	"aqua": [&"_team_start", &"_weave_in", &"_weave_over", &"_weave_settle", &"_countdown", &"_close_circle"],
	"magma": [&"_team_start", &"_weave_in", &"_weave_over", &"_weave_settle", &"_countdown", &"_close_circle"],
	"regirock": [&"_regi_start", &"_weave_in", &"_weave_over", &"_weave_settle", &"_close_circle"],
	"regice": [&"_regi_start", &"_weave_in", &"_weave_over", &"_weave_settle", &"_close_circle"],
	"registeel": [&"_regi_start", &"_weave_in", &"_weave_over", &"_weave_settle", &"_close_circle"],
	"kyogre": [&"_ground_dark", &"_await_ground", &"_duo_start", &"_duo_flash", &"_duo_glow", &"_countdown", &"_front_dark", &"_await_front"],
	"groudon": [&"_ground_dark", &"_await_ground", &"_duo_start", &"_duo_flash", &"_duo_glow", &"_countdown", &"_front_dark", &"_await_front"],
	"rayquaza": [&"_ground_dark", &"_await_ground", &"_sky_start", &"_sky_flash", &"_sky_wait", &"_sky_fade", &"_sky_dim", &"_sky_rings", &"_hole_shake", &"_hole_grow"],
}
const MUGSHOTS: Dictionary = { # `MUGSHOT_*`.
	&"ruby": ["sidney", "phoebe", "glacia", "drake", "champion"], &"emerald": ["sidney", "phoebe", "glacia", "drake", "champion"],
	&"firered": ["lorelei", "bruno", "agatha", "lance", "champion"],
}
const HOENN: Dictionary = {"blinks": 3, "blur": 4, "weave": Vector3i(8, 256, 2), "circle": Vector2i(128, 1024), "clock": Vector2i(16, 8), "ripple": Vector2i(81, -2),
	"bar": Vector3i(20, 16, 128), "bar_end": 7, "sound": 104}
const PACES: Dictionary = { # The numbers the engines' functions disagree on.
	&"ruby": HOENN, &"emerald": HOENN,
	&"firered": {"blinks": 2, "blur": 2, "weave": Vector3i(12, 384, 1), "circle": Vector2i(256, 2048), "clock": Vector2i(32, 16), "ripple": Vector2i(41, -8),
		"bar": Vector3i(27, 24, 192), "bar_end": 0, "sound": 97},
}
const GRAY: int = 0x2D6B # `RGB(11, 11, 11)`.
const PATIENCE: int = 900 # Frames before an effect that never ends is given up.
const LINES: int = 160
const WIDTH: int = 240
const CENTER := Vector2i(120, 80)
const FULL_FADE: int = 0x1000
const SLIDE_STOPS: Array[int] = [103, WIDTH - 107]

var data: GameData
var engine: StringName
var view: Gen3TransitionView
var _assets: Gen3Assets
var _pace: Dictionary
var _name: String
var _steps: Array
var _step: int = -1 # The gray blinks come first.
var _age: int = 0
var _timer: int = 0
var _delay: int = 0
var _count: int = 0
var _phase: int = 0
var _size: int = 0
var _speed: int = 0
var _flag: bool = false
var _lines := PackedInt32Array() # `gScanlineEffectRegBuffers[0]`, which the next vertical blank shows as [member _shows].
var _extra := PackedInt32Array()
var _shows: StringName = &""
var _extra_shows: StringName = &""
var _fader := Gen3Palette.new()
var _bars_left: Array = [] # `[x, y, delay, fade, main, finished, tries]` rows.
var _balls: Array = [] # `[x, y, side, delay, column, turn]` rows.
var _portraits: Array = [] # `[image, middle, state, speed, side]`: the opponent's, then the player's.
var _wipe := Gen3BlackWipe.new()
var _corner := Vector2i.ZERO # `tWipeEndX` and `tWipeEndY`.
var _gender: int = 0
var _random: Gen3Random


func _init(game_data: GameData, options: Dictionary) -> void:
	data = game_data
	help_for = Gen3HelpTopics.OFF
	engine = Gen3FieldInput.ENGINES.get(data.id, &"emerald")
	_assets = data.gen3_assets(&"transition")
	_pace = PACES[engine]
	_gender = clampi(int(options.get("gender", 0)), 0, 1)
	_random = options.get("random", null) if options.get("random", null) != null else Gen3Random.new()
	view = Gen3TransitionView.new(options.get("picture", Gen3Canvas.solid(Gen3TransitionView.SIZE, Gen3FieldVram.rgba(0))), options.get("ground", null))
	_name = String(options.get("transition", ""))
	_steps = _steps_of(_name)
	_lines.resize(LINES)
	_extra.resize(LINES)
	_count = _pace["blinks"]
	_fader.load(PackedByteArray([0xFF, 0x7F]), 0)


func _steps_of(name: String) -> Array:
	return STEPS["mugshot"] if name in MUGSHOTS[engine] else STEPS.get(name, STEPS["blur"])


func picture() -> Image:
	return view.picture()


func frame(_held: Array[int], _pressed: Array[int]) -> void:
	if finished:
		return
	_age += 1
	if _step < 0:
		_blink()
	else:
		while not finished and bool(call(_steps[_step])):
			pass
	_move_bars()
	_move_balls()
	_portraits.map(_move_portrait)
	_fader.update_fade()
	_fader.transfer()
	if _shows != &"":
		view.set(_shows, _lines.duplicate())
	if _extra_shows != &"":
		view.set(_extra_shows, _extra.duplicate())
	if _age >= PATIENCE and not finished:
		_black()


func _next(again: bool = false) -> bool:
	_step += 1
	return again


func _black() -> bool: # `FadeScreenBlack`, and the task is gone.
	view.tint = Vector2i(16, 0)
	finish()
	return false


func _fade(delay: int) -> void:
	_fader.reset_fade()
	_fader.begin_fade(Gen3Palette.ALL, delay, 0, 16, 0)


func _faded() -> int: # How far the running fade is, in sixteenths.
	return roundi((31 - (_fader.faded_color(0) & 31)) * 16.0 / 31.0)


func _blink() -> void: # `Task_BattleTransition_Intro`: to gray and back.
	if _age < 2:
		return
	_timer += -2 if _flag else 2
	view.tint = Vector2i(clampi(_timer, 0, 16), GRAY)
	if _timer >= 16:
		_flag = true
	elif _timer <= 0:
		_flag = false
		_count -= 1
		if _count == 0:
			view.tint = Vector2i.ZERO
			_timer = 0
			_step = 0


func _await_fade() -> bool:
	view.tint = Vector2i(_faded(), 0)
	return false if _fader.fade_active else _black()


static func _sine(index: int, amplitude: int) -> int:
	return amplitude * Gen3Trig.SINE[index & 0xFF] >> 8


func _blur() -> bool:
	view.tint = Vector2i(_faded(), 0)
	if _delay > 0:
		_delay -= 1
		return false
	_delay = _pace["blur"]
	_timer += 1
	if _timer == 10:
		_fade(-1)
	view.mosaic = _timer & 15
	if _timer > 14:
		_next()
	return false


func _swirl_start() -> bool:
	_lines.fill(0)
	_shows = &"across"
	_fade(4)
	return _next()


func _swirl() -> bool:
	_phase += 4
	_size += 8
	for y: int in LINES:
		_lines[y] = _sine(_phase + y * 2, _size)
	return _await_fade()


func _shuffle_start() -> bool:
	_lines.fill(0)
	_shows = &"down"
	_fade(4)
	return _next()


func _shuffle() -> bool:
	for y: int in LINES:
		_lines[y] = _sine((_phase + y * 4224 & 0xFFFF) >> 8, _size >> 8)
	_phase += 4224
	_size += 384
	return _await_fade()


func _ripple() -> bool:
	_shows = &"down"
	for y: int in LINES:
		_lines[y] = _sine((_phase + y * 384 & 0xFFFF) >> 8, _size >> 8)
	_phase += 0x400
	if _size <= 0x1FFF:
		_size += 384
	_timer += 1
	if _timer == _pace["ripple"].x:
		_fade(_pace["ripple"].y)
	return _await_fade() if _timer >= _pace["ripple"].x else false


func _wave_start() -> bool:
	_lines.fill(WIDTH + 2)
	_shows = &"window"
	view.window_shows = Gen3TransitionView.SHOW_INSIDE
	return _next(true)


func _wave() -> bool:
	_size += 8
	var over: bool = true
	for y: int in LINES:
		var x: int = clampi(_size + _sine(_phase + y * 4, 40), 0, WIDTH)
		_lines[y] = x << 8 | WIDTH + 1
		over = over and x >= WIDTH
	_phase += 16
	return _next() if over else false


func _slice_start() -> bool:
	_speed = 256
	_count = 1
	_extra.fill(WIDTH)
	_shows = &"across"
	_extra_shows = &"window"
	view.window_shows = Gen3TransitionView.SHOW_INSIDE
	return _next(true)


func _slice() -> bool:
	_size = mini(_size + (_speed >> 8), WIDTH)
	if _speed <= 0xFFF:
		_speed += _count
	if _count < 128:
		_count <<= 1
	for y: int in LINES:
		_lines[y] = _size if y & 1 != 0 else -_size
		_extra[y] = WIDTH - _size if y & 1 != 0 else _size << 8 | WIDTH + 1
	return _next() if _size >= WIDTH else false


func _bars_start() -> bool:
	_lines.fill(0)
	_extra.fill(WIDTH)
	var delays: PackedByteArray = _assets.bytes("bar_delays")
	var count: int = delays.size() / 2
	for at: int in count:
		_bars_left.append([WIDTH, at * _pace["bar"].x, delays.decode_s16(at * 2), 0, at == count - 1, false, 0])
	_count = count
	return _next()


func _bars() -> bool:
	if not _bars_left.is_empty():
		return false
	view.tint = Vector2i(16, Gen3TransitionView.WHITE)
	_timer = 0
	return _next()


func _bars_white() -> bool:
	return _next()


func _bars_black() -> bool:
	_timer += 1
	view.dark = _timer
	return _black() if _timer > 16 else false


func _move_bars() -> void: # `SpriteCB_WhiteBarFade`: a bar grows from the right while it whitens; the last one keeps the picture in step.
	for bar: Array in _bars_left.duplicate():
		if int(bar[2]) > 0:
			bar[2] = int(bar[2]) - 1
		else:
			for y: int in range(int(bar[1]), mini(int(bar[1]) + _pace["bar"].x, LINES)):
				_lines[y] = int(bar[3]) >> 8
				_extra[y] = int(bar[0])
			bar[5] = bool(bar[5]) or int(bar[0]) == 0 and int(bar[3]) == FULL_FADE
			bar[0] = maxi(int(bar[0]) - _pace["bar"].y, 0)
			bar[3] = mini(int(bar[3]) + _pace["bar"].z, FULL_FADE)
			if bool(bar[5]) and _bar_leaves(bar):
				_bars_left.erase(bar)
		if bool(bar[4]):
			view.light = _lines.duplicate()
			view.light_window = _extra.duplicate()


func _bar_leaves(bar: Array) -> bool:
	if not bool(bar[4]):
		return true
	if _bars_left.size() > 1:
		return false
	bar[6] = int(bar[6]) + 1
	return int(bar[6]) > _pace["bar_end"]


func _grid_start() -> bool:
	_grid_cover()
	return _next()


func _grid() -> bool:
	if _delay == 0:
		_delay = 3
		_timer += 1
		_grid_cover()
		if _timer > 13:
			_delay = 16
			_next()
	_delay -= 1
	return false


func _grid_end() -> bool:
	_delay -= 1
	return _black() if _delay <= 0 else false


func _grid_cover() -> void:
	var tile: Image = Gen3Canvas.tiles(_assets.bytes("box_tiles"), _bank("ball_palette"), 1, _timer, 1)
	var size: Vector2i = Gen3TransitionView.COVER_SIZE
	view.cover = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for x: int in size.x / 8:
		view.cover.blit_rect(tile, Rect2i(0, 0, 8, 8), Vector2i(x * 8, 0))
	for y: int in range(1, size.y / 8):
		view.cover.blit_rect(view.cover, Rect2i(0, 0, size.x, 8), Vector2i(0, y * 8))


func _bank(palette: String, first: int = 0) -> PackedInt32Array:
	var out: PackedInt32Array = Gen3Canvas.colors(_assets.bytes(palette).slice(first * 32, first * 32 + 32))
	out.resize(16)
	return out


func _cover(tiles: String, map: String, colors: PackedInt32Array, stride: int = 32, from: Vector2i = Vector2i.ZERO) -> Image: # A BG0 map whose every tile is in the bank the transitions load.
	var words: PackedByteArray = _assets.bytes(map).duplicate()
	for at: int in range(1, words.size(), 2):
		words[at] |= 0xF0
	var drawn: Image = Gen3Canvas.tilemap(_assets.bytes(tiles), words, colors, Vector2i(stride, 20), {"bank": 15, "from": from, "stride": stride})
	drawn.crop(Gen3TransitionView.COVER_SIZE.x, Gen3TransitionView.COVER_SIZE.y)
	return drawn


func _ball_start() -> bool:
	view.cover = _cover("ball_tiles", "ball_map", _bank("ball_palette"), 30)
	return _weave_start()


func _team_start() -> bool:
	view.cover = _cover(_name + "_tiles", _name + "_map", _bank("team_palette"))
	return _weave_start()


func _regi_start() -> bool:
	view.cover = _cover("regi_tiles", _name + "_map", _bank(_name + "_palette"))
	return _weave_start()


func _weave_start() -> bool:
	_size = 0x4000
	_count = 16
	_timer = 0
	_delay = 0
	_shows = &"cover_across"
	view.cover_blend = Vector2i(0, 16)
	return _next()


func _weave() -> void:
	_phase += _pace["weave"].x
	_size = maxi(_size - _pace["weave"].y, 0)
	for y: int in LINES:
		_lines[y] = _sine(_phase + y * 132, _size >> 8)
	view.cover_blend = Vector2i(_timer, _count)


func _weave_in() -> bool: # `PatternWeave_Blend1`.
	_delay -= 1
	if _delay <= 0:
		_timer += 1
		_delay = _pace["weave"].z
	_weave()
	return _next() if _timer > 15 else false


func _weave_over() -> bool:
	_delay -= 1
	if _delay <= 0:
		_count -= 1
		_delay = 2
	_weave()
	return _next() if _count == 0 else false


func _weave_settle() -> bool:
	_weave()
	if _size > 0:
		return false
	_delay = 60
	_size = LINES
	_speed = 256
	return _next()


func _countdown() -> bool:
	_delay -= 1
	return _next() if _delay <= 0 else false


func _close_circle() -> bool: # `PatternWeave_CircularMask`.
	if _speed < _pace["circle"].y:
		_speed += _pace["circle"].x
	_size = maxi(_size - (_speed >> 8), 0)
	view.cover_across = PackedInt32Array()
	view.cover_windowed = true
	view.window_shows = Gen3TransitionView.SHOW_INSIDE
	_shows = &"window"
	_circle(_size)
	return _black() if _size == 0 else false


func _circle(radius: int) -> void: # `SetCircularMask`.
	_lines.fill(0x0A0A)
	for angle: int in 64:
		var reach: int = _sine(angle, radius)
		var drop: int = _sine(angle + 64, radius)
		var next: int = _sine(angle + 65, radius)
		var value: int = maxi(CENTER.x - reach, 0) << 8 | mini(CENTER.x + reach, WIDTH)
		_fill_lines(clampi(CENTER.y - drop, 0, LINES - 1), clampi(CENTER.y - next, 0, LINES - 1), value)
		_fill_lines(clampi(CENTER.y + drop, 0, LINES - 1), clampi(CENTER.y + next, 0, LINES - 1), value)


func _fill_lines(from: int, to: int, value: int) -> void:
	for y: int in range(mini(from, to), maxi(from, to) + 1):
		_lines[y] = value


func _trail_start() -> bool:
	var size: Vector2i = Gen3TransitionView.COVER_SIZE
	view.cover = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var delays: PackedByteArray = _assets.bytes("trail_delays")
	var side: int = _random.next() & 1
	for at: int in delays.size() / 2:
		_balls.append([WIDTH + 16 if side == 1 else -16, at * 32 + 16, side, delays.decode_s16(at * 2), -1, 0])
		side ^= 1
	return _next()


func _trail() -> bool:
	return _black() if _balls.is_empty() else false


func _move_balls() -> void: # `SpriteCB_FldEffPokeballTrail`.
	if _balls.is_empty():
		return
	view.sprites = []
	for ball: Array in _balls.duplicate():
		if int(ball[3]) > 0:
			ball[3] = int(ball[3]) - 1
		else:
			if int(ball[0]) >= 0 and int(ball[0]) <= WIDTH and int(ball[0]) >> 3 != int(ball[4]):
				ball[4] = int(ball[0]) >> 3
				var tile: Image = Gen3Canvas.tiles(_assets.bytes("trail_tiles"), _bank("ball_palette"), 1, 1, 1)
				for row: int in 4:
					view.cover.blit_rect(tile, Rect2i(0, 0, 8, 8), Vector2i(int(ball[4]) * 8, (int(ball[1]) / 8 - 2 + row) * 8))
			ball[0] = int(ball[0]) + (-8 if int(ball[2]) == 1 else 8)
		ball[5] = int(ball[5]) + (4 if int(ball[2]) == 1 else -4) & 0xFF
		if int(ball[0]) < -15 and int(ball[2]) == 1 or int(ball[0]) > WIDTH + 15 and int(ball[2]) == 0:
			_balls.erase(ball)
		else:
			view.sprites.append([_ball(int(ball[5])), Vector2i(int(ball[0]), int(ball[1]))])


func _ball(turn: int) -> Image:
	return Gen3Canvas.rotated(Gen3Canvas.tiles(_assets.bytes("trail_ball"), _bank("ball_palette"), 4), turn * TAU / 256.0)


func _clock_start() -> bool:
	_lines.fill((WIDTH + 3) << 8 | WIDTH + 4)
	_shows = &"window"
	view.window_shows = Gen3TransitionView.SHOW_OUTSIDE
	_corner = Vector2i(CENTER.x, 0)
	return _next(true)


func _put(y: int, left: int, right: int) -> void: # `gScanlineEffectRegBuffers[0][y]`; the wipes step one line past either end.
	if y >= 0 and y < LINES:
		_lines[y] = (left & 0xFF) << 8 | right & 0xFF


func _clock_top_right() -> bool:
	_wipe.begin(CENTER, Vector2i(_corner.x, 0))
	while true:
		_put(_wipe.at.y, CENTER.x, _wipe.at.x + 1)
		if _wipe.step():
			break
	_corner.x += _pace["clock"].x
	if _corner.x < WIDTH:
		return false
	_corner.y = 0
	return _next()


func _clock_right() -> bool:
	_wipe.begin(CENTER, Vector2i(WIDTH, _corner.y))
	var over: bool = false
	var edges := Vector2i.ZERO
	while true:
		edges = Vector2i(CENTER.x, _wipe.at.x + 1) if _corner.y < CENTER.y else Vector2i(_wipe.at.x, WIDTH)
		_put(_wipe.at.y, edges.x, edges.y)
		if over:
			break
		over = _wipe.step()
	_corner.y += _pace["clock"].y
	if _corner.y >= LINES:
		_corner.x = WIDTH
		return _next()
	for y: int in range(_wipe.at.y + 1, _corner.y + 1):
		_put(y, edges.x, edges.y)
	return false


func _clock_bottom() -> bool:
	_wipe.begin(CENTER, Vector2i(_corner.x, LINES))
	while true:
		_put(_wipe.at.y, _wipe.at.x, WIDTH)
		if _wipe.step():
			break
	_corner.x -= _pace["clock"].x
	if _corner.x > 0:
		return false
	_corner.y = LINES
	return _next()


func _clock_left() -> bool:
	_wipe.begin(CENTER, Vector2i(0, _corner.y))
	var over: bool = false
	var edges := Vector2i.ZERO
	while true:
		var right: int = _lines[_wipe.at.y] & 0xFF if _wipe.at.y < LINES else WIDTH
		edges = Vector2i(_wipe.at.x, right) if _corner.y > CENTER.y else Vector2i(CENTER.x, _wipe.at.x)
		_put(_wipe.at.y, edges.x, edges.y)
		if over:
			break
		over = _wipe.step()
	_corner.y -= _pace["clock"].y
	if _corner.y <= 0:
		_corner.x = 0
		return _next()
	for y: int in range(_corner.y, _wipe.at.y):
		_put(y, edges.x, edges.y)
	return false


func _clock_top_left() -> bool:
	_wipe.begin(CENTER, Vector2i(_corner.x, 0))
	while true:
		if _wipe.at.x >= CENTER.x:
			_put(_wipe.at.y, 0, WIDTH)
		else:
			_put(_wipe.at.y, CENTER.x, _wipe.at.x)
		if _wipe.step():
			break
	_corner.x += _pace["clock"].x
	return _next() if _wipe.at.x > CENTER.x else false


func _angled_start() -> bool:
	_lines.fill(WIDTH)
	_shows = &"window"
	view.window_shows = Gen3TransitionView.SHOW_INSIDE
	return _next(true)


func _angled_next() -> bool:
	var moves: PackedByteArray = _assets.bytes("angled_moves")
	if (_count + 1) * 10 > moves.size():
		return _black()
	var row: Array = range(5).map(func(at: int) -> int: return moves.decode_s16((_count * 5 + at) * 2))
	_wipe.begin(Vector2i(row[0], row[1]), Vector2i(row[2], row[3]))
	_flag = row[4] != 0
	return _next(true)


func _angled() -> bool:
	var over: bool = false
	for time: int in 16:
		var y: int = clampi(_wipe.at.y, 0, LINES - 1)
		var left: int = _lines[y] >> 8
		var right: int = _lines[y] & 0xFF
		if _flag:
			right = maxi(mini(right, _wipe.at.x), left)
		else:
			left = mini(maxi(left, _wipe.at.x), right)
		_put(_wipe.at.y, left, right)
		if over:
			return _next()
		over = _wipe.step()
	return false


func _angled_end() -> bool:
	var delays: PackedByteArray = _assets.bytes("angled_delays")
	_count += 1
	if _count >= delays.size() / 2:
		return _black()
	_delay = delays.decode_s16((_count - 1) * 2)
	return _next(true)


func _angled_wait() -> bool:
	_delay -= 1
	if _delay > 0:
		return false
	_step = 1
	return true


func _mugshot_start() -> bool:
	var row: int = (MUGSHOTS[engine] as Array).find(_name)
	var colors: PackedInt32Array = _bank("banner_palettes", row)
	var own: PackedInt32Array = Gen3Canvas.colors(_assets.bytes("banner_palettes").slice((5 + _gender) * 32, (5 + _gender) * 32 + 12), true)
	for at: int in own.size():
		colors[10 + at] = own[at]
	view.cover = _cover("banner_tiles", "banner_map", colors)
	view.cover_windowed = true
	view.cover_across.resize(LINES)
	_portrait(row)
	_lines.fill(WIDTH << 8 | WIDTH + 1)
	_shows = &"window"
	_size = 1
	_count = WIDTH - 1
	return _next()


func _portrait(row: int) -> void: # `Mugshots_CreateTrainerPics`: the upper halves, enlarged by the matrix.
	var places: PackedByteArray = _assets.bytes("mugshot_places")
	if places.size() < (row + 1) * 4:
		return
	var middle := Vector2i(places.decode_s16(row * 4) - 32, places.decode_s16(row * 4 + 2) + 42)
	var scale: int = maxi(_assets.bytes("mugshot_scales").decode_s16(row * 4), 1)
	var theirs: Image = Gen3Pictures.trainer(data, _assets.bytes("mugshot_pictures")[row]).get_region(Rect2i(0, 0, 64, 32))
	var own: Image = Gen3Pictures.trainer(data, int(Gen3TrainerCardScreen.PICTURES[engine]) + _gender).get_region(Rect2i(0, 0, 64, 32))
	_portraits = [
		[Gen3Canvas.scaled(theirs, Vector2i(64, 32) * scale / 256), middle, 0, 12, 1],
		[Gen3Canvas.flipped(Gen3Canvas.scaled(own, Vector2i(128, 64))), Vector2i(WIDTH + 32, 106), 0, -12, -1],
	]


func _move_portrait(row: Array) -> void: # `sMugshotTrainerPicFuncs`: in at full speed, then braking.
	var side: int = row[4]
	match int(row[2]):
		1:
			row[1].x += int(row[3])
			if side > 0 and row[1].x > SLIDE_STOPS[0] or side < 0 and row[1].x < SLIDE_STOPS[1]:
				row[2] = 2
		2:
			row[3] = int(row[3]) - side
			row[1].x += int(row[3])
			if int(row[3]) == 0:
				row[2] = 3
	view.sprites = _portraits.map(func(shown: Array) -> Array: return [shown[0], shown[1]])


func _roll_banner() -> void:
	_phase += 8
	for y: int in LINES:
		view.cover_across[y] = -_phase if y < LINES / 2 else _phase


func _banner() -> bool:
	for y: int in LINES:
		if y < LINES / 2:
			var x: int = _size + _sine(_timer + y * 16, 16)
			_lines[y] = 1 if x < 0 else mini(x, WIDTH)
		else:
			_lines[y] = clampi(_count - _sine(_timer + y * 16, 16), 0, WIDTH - 1) << 8 | WIDTH
	_timer += 16
	_size = mini(_size + 8, WIDTH)
	_count = maxi(_count - 8, 0)
	_roll_banner()
	return _next() if _size == WIDTH and _count == 0 else false


func _opponent_slide() -> bool:
	_lines.fill(WIDTH)
	_roll_banner()
	_start_portrait(0)
	sounds.append({"kind": "sound", "id": _pace["sound"]})
	return _next()


func _start_portrait(index: int) -> void:
	if index < _portraits.size():
		_portraits[index][2] = 1


func _arrived(index: int) -> bool:
	return index >= _portraits.size() or int(_portraits[index][2]) == 3


func _await_opponent() -> bool:
	_roll_banner()
	if not _arrived(0):
		return false
	_start_portrait(1)
	return _next()


func _await_player() -> bool:
	_roll_banner()
	if not _arrived(1):
		return false
	view.window.fill(WIDTH)
	_lines.fill(0)
	_shows = &"light"
	_timer = 0
	_size = 0
	return _next()


func _whiten() -> bool: # `Mugshot_GradualWhiteFade`: from the middle line outwards.
	_roll_banner()
	_size = mini(_size + 2, LINES / 2)
	_timer += 1
	var active: bool = _timer & 1 == 0
	if not active:
		for reach: int in _size + 1:
			for y: int in [LINES / 2 - reach, LINES / 2 + reach]:
				if y < LINES and _lines[y] <= 15:
					_lines[y] += 1
					active = true
	return _next() if _size == LINES / 2 and not active else false


func _mugshot_white() -> bool:
	view.tint = Vector2i(16, Gen3TransitionView.WHITE)
	_timer = 0
	return _next(true)


func _mugshot_black() -> bool:
	_timer += 1
	view.dark = _timer
	return _next() if _timer > 15 else false


func _ground_dark() -> bool: # `WeatherTrio_BgFadeBlack`.
	_fade(1)
	return _next()


func _await_ground() -> bool:
	view.ground_dark = _faded()
	return false if _fader.fade_active else _next()


func _duo_start() -> bool:
	_timer = 0
	return _next()


func _show_duo(run: String, row: int) -> void:
	view.cover = _cover(_name + "_tiles", _name + "_map", _bank(_name + run, row))


func _duo_flash() -> bool:
	if _timer % 3 == 0:
		_show_duo("_flash", _timer % 30 / 3)
	_timer += 1
	if _timer <= 58:
		return false
	_timer = 0
	return _next()


func _duo_glow() -> bool:
	if _timer % 5 == 0:
		_show_duo("_glow", _timer / 5)
	_timer += 1
	if _timer <= 68:
		return false
	_delay = 30
	return _next()


func _front_dark() -> bool: # `WeatherDuo_FadeOut`.
	_fade(1)
	return _next()


func _await_front() -> bool:
	view.front_dark = _faded()
	return false if _fader.fade_active else _black()


func _show_sky(row: int, half: int) -> void:
	view.cover = _cover("rayquaza_tiles", "rayquaza_map", _bank("rayquaza_palette", row), 32, Vector2i(0, half * 32))


func _sky_start() -> bool:
	_show_sky(5, 0)
	_timer = 0
	return _next()


func _sky_flash() -> bool:
	if _timer % 4 == 0:
		_show_sky(_timer / 4 + 5, 0)
	_timer += 1
	if _timer <= 40:
		return false
	_timer = 0
	return _next()


func _sky_wait() -> bool:
	_timer += 1
	if _timer <= 20:
		return false
	_fade(2)
	return _next()


func _sky_fade() -> bool:
	view.front_dark = _faded()
	return false if _fader.fade_active else _next()


func _sky_dim() -> bool:
	view.front_dark = 0
	view.ground_dark = 8
	_timer = 0
	_show_sky(0, 1)
	return _next()


func _sky_rings() -> bool:
	if _timer % 3 == 0:
		_show_sky(_timer / 3, 1)
	_timer += 1
	if _timer < 40:
		return false
	view.cover = null
	view.window_shows = Gen3TransitionView.SHOW_OUTSIDE
	_lines.fill(0)
	_shows = &"window"
	_size = 48
	_speed = 256
	_timer = 0
	return _next()


func _hole_shake() -> bool: # `Blackhole_Vibrate`.
	var shakes: PackedByteArray = _assets.bytes("ring_shakes")
	_size += shakes.decode_s16(_timer % (shakes.size() / 2) * 2) if shakes.size() >= 2 else -4
	_timer += 1
	_circle(maxi(_size, 0))
	return _next() if _size < 9 else false


func _hole_grow() -> bool:
	if _speed < 1024:
		_speed += 128
	_size = mini(_size + (_speed >> 8), LINES)
	_circle(_size)
	return _black() if _size >= LINES else false
