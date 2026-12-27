class_name Gen5Events
extends RefCounted
## What stands in a zone: a `zone_event` member. Every row lies on the grid, in tiles with its height in units, or,
## where `rail` is on, on a rail as `{line, front, side}`. The rows belong to the session, whose scripts move them.

const SIGN_ROW: int = 20
const PERSON_ROW: int = 36
const WARP_ROW: int = 20
const TRIGGER_ROW: int = 22
const FIRST_ROW: int = 8
const BACK: int = 0xFFFF ## The zone of a warp that leads to where the player came in.

var signs: Array[Dictionary] = [] ## `{script, kind, facing, x, y, z}`
var people: Array[Dictionary] = [] ## `{id, gfx, movement, trainer, flag, script, facing, data, range_x, range_z, x, y, z}`, with y in 20.12.
var warps: Array[Dictionary] = [] ## `{zone, warp, transition, x, y, z, width, length}`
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
	var out: Dictionary = {"zone": bytes.decode_u16(at), "warp": bytes.decode_u16(at + 2), "transition": bytes[at + 5], "rail": bytes.decode_u16(at + 6) != 0}
	if out.rail:
		return out.merged(_on_rail(bytes, at + 8)).merged({"front_span": bytes.decode_u16(at + 14), "side_span": bytes.decode_u16(at + 16)})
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
