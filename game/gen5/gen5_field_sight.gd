class_name Gen5FieldSight
extends RefCounted
## Trainers who see the player and walk up to them (`event_trainer_eye.c`); the script that they share asks for the rest.

enum Kind { ALONE, STRANGERS, PAIR, WITH_PARTNER }

const SCRIPTS: Dictionary[StringName, int] = {&"black": 3616, &"black2": 3816}
const REMATCHES: Array[int] = [95, 96, 183, 184, 185, 186, 296, 299, 302, 303, 333, 752] ## Of the sequels: they fight whoever comes back.
const CHALLENGER: int = 0x29F9 ## In the sequels' towers the trainer is the body's own number.
const CHALLENGER_SCRIPT: int = 0x29F8
const SECOND_HALF: int = 5000
const FIRST: int = 3000
const FACES: Array[int] = [1, 4, 5, 6, 7, 8, 9, 10, 11]
const ALL_ROUND: int = 2
const BATTLES_OF_THREE: Array[int] = [2, 3]

var _field: Gen5Field
var _seen: Array[Dictionary] = [] ## `{object, distance, way}`
var _walks: Array[Gen4FieldApproach] = []
var _kind: Kind = Kind.ALONE


func _init(field: Gen5Field) -> void:
	_field = field


func trainer_of(who: Gen4Object) -> int:
	if who.script_id == CHALLENGER and _field.family == Gen5Layout.SECOND:
		return who.id
	return who.script_id - (SECOND_HALF if who.script_id >= SECOND_HALF else FIRST)


static func looks(who: Gen4Object) -> bool:
	return who.trainer in FACES or who.trainer == ALL_ROUND


func forget_rematches() -> void: ## `resetRebattleTrainers`
	if _field.family == Gen5Layout.SECOND:
		for trainer: int in REMATCHES:
			_field.state.set_trainer_beaten(trainer, false)


func check() -> bool: ## `EventTrainerEye_CheckAll`: starts their script when somebody sees the player.
	var first: Dictionary = _find(null)
	if first.is_empty():
		return false
	var able: int = _field.able_mons()
	var battle: int = 0 if first.object.script_id == CHALLENGER else int(_field.data.trainer(trainer_of(first.object)).get("battle_type", 0))
	_seen = [first]
	_kind = Kind.ALONE
	if battle == 1:
		var partner: Gen4Object = _partner(first.object)
		if able < 2 or partner == null:
			return false
		_seen.append(first.merged({"object": partner}, true))
		_kind = Kind.PAIR
	elif battle in BATTLES_OF_THREE:
		if able < 3:
			return false
	elif able >= 2 or _field.pair.trainer() != 0:
		var second: Dictionary = _find(first.object)
		if not second.is_empty():
			_seen.append(second)
			_kind = Kind.WITH_PARTNER if _field.pair.trainer() != 0 else Kind.STRANGERS
	_field.run_script(CHALLENGER_SCRIPT if first.object.script_id == CHALLENGER else SCRIPTS[_field.family], first.object as Gen5Actor)
	return true


func _partner(who: Gen4Object) -> Gen4Object:
	for other: Gen4Object in _field.crowd.list:
		if other != who and looks(other) and trainer_of(other) == trainer_of(who):
			return other
	return null


func _find(but: Gen4Object) -> Dictionary:
	for who: Gen4Object in _field.crowd.list:
		if who == but or who == _field.player.body or not looks(who) or _beaten(who):
			continue
		for way: int in [0, 1, 2, 3] if who.trainer == ALL_ROUND else [who.facing]:
			var distance: int = distance_to_player(who, way, who.data[0])
			if distance > 0:
				return {"object": who, "distance": distance, "way": way}
	return {}


func _beaten(who: Gen4Object) -> bool:
	if who.script_id == CHALLENGER and _field.family == Gen5Layout.SECOND:
		return Gen5Tower.has_beaten(_field.state, who.id)
	return (_field.state as Gen5State).trainer_beaten(trainer_of(who))


func is_seen_by(who: Gen4Object) -> bool:
	return distance_to_player(who, who.facing, who.data[0]) > 0


func distance_to_player(who: Gen4Object, way: int, reach: int) -> int: ## Straight ahead, with nothing between, or -1.
	var from: Vector3i = (who as Gen5Actor).grid()
	var away: Vector3i = _field.player.body.grid() - from
	var step: Vector2i = Gen4Object.STEPS[way]
	var distance: int = away.x * step.x + away.z * step.y
	if away.y != 0 or distance <= 0 or distance > reach or (away.x if step.x == 0 else away.z) != 0:
		return -1
	for index: int in range(1, distance + 1):
		var to: Vector3i = who.tile + Vector3i(step.x, 0, step.y) * index
		var before: Vector3i = who.position + Vector3i(step.x, 0, step.y) * (index - 1) * Gen4FieldGround.TILE
		var bits: int = (who as Gen5Actor).stopped_at(_field.ground, _field.crowd.list, before, to, way) & ~Gen4Object.OUT_OF_RANGE
		if bits != (Gen4Object.SOMEONE if index == distance else 0) or _field.has_phenomenon(to):
			return -1
	return distance


func prepare(which: int) -> void:
	if which >= _seen.size():
		return
	var walk: Gen4FieldApproach = Gen4FieldApproach.from_sight(_seen[which], which, _kind == Kind.STRANGERS)
	walk.trainer = trainer_of(walk.who)
	_walks.append(walk)


func approach() -> void:
	for walk: Gen4FieldApproach in _walks:
		walk.started = true


func busy() -> bool:
	return _walks.any(func(walk: Gen4FieldApproach) -> bool: return walk.started and not walk.done())


func step() -> void:
	for walk: Gen4FieldApproach in _walks:
		if walk.started:
			walk.step(_field.crowd)
	_walks = _walks.filter(func(walk: Gen4FieldApproach) -> bool: return not walk.done())


func kind() -> Kind:
	return _kind


func trainer(index: int) -> int:
	return trainer_of(_seen[index].object) if index < _seen.size() else 0


func body(index: int) -> Gen5Actor:
	return _seen[index].object if index < _seen.size() else null
