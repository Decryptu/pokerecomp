class_name Gen5EffectCamera
extends RefCounted

## What the scripts of a battle's animations do with the camera: to a place of their own, or to one of
## those kept for whoever acts (`BattleViewEffectVM_CommandCameraMovePreset`).

enum Place { PLAYER, ENEMY, PLAYER_1, ENEMY_1, PLAYER_2, ENEMY_2, PLAYER_3, ENEMY_3, HOME, ATTACKER, ATTACKER_TOO, DEFENDER, DEFENDER_TOO, KEPT, FAR, ATTACKER_PLACE, DEFENDER_PLACE, HOME_TOO,
	THIRD, BENCH, FAR_OR_FLAT, ATTACKER_SIDE }
enum Move { AT_ONCE, TO, BY }
const LEVEL: int = 0x5F33 ## 5.95,
const HIGH: int = 0x6F33 ## 6.95,
const LOW_AIM: int = 0x1D9A ## 1.85
const HIGH_AIM: int = 0x2D9A ## and 2.85.
## By style, then by position: eye, then what it looks at.
const NEAR_BY: Array[Array] = [
	[Vector3i(0x5CA6, LEVEL, 0x13CC3), Vector3i(-0xE8D, LOW_AIM, 0x27F6), Vector3i(0x6994, HIGH, 0x6E79), Vector3i(-0x19F, HIGH_AIM, -0xA654)],
	[Vector3i(0x2B33, 0x5333, 0x114CD), Vector3i(-0x4000, 0x119A, 0), Vector3i(0x8994, HIGH, 0x6E79), Vector3i(0x219F, HIGH_AIM, -0xA654),
		Vector3i(0x6B33, 0x5333, 0x114CD), Vector3i(0, 0x119A, 0), Vector3i(0x4994, HIGH, 0x6E79), Vector3i(-0x219F, HIGH_AIM, -0xA654)],
	[Vector3i(0x1B33, 0x6333, 0x144CD), Vector3i(-0x5000, 0x219A, 0x3000), Vector3i(0xB994, HIGH, 0x6E79), Vector3i(0x519F, HIGH_AIM, -0xA654),
		Vector3i(0x5CA6, LEVEL, 0x13CC3), Vector3i(-0xE8D, LOW_AIM, 0x27F6), Vector3i(0x6994, HIGH, 0x6E79), Vector3i(-0x19F, HIGH_AIM, -0xA654),
		Vector3i(0x6B33, 0x6333, 0x144CD), Vector3i(0x5000, 0x219A, 0x3000), Vector3i(0x2994, HIGH, 0x6E79), Vector3i(-0x419F, HIGH_AIM, -0xA654)],
]
const FROM_AFAR: Array[Vector3i] = [Vector3i(0x8B33, 0x7B33, 0x17CCD), Vector3i(0x2000, 0x399A, 0x6800)]
const AT_BENCH: Array[Vector3i] = [Vector3i(0x6B33, 0x7B33, 0x1ECCD), Vector3i(0, 0x399A, 0xD800)]
const AT_THIRD: Array[Vector3i] = [Vector3i(0x9B33, 0x6B33, 0x114CD), Vector3i(0x3000, 0x299A, 0)]
const HOMES: Array[Place] = [Place.HOME, Place.ATTACKER_PLACE, Place.DEFENDER_PLACE, Place.FAR, Place.HOME_TOO] ## From which everyone is seen flat again.
const Target := Gen5EffectTargets.Target

var kept: bool = false ## Whether a script has kept a place to come back to.
var locked: bool = false
var homing: bool = false ## Everyone lies flat again once it stands still.
var _machine: Gen5EffectMachine
var _camera: Gen5ArenaCamera
var _kept: Array[Vector3i] = [Vector3i.ZERO, Vector3i.ZERO]


func _init(machine: Gen5EffectMachine) -> void:
	_machine = machine
	_camera = machine.view.arena.camera


func go_to(with: PackedInt32Array) -> void:
	if locked:
		return
	var place: int = with[1]
	if place == Place.KEPT and not kept:
		place = Place.HOME
	if place in HOMES:
		homing = true
	else:
		_machine.set_depth()
	place = _meant(place)
	if place == Gen5EffectTargets.NONE:
		return
	var there: Array[Vector3i] = _place(place)
	if there[0] == Gen5ArenaCamera.HOME_EYE and _machine.scaled:
		_machine.scaled = false
		_machine.view.unscale(with[2], with[3])
	_go(with[0], there[0], there[1], with[2], with[3], with[4])


func _go(how: int, eye: Vector3i, aim: Vector3i, frames: int, wait: int, brake: int) -> void:
	if how == Move.AT_ONCE:
		_camera.set_at(eye, aim)
	else:
		_camera.go(eye, aim, frames, wait, brake)


