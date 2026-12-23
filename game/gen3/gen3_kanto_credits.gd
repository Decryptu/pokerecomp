class_name Gen3KantoCredits
extends Gen3Scene # credits.c in FireRed and LeafGreen: names over places of Kanto scrolling by, four Pokémon between them, then the two closing pictures.

enum State { OPEN, STAFF, STAFF_SHOWN, SCRIPT, TEXT_OUT, MAP_OUT, MAP_IN, MON_OUT, MON, CLOSING_OUT, CLOSING_IN, HOLD }
enum Row { PRINT, MAP_AFTER_FADE, MAP, MON, CLOSING, HOLD }

const ROW_BYTES: int = 4
const BAND := Vector2i(36, 124)
const DIM: int = 10
const TEXT_TOP: int = 32
const TITLE_X: int = 2
const NAME_X: int = 8
const TEXT_Y: int = 6
const HEIGHT: int = 14
const STAFF_AT := Vector2i(8, 41)
const STAFF_LINE: int = 16
const TITLE_INK: Array = [5, 2]
const NAME_INK: Array = [1, 2]
const RUNNER_WAIT: int = 100
const STAFF_WAIT: int = 360
const VIEW_BYTES: int = 24
const CHARACTER_Y: int = 80
const SIDE: int = 208
const GROUND_DROP: int = 38
const POSES: int = 6
const GROUNDS: int = 8
const POSE_TIME: int = 8
const RUNNERS: Dictionary = { # `sPlayerRivalSpriteParams` by the map they come with, -1 the opening: the rival or the player, the ground, whether it moves, and how the two arrive or leave.
	-1: [false, "city", true, 1], 3: [false, "dirt", true, 0], 6: [false, "city", true, 0], 9: [true, "grass", false, 2], 12: [false, "grass", true, 3],
}
const MONS: Array[int] = [6, 3, 9, 25]
const MON_WINDOWS: Array = [Rect2i(11, 6, 8, 8), Rect2i(10, 5, 10, 10)]
const LAST_WINDOWS: Array = [Rect2i(9, 3, 12, 13), Rect2i(9, 5, 12, 10), Rect2i(10, 4, 10, 12), Rect2i(9, 4, 12, 12)]
const MON_TIMES: Array[int] = [40, 8, 4, 4, 16, 32, 128] # The still, the wait for each larger picture, the circle closing, its rest and the ball behind.
const CIRCLE_STEP: int = 16
const CIRCLE_BANK: int = 15
const CENTER := Vector2i(128, 128)

var _options: Dictionary
var _assets: Gen3Assets
var _state: State = State.OPEN
var _wait: int = 0
var _row: int = 0
var _index: int = 0 # What the script's row names: a map, a Pokémon or a closing picture.
var _open: int = 1 # Half the band's height while it opens.
var _lines: Array[PackedByteArray] = []
var _ink := PackedInt32Array()
var _text: Image
var _runner: Array = []
var _runner_at := Vector2i.ZERO
var _runner_time: int = 0
var _camera: Gen3FieldCamera
var _vram: Gen3FieldVram
var _speed := Vector2i.ZERO
var _length: int = 0
var _rolling: bool = false # `canSpeedThrough`: the map moves, every other frame.
var _odd: bool = false
var _field: Image
var _mon_step: int = -1
var _still: Image


func _init(game_data: GameData, options: Dictionary) -> void:
	super(game_data)
	_options = options
	_assets = data.gen3_assets(&"credits")
	_lines = Gen3CreditsScreen.lines(data)
	_ink = colors_of("cursor_palette")
	_field = options.get("backdrop", Gen3Canvas.solid(Gen3Canvas.SIZE, Gen3FieldVram.rgba(0)))
	_clear_text()


func _clear_text() -> void:
	_text = Gen3Canvas.new(Gen3Canvas.CLEAR).image


func _step() -> void:
	match _state:
		State.OPEN: _open_band()
		State.STAFF:
			if _waited():
				write(_text, Vector2i(0, TEXT_TOP) + STAFF_AT, _assets.bytes("staff"), _ink, TITLE_INK, {"style": Gen3Font.NARROW, "line": STAFF_LINE})
				_wait = STAFF_WAIT
				_state = State.STAFF_SHOWN
		State.STAFF_SHOWN:
			if _waited():
				_clear_text()
				_state = State.SCRIPT
		State.SCRIPT:
			if _waited():
				_read_row()
		State.TEXT_OUT:
			if not fading():
				_print_names()
		State.MON: _step_mon()
		State.HOLD:
			if hit(PokeButton.A) or _waited():
				finish({})
		_:
			if not fading():
				_turn()
	_step_field()
	_step_runner()


