class_name Gen4MoviePlatinumHeroes
extends Gen4MovieScene

## The third scene of Platinum's movie (`ov77_021D4230` from its fifth state on): the two heroes run through a town, their
## balls roll by, and two of the starters' last forms jump out over a band that runs across both screens.

const ARCHIVE: StringName = &"op_demo"
const BACK: int = 3
const FULL := Rect2i(Vector2i.ZERO, Gen4Surface.SIZE)
const SLIT := Rect2i(0, 32, 255, 127) ## The windows' last column and line are not theirs.
const HALF := Rect2i(0, 0, 255, 136)
const HALF_WHOLE := Rect2i(0, 0, 256, 136) ## A second window of the bottom screen has the last column.
const ALL: Array[int] = [1, 2, 3]
const TOWN := [Vector2i(66, 70), Vector2i(65, 69), Vector2i(67, 71)] ## Tiles and map of the top screen's backgrounds 1 to 3,
const HILLS := [Vector2i(59, 63), Vector2i(58, 62), Vector2i(60, 64)] ## and of the bottom one's.
const BAND := [Vector2i(73, 76), Vector2i(74, 77), Vector2i(75, 78)]
const LOWER: int = 256 ## Where the second half of a map begins.
const NEAR_SPEED: int = 0x110 ## In 4096ths of a pixel a step.
const FAR_SPEED: int = 0x280
const RUN_SPEED: int = 0x200
const RUNNERS: Array[Vector4i] = [Vector4i(50, 53, 51, 52), Vector4i(46, 49, 48, 47)] ## Of the top and the bottom screen.
const RUNNERS_AT: Array[Vector2i] = [Vector2i(176, 112), Vector2i(80, 112)]
const RUNNING_FOR: int = 900 ## Steps they have been at it when they are seen.
const BALL := Vector4i(83, 86, 85, 84)
const BALL_AT := Vector2i(128, 96)
const BALL_TURN: int = 0x1C00
const BALL_TURNS: int = 10 ## Before it is seen.
const BALLS_COUNT: int = 1860
const STREAKS := Vector4i(54, 57, 55, 56)
const STREAKS_ROWS: int = 3
const STREAKS_LINE: int = 104
const STREAKS_AT: int = 128
const STREAKS_SPEED: int = 16
const SLIDE: int = 20
const SLIDES: Dictionary[int, int] = {1: 1929, 2: 1934, 3: 1940} ## From which step on each background comes in.
const OUTSIDE: Dictionary[int, Vector2i] = {1: Vector2i(-128, 128), 2: Vector2i(-200, 192), 3: Vector2i(-152, 176)} ## How far aside of the top and of the bottom screen it waits.
const ORDER: Dictionary[int, int] = {1: 1, 2: 2, 3: 0} ## The priorities over the band.
const LAST_SLIDE: int = 12
const LAST_COUNT: int = 2216

var _runners: Array[Gen4Sprite] = []
var _balls: Array[Gen4Sprite] = []
var _streaks: Array[Array] = [] ## Two sprites a screen, a screen's width apart.
var _streaks_at: Array[int] = [0, 0] ## How far they have come.
var _near: int = 0 ## How far the backgrounds have gone by.
var _far: int = LOWER << FX
var _run: int = 0 ## How far the runners have come.
var _moving := Callable() ## What goes on now.
var _starters: Gen4MovieStarters


func _init(of: Gen4MoviePage) -> void:
	super(of)
	_acts = [[1600, _open], [1831, _race], [1845, _fade.bind(true, 4, false, [top, bottom] as Array[Gen4Surface])], [0, _turn_to_balls], [BALLS_COUNT, _cut], [BALLS_COUNT + 1, _show_balls],
		[1920, _fade.bind(true, 4, true, [top, bottom] as Array[Gen4Surface])], [0, _open_band], [2010, _fade.bind(true, 4, false, [top] as Array[Gen4Surface])], [0, _black_out],
		[0, _show_starter.bind(0)], [0, _end_starter], [0, _turn_over], [2130, _show_starter.bind(1)], [0, _end_starter], [0, _gather],
		[0, _fade.bind(false, 16, false, [bottom] as Array[Gen4Surface])], [LAST_COUNT, _strike], [0, _leave]]
	_starters = Gen4MovieStarters.by_the_clock(page, Time.get_time_dict_from_system())