func _alone() -> bool: ## One against one, for the camera.
	return _machine.view.arena.style in [Gen5Arena.Style.SINGLE, Gen5Arena.Style.ROTATION]


func _meant(place: int) -> int: ## Which of [constant NEAR_BY] or of the last places; none to stay where it is.
	match place:
		Place.ATTACKER_PLACE, Place.DEFENDER_PLACE:
			return _of_place(_machine.attacker if place == Place.ATTACKER_PLACE else _machine.defender)
		Place.FAR:
			return Gen5EffectTargets.NONE if _alone() else Place.FAR
		Place.FAR_OR_FLAT:
			if _alone():
				_machine.view.flatten(true)
				return Gen5EffectTargets.NONE
			return Place.FAR
		Place.ATTACKER_SIDE:
			return _machine.attacker if _alone() else (Place.ENEMY if _machine.attacker & 1 else Place.FAR)
		Place.HOME_TOO:
			return Place.HOME
		Place.ATTACKER, Place.ATTACKER_TOO:
			if _machine.view.arena.style == Gen5Arena.Style.ROTATION and _machine.attacker in [Place.PLAYER_2, Place.PLAYER_3]:
				return Place.BENCH
			return _machine.attacker
		Place.DEFENDER, Place.DEFENDER_TOO:
			return _of_defender()
	return place


func _of_place(position: int) -> int:
	var style: int = _machine.view.arena.style
	if style == Gen5Arena.Style.ROTATION:
		return Place.BENCH if position in [Place.PLAYER_2, Place.PLAYER_3] else Gen5EffectTargets.NONE
	var triple: bool = style == Gen5Arena.Style.TRIPLE
	match position if style != Gen5Arena.Style.SINGLE else Gen5EffectTargets.NONE:
		Place.PLAYER_1:
			return Place.PLAYER_1
		Place.ENEMY_1:
			return Place.THIRD if triple else Place.HOME
		Place.PLAYER_2:
			return Place.HOME if triple else Place.PLAYER_2
		Place.ENEMY_2:
			return Place.HOME
		Place.PLAYER_3:
			return Place.PLAYER_3 if triple else Place.HOME
	return Gen5EffectTargets.NONE


func _of_defender() -> int:
	var facing: int = _machine.attacker & 1 ^ 1
	var known: bool = _machine.defender != Gen5EffectTargets.NONE
	match _machine.given[Gen5EffectMachine.Has.TARGET]:
		Target.ONE, Target.SELF_OR_ALLY, Target.ALLY, Target.FOE, Target.FOES, Target.SELF, Target.ANY_FOE, Target.DEPENDS:
			return _machine.defender if known else facing
		Target.FOE_SIDE:
			return facing
		Target.PARTY, Target.OWN_SIDE:
			return _machine.attacker & 1
		Target.OTHERS, Target.EVERYONE, Target.FIELD:
			return facing if _alone() else Place.FAR
	return Place.HOME


func _place(place: int) -> Array[Vector3i]:
	match place:
		Place.KEPT:
			return _kept
		Place.FAR:
			return FROM_AFAR
		Place.BENCH:
			return AT_BENCH
		Place.THIRD:
			return AT_THIRD
	if place < 0 or place >= Place.HOME:
		return [Gen5ArenaCamera.HOME_EYE, Gen5ArenaCamera.HOME_AIM]
	var row: Array = NEAR_BY[0]
	if place >= Place.PLAYER_1:
		place -= Place.PLAYER_1
		if _machine.view.arena.style != Gen5Arena.Style.ROTATION:
			row = NEAR_BY[1 if _machine.view.arena.style == Gen5Arena.Style.DOUBLE and place < 4 else 2]
	place = place & 1 if row == NEAR_BY[0] else place
	return [row[place * 2], row[place * 2 + 1]]


func go(with: PackedInt32Array) -> void:
	var eye := Vector3i(with[1], with[2], with[3])
	var aim := Vector3i(with[4], with[5], with[6])
	_machine.set_depth()
	if with[0] == Move.BY:
		eye += _camera.eye
		aim += _camera.aim
	_go(with[0], eye, aim, with[7], with[8], with[9])


func turn(with: PackedInt32Array) -> void:
	_machine.set_depth()
	_go(with[0], _camera.turned(with[1], with[2]), _camera.aim, with[3], with[4], with[5])


func shake(with: PackedInt32Array) -> void:
	_camera.shake(with[0] == 1, with[1], with[3], with[4], with[5])


func keep(_with: PackedInt32Array) -> void:
	kept = true
	_kept = [_camera.eye, _camera.aim]


func still() -> bool: ## `EFFECT_VM_WAIT_CAMERA`.
	if _camera.busy():
		return false
	if homing:
		homing = false
		_machine.deep = true
		_machine.view.flatten(true)
	return true
