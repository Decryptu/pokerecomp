class_name Gen4FieldSight
extends RefCounted
## Whom the trainers see (`trainer_encounter.c`), and the numbers their scripts stand for (`script_manager.c`).

const SINGLES: int = 3000 ## `SCRIPT_ID_OFFSET_SINGLE_BATTLES`
const DOUBLES: int = 5000
const DEFEATED: int = 0x550 ## `TRAINER_DEFEATED_FLAGS_START`
const ALL_ROUND: int = 2 ## The trainer type that sees behind its back.
const LAST_SEEING: int = 8


static func trainer_of(script: int) -> int: ## `Script_GetTrainerID`
	return script - (SINGLES if script < DOUBLES else DOUBLES) + 1


static func beaten(state: Gen4State, trainer: int) -> bool:
	return state.flag(DEFEATED + trainer)


static func sees(who: Gen4Object) -> bool:
	return who.trainer == 1 or who.trainer == ALL_ROUND or who.trainer >= 4 and who.trainer <= LAST_SEEING


static func waits(state: Gen4State, who: Gen4Object) -> bool: ## `FieldSystem_IsTrainerDefeated`, which tells of the undefeated.
	return sees(who) and not beaten(state, trainer_of(who.script_id))


## The first undefeated trainer with the player in sight, as `{object, distance, way}`.
static func find(crowd: Gen4Objects, state: Gen4State, but: Gen4Object = null) -> Dictionary:
	for who: Gen4Object in crowd.list:
		if who == but or not sees(who):
			continue
		for way: int in [0, 1, 2, 3] if who.trainer == ALL_ROUND else [who.facing]:
			var distance: int = distance_to_player(who, crowd, way, who.data[0])
			if distance > 0 and not beaten(state, trainer_of(who.script_id)):
				return {"object": who, "distance": distance, "way": way}
	return {}


## The squares between a person and the player straight ahead, or -1 when out of range or not in plain view.
static func distance_to_player(who: Gen4Object, crowd: Gen4Objects, way: int, reach: int) -> int:
	var away: Vector3i = crowd.player.tile - who.tile
	var step: Vector2i = Gen4Object.STEPS[way]
	var distance: int = away.x * step.x + away.z * step.y
	if distance <= 0 or distance > reach or (away.x if step.x == 0 else away.z) != 0:
		return -1
	for index: int in range(1, distance + 1):
		var to: Vector3i = who.tile + Vector3i(step.x, 0, step.y) * index
		var bits: int = who.collision_at(crowd.ground, crowd.list, to, way) & ~Gen4Object.OUT_OF_RANGE
		if bits != (Gen4Object.SOMEONE if index == distance else 0):
			return -1
	return distance
