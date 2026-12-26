class_name Gen4MovieDiamondHeroes
extends Gen4MovieScene

## The third scene of Diamond's and Pearl's movie (`ov63_021D99EC` from its fifth state on): the two heroes and their rival
## before clouds and bands that rush by, and after each the first form of a starter beside their shapes.

const ARCHIVE: StringName = &"op_demo"
const SLIT := Rect2i(0, 32, 255, 127) ## The window's last column and line are not its own.
const LOW: int = 1 ## The clouds, which [Gen4MovieDiamondJourney] left there,
const HIGH: int = 2
const BAND: int = 3 ## and what rushes by:
const BAND_TILES: int = 28
const BAND_MAP: int = 26
const BAND_ROWS: int = 7 ## Of colours, one member of them after another.
const GREEN: int = 29
const GREY: int = 32
const RED: int = 30
const BLUE: int = 31
const RUSH: int = 16 ## Pixels a step.
const SINKS: int = 26 ## Steps to a pixel, the clouds before the first hero,
const DRIFTS: int = 5 ## and those behind both.
const PEOPLE: Array[Vector4i] = [Vector4i(38, 33, 43, 48), Vector4i(39, 34, 44, 49), Vector4i(40, 35, 45, 50)]
const HERO: int = 0
const HEROINE: int = 1
const RIVAL: int = 2
const PLACES: Array[Vector2i] = [Vector2i(80, 112), Vector2i(80, 112), Vector2i(320, 112)]
const BESIDE := Vector2i(176, 112) ## Where the rival comes to, and where the heroine is in the end.
const WALK: int = 14
const UNSEEN: int = 5 ## Steps before the rival comes.
const STANDING: int = 3 ## Their sequences.
const TOGETHER: int = 4
const STANDING_FOR: int = 968 ## Steps they have been at it when they are seen.

var _people: Array[Gen4Sprite] = []
var _starters: Gen4MovieStarters
var _moving := Callable() ## What goes on now, up to the next fade,
var _moves: int = 0 ## and for how many steps.


func _init(of: Gen4MoviePage) -> void:
	super(of)
	_acts = [[1610, _open],
		[1715, _darken], [0, _cut.bind([HERO], true, GREEN, _rush)], [0, _show_starter.bind(0)], [0, _darken],
		[1825, _cut.bind([HEROINE, RIVAL], false, GREY, _walk)], [1925, _darken], [0, _cut.bind([HEROINE], true, RED, _rush)], [0, _show_starter.bind(1)], [0, _darken],
		[2041, _join], [2146, _darken], [0, _cut.bind([HERO, HEROINE], true, BLUE, _rush)], [0, _show_starter.bind(2)],
		[0, _fade.bind(true, 18, false, [top, bottom] as Array[Gen4Surface])], [0, _leave]]
	_starters = Gen4MovieStarters.new(of)


func _open() -> void:
	for person: Vector4i in PEOPLE:
		_people.append(_sprite(top, ARCHIVE, person, _people.size(), PLACES[_people.size()], 1))
	for number: int in [HERO, HEROINE]:
		_people[number].play(STANDING)
		for step: int in STANDING_FOR: # One by one: a loop drops what is left of a step.
			_people[number].advance(Gen4Sprite.SPEED)
	_show_people([HERO], false)
	_lay(top, BAND, ARCHIVE, BAND_TILES, BAND_MAP, BAND, Vector2i(2, 1)).visible = false
	for number: int in [LOW, HIGH, BAND]:
		top.layer(number).shown = SLIT
	_fade(false, 18, true, [top])
	_go_on(_sink)


func _go_on(moving: Callable) -> void:
	_moving = moving
	_moves = 0


func _show_people(who: Array, dark: bool) -> void:
	for number: int in _people.size():
		_people[number].visible = number in who
		top.sprite_colours.load(page.files, ARCHIVE, PEOPLE[number].y, number, 1)
		if dark:
			for index: int in range(1, Gen4Palette.ROW):
				top.sprite_colours.set_colour(number * Gen4Palette.ROW + index, Color.BLACK)


func _darken() -> void:
	_fade(true, 4, false, [top])
	_go_on(Callable())


func _cut(who: Array, dark: bool, colours: int, moving: Callable) -> void:
	_show_people(who, dark)
	top.colours.load(page.files, ARCHIVE, colours, 0, BAND_ROWS)
	top.layer(LOW).visible = false
	top.layer(HIGH).visible = false
	top.layer(BAND).visible = true
	_fade(false, 4, false, [top])
	_go_on(moving)


func _join() -> void:
	_cut([HERO, HEROINE], false, RED, _drift)
	top.layer(HIGH).visible = true
	_people[HEROINE].position = BESIDE


func _show_starter(number: int) -> void:
	_starters.show(number)


func _leave() -> void:
	_starters.close()


func _is_free() -> bool:
	return super() and not _starters.showing


func _move() -> void:
	page.twinkles.step()
	_starters.step()
	if _moving.is_valid():
		_moves += 1
		_moving.call()


func _sink() -> void:
	top.layer(LOW).scroll.y = -(_moves / SINKS)


func _rush() -> void:
	top.layer(BAND).scroll.x -= RUSH


func _walk() -> void:
	_rush()
	if _moves > UNSEEN:
		_people[RIVAL].position.x = maxi(int(_people[RIVAL].position.x) - WALK, BESIDE.x)


func _drift() -> void:
	if _moves == 1:
		for number: int in [HERO, HEROINE]:
			_people[number].play(TOGETHER)
	top.layer(HIGH).scroll.x = _moves / DRIFTS
