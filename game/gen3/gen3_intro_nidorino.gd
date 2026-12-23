class_name Gen3IntroNidorino
extends RefCounted # The Nidorino of FireRed and LeafGreen's opening fight, one of its movements at a time.

enum Cel { NORMAL, CRY, CROUCH, HOP, ATTACK }
enum Move { NONE, ENTER, CRY, RECOIL, HOP, ATTACK }

const RAND_MULT: int = 1103515245
const DUST_CELS: Array[int] = [10, 10, 10, 8]

var move: Move = Move.NONE
var cel: Cel = Cel.NORMAL
var at := Vector2i(0, 100)
var offset := Vector2i.ZERO
var cried: bool = false # Set for the frame its cry starts on.
var dust: Array[Dictionary] = []
var _state: int = 0
var _timer: int = 0
var _speed: int = 0
var _goal: int = 0
var _far: int = 0 # Sixteenths of a pixel.
var _wave: int = 0
var _height: int = 0
var _air: int = 0
var _seed: int = 0


func start(next: Move) -> void:
	move = next
	_state = 0
	_timer = 0
	_wave = 0
	match next:
		Move.ENTER:
			_goal = 180
			_speed = _goal * 16 / 52
			_far = 0
		Move.CRY:
			cel = Cel.CROUCH
			offset.y = 3
		Move.RECOIL:
			cel = Cel.CROUCH
			_far = 0
			_speed = 40
		Move.ATTACK:
			cel = Cel.CROUCH
			at.x += offset.x
			offset.x = 0
			_speed = 36


func hop(time: int, way: int, height: int) -> void: # `Scene3_StartNidorinoHop`: [param height] is how many times the arc is halved.
	start(Move.HOP)
	cel = Cel.CROUCH
	_air = time
	_goal = 0x800 / time
	_far = offset.x * 16
	_speed = way * 16 / time
	_height = height


func step() -> void:
	cried = false
	for grain: Dictionary in dust:
		grain["at"] += grain["speed"]
		grain["age"] += 1
	dust = dust.filter(func(grain: Dictionary) -> bool: return grain["age"] < 38)
	match move:
		Move.ENTER: _enter()
		Move.CRY: _cry()
		Move.RECOIL: _recoil()
		Move.HOP: _hop()
		Move.ATTACK: _attack()


func _after(frames: int) -> bool: # Whether the state has lasted more than [param frames].
	_timer += 1
	if _timer <= frames:
		return false
	_timer = 0
	_state += 1
	return true


func _enter() -> void:
	_timer += 1
	if _timer >= 40 and _speed > 1:
		_speed -= 1
	_far += _speed
	at.x = mini(_far >> 4, _goal)
	if at.x == _goal:
		move = Move.NONE


func _cry() -> void:
	match _state:
		0:
			if _after(8):
				cel = Cel.CRY
				offset.y = 0
		1:
			cried = true
			_state = 2
		2:
			offset.y = (_timer + 1) / 2 & 1
			if _after(48):
				cel = Cel.NORMAL
				offset.y = 0
				move = Move.NONE


func _recoil() -> void:
	match _state:
		0:
			if _after(4):
				cel = Cel.HOP
		1:
			_far += _speed
			_wave += 8
			offset = Vector2i(_far >> 4, -(Gen3Trig.sine(_wave) * 3 >> 5))
			_speed -= 1
			if _after(15):
				cel = Cel.CROUCH
				_seed = 0x4757
				_speed = 28
		2:
			_far += _speed
			offset.x = _far >> 4
			if _timer >= 6:
				_kick_up()
			if _after(12):
				cel = Cel.NORMAL
		3:
			if _after(16):
				hop(16, -offset.x, 4)


func _kick_up() -> void: # `CreateNidorinoRecoilDustSprites`, whose seed is a signed halfword.
	var seed_now: int = _signed(_seed)
	for index: int in 2:
		dust.append({"at": (at + offset + Vector2i(-22, 24)) * 16, "speed": Vector2i(-(seed_now % 13 + 8), seed_now % 3), "age": 0, "odd": index})
		seed_now = _signed(seed_now * RAND_MULT)
	_seed = _signed(_seed * RAND_MULT)


static func _signed(value: int) -> int:
	return ((value & 0xFFFF) ^ 0x8000) - 0x8000


static func dust_cel(age: int) -> int:
	var index: int = 0
	while index < DUST_CELS.size() - 1 and age >= DUST_CELS[index]:
		age -= DUST_CELS[index]
		index += 1
	return index


func _hop() -> void:
	match _state:
		0:
			if _after(4):
				cel = Cel.HOP
		1:
			_air -= 1
			if _air > 0:
				_far += _speed
				_wave += _goal
				offset = Vector2i(_far >> 4, -(Gen3Trig.sine(_wave >> 4) >> _height))
				return
			offset.y = 0
			cel = Cel.CROUCH
			_state = 2
			if _height == 5:
				move = Move.NONE
		2:
			if _after(4):
				cel = Cel.NORMAL
				move = Move.NONE


func _attack() -> void:
	match _state:
		0:
			if _timer & 1 == 0:
				offset.x += 1 if _timer & 2 == 0 else -1
			_after(17)
		1:
			if _after(39):
				cel = Cel.ATTACK
		2:
			_timer += _speed
			offset = Vector2i(-(_timer >> 4), -(Gen3Trig.sine(_timer >> 4) * 3 >> 4))
			_speed = maxi(_speed - 1, 12)
			if _timer >> 4 > 63:
				move = Move.NONE
