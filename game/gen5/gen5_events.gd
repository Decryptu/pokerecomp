class_name Gen5Events
extends RefCounted
## What stands in a zone: a `zone_event` member. Every row lies on the grid, in tiles with its height in units, or,
## where `rail` is on, on a rail as `{line, front, side}`. The rows belong to the session, whose scripts move them.

const SIGN_ROW: int = 20
const PERSON_ROW: int = 36
const WARP_ROW: int = 20
const TRIGGER_ROW: int = 22
const FIRST_ROW: int = 8
const NOWHERE: int = 0xFFFF ## The zone or warp of one that leads nowhere.
const BACK: int = 0x100 ## The warp of one that leads to where the player came in.
const NEAR: int = 2 ## How many units above or below still count.

enum Transition { NONE, MAT, WALK_IN_TWICE, DOOR, WALK_IN, PAD, GATE }
enum Trigger { STEP = 0, COLLISION = 6 } ## From 1 to 4 a way, plus one.
enum Flip { NONE, FRONT, SIDE, BOTH }
const HIDDEN: int = 2 ## The kind of sign that is a hidden item.
const HIDDEN_SCRIPTS: int = 8000
const HIDDEN_FLAGS: Dictionary[StringName, int] = {&"black": 0x384, &"black2": 0xB04}
const SIGN_WAYS: Array[Array] = [[0], [3], [2], [1], [0, 1, 2, 3], [2, 3], [0, 1]] ## Which ways one reads it, by how it faces.

var state: Gen4State ## Whose flags and variables decide.
var signs: Array[Dictionary] = [] ## `{script, kind, facing, x, y, z}`
var people: Array[Dictionary] = [] ## `{id, gfx, movement, trainer, flag, script, facing, data, range_x, range_z, x, y, z}`, with y in 20.12.
var warps: Array[Dictionary] = [] ## `{zone, warp, way, transition, x, y, z, width, length}`
var triggers: Array[Dictionary] = [] ## `{script, value, var, kind, x, y, z, width, length}`


static func parse(bytes: PackedByteArray) -> Gen5Events:
	var out := Gen5Events.new()
	if bytes.size() < FIRST_ROW:
		return out
	var at: int = FIRST_ROW
	at = _rows(bytes, at, bytes[4], SIGN_ROW, out.signs, _sign)
	at = _rows(bytes, at, bytes[5], PERSON_ROW, out.people, _person)
	at = _rows(bytes, at, bytes[6], WARP_ROW, out.warps, _warp)
	_rows(bytes, at, bytes[7], TRIGGER_ROW, out.triggers, _trigger)
	return out


static func _rows(bytes: PackedByteArray, at: int, count: int, size: int, into: Array[Dictionary], reader: Callable) -> int:
	for index: int in count:
		if at + size <= bytes.size():
			into.append(reader.call(bytes, at))
		at += size
	return at


static func _sign(bytes: PackedByteArray, at: int) -> Dictionary:
	var out: Dictionary = {"script": bytes.decode_u16(at), "kind": bytes.decode_u16(at + 2), "facing": bytes.decode_u16(at + 4), "rail": bytes.decode_u16(at + 6) != 0}
	return out.merged(_on_rail(bytes, at + 8) if out.rail else {"x": bytes.decode_s32(at + 8), "z": bytes.decode_s32(at + 12), "y": bytes.decode_s32(at + 16)})


static func _person(bytes: PackedByteArray, at: int) -> Dictionary:
	var out: Dictionary = {
		"id": bytes.decode_u16(at), "gfx": bytes.decode_u16(at + 2), "movement": bytes.decode_u16(at + 4), "trainer": bytes.decode_u16(at + 6),
		"flag": bytes.decode_u16(at + 8), "script": bytes.decode_u16(at + 10), "facing": bytes.decode_u16(at + 12),
		"data": PackedInt32Array([bytes.decode_u16(at + 14), bytes.decode_u16(at + 16), bytes.decode_u16(at + 18)]),
		"range_x": bytes.decode_s16(at + 20), "range_z": bytes.decode_s16(at + 22), "rail": bytes.decode_u32(at + 24) != 0, "x": 0, "y": 0, "z": 0,
	}
	return out.merged(_on_rail(bytes, at + 28) if out.rail else {"x": bytes.decode_u16(at + 28), "z": bytes.decode_u16(at + 30), "y": bytes.decode_s32(at + 32)}, true)


static func _warp(bytes: PackedByteArray, at: int) -> Dictionary: ## The cartridge gives the middle of its first tile, in units.
	var out: Dictionary = {"zone": bytes.decode_u16(at), "warp": bytes.decode_u16(at + 2), "way": bytes[at + 4] - 1,
		"transition": bytes[at + 5], "rail": bytes.decode_u16(at + 6) != 0}
	if out.rail:
		return out.merged(_on_rail(bytes, at + 8)).merged({"front_span": bytes.decode_u16(at + 14), "side_span": bytes.decode_u16(at + 16),
			"flip": bytes.decode_u16(at + 18)})
	return out.merged({
		"x": bytes.decode_u16(at + 8) >> 4, "y": bytes.decode_s16(at + 10), "z": bytes.decode_u16(at + 12) >> 4,
		"width": bytes.decode_u16(at + 14), "length": bytes.decode_u16(at + 16),
	})


