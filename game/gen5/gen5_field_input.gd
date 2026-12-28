class_name Gen5FieldInput
extends RefCounted
## What the player's buttons and squares start, in the order the cartridge asks (`map_event.c`).

const NO_SCRIPT: Array[int] = [-1, 0, 2000, 0xFFFF] ## `FieldScript_CheckSCRID`: one looks past whoever has none, at the sign there.
const COUNTERS: int = Gen5FieldTiles.COUNTER
const TV: int = 0xD8
const TV_SCRIPTS: Dictionary[StringName, int] = {&"black": 0x2918, &"black2": 0x2922}
const UPWARD: Dictionary[int, int] = {0xD6: 0x276A, 0xE2: 0x28A0} ## The PC and the vending machine, read from below.
const ALL_WAYS: Dictionary[int, int] = { ## Bookcases, bins and shelves.
	0xD9: 0x9C4, 0xDA: 0x9C5, 0xDB: 0x9C6, 0xDC: 0x9C7, 0xDD: 0x9C8, 0xDE: 0x9C8, 0xDF: 0x9C9, 0xE0: 0x9CA, 0xE1: 0x9CB,
}
const SURF: int = 0x2712
const WATERFALL: int = 0x2716
const DIVE: int = 0x271B
const WATERFALL_CLIMB: int = 0x271F
const SURF_DROP: int = 20 * Gen4Object.UNIT
const MOVE_SURF: int = 57
const MOVE_WATERFALL: int = 127
const REACH: int = Gen4FieldGround.TILE ## How much higher or lower somebody may stand to be spoken to.
const FAST: Array[int] = [0x58, 0x59, 0x5A, 0x5B, 0xA3, 0xA4, 0xA5, 0xA6] ## Running steps.

var bystanders := Callable() ## `(Vector2i, way) -> bool`: mods' actors, whom `A` finds where the cartridge has nobody.
var stepped: bool = false
var walking: bool = false
var _field: Gen5Field
var _body: Gen5Actor
var _held: int = -1


func _init(field: Gen5Field) -> void:
	_field = field
	_body = field.player.body


func check() -> bool: ## Whether something has begun, so that the player is not free to move.
	var player: Gen5FieldPlayer = _field.player
	player.track()
	if player.arrival == Gen4FieldPlayer.Arrival.START:
		_field.pair.step()
	walking = player.arrival == Gen4FieldPlayer.Arrival.END
	stepped = walking and player.move_state == Gen4FieldPlayer.Move.MOVING
	_held = player.way_from(_field.pad)
	var before: Callable = _on_rail if _body.rail else _on_grid
	if not before.call() and not _field.funfest.check(stepped):
		return false
	player.stop()
	_field.put({"kind": "hide_place_name"})
	return true


func _on_grid() -> bool:
	return _by_itself() or _by_step() or _by_pad()


func _by_itself() -> bool:
	if _puzzle_begins() or _begin(_field.host.scene_script()) or _field.sight.check():
		return true
	if walking:
		_field.encounters.pass_step(stepped)
	return stepped and (_quicksand() or _begin(_trigger(-1)) or _step_on_warp() or _pushed() or _field.strides.step())


func _by_step() -> bool:
	if walking and (_begin(_trigger(_body.facing)) or _held >= 0 and _held != _body.facing and _begin(_trigger(_held))):
		return true
	return _turned() or walking and _field.encounters.meet()


func _by_pad() -> bool:
	if _field.pushing.check(_held):
		return true
	if player_free() and (_field.pad.hit(PokeButton.A) and _a_button() or _leave_water()):
		return true
	return _pad_has(_body.facing) and (_wall_warp() or _ahead_by_itself()) or _menus()


func _on_rail() -> bool:
	if _begin(_field.host.scene_script()):
		return true
	var at: Vector3i = _field.rail_of(_body)
	if stepped and (_begin(_field.events.script_at(at, true)) or _rail_warp(at, false) or _field.strides.step()):
		return true
	if walking and _field.encounters.meet():
		return true
	var ahead: Vector3i = _field.rails.ahead(_body, _body.facing)
	if player_free() and _field.pad.hit(PokeButton.A):
		if _speak_to(_field.rails.at(ahead)) or _begin(_field.events.sign_at(ahead, true, _body.facing, _field.family)):
			return true
	var pushes: bool = _pad_has(_body.facing) and _body.place == _body.place_before and _field.rails.stops(_body, _body.facing)
	if pushes and (_rail_warp(at, true) or _rail_warp(ahead, false, true)):
		return true
	return player_free() and _field.rails.slip_down(_held) or _menus()