func _turn() -> void: # What each fade was for.
	match _state:
		State.MAP_OUT, State.MAP_IN: _show_map()
		State.MON_OUT:
			_leave_field()
			_runner = []
			_mon_step = 0
			_wait = MON_TIMES[0]
			fade(0, 16, 0)
			_state = State.MON
		State.CLOSING_OUT:
			_leave_field()
			_still = _closing(_index)
			fade(0, 0 if _index != 0 else 16, 0)
			_state = State.CLOSING_IN
		State.CLOSING_IN: _state = State.SCRIPT


func _waited() -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	return true


func _open_band() -> void:
	if CHARACTER_Y - _open > BAND.x:
		_open += 1
		return
	_send_runner(-1)
	_wait = RUNNER_WAIT
	_state = State.STAFF


func _read_row() -> void: # `CREDITSSCENE_EXEC_CMD`.
	var script: PackedByteArray = _assets.bytes("script")
	var at: int = _row * ROW_BYTES
	if at + ROW_BYTES > script.size():
		finish({})
		return
	_index = script[at + 1]
	match script[at]:
		Row.PRINT:
			tint(["text"], 0, 0, 16, BLACK)
			_state = State.TEXT_OUT
			return
		Row.MAP_AFTER_FADE:
			tint(["field", "text"], 0, 0, 16, BLACK)
			_state = State.MAP_OUT
			_rolling = false
		Row.MAP:
			_state = State.MAP_IN
		Row.MON:
			fade(0, 0, 16)
			_state = State.MON_OUT
			_rolling = false
		Row.CLOSING:
			fade(4, 0, 16)
			_state = State.CLOSING_OUT
			_rolling = false
		Row.HOLD: _state = State.HOLD
	_wait = script.decode_u16(at + 2)
	_row += 1


func _print_names() -> void:
	_clear_text()
	if _index * 2 + 1 < _lines.size():
		write(_text, Vector2i(TITLE_X, TEXT_TOP + TEXT_Y), _lines[_index * 2], _ink, TITLE_INK, {"style": Gen3Font.NARROW, "line": HEIGHT})
		write(_text, Vector2i(NAME_X, TEXT_TOP + TEXT_Y), _lines[_index * 2 + 1], _ink, NAME_INK, {"line": HEIGHT})
	_wait = _assets.bytes("script").decode_u16(_row * ROW_BYTES + 2)
	_row += 1
	tint(["text"], 0, 16, 0, BLACK)
	_state = State.SCRIPT


func _show_map() -> void: # `DoOverworldMapScrollScene`.
	var from_fade: bool = _state == State.MAP_IN
	_clear_text()
	_still = null
	_mon_step = -1
	_open = CHARACTER_Y - BAND.x
	var view: PackedByteArray = _assets.bytes("views").slice(_index * VIEW_BYTES)
	if view.size() >= VIEW_BYTES:
		var numbers: Array = range(0, VIEW_BYTES, 2).map(func(at: int) -> int: return view.decode_s16(at))
		_camera = Gen3FieldCamera.open(data, numbers[1], numbers[2], Vector2i(numbers[4], numbers[5]))
		_speed = Vector2i(numbers[8], numbers[9])
		_length = numbers[10]
		if _camera != null:
			_vram = Gen3FieldVram.load(_camera.grid.primary, _camera.grid.secondary)
	_field = null
	if from_fade:
		_send_runner(_index)
	shade = 0
	tint(["field", "text"], 0, 16, 0, BLACK)
	_rolling = true
	_state = State.SCRIPT


func _leave_field() -> void:
	_clear_text()
	_camera = null
	_vram = null
	_field = null


func _step_field() -> void: # `Overworld_CreditsMainCB`, every other frame.
	if not _rolling:
		return
	_odd = not _odd
	if not _odd or _camera == null:
		return
	if _length > 0:
		_length -= 1
		_camera.update(_speed)
		if _camera.crossed:
			_vram = Gen3FieldVram.load(_camera.grid.primary, _camera.grid.secondary)
	_vram.step()
	_field = null


func _send_runner(map: int) -> void:
	_runner = RUNNERS.get(map, RUNNERS[3])
	_runner_time = 0
	_runner_at = Vector2i(SIDE, CHARACTER_Y)
	match int(_runner[3]):
		1: _runner_at.x = Gen3Canvas.SIZE.x + 32
		2: _runner_at.y = Gen3Canvas.SIZE.y


func _step_runner() -> void: # `Task_MovePlayerAndGroundSprites`.
	if _runner.is_empty():
		return
	_runner_time += 1
	match int(_runner[3]):
		1: _runner_at.x = maxi(_runner_at.x - 1, SIDE)
		2: _runner_at.y = maxi(_runner_at.y - int(_odd), CHARACTER_Y)
		3: _runner_at.x -= int(_state == State.CLOSING_OUT)


func _step_mon() -> void: # `DoCreditsMonScene`.
	if fading() or not _waited():
		return
	_mon_step += 1
	if _mon_step < MON_TIMES.size():
		_wait = MON_TIMES[_mon_step]
		if _mon_step == MON_TIMES.size() - 1:
			cry(MONS[_index % MONS.size()])
	elif _mon_step == MON_TIMES.size():
		fade(0, 0, 16)
	else:
		_wait = 0
		_state = State.SCRIPT


