class_name Gen5ActorGlide
extends RefCounted
## Somebody moved by a script without a step of their own: along a line, over a jump, or up and down.

const RISES: Array[int] = [2, 4, 6, 8, 9, 10, 10, 10, 9, 8, 6, 5, 3, 2, 0, 0] ## Units above the start, two entries a frame.
const FALL: int = 8 * Gen4Object.UNIT
const SPAN: int = 15
const SOUND_LEAP: StringName = &"SEQ_SE_DANSA"
const SOUND_LAND: StringName = &"SEQ_SE_FLD_10"

var over: bool = false
var dust_every: int = 0 ## It slides: so often it raises some.
var landed: bool = false ## The jump ended in this step: there is dust.
var _who: Gen5Actor
var _from: Vector3i
var _by: Vector3i
var _frames: int = 1
var _at: int = 0
var _leaps: bool = false
var _settles: bool = true


static func along(who: Gen5Actor, to: Vector3i, frames: int) -> Gen5ActorGlide: ## `EventActorLinearMove_Create`, in 20.12.
	var out := Gen5ActorGlide.new()
	out._who = who
	out._from = who.position
	out._by = to - who.position
	out._frames = maxi(frames, 1)
	who.no_shadow = true
	return out


static func leap(who: Gen5Actor, to: Vector3i) -> Gen5ActorGlide: ## `EventActorJump_Create`
	var out: Gen5ActorGlide = along(who, to, 1)
	out._leaps = true
	who.no_shadow = false
	return out


## `FieldActorMoveTask_CreateAbs`: by [param height] in 20.12, or back from there with frames below 0.
static func lift(who: Gen5Actor, height: int, frames: int) -> Gen5ActorGlide:
	var out: Gen5ActorGlide = along(who, who.position + Vector3i(0, height, 0), absi(frames))
	out._settles = false
	if frames < 0:
		out._from.y += height
		out._by.y = -height
	return out


func length() -> int:
	return _frames


func raises_dust() -> bool:
	return landed or dust_every > 0 and not over and _at % dust_every == 0


func step() -> void:
	if over:
		return
	if _leaps:
		_jump()
		return
	_at += 1
	_who.position = _from + Vector3i(_part(_by.x), _part(_by.y), _part(_by.z))
	if _at >= _frames:
		_finish()


func _part(whole: int) -> int:
	return whole * _at / _frames


func _jump() -> void:
	if _at < RISES.size():
		var up: int = RISES[_at] * Gen4Object.UNIT
		_at += 2
		_who.position = _from + Vector3i(_by.x * _at / SPAN, up, _by.z * _at / SPAN)
	elif _who.position.y - FALL > _from.y + _by.y:
		_who.position.y -= FALL
	else:
		_who.position = _from + _by
		landed = true
		_finish()


func _finish() -> void:
	over = true
	_who.stand_at(_who.position, _settles)