func _puzzle_begins() -> bool:
	var puzzle: NdsFieldPuzzle = _field.puzzle
	return puzzle != null and (stepped and puzzle.on_step() or player_free() and puzzle.on_idle() or _held >= 0 and player_free() and puzzle.on_way(_held))


func player_free() -> bool:
	return _field.player.settled()


func _pad_has(way: int) -> bool:
	var held: Vector2i = Gen4FieldPlayer.way_held(_field.pad)
	return way == held.x or way == held.y


func _begin(script: int, who: Gen5Actor = null) -> bool:
	if script in NO_SCRIPT:
		return false
	_field.run_script(script, who)
	return true


func _trigger(way: int) -> int:
	return -1 if Gen5FieldTiles.kind(_body.under) == Gen5FieldTiles.QUICKSAND else _field.events.script_at(_body.position, false, way)


func _turned() -> bool: ## `CheckDirectionChangeTriggerScriptEvent`
	var held: Vector2i = Gen4FieldPlayer.way_held(_field.pad)
	var way: int = held.x if held.x >= 0 else held.y
	return way >= 0 and way != _body.facing and player_free() and _begin(_trigger(way))


func _quicksand() -> bool: ## Its middle takes anybody, its edge whoever does not walk slowly.
	if Gen5FieldTiles.kind(_body.under) != Gen5FieldTiles.QUICKSAND:
		return false
	var row: Dictionary = _field.events.trigger_of(_body.position, Gen5Events.Trigger.STEP, true)
	if row.is_empty():
		return false
	var middle := Vector2i(row.x + row.width / 2, row.z + row.length / 2)
	if middle == Vector2i(_body.tile.x, _body.tile.z) or _field.player.form() != Gen5FieldPlayer.Form.WALK or _body.action in FAST:
		return _begin(row.script)
	return false


func _step_on_warp() -> bool:
	var index: int = _field.events.warp_at(_body.position)
	if index < 0:
		return false
	var warp: Dictionary = _field.events.warps[index]
	return Gen5Events.leads(warp) and Gen5Events.taken_by_step(warp) and _take(index)


func _take(index: int) -> bool:
	_field.run_task(_field.changes.take_warp.bind(index))
	return true


func _wall_warp() -> bool: ## `CheckWallWarpEvent`
	var step: Vector2i = Gen4Object.STEPS[_body.facing] * Gen4FieldGround.TILE
	var ahead: Vector3i = _body.position + Vector3i(step.x, 0, step.y)
	if not Gen5FieldTiles.has(_field.ground.feel(ahead).y, Gen5FieldTiles.Flag.WALL):
		return false
	var under: int = _walk_in(_body.position)
	if under >= 0 and _field.events.warps[under].transition == Gen5Events.Transition.MAT:
		return _take(under)
	var there: int = _walk_in(ahead)
	return there >= 0 and _take(there)


func _walk_in(at: Vector3i) -> int: ## `GetWarpForWalkIn`
	var index: int = _field.events.warp_at(at)
	if index < 0:
		return -1
	var warp: Dictionary = _field.events.warps[index]
	return index if Gen5Events.leads(warp) and (Gen5Events.taken_by_step(warp) or Gen5Events.faces(warp, _body.facing)) else -1


func _rail_warp(at: Vector3i, mat: bool, facing: bool = false) -> bool:
	var index: int = _field.events.warp_at(at, true)
	if index < 0 or not Gen5Events.leads(_field.events.warps[index]):
		return false
	var warp: Dictionary = _field.events.warps[index]
	if mat or facing:
		return Gen5Events.faces(warp, _body.facing) and (facing or warp.transition == Gen5Events.Transition.MAT) and _take(index)
	return Gen5Events.taken_by_step(warp) and _take(index)


func _pushed() -> bool: ## `CheckExternalPushMoveEvents`
	var kind: int = Gen5FieldTiles.kind(_body.under)
	if Gen5FieldTiles.SLIPS.has(kind):
		_field.run_task(_field.rides.slip)
	elif Gen5FieldTiles.CURRENTS.has(kind):
		_field.run_task(_field.rides.drift)
	else:
		return false
	return true


func _a_button() -> bool:
	var step: Vector2i = Gen4Object.STEPS[_body.facing]
	var ahead: Vector3i = _body.position + Vector3i(step.x, 0, step.y) * Gen4FieldGround.TILE
	var square: int = _field.player.square_ahead(_body.facing)
	var reach: int = 2 if Gen5FieldTiles.kind(square) == COUNTERS else 1
	if _speak_to(somebody_at(_body.tile + Vector3i(step.x, 0, step.y) * reach)):
		return true
	if (_begin(_field.events.sign_at(ahead, false, _body.facing, _field.family)) or _begin(_square_script(square))
			or _field.changes.dive_place() >= 0 and _begin(DIVE)):
		return true
	return bystanders.is_valid() and bystanders.call(Vector2i(_body.tile.x, _body.tile.z) + step, _body.facing)


