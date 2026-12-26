class_name Gen4Events
extends RefCounted
## What stands on a map: a `zone_event` member (map_header_data.c) and its init scripts. All five games share
## the layout. The rows belong to the session, whose scripts move them (`set_object_event_pos`...).

const SIGN_ROW: int = 20
const OBJECT_ROW: int = 32
const WARP_ROW: int = 12
const TRIGGER_ROW: int = 16

enum Init { NONE, FRAME, TRANSITION, RESUME, LOAD } ## INIT_SCRIPT_*
enum SignKind { FACING, WALL_SIGN, HIDDEN_ITEM } ## BG_EVENT_TYPE_*

var signs: Array[Dictionary] = [] ## `{script, kind, x, z, y, facing}`
var objects: Array[Dictionary] = [] ## `{id, gfx, movement, trainer, flag, script, facing, data, range_x, range_z, x, z, y}`
var warps: Array[Dictionary] = [] ## `{x, z, map, warp}`
var triggers: Array[Dictionary] = [] ## `{script, x, z, width, length, y, value, var}`
var init_scripts: Dictionary = {} ## [enum Init] to a script number, but FRAME to `[var, value, script]` rows.


static func parse(bytes: PackedByteArray, init_bytes: PackedByteArray = PackedByteArray()) -> Gen4Events:
	var out := Gen4Events.new()
	var at: int = 0
	at = _rows(bytes, at, SIGN_ROW, out.signs, _sign)
	at = _rows(bytes, at, OBJECT_ROW, out.objects, object_at)
	at = _rows(bytes, at, WARP_ROW, out.warps, _warp)
	_rows(bytes, at, TRIGGER_ROW, out.triggers, _trigger)
	out._read_init(init_bytes)
	return out


static func _rows(bytes: PackedByteArray, at: int, size: int, into: Array[Dictionary], reader: Callable) -> int:
	if at + 4 > bytes.size():
		return at
	var end: int = at + 4 + bytes.decode_u32(at) * size
	if end > bytes.size():
		return bytes.size()
	for row: int in range(at + 4, end, size):
		into.append(reader.call(bytes, row))
	return end


static func _sign(bytes: PackedByteArray, at: int) -> Dictionary:
	return {
		"script": bytes.decode_u16(at), "kind": bytes.decode_u16(at + 2), "x": bytes.decode_s32(at + 4), "z": bytes.decode_s32(at + 8),
		"y": bytes.decode_s32(at + 12), "facing": bytes.decode_u16(at + 16),
	}


static func object_at(bytes: PackedByteArray, at: int) -> Dictionary:
	return {
		"id": bytes.decode_u16(at), "gfx": bytes.decode_u16(at + 2), "movement": bytes.decode_u16(at + 4), "trainer": bytes.decode_u16(at + 6),
		"flag": bytes.decode_u16(at + 8), "script": bytes.decode_u16(at + 10), "facing": bytes.decode_s16(at + 12),
		"data": PackedInt32Array([bytes.decode_u16(at + 14), bytes.decode_u16(at + 16), bytes.decode_u16(at + 18)]),
		"range_x": bytes.decode_s16(at + 20), "range_z": bytes.decode_s16(at + 22), "x": bytes.decode_u16(at + 24), "z": bytes.decode_u16(at + 26),
		"y": bytes.decode_s32(at + 28),
	}


static func _warp(bytes: PackedByteArray, at: int) -> Dictionary:
	return {"x": bytes.decode_u16(at), "z": bytes.decode_u16(at + 2), "map": bytes.decode_u16(at + 4), "warp": bytes.decode_u16(at + 6)}


static func _trigger(bytes: PackedByteArray, at: int) -> Dictionary:
	return {
		"script": bytes.decode_u16(at), "x": bytes.decode_s16(at + 2), "z": bytes.decode_s16(at + 4), "width": bytes.decode_u16(at + 6),
		"length": bytes.decode_u16(at + 8), "y": bytes.decode_u16(at + 10), "value": bytes.decode_u16(at + 12), "var": bytes.decode_u16(at + 14),
	}


## script_manager.c FindMapScriptOfType and its frame table.
func _read_init(bytes: PackedByteArray) -> void:
	var at: int = 0
	while at + 5 <= bytes.size() and bytes[at] != Init.NONE:
		var kind: int = bytes[at]
		if kind == Init.FRAME:
			var rows: Array = init_scripts.get(kind, [])
			var row: int = at + 5 + bytes.decode_s32(at + 1)
			while row + 6 <= bytes.size() and bytes.decode_u16(row) != 0:
				rows.append(PackedInt32Array([bytes.decode_u16(row), bytes.decode_u16(row + 2), bytes.decode_u16(row + 4)]))
				row += 6
			init_scripts[kind] = rows
		elif not init_scripts.has(kind):
			init_scripts[kind] = bytes.decode_u16(at + 1)
		at += 5


## The object row a script names by its number; empty when the map has none.
func object(id: int) -> Dictionary:
	for row: Dictionary in objects:
		if row.id == id:
			return row
	return {}


func warp_at(x: int, z: int) -> int:
	for index: int in warps.size():
		if warps[index].x == x and warps[index].z == z:
			return index
	return -1
