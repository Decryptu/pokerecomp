class_name Gen4FieldPuzzleDistortionLifts
extends RefCounted
## What carries the player in the Distortion World: the lifts between its floors, which go by themselves once stepped
## on, and the platforms that an event moves (`ov9_02249960.c`, moving platforms and elevator platforms).

enum Dir { UP, DOWN, NONE }

const ANY: int = 11 ## `DIST_WORLD_PLATFORM_FLAG_INVALID`
const LAST: int = 22 ## `ELEVATOR_PLATFORM_PATH_INVALID`
const HUM: StringName = &"SEQ_SE_PL_FW089"
const DRONE: StringName = &"SEQ_SE_PL_FW089B"
const APPEAR: StringName = &"SEQ_SE_PL_SYUWA3"
const SHAKE: int = 6 ## Units.
const WEAK_SHAKE: int = 3
const WHOLE: int = 31
## What a way up changes among the lifts besides its own path, by path: `[bits set, bits cleared]`.
const WAYS_UP: Dictionary[int, Array] = {13: [[3], [4]], 10: [[], [5]], 11: [[6], [3, 5]]}
const WAY_DOWN: int = 9 ## After this one the lift of the floor below is there again.
const WAY_DOWN_LIFT: int = 7
const FLOOR_4: int = 577 ## Maps.
const FLOOR_5: int = 579
const FLOOR_6: int = 580
const TO_CYRUS: int = 1 ## The lift of [constant FLOOR_6] that comes with [constant Gen4FieldPuzzleDistortion.STONES].
const RIDERS: Dictionary[int, Array] = {573: [2, 129], 580: [7, 134]} ## Cynthia, by map: the progress, and who she is there.
const RIDER: int = 128 ## Who she is below.
const RIDER_SCRIPT: int = 6
const CYRUS: int = 134
const CYRUS_SQUARE: int = 88
const CYRUS_WALKS: Array[Array] = [[15, 15, 12, 12, 12, 12], [15, 12, 12, 12, 12], [12, 12, 12, 12]] ## By the column he stands in.


class Lift extends RefCounted:
	var map: int = 0
	var index: int = 0
	var square := Vector3i.ZERO
	var path: int = 0
	var dir: int = 0
	var there: int = 0 ## Which it is on the next floor.
	var kind: int = 0
	var tag: int = 0
	var at := Vector3.ZERO
	var ridden: bool = false
	var alpha: int = WHOLE * 2 + 1


var _world: Gen4FieldPuzzleDistortion
var _field: Gen4Field
var _list: Array[Lift] = []


func _init(world: Gen4FieldPuzzleDistortion) -> void:
	_world = world
	_field = world.field


func leave() -> void:
	_world = null


func enter(fresh: bool) -> void: ## `InitMovingPlatformPropsForCurrentAndNextMaps`: a save has them where they were.
	if fresh:
		bring(_field.map)
		bring(_world.data.below(_field.map))
		return
	for row: Array in _world.kept["platforms"]:
		var lift: Lift = _lay(int(row[0]), _world.data.lifts(int(row[0]))[int(row[1])])
		lift.path = int(row[2])
		lift.square = Vector3i(int(row[3]), int(row[4]), int(row[5]))
		lift.at = _world.props.spot(lift.square, lift.kind)
		_field.props.move(lift.tag, lift.at)


func bring(map: int) -> void: ## Those of a floor that are not there yet.
	for row: Dictionary in _world.data.lifts(map):
		if (row.flag == ANY or _world.has(&"lifts", row.flag)) and find(map, row.index) == null:
			_lay(map, row)
	_keep()


func _lay(map: int, row: Dictionary) -> Lift:
	var lift := Lift.new()
	_take(lift, map, row)
	lift.at = _world.props.spot(lift.square, lift.kind)
	lift.tag = _world.props.add(lift.kind, lift.at)
	if map == FLOOR_6 and lift.index == TO_CYRUS and not _field.state.flag(Gen4FieldPuzzleDistortion.STONES):
		lift.alpha = 0
		_field.props.show(lift.tag, false)
	_list.append(lift)
	return lift


static func _take(lift: Lift, map: int, row: Dictionary) -> void:
	lift.map = map
	lift.index = row.index
	lift.square = row.at
	lift.path = row.path
	lift.dir = row.dir
	lift.there = row.there
	lift.kind = row.kind


