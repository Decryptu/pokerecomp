class_name Gen3FrontierTransition
extends Gen3BattleTransition # The Battle Frontier's own: its logo whole, its logo on squares and, in battle_transition_frontier.c, the three circles it is made of.

const FRONTIER_STEPS: Dictionary = {
	"logo_wiggle": [&"_logo_start", &"_weave_in", &"_weave_over", &"_weave_settle", &"_close_circle"], "logo_wave": [&"_logo_rise", &"_logo_wave"],
	"squares": [&"_squares_start", &"_squares_row", &"_squares_shrink", &"_black"],
	"squares_scroll": [&"_squares_start", &"_squares_scatter", &"_squares_dark", &"_squares_vanish", &"_black"],
	"squares_spiral": [&"_squares_start", &"_squares_outward", &"_squares_dark", &"_squares_inward", &"_black"],
}
const CIRCLE_STEPS: Array[StringName] = [&"_circles_start", &"_circles_enter", &"_circles_wait", &"_circles_join", &"_await_fade"]
const SLIDES: Dictionary = { # Where each circle comes from, its speed and how many frames each axis waits between steps.
	"circles_meet": [[120, -51, 0, 2, 0, 0], [-7, 193, 2, -2, 0, 0], [247, 193, -2, -2, 0, 0]], "circles_cross": [[120, 197, 0, -4, 0, 0], [241, 59, -4, 2, 0, 1], [-1, 59, 4, 2, 0, 1]],
	"circles_meet_in_turn": [[120, -51, 0, 4, 0, 0], [-7, 193, 4, -4, 0, 0], [247, 193, -4, -4, 0, 0]], "circles_cross_in_turn": [[120, 197, 0, -8, 0, 0], [241, 78, -8, 1, 0, 0], [-1, 78, 8, 1, 0, 0]],
}
const SPIRALS: Dictionary = { # Round what, from which angle, how fast, and the radius from, to and by step.
	"circles_uneven_spiral": [[120, 45, 12, 4, 128, 0, -4], [89, 97, 252, 4, 128, 0, -4], [151, 97, 132, 4, 128, 0, -4]],
	"circles_even_spiral": [[120, 80, 284, 8, 131, 35, -3], [120, 80, 44, 8, 131, 35, -3], [121, 80, 164, 8, 131, 35, -3]],
}
const IN_TURN: String = "_in_turn" # One circle every sixteen frames.
const TURN: int = 16
const PLACES: Array[Vector2i] = [Vector2i(120, 45), Vector2i(89, 97), Vector2i(151, 97)]
const LOGO_DROP: int = 5
const LOGO_HOLD: int = 31
const WAVE_SETTLES: int = 70
const WAVE_FADES: int = 101
const SQUARE: int = 32 # Four tiles, of which a row holds seven between a margin of one tile either side.
const MARGIN: int = 8
const ROW: int = 7
const COUNT: int = 35
const SCATTERED: int = 8 # Scrolling shows an eighth row and column.
const SHRINK_DELAY: int = 11
const SHRINKS: Array[String] = ["squares_empty_tiles", "squares_small_tiles", "squares_smallest_tiles"]

var _circles: Array[Dictionary] = []
var _drift := Vector2i.ZERO


func _steps_of(name: String) -> Array:
	if SLIDES.has(name) or SPIRALS.has(name.trim_suffix(IN_TURN)):
		return CIRCLE_STEPS
	return FRONTIER_STEPS.get(name, super(name))


func _whole(tiles: String, map: String, palette: String) -> Image: # BG0's whole map, for what scrolls it up and down.
	return Gen3Canvas.tilemap(_assets.bytes(tiles), _assets.bytes(map), _bank(palette), Vector2i(32, 32), {"bank": 15})


func _logo_start() -> bool:
	view.cover = _whole("logo_tiles", "logo_map", "logo_palette")
	return _weave_start()


