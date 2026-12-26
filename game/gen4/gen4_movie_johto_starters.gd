class_name Gen4MovieJohtoStarters
extends Gen4MovieJohtoScene

## The fourth scene of HeartGold's and SoulSilver's movie (`intro_movie_scene_4.c`): the two who play with their balls,
## and the three first partners in turn, on one screen and on the other.

const SHUTTER := Vector2i(9, 8) ## Fade types: it opens, it closes.
const OPENS: int = 10
const CLOSES: int = 26
const COLOURS: int = 53
const COLOUR_ROWS: int = 4
const TILES: int = 54
const PEOPLE: Array[int] = [58, 57] ## Maps, of the top and of the bottom screen.
const BANDS: Array[int] = [55, 56]
const ASIDE: int = 192
const SLIDE: int = 10
const FULL := Vector4i(0, 0, 255, 192)
const LEFT_EDGE := Vector4i(0, 0, 0, 192)
const RIGHT_EDGE := Vector4i(255, 0, 255, 192)
const FIRST_COLUMN := Vector4i(0, 0, 1, 192) ## Where the scene before left the second window of each.
const INSIDE: int = 0x1E
const OUTSIDE: int = 0x1C
const MIDDLE_AT := Vector2i(128, 96)
const HANDS := Vector4i(82, 81, 84, 83) ## The third sequence is a glint.
const HAND_ROWS: int = 2
const STARTERS: Array[Vector4i] = [Vector4i(86, 85, 88, 87), Vector4i(94, 93, 96, 95), Vector4i(90, 89, 92, 91)]

var _windows: Array[Gen4Windows] = []
var _hands: Array[Gen4Sprite] = []
var _starters: Array[Gen4Sprite] = []
var _glint: Gen4Sprite
var _stage: Gen4Stage
var _particles: NdsParticles


func _init(of: Gen4MoviePage) -> void:
	super(of)
	_acts = [[0, _load], [1, _shut.bind(false)], [13, _slide_in], [32, _slide_out], [5, _hide_people]]
	for number: int in STARTERS.size():
		_acts.append_array([[1, _come.bind(number)], [1, _burst.bind(number)]])
		if number < 2:
			_acts.append_array([[1, _nothing], [1, _exchange.bind(number == 1)]])
	_acts.append_array([[1, _shut.bind(true)], [CLOSES + 2, _darken], [1, _gleam], [13, _nothing]])


func _is_free() -> bool:
	return _particles == null or _particles.emitters.is_empty()


func _load() -> void:
	_open(true, Gen4Page.DARK)
	for index: int in 2:
		var surface: Gen4Surface = [top, bottom][index]
		_colour(surface, COLOURS)
		_lay(surface, 1, ARCHIVE, TILES, PEOPLE[index], 1).visible = false
		_lay(surface, 2, ARCHIVE, TILES, BANDS[0], 2)
		_lay(surface, 3, ARCHIVE, TILES, BANDS[1], 3)
		surface.layer(1).scroll.x = ASIDE if index == 0 else -ASIDE
		_windows.append(Gen4Windows.new(surface))
		_windows[index].place(1, FIRST_COLUMN)
		_hands.append(_still(surface, HANDS, 0, MIDDLE_AT, 0, 1 - index, HAND_ROWS))
	top.layer(2).visible = false
	_glint = _still(top, HANDS, 0, MIDDLE_AT, 0, 2, HAND_ROWS)
	for number: int in STARTERS.size():
		_starters.append(_still(top, STARTERS[number], HAND_ROWS + number, MIDDLE_AT, 0))
	_stage = Gen4Stage.on(top)
	_particles = NdsParticles.new(NdsParticleFile.open(page.files.unpacked(Gen4MovieStarters.PARTICLES, Gen4MovieStarters.PARTICLES_MEMBER)), page.sparks)
	_stage.add_particles(_particles).late = true


func _move() -> void:
	super()
	if _stage != null:
		_stage.step()


func _shut(out: bool) -> void:
	page.wipe(out, SHUTTER[int(out)], CLOSES if out else OPENS)


func _slide(from: Vector4i, to: Vector4i, number: int) -> void: ## One of the people comes or goes behind a window's edge.
	_windows[number].let(INSIDE, OUTSIDE)
	_pan(_windows[number], from, to, SLIDE)
	_scroll(([top, bottom][number] as Gen4Surface).layer(1), Vector2i(-ASIDE if number == 0 else ASIDE, 0), SLIDE)


func _slide_in() -> void:
	_slide(LEFT_EDGE, FULL, 0)
	_slide(RIGHT_EDGE, FULL, 1)
	for index: int in 2:
		([top, bottom][index] as Gen4Surface).layer(1).visible = true
		_appear(_hands[index])


func _slide_out() -> void:
	_slide(FULL, RIGHT_EDGE, 0)
	_slide(FULL, LEFT_EDGE, 1)


func _hide_people() -> void:
	for index: int in 2:
		_appear(_hands[index], false)
		([top, bottom][index] as Gen4Surface).layer(1).visible = false
		_windows[index].on = 0
		_windows[index].cut()


func _come(number: int) -> void:
	_appear(_starters[number])


func _burst(number: int) -> void:
	for kind: int in Gen4MovieStarters.EMITTERS[number]:
		_particles.emit(kind, Vector3(0.0, 0.0, Gen4MovieStarters.NEARER))


func _exchange(swapped: bool) -> void: ## `IntroMovie_Scene4_FlipScreensAtNextVBlank`: the bands go with the screens.
	_add(Vector4i.ZERO, Vector4i.ZERO, 1, _put_exchange.bind(swapped), 1, 0)


func _put_exchange(_nowhere: Vector4i, swapped: bool) -> void:
	page.swapped = swapped
	for surface: Gen4Surface in [top, bottom]:
		surface.layer(2).visible = (surface == top) != swapped
		surface.layer(3).visible = (surface == top) == swapped


func _darken() -> void:
	_stage.queue_free()
	_stage = null
	top.layer(2).visible = false
	top.layer(3).visible = false
	for starter: Gen4Sprite in _starters:
		_appear(starter, false)


func _gleam() -> void:
	top.brightness = 0
	_appear(_glint)
