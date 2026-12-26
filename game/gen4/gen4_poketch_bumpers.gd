class_name Gen4PoketchBumpers
extends RefCounted
## The friendship checker's icons as round things that bounce off the walls and off each other
## (`UpdateIconPositions`). Lengths and speeds are the cartridge's twelve bit fractions: its times until a hit are
## divided without their fraction, so what bumps sinks in a little, and that is how it moves.

enum Hit { NONE, SIDE, END, PAIR }

const ONE: int = 1 << 12
const PARTS: int = 16 ## Of a step; a speed is for one of them.
const LEFT: int = -10 * ONE
const RIGHT: int = 217 * ONE
const TOP: int = -22 * ONE
const BOTTOM: int = 183 * ONE
const WIDTH: int = 32 * ONE
const DAZED: int = 20
const NUDGE: int = 409 ## A tenth.

var places: Array[Vector2i] = []
var speeds: Array[Vector2i] = []
var dazed: Array[int] = [] ## Steps in which one minds nothing after a bump.
var nudged: Array[bool] = [] ## It lay still when it was bumped into.
var firm: Array[bool] = [] ## Held by the pen: it stays, and the other one gives way.
var _planned: Array[Vector2i] = []
var _time: int = 0
var _hit: Hit = Hit.NONE
var _pair := Vector2i.ZERO


func add(at: Vector2i) -> void:
	places.append(at * ONE)
	speeds.append(anywhere())
	dazed.append(0)
	nudged.append(false)
	firm.append(false)
	_planned.append(Vector2i.ZERO)


static func anywhere() -> Vector2i: ## `SetRandomVelocity`
	return unit(Vector2i(randi_range(-32, 31), randi_range(-32, 31)) * ONE) / PARTS


static func length(of: Vector2i) -> int: ## `VEC_Mag`
	return _root(of.x * of.x + of.y * of.y) + 1 >> 1


static func unit(of: Vector2i) -> Vector2i: ## `VEC_Normalize`: the root times what the whole goes into 2 ** 56, so not quite the nearest.
	var whole: int = of.x * of.x + of.y * of.y
	if whole == 0:
		return Vector2i.ZERO
	var by: int = _root(whole) * ((1 << 56) / whole)
	return Vector2i(of.x * by + (1 << 44) >> 45, of.y * by + (1 << 44) >> 45)


static func _root(of: int) -> int: ## Twice the root, as the console's own is asked for it.
	return int(sqrt(float(of * 4)))


static func along(one: Vector2i, other: Vector2i) -> int: ## `VEC_DotProduct`
	return (one.x * other.x + one.y * other.y + ONE / 2) >> 12


static func scaled(of: Vector2i, by: int) -> Vector2i: ## The product in `VEC_MultAdd`.
	return Vector2i(of.x * by >> 12, of.y * by >> 12)


static func _over(what: int, by: int) -> int: ## The console's division, which leaves alone what it should divide by nothing.
	return what / by if by != 0 else what


func step() -> void:
	var left: int = PARTS * ONE
	while true:
		_time = left
		_hit = Hit.NONE
		for index: int in places.size():
			_planned[index] = places[index] + scaled(speeds[index], _time)
		for index: int in places.size():
			_meet_wall(index, 0, LEFT, RIGHT, Hit.SIDE)
			_meet_wall(index, 1, TOP, BOTTOM, Hit.END)
		for other: int in places.size():
			for one: int in other:
				_meet(one, other)
		if _time <= 0:
			return
		for index: int in places.size():
			places[index] += scaled(speeds[index], _time)
		_bounce()
		left -= _time
		if _hit == Hit.NONE:
			return


func _meet_wall(index: int, axis: int, least: int, most: int, what: Hit) -> void:
	var speed: int = speeds[index][axis]
	var past: int = _planned[index][axis] - clampi(_planned[index][axis], least, most)
	if past == 0 or speed == 0:
		return
	if past / speed > 0:
		_time -= past / speed
		_hit = what
		_pair = Vector2i(index, index)


func _meet(one: int, other: int) -> void:
	var away: Vector2i = _planned[one] - _planned[other]
	var distance: int = length(away)
	if distance >= WIDTH:
		return
	var early: int = _over(WIDTH - distance, -along(speeds[one] - speeds[other], unit(away)))
	if early > 0:
		_time -= early
		_hit = Hit.PAIR
		_pair = Vector2i(one, other)


func _bounce() -> void:
	match _hit:
		Hit.SIDE:
			speeds[_pair.x].x *= -1
			nudged[_pair.x] = false
		Hit.END:
			speeds[_pair.x].y *= -1
			nudged[_pair.x] = false
		Hit.PAIR:
			if firm[_pair.x]:
				_yield(_pair.y, _pair.x)
			elif firm[_pair.y]:
				_yield(_pair.x, _pair.y)
			else:
				_exchange()


func _yield(one: int, to: int) -> void: ## Back the way it came, or slowly out of the way if it lay still.
	if speeds[one] == Vector2i.ZERO or nudged[one]:
		var way: Vector2i = unit(places[one] - places[to])
		speeds[one] = Vector2i(way.x * NUDGE + ONE / 2 >> 12, way.y * NUDGE + ONE / 2 >> 12)
		nudged[one] = true
	else:
		speeds[one] *= -1
	dazed[one] = DAZED


func _exchange() -> void: ## As two billiard balls do.
	var way: Vector2i = unit(places[_pair.x] - places[_pair.y])
	var closing: int = along(speeds[_pair.x] - speeds[_pair.y], way)
	speeds[_pair.x] += scaled(way, -closing)
	speeds[_pair.y] += scaled(way, closing)
	for index: int in [_pair.x, _pair.y]:
		dazed[index] = DAZED
		nudged[index] = false
