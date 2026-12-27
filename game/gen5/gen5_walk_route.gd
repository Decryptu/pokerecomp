class_name Gen5WalkRoute
extends RefCounted
## The steps a script sends somebody on to a square: along one axis, then the other, around what stands in the way.

enum Flag { THROUGH_PEOPLE = 1, THROUGH_WALLS = 2, ANYWHERE = 4 }

const SPEEDS: Dictionary[int, int] = {32: 4, 16: 8, 12: 0xA7, 8: 12, 7: 0x60, 6: 0x4C, 4: 16, 3: 0x50, 2: 20} ## The actions by frames a square.
const DETOUR: int = 11 ## Squares aside, at most.
const LONGEST: int = 30

var _field: Gen5Field
var _flags: int = 0
var _action: int = 0
var _at := Vector2i.ZERO
var _list: Array[int] = []


static func of(field: Gen5Field, body: Gen5Actor, goal: Vector2i, flags: int, speed: int, x_first: bool) -> PackedByteArray: ## As [method Gen5Field.run_moves] takes them.
	var route := Gen5WalkRoute.new()
	route._field = field
	route._flags = flags
	route._action = SPEEDS.get(speed, SPEEDS[16])
	route._at = Vector2i(body.tile.x, body.tile.z)
	for axis: int in [Vector2i.AXIS_X, Vector2i.AXIS_Y] if x_first else [Vector2i.AXIS_Y, Vector2i.AXIS_X]:
		route._go(axis, goal[axis])
	var out := PackedByteArray()
	out.resize(route._list.size() * 2 + 4)
	for index: int in route._list.size():
		out.encode_u16(index * 2, route._list[index])
	out.encode_u16(route._list.size() * 2, Gen5Script.MOVEMENT_END)
	return out


func _go(axis: int, goal: int) -> void:
	var line: int = _at[1 - axis]
	while _at[axis] != goal and _list.size() < LONGEST * 2:
		var step := Vector2i.ZERO
		step[axis] = signi(goal - _at[axis])
		if not _closed(_at + step):
			_walk(step, 1)
		elif not _around(axis, step):
			return
		var back := Vector2i.ZERO
		back[1 - axis] = signi(line - _at[1 - axis])
		var off: int = absi(line - _at[1 - axis])
		if off > 0 and _at[axis] != goal and not _closed(_at + back * off):
			_walk(back, off)


func _around(axis: int, step: Vector2i) -> bool: ## Up or left before down or right.
	for aside: int in range(1, DETOUR + 1):
		for way: int in [-1, 1]:
			var side := Vector2i.ZERO
			side[1 - axis] = way
			if not _closed(_at + side * aside + step):
				_walk(side, aside)
				_walk(step, 1)
				return true
	return false


func _walk(step: Vector2i, times: int) -> void:
	_at += step * times
	_list.append_array([_action + Gen4Object.way_between(Vector3i.ZERO, Vector3i(step.x, 0, step.y)), times])


func _closed(square: Vector2i) -> bool:
	if not _field.ground.loaded(square.x, square.y):
		return true
	if _flags & Flag.ANYWHERE != 0:
		return false
	if _flags & Flag.THROUGH_WALLS == 0 and _field.ground.blocked(square.x, square.y):
		return true
	return _flags & Flag.THROUGH_PEOPLE == 0 and _field.crowd.at(Vector3i(square.x, 0, square.y)) != null