func somebody_at(tile: Vector3i) -> Gen5Actor:
	for who: Gen5Actor in _field.crowd.list:
		if who != _body and who.covers(Vector3i(who.tile.x, 0, who.tile.z), Vector3i(tile.x, 0, tile.z)) and absi(who.position.y - _body.position.y) < REACH:
			return who if who.solid else null
	return null


func _speak_to(who: Gen5Actor) -> bool:
	if who == null:
		return false
	if _field.puzzle != null and _field.puzzle.talks(who):
		return true
	if who.script_id in NO_SCRIPT:
		return false
	_field.player.stop()
	return _begin(who.script_id, who)


func _square_script(square: int) -> int: ## `CheckFieldEnvInteraction`
	var kind: int = Gen5FieldTiles.kind(square)
	if ALL_WAYS.has(kind):
		return ALL_WAYS[kind]
	if _body.facing == Gen4Object.Way.NORTH and (UPWARD.has(kind) or kind == TV):
		return UPWARD.get(kind, TV_SCRIPTS[_field.family])
	if may_surf(square) and _field.uses.doer(MOVE_SURF) >= 0:
		return SURF
	return WATERFALL if at_waterfall(square) else -1


func at_waterfall(square: int) -> bool: ## `CheckCanInteractWaterfall`
	return (_field.player.form() == Gen5FieldPlayer.Form.SURF and not Gen5FieldTiles.shut(_body.under)
		and Gen5FieldTiles.kind(square) == Gen5FieldTiles.WATERFALL)


func may_surf(square: int) -> bool: ## `CheckSurfHeightAllow`
	if _field.player.in_water() or not Gen5FieldTiles.starts_surf(_body.under, square):
		return false
	var step: Vector2i = Gen4Object.STEPS[_body.facing] * Gen4FieldGround.TILE
	var drop: int = _body.position.y - _field.ground.height(_body.position.y, _body.position.x + step.x, _body.position.z + step.y)
	return drop >= 0 and drop < SURF_DROP


func _leave_water() -> bool: ## `CheckSurfExitEvent`
	if _field.player.form() != Gen5FieldPlayer.Form.SURF or _held < 0:
		return false
	var step := Vector3i(Gen4Object.STEPS[_held].x, 0, Gen4Object.STEPS[_held].y)
	var square: int = _field.player.square_ahead(_held)
	var steps: int = 1
	if Gen5FieldTiles.SURF_EDGES.has(Gen5FieldTiles.kind(square)):
		steps = 2
		square = _field.ground.square(_body.grid() + step * steps)
	if Gen5FieldTiles.shut(square) or Gen5FieldTiles.has(square, Gen5FieldTiles.Flag.WATER):
		return false
	for index: int in steps:
		if _field.crowd.at(_body.tile + step * (index + 1), _body) != null:
			return false
	_field.run_task(_field.mount.come_ashore.bind(_held, steps == 2))
	return true


func _ahead_by_itself() -> bool: ## `CheckAutoTileEvents`
	var square: int = _field.player.square_ahead(_body.facing)
	if _field.puzzle != null and _field.puzzle.on_push(_body.facing):
		return true
	if not Gen5FieldTiles.has(square, Gen5FieldTiles.Flag.WALL):
		return false
	if _field.player.form() != Gen5FieldPlayer.Form.SURF or Gen5FieldTiles.kind(square) != Gen5FieldTiles.WATERFALL or _field.uses.doer(MOVE_WATERFALL) < 0:
		return false
	var step: Vector2i = Gen4Object.STEPS[_body.facing] * Gen4FieldGround.TILE * 2
	var beyond: int = _field.ground.height(_body.position.y, _body.position.x + step.x, _body.position.z + step.y)
	return beyond != Gen4FieldGround.NO_HEIGHT and _body.position.y > beyond and _begin(WATERFALL_CLIMB)


func _menus() -> bool:
	if not player_free():
		return false
	if _field.pad.hit(PokeButton.Y) and not Gen5Shortcuts.listed(_field.state).is_empty():
		return _field.uses.open(&"shortcuts")
	return _field.pad.hit(PokeButton.X) and not _field.dowses and _field.uses.open(&"menu")
