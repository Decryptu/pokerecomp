class_name Gen4MovieJohtoMeadow
extends Gen4MovieJohtoScene

## The second scene of HeartGold's and SoulSilver's movie (`intro_movie_scene_2.c`): over a meadow with flowers, down to
## the two who play, from one of them to the other and up into the tree.

const FLOWERS := Vector4i(78, 77, 80, 79)
const FLOWERS_COUNT: int = 10
const FLOWERS_AT := Vector2i(128, 192)
const APPEAR: Array[int] = [1, 8, 16, 24, 28, 32, 34, 38, 42, 48] ## The step at which each does.
const KINDS: int = 4
const PEOPLE := Vector4i(74, 73, 76, 75)
const PEOPLE_AT: Array[Vector2i] = [Vector2i(64, -96), Vector2i(320, -96)]
const PARTS: int = 3 ## Sprites a person is made of.
const PEOPLE_ROWS: int = 2
const RUSH := Vector2i(0, 64) ## The grass goes by, a frame.

var _flowers: Array[Gen4Sprite] = [] ## Each on the top and on the bottom screen.
var _people: Array[Gen4Sprite] = []
var _gone := Vector2i.ZERO ## How far the people have come, which is seen a step later.


func _init(of: Gen4MoviePage) -> void:
	super(of)
	_acts = [[0, _load], [1, _fade.bind(false, 3, true, [top, bottom] as Array[Gen4Surface])]]
	var last: int = 0
	for index: int in FLOWERS_COUNT:
		_acts.append([APPEAR[index] - last, _grow.bind(index)])
		last = APPEAR[index]
	_acts.append_array([[56 - last, _come_down], [9, _drift.bind(Vector2i(32, 0), 90)], [90, _drift.bind(Vector2i(64, 0), 7)], [7, _drift.bind(Vector2i(32, 0), 66)],
		[66, _look_up], [10, _sweep.bind(top, Sweep.TO_WHITE)], [9, _nothing]])


func _load() -> void:
	_open(false, Gen4Page.WHITE)
	_colour(top, 32)
	_colour(bottom, 31)
	_lay(bottom, 0, ARCHIVE, 34, 36, 0)
	_lay(top, 0, ARCHIVE, 33, 38, 0).scroll.y = 192
	_lay(top, 1, ARCHIVE, 33, 37, 1, Vector2i(2, 2)).scroll.y = 320
	_lay(top, 2, ARCHIVE, 33, 35, 2)
	for index: int in FLOWERS_COUNT:
		for down: int in 2:
			_flowers.append(_still([top, bottom][down], FLOWERS, 0, FLOWERS_AT - Vector2i(0, Gen4Surface.SIZE.y * down), 0, index % KINDS))
	for person: int in PEOPLE_AT.size():
		for part: int in PARTS:
			var sprite: Gen4Sprite = _still(top, PEOPLE, 1, PEOPLE_AT[person], 1, person * PARTS + part, PEOPLE_ROWS)
			sprite.visible = true
			_people.append(sprite)
	for grass: Gen4Layer in [top.layer(2), bottom.layer(0)]:
		grass.scroll = -RUSH # The step that loads ends with one vertical blank instead of two.
		_scroll(grass, RUSH, FOREVER)


func _move() -> void:
	for index: int in _people.size():
		_people[index].position = PEOPLE_AT[index / PARTS] + _gone
	super()


func _grow(index: int) -> void:
	_appear(_flowers[index * 2])
	_appear(_flowers[index * 2 + 1])


func _go_by(by: Vector2i, steps: int) -> void: ## The people, by `IntroMovie_Scene2_StartSpritePanEffect`.
	_add(_corner(_gone), _corner(by), steps, func(at: Vector4i) -> void: _gone = Vector2i(at.x, at.y), 2, 1)


func _come_down() -> void:
	_fade(true, 8, false, [bottom])
	_scroll_by_step(top.layer(1), Vector2i(0, -192), 5)
	_scroll_by_step(top.layer(0), Vector2i(0, -192), 5)
	_go_by(Vector2i(0, 192), 5)


func _drift(by: Vector2i, steps: int) -> void:
	_scroll_by_step(top.layer(1), by, steps)
	_scroll_by_step(top.layer(0), by, steps)
	_go_by(-by, steps)


func _look_up() -> void:
	_scroll_by_step(top.layer(1), Vector2i(0, -128), 10)
	_scroll_by_step(top.layer(0), Vector2i(0, -64), 5)
	_go_by(Vector2i(0, 128), 10)