static func _trigger(bytes: PackedByteArray, at: int) -> Dictionary:
	var out: Dictionary = {
		"script": bytes.decode_u16(at), "value": bytes.decode_u16(at + 2), "var": bytes.decode_u16(at + 4), "kind": bytes.decode_u16(at + 6),
		"rail": bytes.decode_u16(at + 8) != 0,
	}
	if out.rail:
		return out.merged(_on_rail(bytes, at + 10)).merged({"front_span": bytes.decode_u16(at + 16), "side_span": bytes.decode_u16(at + 18)})
	return out.merged({
		"x": bytes.decode_u16(at + 10), "z": bytes.decode_u16(at + 12), "width": bytes.decode_u16(at + 14), "length": bytes.decode_u16(at + 16),
		"y": bytes.decode_s16(at + 18),
	})


static func _on_rail(bytes: PackedByteArray, at: int) -> Dictionary:
	return {"line": bytes.decode_u16(at), "front": bytes.decode_u16(at + 2), "side": bytes.decode_s16(at + 4)}


func person(id: int) -> Dictionary: ## The row of somebody who may not be there, or nothing.
	for row: Dictionary in people:
		if row.id == id:
			return row
	return {}


func place_actor(index: int, facing: int, square: Vector3i) -> void: ## `SetZoneNPCLocation`, with whole squares.
	if index < people.size() and not people[index].rail:
		people[index].merge({"facing": facing, "x": square.x, "y": square.y, "z": square.z}, true)


func place_warp(index: int, square: Vector3i) -> void:
	if index < warps.size() and not warps[index].rail:
		warps[index].merge({"x": square.x, "y": square.y << 4, "z": square.z}, true)


func place_sign(index: int, square: Vector3i) -> void:
	if index < signs.size() and not signs[index].rail:
		signs[index].merge({"x": square.x, "y": square.y << 4, "z": square.z}, true)


static func _on(row: Dictionary, at: Vector3i) -> bool: ## A place on a rail: `line, front, side`.
	return (row.rail and row.line == at.x and at.y >= row.front and at.y < row.front + row.get("front_span", 1)
		and at.z >= row.side and at.z < row.side + row.get("side_span", 1))


static func _above(row: Dictionary, at: Vector3i) -> bool: ## A place on the grid, in 20.12.
	var tile := Vector2i(at.x >> 16, at.z >> 16)
	return (not row.rail and tile.x >= row.x and tile.x < row.x + row.get("width", 1)
		and tile.y >= row.z and tile.y < row.z + row.get("length", 1))


static func _level(row: Dictionary, at: Vector3i) -> bool:
	return at.y >> 12 >= row.y - NEAR and at.y >> 12 < row.y + NEAR


func _asks(row: Dictionary) -> bool:
	return row.var == 0 or state.variable(row.var) == row.value


static func leads(warp: Dictionary) -> bool:
	return warp.zone != NOWHERE and warp.warp != NOWHERE


static func taken_by_step(warp: Dictionary) -> bool: ## `IsStepOnWarp`
	return warp.transition in [Transition.NONE, Transition.PAD, Transition.GATE]


static func faces(warp: Dictionary, way: int) -> bool: ## One walks into it that way.
	return warp.way >= 0 and Gen4Object.opposite(way) == warp.way


static func _in_door(warp: Dictionary, at: Vector3i) -> bool: ## `CheckWarpPositionMatch`: to the unit, so that no step is cut short by a door.
	var from: Vector3i = Vector3i(at.x >> 12, at.y >> 12, at.z >> 12) - Vector3i(warp.get("x", 0) << 4 | 8, warp.get("y", 0), warp.get("z", 0) << 4 | 8)
	return (not warp.rail and absi(from.y) <= NEAR and from.x >= 0 and from.x <= warp.width - 1 << 4
		and from.z >= 0 and from.z <= warp.length - 1 << 4)


func warp_at(at: Vector3i, rail: bool = false) -> int: ## `GetWarpAtPosition`, -1 for none.
	for index: int in warps.size():
		if _on(warps[index], at) if rail else _in_door(warps[index], at):
			return index
	return -1


func leads_out(at: Vector3i, way: int) -> bool: ## `GetWarpIDByPlayerPosition`: no wall is felt there.
	var ahead: Vector3i = at + Vector3i(Gen4Object.STEPS[way].x, 0, Gen4Object.STEPS[way].y) * Gen4FieldGround.TILE
	for row: Dictionary in warps:
		var mat: bool = row.transition == Transition.MAT
		var place: Vector3i = at if mat else ahead
		if _in_door(row, place) and (leads(row) if mat else faces(row, way)):
			return true
	return false


