class_name Gen4DiamondCreditsStars
extends RefCounted

## The four stars that fall one after the other in Diamond and Pearl's credits (`ov84_021DA3D8`), each with its trail, through
## both screens and the gap between them. The trail is a round glow behind the clouds, that shows through the slits these
## have along the way of each star.

const WAYS: Array[Array] = [ ## From where to where, in how many frames, and the rest after it.
	[Vector2i(167, 0), Vector2i(197, 96), 24, 90],
	[Vector2i(26, 0), Vector2i(42, 129), 24, 120],
	[Vector2i(79, 40), Vector2i(136, 308), 24, 120],
	[Vector2i(144, 131), Vector2i(240, 341), 24, 30],
]
const CELLS: int = 61 ## With the sequences, the characters and the colours after them.
const ROW: int = 15
const PRIORITIES := Vector2i(2, 3) ## Of a star and of its trail.
const ORDERS := Vector2i(3, 4)
const BOTTOM: int = 208 ## Where the bottom screen begins.
const BEHIND: float = 40.0
const TRAIL_STAYS: int = 20
const PARTS: Array[Vector2i] = [Vector2i(16, 0), Vector2i(12, 10)] ## Of the trail and of what is under it, on each screen.
enum { TRAIL, STAR }

var _stars: Array[Gen4Sprite] = []
var _trails: Array[Gen4Sprite] = []
var _number: int = 0
var _state: int = 0
var _left: int = 0
var _at: Vector2i ## In 4096ths of a dot, as the rest.
var _trail: Vector2i
var _speed: Vector2i


func _init(page: Gen4DiamondCreditsPage) -> void:
	var cells: Gen4Cells = Gen4Cells.open(page.files, Gen4CreditsPage.ARCHIVE, CELLS + 2, CELLS, CELLS + 1)
	for screen: int in 2:
		var surface: Gen4Surface = [page.top, page.bottom][screen]
		surface.sprite_colours.load(page.files, Gen4CreditsPage.ARCHIVE, CELLS + 3, ROW)
		_stars.append(surface.sprite(cells, STAR, Vector2i.ZERO, PRIORITIES.x, ORDERS.x))
		_trails.append(surface.sprite(cells, TRAIL, Vector2i.ZERO, PRIORITIES.y, ORDERS.y))
		Gen4CreditsMeteor.show_parts(Gen4CreditsMeteor.see_through(_trails[screen]), PARTS[screen])
	_show(_stars, false)
	_show(_trails, false)


static func _show(sprites: Array[Gen4Sprite], shown: bool) -> void:
	for sprite: Gen4Sprite in sprites:
		sprite.visible = shown


static func _place(sprites: Array[Gen4Sprite], at: Vector2i) -> void:
	for screen: int in 2:
		sprites[screen].position = Vector2(at.x >> NdsFixed.SHIFT, (at.y >> NdsFixed.SHIFT) - screen * BOTTOM)


func step() -> bool: ## Whether they have all fallen.
	for tick: int in 2:
		if _number < WAYS.size():
			_tick()
	return _number >= WAYS.size()


func _tick() -> void:
	match _state:
		0:
			_begin()
		1:
			_left -= 1
			_at += _speed
			_trail += _speed
			_place(_stars, _at)
			_place(_trails, _trail)
			for star: Gen4Sprite in _stars:
				star.advance(1.0)
			if _left == 0:
				_state = 2
				_left = TRAIL_STAYS
		2:
			_show(_stars, false)
			_left -= 1
			_trail += _speed
			_place(_trails, _trail)
			if _left == 0:
				_state = 3
				_left = WAYS[_number][3]
		3:
			_show(_trails, false)
			_left -= 1
			if _left < -1:
				_number += 1
				_state = 0


func _begin() -> void:
	var way: Array = WAYS[_number]
	var from: Vector2i = way[0]
	_left = way[2]
	_at = from * NdsFixed.ONE
	_speed = ((way[1] as Vector2i) - from) * NdsFixed.ONE / _left
	_trail = _at - Vector2i(Vector2(_speed).normalized() * BEHIND * NdsFixed.ONE)
	for star: Gen4Sprite in _stars:
		star.play(STAR, true)
	_place(_stars, _at)
	_place(_trails, _trail)
	_show(_stars, true)
	_show(_trails, true)
	_state = 1


func close() -> void:
	for sprite: Gen4Sprite in _stars + _trails:
		sprite.queue_free()
