class_name Gen5EvolutionPieces
extends RefCounted

## The squares that a picture falls into as its Pokémon evolves (`evolution_view.c`): two at a time they leave for a double helix, turn with it, become
## white and the new form's, and go home. A [method step] is a sixtieth of a second.

enum Look { IDLE, GATHERED, WHITENING, WHITE, RETURNED, CLEARING }
enum { START, GATHER, SPIN, RETURN, DONE }
enum { WAITS, LEAVES, COMES, SPINS, TURNS_BACK, GOES, HOME }

const SIDE: int = 18
const COUNT: int = SIDE * SIDE
const WIDTH: float = 36.397023 ## Of the picture.
const SIZE: float = WIDTH / SIDE
const WHITE: int = 31
const TURN_ROWS: int = 3 ## Of the picture for a turn of the helix.
const TURNS: int = SIDE / TURN_ROWS
const TURN: int = SIDE * TURN_ROWS
const TALL: float = 44.0
const NARROW: float = 10.0
const WIDE: float = 20.0
const FULL_TURN: int = 0x10000
const SPEED: int = 0x600
const FASTER: int = 0x20
const SPEEDS_UP: int = 100
const SLOWS_DOWN := Vector2i(200, 240)
const CHANGES_FROM: int = 30
const NEAR: float = 0x11AC / 4096.0
const PACE: float = 0.875

var places := PackedVector3Array()
var changed := PackedByteArray() ## Which show the new form.
var look: Look = Look.WHITE
var light: int = WHITE ## How white they are.
var rows: int = 0 ## How many rows have come apart.
var moving: bool = false
var _course: int = START
var _states := PackedByteArray()
var _homes := PackedVector3Array()
var _angles := PackedInt32Array()
var _radii := PackedFloat32Array()
var _heights := PackedFloat32Array()
var _angle: int = 0
var _speed: int = 0
var _frame: int = 0
var _back := Vector2i(SIDE - 1, SIDE / 2 - 1) ## The next to change, from the middle up,
var _ahead: int = COUNT / 2 ## and down.


func _init() -> void:
	changed.resize(COUNT)
	_states.resize(COUNT)
	for index: int in COUNT:
		var column: int = index % SIDE
		var row: int = index / SIDE
		_homes.append(Vector3((column + 0.5) * SIZE - WIDTH / 2.0, WIDTH / 2.0 - (row + 0.5) * SIZE, 0.0))
		var along: int = column % (SIDE / 2) * TURNS + row % TURN_ROWS * 2 + int(column >= SIDE / 2)
		var height: float = TALL / 2.0 - row / TURN_ROWS * TALL / TURNS - along * TALL / TURNS / TURN
		_angles.append(along * FULL_TURN / TURN)
		_heights.append(height)
		_radii.append(NARROW + (WIDE - NARROW) * pow(height / TALL * 2.0, 2.0))
	places = _homes.duplicate()


func clear() -> void: ## They get their colours.
	look = Look.CLEARING


func stop() -> void: ## Wherever they are, they turn white and are done.
	if look not in [Look.GATHERED, Look.WHITENING, Look.WHITE]:
		look = Look.GATHERED


func step(stopped: bool = false) -> void:
	if moving:
		_move()
		if look == Look.GATHERED:
			look = Look.WHITENING
			light = 0
	if stopped and look == Look.WHITE:
		look = Look.RETURNED
	match look:
		Look.WHITENING:
			if light == WHITE:
				look = Look.WHITE
			light = mini(light + 1, WHITE)
		Look.CLEARING:
			if light == 0:
				look = Look.IDLE
			light = maxi(light - 1, 0)


func _move() -> void:
	_angle = (_angle + _speed) % FULL_TURN
	match _course:
		START:
			_course = GATHER
			_speed = SPEED
		GATHER:
			_gather()
		SPIN:
			_spin()
		RETURN:
			_return()


func _on_helix(index: int) -> Vector3:
	var angle: float = (_angles[index] + _angle) % FULL_TURN * TAU / FULL_TURN
	return Vector3(_radii[index] * cos(angle), _heights[index], -_radii[index] * sin(angle))


func _aim(index: int) -> Vector3: ## Where it joins the helix, which then has it elsewhere.
	var angle: float = _angles[index] * TAU / FULL_TURN
	return Vector3(_radii[index] * cos(angle), _heights[index], _radii[index] * sin(angle))


static func _limited(way: Vector3) -> Vector3: ## One unit at most, level and upright.
	var level: Vector2 = Vector2(way.x, way.z).limit_length()
	return Vector3(level.x, clampf(way.y, -1.0, 1.0), level.y)


func _gather() -> void:
	var leaving: int = 2
	var gathered: bool = true
	for index: int in COUNT:
		var state: int = _states[index]
		if state == SPINS:
			places[index] = _on_helix(index)
			continue
		gathered = false
		if state == WAITS:
			if leaving > 0:
				leaving -= 1
				_states[index] = LEAVES
		elif state == LEAVES:
			places[index] += _limited(_aim(index) - places[index])
			rows = index / SIDE + 1
			_states[index] = COMES
		else:
			_come(index)
	if gathered:
		_course = SPIN
		if look != Look.WHITENING:
			look = Look.GATHERED


func _come(index: int) -> void:
	var aim: Vector3 = _aim(index)
	var way: Vector3 = aim - places[index]
	var level := Vector2(way.x, way.z)
	var there: bool = level.length_squared() < NEAR
	var level_there: bool = way.y * way.y < NEAR
	if there and level_there:
		places[index] = _on_helix(index)
		_states[index] = SPINS
		return
	level = level if there else level.normalized() * PACE
	places[index] += Vector3(level.x, way.y if level_there else PACE if way.y >= 0.0 else -PACE, level.y)


func _spin() -> void:
	if _frame < SPEEDS_UP:
		_speed += FASTER
	elif _frame >= SLOWS_DOWN.x and _frame < SLOWS_DOWN.y:
		_speed -= FASTER
	for index: int in COUNT:
		places[index] = _on_helix(index)
	if look == Look.WHITE and _frame >= CHANGES_FROM:
		_change()
	if _back.y < 0 and _ahead >= COUNT and _frame >= SLOWS_DOWN.y:
		_course = RETURN
	_frame += 1


func _change() -> void: ## Upwards each row takes a frame more, as the original counts a column too many.
	if _back.y >= 0:
		if _back.x < SIDE:
			changed[_back.y * SIDE + _back.x] = 1
		_back.x -= 1
		if _back.x < 0:
			_back = Vector2i(SIDE, _back.y - 1)
	if _ahead < COUNT:
		changed[_ahead] = 1
		_ahead += 1


func _return() -> void:
	var leaving: int = 2
	var home: bool = true
	for index: int in range(COUNT - 1, -1, -1):
		var state: int = _states[index]
		if state == HOME:
			continue
		home = false
		if state == SPINS:
			if leaving > 0:
				leaving -= 1
				_states[index] = TURNS_BACK
			else:
				places[index] = _on_helix(index)
		elif state == TURNS_BACK:
			var before: Vector3 = places[index]
			places[index] = _on_helix(index)
			places[index] += _limited(places[index] - before)
			_states[index] = GOES
		else:
			_go_home(index)
	if home:
		_course = DONE
		look = Look.RETURNED


func _go_home(index: int) -> void:
	var way: Vector3 = _homes[index] - places[index]
	if way.x * way.x + way.z * way.z < NEAR and way.y * way.y < NEAR:
		places[index] = _homes[index]
		_states[index] = HOME
	else:
		places[index] += _limited(way)