func picture() -> Image:
	var canvas := Gen3Canvas.new()
	if _still != null:
		canvas.draw(_still, Vector2i.ZERO)
	elif _mon_step >= 0:
		_draw_mon(canvas)
	else:
		_draw_field(canvas)
	return shaded(canvas)


func _draw_field(canvas: Gen3Canvas) -> void: # The band is window 0: the names and the runner show inside it alone, where the map is darker.
	if _field == null and _camera != null:
		_field = _vram.draw_screen(_camera.grid, _camera.screen_origin(), Gen3Canvas.SIZE)
	if _field == null:
		return
	var level: Array = tints.get("field", [0, 0])
	canvas.draw(_field, Vector2i.ZERO)
	canvas.fade(level[0], level[1])
	var top: int = CHARACTER_Y - _open
	var band := Gen3Canvas.new(0, Vector2i(Gen3Canvas.SIZE.x, _open * 2))
	var up := Vector2i(0, -top)
	band.draw(canvas.image, up)
	band.fade(DIM)
	if not _runner.is_empty():
		centered(band, _sheet(_runner[1], 4, _runner_time / POSE_TIME % GROUNDS if _runner[2] else 0), _runner_at + up + Vector2i(0, GROUND_DROP))
		var who: String = "rival" if _runner[0] else ("red" if int(_options.get("gender", 0)) == 0 else "leaf")
		centered(band, _sheet(who, 8, _runner_time / POSE_TIME % POSES), _runner_at + up)
	var ink: Array = tints.get("text", [0, 0])
	band.draw(tinted(["names", _row], _text, ink[0], ink[1]), up)
	canvas.image.blit_rect(band.image, Rect2i(Vector2i.ZERO, band.image.get_size()), Vector2i(0, top))


func _sheet(name: String, rows: int, index: int) -> Image: # One 64-pixel wide frame.
	return cached(["sheet", name, index], func() -> Image:
		return Gen3Canvas.tiles(_assets.bytes(name), colors_of(name + "_palette", _assets), 8, index * rows * 8, rows * 8))


func _draw_mon(canvas: Gen3Canvas) -> void:
	if _mon_step >= MON_TIMES.size() - 1:
		canvas.draw(_ball(), Vector2i.ZERO)
	else:
		var closing: int = _mon_step - 4
		canvas.draw(_circle(clampi((MON_TIMES[4] - _wait) * CIRCLE_STEP, 0, 256) if closing == 0 else (256 if closing > 0 else 0)), Vector2i.ZERO)
	var size: int = clampi(_mon_step - 1, 0, 2)
	var area: Rect2i = LAST_WINDOWS[_index] if size == 2 else MON_WINDOWS[size]
	canvas.draw(portrait(MONS[_index]) if size == 0 else _pose(size, area.size), area.position * 8)


func _pose(size: int, cells: Vector2i) -> Image:
	return cached(["pose", _index, size], func() -> Image:
		var colors: PackedInt32Array = Gen3Canvas.colors(Gen3Pictures.palette(data, {"species": MONS[_index], "ot_id": 8}))
		return Gen3Canvas.tiles(_assets.bytes("mon_%d_%d" % [_index, size]), colors, cells.x, 0, cells.x * cells.y))


func _ball() -> Image:
	return cached(["ball", _index], func() -> Image:
		var colors: PackedInt32Array = Gen3Canvas.colors(_assets.bytes("ball_palettes").slice(_index * 32, (_index + 1) * 32), true)
		return Gen3Canvas.tilemap(_assets.bytes("ball_tiles"), _assets.bytes("ball_map"), colors, Vector2i(30, 20), {"stride": 32}))


func _circle(scale: int) -> Image: # An affine BG whose [param scale] over 256 is how much of it a pixel crosses: at 0 the middle is the whole screen.
	return cached(["circle", scale], func() -> Image:
		var colors := PackedInt32Array()
		colors.resize(CIRCLE_BANK * 16)
		colors.append_array(Gen3Canvas.colors(_assets.bytes("circle_palette"), true))
		var whole: Image = Gen3Canvas.tilemap8(_assets.bytes("circle_tiles"), _assets.bytes("circle_map"), colors, Vector2i(32, 32))
		var part: Vector2i = (Gen3Canvas.SIZE * scale / 256).max(Vector2i.ONE)
		return Gen3Canvas.scaled(whole.get_region(Rect2i(CENTER - part / 2, part)), Gen3Canvas.SIZE))


func _closing(index: int) -> Image:
	var name: String = "closing_%d_" % clampi(index, 0, 1)
	return map_image(name + "map", name + "tiles", colors_of(name + "palette", _assets, true), Vector2i(30, 20), {"assets": _assets, "stride": 32})