func _logo_rise() -> bool:
	view.cover = _whole("logo_tiles", "logo_map", "logo_palette")
	view.cover_blend = Vector2i(0, 16)
	_shows = &"cover_down"
	_lines.fill(0)
	_phase = 0x7FFF
	_size = 0x2000
	_speed = 2560
	_count = 16
	return _next()


func _logo_wave() -> bool:
	var amplitude: int = _size >> 8
	var phase: int = _phase
	_phase -= _speed
	if _timer >= WAVE_SETTLES:
		_size = maxi(_size - 384, 0)
	if _timer % 3 == 0:
		if _delay < 16:
			_delay += 1
		else:
			_count = maxi(_count - 1, 0)
		view.cover_blend = Vector2i(_delay, _count)
	for y: int in LINES:
		_lines[y] = _sine((phase + y * 384 & 0xFFFF) >> 8, amplitude)
	_speed -= 17
	_timer += 1
	if _timer == WAVE_FADES:
		_fade(0)
	return _await_fade() if _timer >= WAVE_FADES else false


func _squares_start() -> bool:
	view.cover = Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	if _name == "squares_scroll":
		_drift = [Vector2i(1, 1), Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(1, -1)][_random.next() % 4]
	else:
		for x: int in [0, WIDTH - MARGIN]:
			view.cover.fill_rect(Rect2i(x, 0, MARGIN, 256), Color.BLACK)
	return _next()


func _square(tiles: String = "squares_tiles", dim: int = 0, hidden: int = COUNT) -> Image: # One of them, [param dim] sixteenths darker; its ground from colour [param hidden] on is black.
	var raw: PackedByteArray = _assets.bytes("squares_palette").duplicate()
	for color: int in raw.size() / 2:
		raw.encode_u16(color * 2, 0 if color >= hidden else Gen3Palette.blend_color(raw.decode_u16(color * 2), dim, 0))
	return Gen3Canvas.tilemap(_assets.bytes(tiles), _assets.bytes("squares_map"), Gen3Canvas.colors(raw), Vector2i(4, 4))


func _put_square(square: Image, cell: Vector2i) -> void: # What passes the map's edge comes back at the other.
	var at: Vector2i = cell * SQUARE + Vector2i(MARGIN, 0)
	for wrapped: Vector2i in [at, at - Vector2i(256, 0)]:
		if square == null:
			view.cover.fill_rect(Rect2i(wrapped, Vector2i(SQUARE, SQUARE)), Color.BLACK)
		else:
			view.cover.blit_rect(square, Rect2i(0, 0, SQUARE, SQUARE), wrapped)


func _cell(number: int) -> Vector2i:
	return Vector2i(number % ROW, number / ROW)


func _squares_row() -> bool:
	_put_square(_square(), _cell(_count))
	_count += 1
	return false if _count < COUNT else _next()


func _squares_shrink() -> bool:
	_delay += 1
	if _delay < SHRINK_DELAY:
		return false
	_delay = 0
	if _phase > SHRINKS.size():
		return _next(true)
	if _phase == 1:
		_hide_field()
	var square: Image = _square("squares_tiles" if _phase == 0 else SHRINKS[_phase - 1], 0, 10)
	for number: int in COUNT:
		_put_square(square, _cell(number))
	_phase += 1
	return false


func _hide_field() -> void:
	view.ground = Gen3Canvas.solid(Gen3TransitionView.SIZE, Gen3FieldVram.rgba(0))
	view.people = null


func _squares_dark() -> bool:
	_hide_field()
	_count = 0
	return _next()


func _squares_outward() -> bool:
	_put_square(_square(), _cell(_assets.bytes("squares_spiral")[COUNT - 1 - _count]))
	_count += 1
	return false if _count < COUNT else _next()


func _squares_inward() -> bool: # Each darkens before the one behind it goes.
	var path: PackedByteArray = _assets.bytes("squares_spiral")
	_flag = not _flag
	if _flag:
		_put_square(_square("squares_tiles", 3), _cell(path[_count]))
		return false
	if _count > 0:
		_put_square(null, _cell(path[_count - 1]))
	_count += 1
	return false if _count < COUNT else _next()


