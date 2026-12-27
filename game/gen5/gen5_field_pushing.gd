class_name Gen5FieldPushing
extends RefCounted
## Boulders that Strength moves (`player_grid_event.c`), into the holes they fill as well.

const BOULDERS: Array[int] = [109, 0x2003, 0x2004, 0x2005]
const STRONG: int = 0x964 ## The flag that is on once Strength has been used in the zone.
const SOUND_PUSH: StringName = &"SEQ_SE_FLD_03"
const SOUND_FALL: StringName = &"SEQ_SE_FLD_04"
const SPOT_WALK: int = Gen4ObjectAction.SPOT
const SINK: int = 4 * Gen4Object.UNIT
const DEPTHS: Array[int] = [14, 26] ## Units a boulder sinks, and a bigger one.
const BOUNCE: int = 2
enum Space { FREE, BLOCKED, PART_HOLE, HOLE }

var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field


static func is_boulder(who: Gen4Object) -> bool:
	return who.gfx in BOULDERS


func check(way: int) -> bool: ## `FieldPlayerGrid_CheckStrengthRockPushEvent`
	var player: Gen5FieldPlayer = _field.player
	if way < 0 or not _field.state.flag(STRONG) or not player.body.finished():
		return false
	if way != player.body.facing and player.state not in [Gen5FieldPlayer.State.MOVE, Gen5FieldPlayer.State.BRAKE]:
		return false
	var boulder: Gen5Actor = _field.crowd.at(player.body.ahead(way), player.body)
	if boulder == null or not is_boulder(boulder) or not boulder.solid:
		return false
	var space: Space = _space(boulder, way)
	var stopped: int = boulder.collision(_field.ground, _field.crowd.list, way) & ~Gen4Object.OUT_OF_RANGE
	if space >= Space.PART_HOLE:
		stopped &= ~Gen4Object.WALL
	if stopped != 0:
		return false
	_field.run_task(_push.bind(boulder, way, space == Space.HOLE))
	return true


func _space(boulder: Gen5Actor, way: int) -> Space:
	var step: Vector2i = Gen4Object.STEPS[way]
	var free: bool = false
	var hole: bool = false
	for row: int in boulder.size.y:
		for column: int in boulder.size.x:
			var square: int = _field.ground.square(boulder.grid() + Vector3i(step.x + column, 0, step.y - row))
			if not Gen5FieldTiles.shut(square):
				free = true
			elif Gen5FieldTiles.kind(square) == Gen5FieldTiles.HOLE:
				hole = true
			else:
				return Space.BLOCKED
	return Space.FREE if not hole else Space.PART_HOLE if free else Space.HOLE


func _push(boulder: Gen5Actor, way: int, falls: bool) -> void:
	var body: Gen5Actor = _field.player.body
	boulder.drop_action()
	body.drop_action()
	boulder.order(Gen4ObjectAction.WALK_SLOW + way)
	body.order(SPOT_WALK + way)
	_field.sound(SOUND_PUSH)
	while not boulder.finished() or not body.finished():
		await _field.ticked
	boulder.release()
	body.release()
	if falls:
		await _fall_in(boulder)


func _fall_in(boulder: Gen5Actor) -> void:
	var floor_there: int = _field.ground.height(boulder.position.y, boulder.position.x, boulder.position.z)
	var to: int = floor_there - DEPTHS[int(boulder.gfx != BOULDERS[0])] * Gen4Object.UNIT
	boulder.flies = true
	boulder.solid = false
	_field.sound(SOUND_FALL)
	while boulder.position.y != to:
		boulder.position.y = move_toward(boulder.position.y, to, SINK)
		await _field.ticked
	for bounce: int in range(BOUNCE, 0, -1):
		for turn: int in 4:
			boulder.nudge.y = bounce * Gen4Object.UNIT * (1 if turn % 2 == 0 else -1)
			await _field.ticked
	boulder.nudge.y = 0
	_field.crowd.fill_hole(boulder)