func _open() -> void:
	page.swapped = true
	_paint(top, 68, TOWN)
	_paint(bottom, 61, HILLS)
	for index: int in 2:
		var surface: Gen4Surface = [top, bottom][index]
		surface.layer(1).scroll = Vector2i(LOWER, 0)
		surface.layer(2).scroll = Vector2i(0, LOWER)
		for number: int in ALL:
			surface.layer(number).shown = SLIT
		_runners.append(_sprite(surface, ARCHIVE, RUNNERS[index], 0, RUNNERS_AT[index], 0))
		for step: int in RUNNING_FOR: # One by one: a loop drops what is left of a step.
			_runners[index].advance(Gen4Sprite.SPEED)
		_balls.append(_sprite(surface, ARCHIVE, BALL, 1, BALL_AT, 1))
		_balls[index].visible = false
	_fade(false, 18, true, [top, bottom])
	_moving = _pass_by


func _paint(surface: Gen4Surface, colours: int, members: Array) -> void:
	surface.colours.load(page.files, ARCHIVE, colours)
	surface.colours.set_colour(0, Color.BLACK)
	for number: int in ALL:
		_lay(surface, number, ARCHIVE, members[number - 1].x, members[number - 1].y, BACK, Vector2i(2 if members == BAND or number == 1 else 1, 2))


func _pass_by() -> void:
	_runners[0].position.x = (RUNNERS_AT[0].x << FX) + _run >> FX
	_runners[1].position.x = (RUNNERS_AT[1].x << FX) - _run >> FX
	_near += NEAR_SPEED
	_far += FAR_SPEED
	_run += RUN_SPEED
	for surface: Gen4Surface in [top, bottom]:
		surface.layer(1).scroll.y = -(_near >> FX)
		surface.layer(2).scroll.y = -(_far >> FX)


func _race() -> void:
	for surface: Gen4Surface in [top, bottom]:
		surface.layer(1).visible = false
		surface.layer(2).scroll = Vector2i.ZERO
		surface.layer(3).scroll = Vector2i(0, LOWER)
		for number: int in ALL:
			surface.layer(number).shown = FULL
	for runner: Gen4Sprite in _runners:
		runner.visible = false
	_moving = _rush


func _rush() -> void:
	top.layer(3).scroll.x += 16
	bottom.layer(3).scroll.x -= 16
	if _late() <= BALLS_COUNT:
		return
	for surface: Gen4Surface in [top, bottom]:
		var streak: Gen4Layer = surface.layer(1)
		streak.visible = streak.visible and absi(streak.scroll.x) < LOWER
		streak.scroll += Vector2i(12 if surface == top else -12, -1)


func _turn_to_balls() -> void:
	for surface: Gen4Surface in [top, bottom]:
		surface.layer(1).visible = true
		surface.layer(1).scroll = Vector2i.ZERO
		surface.layer(2).visible = false
	_fade(false, 4, false, [top, bottom])


func _cut() -> void:
	top.layer(1).shown = HALF
	bottom.layer(1).shown = HALF_WHOLE


func _show_balls() -> void:
	for index: int in 2:
		([top, bottom][index] as Gen4Surface).layer(1).scroll = Vector2i(0, LOWER)
		_balls[index].visible = true
		_roll(index, BALL_TURN * BALL_TURNS)
	_moving = _roll_on


func _roll(index: int, by: int) -> void:
	var way: int = 1 if index == 0 else -1
	_balls[index].tilt += way * by
	_balls[index].position.x += way