func _scroll_squares() -> void: # `Task_ScrollBg`.
	_flag = not _flag
	if not _flag:
		view.cover_at += _drift


func _scatter(square: Image) -> bool:
	_scroll_squares()
	var place: int = _assets.bytes("squares_scatter")[_count]
	_put_square(square, Vector2i(place / SCATTERED, place % SCATTERED))
	_count += 1
	return _count >= SCATTERED * SCATTERED


func _squares_scatter() -> bool:
	return _next() if _scatter(_square()) else false


func _squares_vanish() -> bool:
	return _next() if _scatter(null) else false


func _circles_start() -> bool:
	_timer += 1
	if _timer < 2:
		return false
	_timer = 0
	view.cover = _whole("center_tiles", "center_map", "circles_palette")
	view.cover_blend = Vector2i(0, 16)
	view.cover_at.y = -LOGO_DROP
	view.sprites_behind = true
	return _next(true)


func _circles_enter() -> bool:
	var rows: Array = SLIDES[_name] if SLIDES.has(_name) else SPIRALS[_name.trim_suffix(IN_TURN)]
	if _timer % TURN == 0 or not _name.ends_with(IN_TURN):
		_circles.append(_circle_from(rows[_circles.size()]))
	_timer += 1
	if _circles.size() == rows.size():
		_timer = 0
		_next()
	elif not _name.ends_with(IN_TURN):
		return true
	_move_circles()
	return false


func _circle_from(row: Array) -> Dictionary:
	var kind: int = _circles.size()
	var out: Dictionary = {"image": Gen3Canvas.tiles(_assets.bytes("circles_tiles"), _bank("circles_palette"), 8, kind * 64, 64), "at": Vector2i(row[0], row[1]), "still": false}
	if SLIDES.has(_name):
		return out.merged({"to": PLACES[kind], "speed": Vector2i(row[2], row[3]), "delay": Vector2i(row[4], row[5]), "waited": Vector2i.ZERO})
	return out.merged({"angle": row[2], "turn": row[3], "radius": row[4], "to_radius": row[5], "by": row[6], "middle": out["at"]})


func _circles_wait() -> bool:
	if _circles.all(func(circle: Dictionary) -> bool: return circle["still"]):
		return _next()
	_move_circles()
	return false


func _circles_join() -> bool:
	if _delay < 16:
		_delay += 1
		view.cover_blend = Vector2i(_delay, 16 - _delay)
		return false
	if _timer < LOGO_HOLD:
		_timer += 1
		return false
	_fade(-1)
	return _next()


func _move_circles() -> void:
	for circle: Dictionary in _circles:
		if not circle["still"]:
			if circle.has("to"):
				_slide(circle)
			else:
				_spiral(circle)
	view.sprites = _circles.map(func(circle: Dictionary) -> Array: return [circle["image"], circle["at"]])


func _slide(circle: Dictionary) -> void: # `SpriteCB_LogoCircleSlide`.
	if circle["at"] == circle["to"]:
		circle["still"] = true
		return
	for axis: int in 2:
		if circle["waited"][axis] == circle["delay"][axis]:
			circle["at"][axis] += circle["speed"][axis]
			circle["waited"][axis] = 0
		else:
			circle["waited"][axis] += 1


func _spiral(circle: Dictionary) -> void: # `SpriteCB_LogoCircleSpiral`.
	var degrees: int = circle["angle"]
	var radius: int = circle["radius"]
	circle["at"] = circle["middle"] + Vector2i(roundi(sin(deg_to_rad(degrees)) * 4096) * radius >> 12, roundi(cos(deg_to_rad(degrees)) * 4096) * radius >> 12)
	circle["angle"] = (degrees + int(circle["turn"])) % 360
	if radius == int(circle["to_radius"]):
		circle["still"] = true
	circle["radius"] = maxi(radius + int(circle["by"]), circle["to_radius"])