func find(map: int, index: int) -> Lift:
	for lift: Lift in _list:
		if lift.map == map and lift.index == index:
			return lift
	return null


func drop(map: int) -> void:
	for lift: Lift in _list.duplicate():
		if lift.map == map and not lift.ridden:
			_field.props.take_away(lift.tag)
			_list.erase(lift)
	_keep()


func _keep() -> void:
	_world.kept["platforms"] = _list.map(func(lift: Lift) -> Array: return [lift.map, lift.index, lift.path, lift.square.x, lift.square.y, lift.square.z])


func step() -> void: ## `DistWorldMovingPlatformProp_AnimTick`
	for lift: Lift in _list:
		if lift.alpha > WHOLE * 2 or not _field.state.flag(Gen4FieldPuzzleDistortion.STONES):
			continue
		if lift.alpha == 0:
			_field.props.show(lift.tag, true)
			if not _field.sounds(&"effect"):
				_field.sound(APPEAR)
		lift.alpha += 1
		_field.props.fade(lift.tag, mini(lift.alpha >> 1, WHOLE))


func board(at: Vector3i) -> bool: ## `HandleElevatorPlatformPropAnimatorAt`
	for lift: Lift in _list:
		if lift.map == _field.map and lift.square == at and lift.dir != Dir.NONE:
			_field.run_task(_ride.bind(lift))
			return true
	return false


func _ride(lift: Lift) -> void: ## `sElevatorPlatformHandlers`
	var down: bool = lift.dir == Dir.DOWN
	var body: Gen4Object = _field.player.body
	var rider: Gen4Object = _rider() if down else null
	var way: Dictionary = _set_off(lift, down)
	var last: int = lift.path
	body.flies = true
	_field.sound(HUM)
	await _field.ticked
	await _shake(lift, body, rider, SHAKE)
	lift.ridden = true
	await _travel(lift, rider, way)
	while int(way.next) != LAST:
		_arrive(way, rider)
		lift.path = way.next
		last = lift.path
		way = _set_off(lift, down)
		await _field.ticked
		await _travel(lift, rider, way)
	_field.put({"kind": "stop_sound", "id": HUM})
	while _world.changing():
		await _field.ticked
	lift.ridden = false
	_arrive(way, rider)
	body.flies = false
	_field.settle(body)
	if down and last == WAY_DOWN:
		_world.note(&"lifts", WAY_DOWN_LIFT, true)
		bring(FLOOR_5)
	_keep()
	if down and _field.map == FLOOR_4 and lift.index == 1 and _field.state.variable(Gen4FieldPuzzleDistortion.CYRUS_SEEN) == 0:
		await _cyrus_goes()


func _rider() -> Gen4Object:
	var row: Array = RIDERS.get(_field.map, [])
	return _field.crowd.find(row[1]) if not row.is_empty() and _world.progress() == int(row[0]) else null


func _set_off(lift: Lift, down: bool) -> Dictionary: ## `DistWorldElevatorPlatform_BeginMovement`
	var others: Array = [] if down else WAYS_UP.get(lift.path, [])
	for on: int in others.size():
		for bit: int in others[on]:
			_world.note(&"lifts", bit, on == 0)
	return _world.data.path(lift.path)


## Up and down by [param by] units and less each time, first where `DistWorldElevatorPlatform_Vibrate` and
## `EventCmdMovePlatform_Vibrate` differ: the strong one goes on for twice as long.
func _shake(lift: Lift, body: Gen4Object, rider: Gen4Object, by: int) -> void:
	var strong: bool = by == SHAKE
	var ends: int = 8 if strong else 4
	var again: int = 0
	while by != 0:
		_nudge(lift, body, rider, by)
		await _field.ticked
		_nudge(lift, body, rider, -by)
		if by > 1:
			by -= 2 if by >= 4 else 1
		else:
			again += 1
			by = 0 if again >= ends else by
		if by != 0:
			await _field.ticked
	_nudge(lift, body, rider, 0)
	await _field.ticked


func _nudge(lift: Lift, body: Gen4Object, rider: Gen4Object, by: int) -> void:
	_field.props.move(lift.tag, lift.at + Vector3.UP * by)
	for who: Gen4Object in [body, rider]:
		if who != null:
			who.nudge.y = by * Gen4Object.UNIT