func _roll_on() -> void:
	_rush()
	for index: int in 2:
		_roll(index, BALL_TURN + _late() - BALLS_COUNT)


func _open_band() -> void:
	_fade(false, 64, true, [top, bottom])
	for surface: Gen4Surface in [top, bottom]:
		surface.clear()
		_paint(surface, 72, BAND)
		surface.sprite_colours.load(page.files, ARCHIVE, STREAKS.y, 0, STREAKS_ROWS)
		var both: Array[Gen4Sprite] = []
		for number: int in 2:
			both.append(surface.sprite(Gen4Cells.open(page.files, ARCHIVE, STREAKS.x, STREAKS.z, STREAKS.w), 0, Vector2i(STREAKS_AT, STREAKS_LINE), BACK))
		_streaks.append(both)
	page.swapped = false
	_set_band()
	for number: int in ALL:
		top.layer(number).scroll.x = OUTSIDE[number].x
		bottom.layer(number).scroll.x = OUTSIDE[number].y
	_moving = _slide_in


func _set_band(last: bool = false) -> void: ## `ov77_021D3DC4`: the halves of the maps go with the console's screens, not with the consoles that draw them.
	for index: int in 2:
		var surface: Gen4Surface = [top, bottom][index]
		var above: bool = (surface == bottom) == page.swapped
		for number: int in ALL:
			surface.layer(number).scroll.y = 0 if above else LOWER
			surface.set_priority(number, ORDER[number])
		_streaks_at[index] = 0
		for sprite: Gen4Sprite in _streaks[index]:
			sprite.row = 2 if last else 0 if above else 1


func _stream() -> void:
	for index: int in 2:
		var above: bool = (index == 1) == page.swapped
		var way: int = 1 if above else -1
		var gone: int = _streaks_at[index]
		_streaks[index][0].position.x = STREAKS_AT + way * gone
		_streaks[index][1].position.x = STREAKS_AT + way * (gone - Gen4Surface.SIZE.x)
		_streaks_at[index] = (gone + STREAKS_SPEED) % Gen4Surface.SIZE.x


func _slide_in() -> void:
	_stream()
	for number: int in ALL:
		if _late() >= SLIDES[number]:
			_slide(number, SLIDE)


func _slide(number: int, by: int) -> void:
	top.layer(number).scroll.x = mini(top.layer(number).scroll.x + by, 0)
	bottom.layer(number).scroll.x = maxi(bottom.layer(number).scroll.x - by, 0)


func _black_out() -> void:
	for index: int in Gen4Palette.WIDTH:
		top.colours.set_colour(index, Color.BLACK)
	_fade(false, 4, false, [top])
	_moving = _stream


func _show_starter(number: int) -> void:
	_starters.show(number)


func _is_free() -> bool:
	return super() and not _starters.showing


func _end_starter() -> void:
	_fade(true, 4, false, [top, bottom])


func _turn_over() -> void:
	page.swapped = true
	_set_band()
	_fade(false, 4, false, [top, bottom])


func _gather() -> void:
	page.swapped = false
	_starters.close()
	top.colours.load(page.files, ARCHIVE, 72)
	top.colours.set_colour(0, Color.BLACK)
	_lay(top, 0, ARCHIVE, 79, 80, 0, Vector2i(1, 2)).visible = false
	_lay(bottom, 0, ARCHIVE, 81, 82, 0, Vector2i(1, 2)).visible = false
	_set_band(true)
	for number: int in ALL:
		top.layer(number).scroll.x = -60
		bottom.layer(number).scroll.x = 60
	_fade(false, 16, false, [top])


func _run_in() -> void:
	_stream()
	for number: int in ALL:
		_slide(number, LAST_SLIDE)
	top.layer(0).visible = true
	bottom.layer(0).visible = true


func _strike() -> void:
	_fade(true, 6, true, [top, bottom])
	_moving = _run_in


func _leave() -> void:
	page.swapped = true


func _move() -> void:
	_starters.step()
	if _moving.is_valid():
		_moving.call()
