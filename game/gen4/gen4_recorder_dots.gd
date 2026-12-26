class_name Gen4RecorderDots
extends RefCounted

## The Vs. Recorder's twelve dots (`unk_0208B284.c`): they run after one another to a place and circle around it, moved
## at every vertical blank.

const COUNT: int = 12
const CELLS: Array[int] = [95, 93, 94]
const RADIUS: int = 15
const NEAR: float = 16.0
const SPEED: float = 8.0
const SLOWER: float = 0.5 ## For every dot ahead that still runs.
const ROUND: int = 720 ## Degrees, two turns: the twelve are only six on the circle.
const PACE: int = 4
enum Look { DARK, LIGHT }

var going: bool = false
var radius: int = RADIUS
var _goal := Vector2i.ZERO
var _sprites: Array[Gen4Sprite] = []
var _at: Array[Vector2i] = [] ## In 4096ths.
var _angles := PackedInt32Array()
var _circles: Array[bool] = []
var _first: int = -1 ## Which began to circle, and how many do.
var _circling: int = 0


func _init(surface: Gen4Surface, files: Gen4Files) -> void:
	var cells: Gen4Cells = Gen4Cells.open(files, Gen4Recorder.ARCHIVE, CELLS[0], CELLS[1], CELLS[2])
	for index: int in COUNT:
		_sprites.append(surface.sprite(cells, Look.DARK, Vector2i.ZERO))
		_at.append(Vector2i.ZERO)
		_circles.append(false)
	_angles.resize(COUNT)
	show(false)


func show(on: bool) -> void:
	for sprite: Gen4Sprite in _sprites:
		sprite.visible = on


func shown() -> bool:
	return _sprites[0].visible


func look(kind: Look) -> void:
	for sprite: Gen4Sprite in _sprites:
		sprite.play(kind)


func aim(at: Vector2i) -> void: ## Off to [param at], whoever circles leaving the circle.
	_goal = at
	_first = -1
	_circling = 0
	_circles.fill(false)


func put(at: Vector2i) -> void:
	aim(at)
	_at.fill(at * NdsFixed.ONE)
	_place()


func tick() -> void:
	_place() # They are seen where they were a moment ago.
	if not going:
		return
	var there: int = 0
	for index: int in COUNT:
		var way: Vector2 = Vector2(_goal) - Vector2(_at[index]) / NdsFixed.ONE
		var far: float = way.length()
		var speed: float = (SPEED - (index - there) * SLOWER) / 2.0
		if not _circles[index] and far >= maxf(speed, NEAR):
			_at[index] += Vector2i((way * speed / far * NdsFixed.ONE).round())
		else:
			_circle(index)
			there += 1


func _circle(index: int) -> void:
	if _circles[index]:
		_angles[index] = (_angles[index] + PACE) % ROUND
		_at[index] = _goal * NdsFixed.ONE + Vector2i(Gen4Recorder.sine(_angles[index]), Gen4Recorder.cosine(_angles[index])) * radius
		return
	_circles[index] = true # Its place there is all that is found on the first tick.
	if _first < 0:
		_first = index
		_angles[index] = NdsFixed.angle(_goal - Vector2i(_at[index].x >> NdsFixed.SHIFT, _at[index].y >> NdsFixed.SHIFT)) % ROUND
	else:
		_angles[index] = (_angles[_first] - ROUND / COUNT * _circling) % ROUND
	_circling += 1


func _place() -> void:
	for index: int in COUNT:
		_sprites[index].position = Vector2i(_at[index].x >> NdsFixed.SHIFT, _at[index].y >> NdsFixed.SHIFT)