func _travel(lift: Lift, rider: Gen4Object, way: Dictionary) -> void: ## `DistWorldElevatorPlatform_MoveFirstHalf`, `_ChangeMaps`, `_MoveSecondHalf`
	var there: Vector3i = (way.change as Vector3i) * Gen4FieldGround.TILE
	await _slide(lift, _field.player.body, (way.by as Vector3i) * Gen4FieldGround.TILE, way.speed, func(gone: Vector3i) -> void:
		if rider != null:
			rider.position.y = _field.player.body.position.y
		if gone == there:
			_change(lift, rider, way))


## Moves a lift, and [param body] with it, until it has gone as far as [param goal]; [param on_way] is told each frame
## how far that is.
func _slide(lift: Lift, body: Gen4Object, goal: Vector3i, speed: Vector3i, on_way: Callable = Callable()) -> void:
	var gone := Vector3i.ZERO
	while true:
		for axis: int in 3:
			if gone[axis] != goal[axis]:
				gone[axis] += speed[axis]
				lift.at[axis] += float(speed[axis]) / Gen4Object.UNIT
				if body != null:
					body.position[axis] += speed[axis]
		_field.props.move(lift.tag, lift.at)
		if on_way.is_valid():
			on_way.call(gone)
		if gone == goal:
			return
		await _field.ticked


func _change(lift: Lift, rider: Gen4Object, way: Dictionary) -> void: ## `DistWorldElevatorPlatform_ChangeMaps`
	var down: bool = lift.dir == Dir.DOWN
	var to: int = _world.data.below(_field.map) if down else _world.data.above(_field.map)
	if int(way.next) == LAST:
		if int(way.sets) != ANY:
			_world.note(&"lifts", way.sets, true)
		if int(way.clears) != ANY:
			_world.note(&"lifts", way.clears, false)
		_take(lift, to, _world.data.lifts(to)[lift.there])
	if rider != null:
		rider.id = RIDER
		rider.map = to
		if to == Gen4FieldPuzzleDistortion.CYRUS_FLOOR:
			rider.script_id = RIDER_SCRIPT
	_world.change_floor(down)


func _arrive(way: Dictionary, rider: Gen4Object) -> void:
	var by: Vector3i = way.by
	var body: Gen4Object = _field.player.body
	body.tile += Vector3i(by.x, by.y * 2, by.z)
	body.stay()
	if rider != null:
		rider.tile.y = body.tile.y
		rider.stay()


func _cyrus_goes() -> void: ## `DistWorldElevatorPlatform_CyrusB4FStartAnimation`
	var cyrus: Gen4Object = _field.crowd.find(CYRUS)
	if cyrus != null:
		await _world.people.walk(cyrus, CYRUS_WALKS[clampi(cyrus.tile.x - CYRUS_SQUARE, 0, CYRUS_WALKS.size() - 1)])
		_field.crowd.remove(cyrus)
	_field.state.set_variable(Gen4FieldPuzzleDistortion.CYRUS_SEEN, 1)


## `EventCmdMovePlatform`: a platform goes elsewhere, with the player on it or away from under them. [param address] is
## its `CmdParamsMovePlatform`.
func move(address: int) -> void:
	var data: Gen4FieldPuzzleDistortionData = _world.data
	var lift: Lift = find(_field.map, data.half(address) & 0xFFFF)
	var body: Gen4Object = _field.player.body if data.half(address + 2) == 1 else null
	var by: Vector3i = data.square(address + 6)
	if body != null:
		body.flies = true
	_field.sound(DRONE)
	await _field.ticked
	await _shake(lift, body, null, WEAK_SHAKE)
	await _slide(lift, body, by * Gen4FieldGround.TILE, data.vector(address + 12))
	await _field.ticked
	if body != null:
		body.tile += Vector3i(by.x, by.y * 2, by.z)
		body.stay()
		_world.walk.stand_on(_world.walk.floor.slab_at(_world.walk.square()))
		body.flies = _world.walk.kind() != Gen4FieldPuzzleDistortionFloor.Kind.NONE
	_field.put({"kind": "stop_sound", "id": DRONE})
