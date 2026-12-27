class_name Gen5FieldFishing
extends RefCounted
## The Super Rod (`event_fishing.c`): cast, wait for a bite, and press A in time.

enum Pose { STILL, PULLS_EMPTY, BITE, HOOKED }

const FIRST_FRAMES: int = 15
const WAIT: Vector2i = Vector2i(30, 90) ## The shortest, and what may come on top.
const EMPTY_WAIT: int = 120
const HOOK_FRAMES: int = 30
const SCRIPT_HOOKED: int = 0x2796
const SCRIPT_NOTHING: int = 0x2797
const SCRIPT_EARLY: int = 0x2798
const SCRIPT_LATE: int = 0x2799
const CAST: int = 0x200 ## Special sequences of the player.
const PUT_AWAY: int = 8
const DROP: int = 20 * Gen4Object.UNIT ## How far below the water may lie.
const SOUND_CAST: StringName = &"SEQ_SE_FLD_19"
const TERRAIN: int = 6

var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field


func place() -> Dictionary: ## `{at, height}` where the hook would fall, or `{}`.
	var body: Gen5Actor = _field.player.body
	if body.rail:
		return {}
	var step: Vector2i = Gen4Object.STEPS[body.facing] * Gen4FieldGround.TILE
	var there: Vector3i = body.position + Vector3i(step.x, 0, step.y)
	var felt: Vector2i = _field.ground.feel(there)
	if Gen5FieldTiles.SURF_EDGES.has(Gen5FieldTiles.kind(felt.y)):
		there += Vector3i(step.x, 0, step.y)
		felt = _field.ground.feel(there)
	var drop: int = body.position.y - felt.x
	if not Gen5FieldTiles.SURF.has(Gen5FieldTiles.kind(felt.y)) or drop < 0 or drop >= DROP:
		return {}
	return {"at": Vector3i(there.x, felt.x, there.z) / Gen4FieldGround.TILE, "height": felt.x}


func _setup(rare: bool) -> Dictionary: ## `BattleSetup_CreateFishing`
	var kind: Gen5Wild.Kind = Gen5Wild.Kind.FISHING_RARE if rare else Gen5Wild.Kind.FISHING
	var base: int = _field.encounters.rate_of(kind)
	if base == 0:
		return {}
	var wild := Gen5Wild.new(_field, _field.encounters.table, kind, false)
	if not rare and _field.below(100) > wild.rate(base):
		return {}
	return _field.encounters.setup_of(wild).merged({"fishing": true, "terrain": TERRAIN, "phenomenon": rare})


func cast() -> void: ## A task: the rod was used.
	var where: Dictionary = place()
	if where.is_empty():
		return
	var rare: bool = _field.encounters.phenomenon.is_at(where.at)
	var setup: Dictionary = _setup(rare)
	var bites: bool = setup.has("wild")
	_field.crowd.set_paused(true)
	await _special(CAST)
	_field.sound(SOUND_CAST)
	await _field.wait(FIRST_FRAMES)
	_field.put({"kind": "fishing_line", "on": true, "at": where.at, "height": where.height, "way": _field.player.body.facing})
	var early: bool = await _pressed(WAIT.x + _field.below(WAIT.y) if bites else EMPTY_WAIT)
	var script: int = SCRIPT_EARLY if early else SCRIPT_NOTHING
	if bites and not early:
		script = SCRIPT_HOOKED if await _bite() else SCRIPT_LATE
	_field.put({"kind": "fishing_line", "on": false})
	if script == SCRIPT_LATE:
		Gen5Counts.tally(_field, Gen5Counts.Id.TOO_LATE)
	if script == SCRIPT_HOOKED:
		Gen5Counts.tally(_field, Gen5Counts.Id.HOOKED)
		_field.funfest.tell(Gen5Funfest.Event.FISHED, setup.wild[0].species)
	_pose(Pose.HOOKED if script == SCRIPT_HOOKED else Pose.PULLS_EMPTY)
	if rare and script != SCRIPT_HOOKED:
		_field.encounters.phenomenon.cancel()
	_field.run_script(script)
	while _field.host.running():
		_field.host.step()
		await _field.passed
	_pose(Pose.STILL)
	await _special(PUT_AWAY)
	_field.crowd.set_paused(false)
	if script == SCRIPT_HOOKED:
		_field.encounters.phenomenon.cancel()
		_field.encounters.fight(setup)


func _bite() -> bool:
	_pose(Pose.BITE)
	_field.put({"kind": "emotion", "object": _field.player.body, "icon": 0})
	return await _pressed(HOOK_FRAMES)


func _pressed(frames: int) -> bool: ## A, before that many have passed.
	for frame: int in frames:
		await _field.ticked
		if _field.pad.hit(PokeButton.A):
			return true
	return false


func _pose(pose: Pose) -> void:
	_field.player.body.set_pace(pose)


func _special(sequence: int) -> void:
	_field.player.special(sequence)
	while not _field.player.form_ready():
		await _field.ticked
