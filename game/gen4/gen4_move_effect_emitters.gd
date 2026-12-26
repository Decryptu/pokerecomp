class_name Gen4MoveEffectEmitters
extends RefCounted

## The effects that take a particle emitter along: from one battler to the other, straight or in an arc,
## round one of them, or over the top of the screen.

const PIXEL: int = Gen4MoveParticles.PIXEL
const ALWAYS: int = 0xFF ## As many steps as it moves for, when it moves at all.
const SWAY: float = 1.0 ## How high the waves of a curved way go, in the units of space.


static func cross(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `MoveEmitterA2BLinear`.
	await _lead(m, a[0], Gen4MoveMotion.line(_from(m, a[6]), _to(m, a), a[4]), a[3], a[7], 360 / maxi(a[4], 1) if a[8] != 0 else 0)


static func throw(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `MoveEmitterA2BParabolic`; it always moves.
	await _lead(m, a[0], Gen4MoveMotion.arc(_from(m, a[6]), _to(m, a), a[4], -a[5]), 0, a[7] & ~0xFFFF, 0)


static func over_top(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `MoveEmitterViewportTop`.
	var there: Vector2i = _flat(m.particles.point(m.attacker if a[1] == 0 else m.defender))
	var top := Vector2i(there.x, _flat(Gen4MoveParticles.TOP).y)
	await _lead(m, a[0], Gen4MoveMotion.line(top if a[2] == 0 else there, there if a[2] == 0 else top, a[3]), a[4], a[5], 0)


static func revolve(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `RevolveEmitter`.
	var middle: Vector3 = m.particles.point(m.attacker if a[8] == 0 else m.defender)
	var path: Gen4MoveMotion = Gen4MoveMotion.round_about(Vector2i(a[1], a[3]), Vector2i(a[2], a[4]), Vector2i(a[5], a[6]), a[7])
	var emitter: NdsParticles.Emitter = m.particles.emitters.get(a[0])
	path.update()
	_put(emitter, path.at(), middle)
	while true:
		await m.ticked
		var lives: bool = _lives(emitter)
		if not path.update() and not lives:
			break
		_put(emitter, path.at(), middle)
	m.particles.end(emitter)


static func _from(m: Gen4MoveAnimation, backwards: int) -> Vector2i:
	return _flat(m.particles.point(m.attacker if backwards == 0 else m.defender))


static func _to(m: Gen4MoveAnimation, a: PackedInt32Array) -> Vector2i:
	return _flat(m.particles.point(m.defender if a[6] == 0 else m.attacker)) + Vector2i(a[1], a[2]) * m.way(m.attacker)


static func _flat(at: Vector3) -> Vector2i: ## Pixels, upwards.
	return Vector2i(roundi(at.x * Gen4MoveMotion.ONE) / PIXEL, roundi(at.y * Gen4MoveMotion.ONE) / PIXEL)


static func _put(emitter: NdsParticles.Emitter, at: Vector2i, from := Vector3.ZERO, up: float = 0.0) -> void:
	if emitter != null:
		emitter.at.x = emitter.kind.base.x + from.x + at.x * PIXEL / float(Gen4MoveMotion.ONE)
		emitter.at.y = emitter.kind.base.y + from.y + at.y * PIXEL / float(Gen4MoveMotion.ONE) + up


static func _lives(emitter: NdsParticles.Emitter) -> bool: ## `IsEmitterActive`, by its oldest particle alone.
	return emitter != null and not emitter.particles.is_empty() and emitter.particles[0].age != emitter.particles[0].life


## `EmitterAnimationContext`: [param given] has how many steps are left out in its upper half; anything in
## the lower one but [constant ALWAYS] keeps the emitter where that puts it.
static func _lead(m: Gen4MoveAnimation, slot: int, path: Gen4MoveMotion, wait: int, given: int, curve: int) -> void:
	var emitter: NdsParticles.Emitter = m.particles.emitters.get(slot) # The slot may be another's before the end.
	for step: int in given >> 16 & 0xFFFF:
		path.update()
	_put(emitter, path.at())
	var stays: bool = given & 0xFFFF not in [0, ALWAYS]
	var angle: int = 0
	await m.wait(wait)
	while true:
		await m.ticked
		var lives: bool = _lives(emitter)
		if not path.update() and not lives:
			break
		if stays:
			continue
		angle += curve
		_put(emitter, path.at(), Vector3.ZERO, sin(deg_to_rad(angle)) * SWAY if curve != 0 else 0.0)
	m.particles.end(emitter)