func script_at(at: Vector3i, rail: bool, way: int = -1) -> int: ## Of a trigger, -1 for none; a [param way] of -1 finds any.
	for row: Dictionary in triggers:
		var here: bool = _on(row, at) if rail else _above(row, at) and _level(row, at) and row.kind <= Gen4Object.STEPS.size() and way in [-1, row.kind - 1]
		if here and _asks(row):
			return row.script
	return -1


func trigger_at(square: Vector3i, way: int) -> bool: ## Something would happen to whoever went that way on a square.
	return script_at(Vector3i(square.x, square.y, square.z) * Gen4FieldGround.TILE, false, way) >= 0


func trigger_of(at: Vector3i, kind: Trigger, any_height: bool = false) -> Dictionary: ## The one of that kind there.
	for row: Dictionary in triggers:
		if row.kind == kind and _above(row, at) and (any_height or _level(row, at)) and _asks(row):
			return row
	return {}


static func is_on(row: Dictionary, at: Vector3i, rail: bool) -> bool: ## Whoever is there has come upon it.
	return _on(row, at) if rail else _above(row, at) and _level(row, at)


func sign_at(at: Vector3i, rail: bool, way: int, family: StringName) -> int: ## `CheckProxyEntityEvent`: its script, -1 for none.
	for row: Dictionary in signs:
		if row.kind > HIDDEN or not is_on(row, at, rail):
			continue
		if row.kind == HIDDEN:
			if not state.flag(HIDDEN_FLAGS[family] + row.script - HIDDEN_SCRIPTS):
				return row.script
		elif way in SIGN_WAYS[row.facing]:
			return row.script
	return -1


## Where in a wide warp somebody goes through it (`ZoneWarp_CalculationPositionWeightBits`): its way, its width and the
## square, for [method arrival] at the other end.
static func weight(warp: Dictionary, at: Vector3i) -> Vector3i:
	var way: int = warp.way if warp.way >= 0 else Gen4Object.Way.SOUTH
	if not warp.rail:
		if warp.width > 1:
			return Vector3i(way, warp.width, (at.x >> 16) - warp.x)
		return Vector3i(way, warp.length, (at.z >> 16) - warp.z) if warp.length > 1 else Vector3i(way, 1, 0)
	if warp.side_span > 1:
		var aside: int = at.z - warp.side
		return Vector3i(way, warp.side_span, warp.side_span - 1 - aside if warp.flip & Flip.SIDE != 0 else aside)
	if warp.front_span > 1:
		var along: int = at.y - warp.front
		return Vector3i(way, warp.front_span, warp.front_span - 1 - along if warp.flip & Flip.FRONT != 0 else along)
	return Vector3i(way, 1, 0)


static func arrival(warp: Dictionary, from: Vector3i) -> Dictionary: ## `SetupZoneWarpArrival`: `at` or `rail`, and `facing`.
	var way: int = warp.way if warp.way >= 0 else Gen4Object.Way.SOUTH
	if warp.rail:
		var along: int = _spread(from, way, warp.front_span, warp.flip) if warp.side_span <= 1 and warp.front_span > 1 else 0
		var aside: int = _spread(from, way, warp.side_span, warp.flip) if warp.side_span > 1 else 0
		return {"rail": Vector3i(warp.line, warp.front + along, warp.side + aside), "facing": way}
	var east: int = _spread(from, way, warp.width, Flip.NONE) if warp.width > 1 else 0
	var south: int = _spread(from, way, warp.length, Flip.NONE) if warp.width <= 1 and warp.length > 1 else 0
	return {"at": Vector3i(warp.x + east, warp.y >> 4, warp.z + south), "height": warp.y * Gen4Object.UNIT, "facing": way}


static func _spread(from: Vector3i, way: int, span: int, flip: Flip) -> int: ## `CalculationWarpTransferAddend`
	var width: int = from.y
	var index: int = from.z
	if width == 0:
		return 0
	if Vector2i(from.x, way) in [Vector2i(0, 3), Vector2i(1, 2), Vector2i(3, 0), Vector2i(2, 1)]:
		index = width - 1 - index
	var across: bool = from.x >= Gen4Object.Way.WEST
	if flip == Flip.BOTH or flip == Flip.FRONT and across or flip == Flip.SIDE and not across:
		index = width - 1 - index
	var half: int = width / 2
	if span != width:
		if (span - width) % 2 == 0:
			index += span / 2 - half
		elif span % 2 != 0:
			index += span / 2 - (half - 1 if index < half else half)
		else:
			index += span / 2 - half - (1 if index <= half else 0)
	return clampi(index, 0, span - 1)
