class_name Gen4SlotsActor
extends RefCounted

## The ball that falls onto the slot machine's lower screen, or the friend that comes out of it: a sprite
## that does one thing at a time, step by step.

enum Ball { DROP, OPEN, BOUNCE, LEAVE, ROCK, REST }
enum Friend { APPEAR = 8, VANISH, STAND, DANCE, POINT_B, POINT_Y, POINT_A, CHEER }
const LOADING: int = -1
const MIDDLE: int = 128
const BALL_Y: int = 160
const FRIEND_Y: int = 128
const HIDDEN_Y: int = 256
const ONE: int = 0x1000
const HOPS: Array[int] = [-8, 0, -6, 0, -4, 0, -2, 0]
const ROCKS: Array[Vector3i] = [ ## Steps, 65536ths of a turn and pixels a step. The turn is meant in degrees and hardly shows.
	Vector3i(4, -16, -2), Vector3i(1, 0, 0), Vector3i(4, 16, 2), Vector3i(8, 0, 0), Vector3i(4, 16, 2), Vector3i(1, 0, 0), Vector3i(4, -16, -2), Vector3i(8, 0, 0),
]
const POSES: Dictionary[int, Vector2] = { ## The sequence and its pace.
	Friend.STAND: Vector2(0, 0.0), Friend.DANCE: Vector2(2, 0.5), Friend.POINT_B: Vector2(5, 1.0), Friend.POINT_Y: Vector2(4, 1.0), Friend.POINT_A: Vector2(3, 1.0),
}
const CHEER_REST: int = 8

signal cried

var sprite: Gen4Sprite
var done: bool = false
var sound: StringName = &"" ## Asked for on this step.
var _doing: int = LOADING
var _step: int = 0
var _loading: int
var _rest: int = 0 ## Steps since the last cheer.


func _init(shown: Gen4Sprite, load_steps: int) -> void:
	sprite = shown
	sprite.speed = Gen4Sprite.SPEED
	sprite.visible = false
	_loading = load_steps


func begin(what: int) -> void:
	_doing = what
	_step = 0
	done = false
	sprite.visible = true


func close() -> void:
	sprite.queue_free()


func step() -> void:
	sound = &""
	match _doing:
		LOADING: done = _step >= _loading
		Ball.DROP: _drop()
		Ball.OPEN: _open()
		Ball.BOUNCE: _bounce()
		Ball.LEAVE: _leave()
		Ball.ROCK, Ball.REST: _rock()
		Friend.APPEAR: _appear()
		Friend.VANISH: _vanish()
		Friend.CHEER: _cheer()
		_: _pose()
	_step += 1


func _stand(y: int, sequence: int, again: bool = true) -> void:
	sprite.position = Vector2(MIDDLE, y)
	sprite.scale = Vector2.ONE
	sprite.tilt = 0
	sprite.play(sequence, again)


func _grow(size: int) -> void: ## In 4096ths.
	sprite.scale = Vector2.ONE * (float(size) / ONE)


func _drop() -> void: ## From twice its size.
	if _step == 0:
		_stand(BALL_Y + 32, 0)
		sprite.speed = Gen4Sprite.SPEED
		sound = &"SEQ_SE_DP_UG_020"
	elif _step < 9:
		sprite.position.y = BALL_Y + 32 - 4 * _step
	else:
		sprite.position.y = BALL_Y
	_grow(ONE * 2 - 0x1C7 * _step if _step < 9 else ONE)
	done = _step >= 12


func _open() -> void:
	if _step == 0:
		sprite.play(1, true)
		sound = &"SEQ_SE_DP_SLOT01"
	done = _step >= 4


func _bounce() -> void:
	if _step == 0:
		_stand(BALL_Y, 3)
	if _step < HOPS.size() * 2:
		sprite.position.y = BALL_Y + HOPS[_step / 2]
	done = _step >= HOPS.size() * 2 - 1


func _leave() -> void:
	if _step == 0:
		_stand(BALL_Y, 4)
	var gone: bool = _step >= 9
	sprite.position.y = HIDDEN_Y if gone else BALL_Y + 4 * (_step + 1)
	_grow(ONE if gone else ONE + 0x1C7 * (_step + 1))
	done = gone


func _rock() -> void:
	if _step == 0:
		_stand(BALL_Y, 2)
	done = true
	if _doing == Ball.REST:
		return
	var left: int = _step % 34
	for part: Vector3i in ROCKS:
		if left < part.x:
			sprite.tilt += part.y
			sprite.position.x += part.z
			return
		left -= part.x


func _appear() -> void: ## From a quarter of its size.
	if _step == 0:
		_stand(FRIEND_Y, 1)
		sprite.speed = 0.0
	_grow(mini(0x400 + 0xC0 * _step, ONE))
	if _step == 16:
		cried.emit()
	elif _step > 16 and not done:
		sprite.advance(1.0)
	done = _step >= 25


func _vanish() -> void:
	if _step == 0:
		_stand(FRIEND_Y, 1)
		sprite.speed = 0.0
		sound = &"SEQ_SE_DP_SLOT02"
	_grow(maxi(ONE - 0x180 * _step, 0x400))
	done = _step >= 8
	if done:
		sprite.position.y = HIDDEN_Y + 16


func _pose() -> void:
	if _step == 0:
		var pose: Vector2 = POSES[_doing]
		_stand(FRIEND_Y, int(pose.x), _doing != Friend.DANCE)
		sprite.speed = pose.y
	done = true


func _cheer() -> void: ## Again and again, with a rest between.
	if _step == 0:
		_stand(FRIEND_Y, 5)
		sprite.speed = 0.0
		done = true
		_rest = 0
		return
	sprite.advance(1.0)
	if sprite.finished():
		_rest += 1
		if _rest >= CHEER_REST:
			_rest = 0
			sprite.play(5, true)

