class_name Gen3RayquazaCharge
extends Gen3RayquazaPart # Rayquaza close up as it dives, shaking, then out of sight: `RAY_ANIM_CHARGES`.

enum { WAIT, SHAKE, GO, LEAVE }

const SE_INTRO_BLAST: int = 103
const BLAST_TIME: int = 89
const NEAR_SPEED := Vector2i(-8, 8)
const FAR_SPEED := Vector2i(-4, 4)
const RECOIL: int = 10

var _random: Gen3Random
var _gone: int = 0 # Frames the backgrounds have slid.
var _at := Vector2i.ZERO # Rayquaza's layer's scroll.
var _shakes: int = 0
var _speed: int = RECOIL
var _turn: int = -1
var _flying: int = -1


func _begin() -> void:
	_random = options.get("random", Gen3Random.new())


func _run() -> void:
	_gone += 1
	if (_gone - 1) & 7 == 0 and state <= SHAKE and timer <= BLAST_TIME:
		play(SE_INTRO_BLAST)
	match state:
		WAIT:
			if waited(8):
				fade(0, 16, 0)
		SHAKE:
			if waited(127):
				_flying = 0
		GO: waited(12)
		LEAVE:
			if left():
				finish()


func _beside() -> void: # `Task_RayCharges_ShakeRayquaza`, then `Task_RayCharges_FlyOffscreen`.
	if _flying < 0:
		if _shakes & 3 == 0:
			_at.x = _random.next() % 8 - 4
			_at.y = _random.next() % 8 - 4
		_shakes += 1
		return
	if _flying == 0:
		_at = Vector2i.ZERO
	else:
		_at += Vector2i(-_speed, _speed)
		_speed += _turn
		if _speed == -RECOIL:
			_turn = 1
	_flying += 1


func _draw(canvas: Gen3Canvas) -> void:
	canvas.draw(layer("charge_map", "charge_tiles", "charge_palette", SCREEN), Vector2i.ZERO)
	canvas.draw_wrapped(layer("charge_streaks_map", "charge_streaks", "charge_palette"), FAR_SPEED * _gone, VIEW)
	canvas.draw_wrapped(layer("charge_rayquaza_map", "charge_rayquaza", "charge_palette"), _at, VIEW)
	canvas.draw_wrapped(layer("charge_orbs_map", "charge_streaks", "charge_palette"), NEAR_SPEED * _gone, VIEW)
