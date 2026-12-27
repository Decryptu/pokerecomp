class_name Gen5FieldPair
extends RefCounted
## Whoever goes along with the player: the scripts say who and until when, a door hides them until the player's next step, and any other way out of
## a place parts them. The sequels' scripts read their flag and their number too.

const FLAG: int = 0x966
const VARIABLE: int = 0x4043
const NOBODY: int = 0xFF

var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field


func together() -> bool: ## `GameData_CheckPairFlag`
	return not _with().is_empty()


func trainer() -> int: ## Whom they fight as, or 0.
	return int(_with().get("trainer", 0))


func begin(who: Gen5Actor, number: int, stays: bool, fights_as: int, script: int) -> void: ## `ActorPairSet`
	who.script_id = script if script != 0 else who.script_id
	if not together():
		_field.memory["pair"] = {"uid": who.id, "index": number, "stays": stays, "trainer": fights_as, "gfx": who.gfx, "script": who.script_id}
		_tell(number)
	_field.crowd.set_movement(who, Gen4ObjectMind.FOLLOW_PLAYER)
	who.id = Gen5Actors.COMPANION
	who.persistent = stays


func end(script: int, moves: int) -> void: ## `ActorPairEnd`
	var who: Gen5Actor = _who()
	if who != null:
		who.script_id = script
		_field.crowd.set_movement(who, moves)
		who.persistent = false
		who.solid = true
		if not _with().get("stays", false):
			who.id = int(_with().get("uid", who.id))
	part()


func part() -> void: ## `ShutdownFollowWork`
	if together():
		_field.memory.erase("pair")
		_tell(NOBODY)


func arrive(behind: bool) -> void: ## `TryRespawnFollowActor`: through a door on the player's heels, else out of sight.
	if not _with().get("stays", false):
		part()
		return
	var body: Gen5Actor = _field.player.body
	var step: Vector2i = -Gen4Object.STEPS[body.facing] if behind else Vector2i.ZERO
	var who: Gen5Actor = _field.crowd.spawn(0, 0, body.facing, Gen5Actors.COMPANION, int(_with().gfx), Gen4ObjectMind.FOLLOW_PLAYER)
	who.put(body.tile + Vector3i(step.x, 0, step.y), body.facing)
	who.script_id = int(_with().script)
	who.persistent = true
	who.hidden = not behind


func step() -> void: ## `updateFollowerModel`, as the player sets off.
	if not together():
		return
	var who: Gen5Actor = _who()
	if who == null:
		part()
	elif who.hidden:
		var body: Gen5Actor = _field.player.body
		who.put(body.before, body.facing)
		who.hidden = false


func let_go(go: bool) -> void:
	if _who() != null:
		_who().paused = not go


func _who() -> Gen5Actor:
	return _field.crowd.find(Gen5Actors.COMPANION) as Gen5Actor


func _with() -> Dictionary:
	return _field.memory.get("pair", {})


func _tell(number: int) -> void:
	if _field.family == Gen5Layout.SECOND:
		_field.state.set_flag(FLAG, number != NOBODY)
		_field.state.set_variable(VARIABLE, number)
