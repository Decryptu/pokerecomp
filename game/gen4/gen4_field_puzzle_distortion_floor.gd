class_name Gen4FieldPuzzleDistortionFloor
extends RefCounted
## One floor of the Distortion World as `tw_arc` has it (`DistWorldMapFile`): where it lies among the others, the
## walls one walks on, where one leaps to them, how the camera leans, and what floats there and comes and goes.
## Squares are whole tiles, heights too, counted over all the floors.

enum Kind { FLOOR, WEST, EAST, CEILING, NONE } ## Of a slab to walk on: `FLOATING_PLATFORM_KIND_*`.

const HEAD: int = 20 ## Five sizes, the first unused.
const INFO: int = 12
const SLAB: int = 20
const LEAP: int = 40
const LEAN: int = 24
const GHOST: int = 12
const TRIGGER: int = 20

var map: int = 0
var corner := Vector3i.ZERO ## Where its land begins.
var slabs: Array[Dictionary] = [] ## `{kind, squares, from, size, across}`, `squares` being a member of `tw_arc_attr`.
var leaps: Array[Dictionary] = [] ## `{way, from, size, by, turn, steps, axis, inverted, facing, kind, slab}`
var leans: Array[Dictionary] = [] ## `{from, size, angles, way, steps}`
var ghosts: Array[Dictionary] = [] ## `{group, kind, at}`
var triggers: Array[Dictionary] = [] ## `{group, way, shows, from, size}`
var shown: int = 0 ## A bit for each group that is there from the start.


static func open(files: Gen4Files, number: int) -> Gen4FieldPuzzleDistortionFloor: ## Null for a map that is none.
	var infos: PackedByteArray = files.member(&"tw_arc", 0)
	for row: int in infos.decode_u32(0) if infos.size() >= 4 else 0:
		var at: int = 4 + row * INFO
		if infos.decode_u32(at) == number:
			return parse(files.member(&"tw_arc", infos.decode_u16(at + 4) + 1), number, _square(infos, at + 6))
	return null


static func parse(bytes: PackedByteArray, number: int, place: Vector3i) -> Gen4FieldPuzzleDistortionFloor:
	var out := Gen4FieldPuzzleDistortionFloor.new()
	out.map = number
	out.corner = place
	var at: int = HEAD
	out._read(bytes, at, bytes.decode_s32(4), SLAB, out._add_slab)
	at += bytes.decode_s32(4)
	out._read(bytes, at, bytes.decode_s32(8), LEAP, out._add_leap)
	at += bytes.decode_s32(8)
	out._read(bytes, at, bytes.decode_s32(12), LEAN, out._add_lean)
	at += bytes.decode_s32(12)
	if bytes.decode_s32(16) > 0:
		out._read_ghosts(bytes, at)
	return out


static func _square(bytes: PackedByteArray, at: int) -> Vector3i:
	return Vector3i(bytes.decode_s16(at), bytes.decode_s16(at + 2), bytes.decode_s16(at + 4))


func _read(bytes: PackedByteArray, at: int, size: int, row: int, add: Callable) -> void:
	if size > 0:
		for index: int in bytes.decode_s32(at):
			add.call(bytes, at + 4 + index * row)


func _add_slab(bytes: PackedByteArray, at: int) -> void: ## `DistWorldFloatingPlatformTemplate`
	slabs.append({
		"kind": bytes.decode_s16(at), "squares": bytes.decode_u16(at + 2), "from": _square(bytes, at + 4), "size": _square(bytes, at + 10),
		"across": bytes.decode_u16(at + 16),
	})


func _add_leap(bytes: PackedByteArray, at: int) -> void: ## `DistWorldFloatingPlatformJumpPointTemplate`
	leaps.append({
		"way": bytes.decode_s16(at + 2), "from": _square(bytes, at + 8), "size": _square(bytes, at + 14), "by": _square(bytes, at + 20),
		"turn": bytes.decode_s16(at + 26), "steps": bytes.decode_s16(at + 28), "axis": bytes.decode_u16(at + 30), "inverted": bytes.decode_u16(at + 32) == 1,
		"facing": bytes.decode_s16(at + 34), "kind": bytes.decode_s16(at + 36), "slab": bytes.decode_u16(at + 38),
	})


func _add_lean(bytes: PackedByteArray, at: int) -> void: ## `DistWorldCameraAngleTemplate`
	leans.append({
		"from": _square(bytes, at), "size": _square(bytes, at + 6), "angles": _square(bytes, at + 12), "way": bytes.decode_s16(at + 18),
		"steps": bytes.decode_s32(at + 20),
	})


func _read_ghosts(bytes: PackedByteArray, at: int) -> void: ## `DistWorldGhostPropHeader` and what follows it.
	var first: int = at + 12
	shown = bytes.decode_u32(at + 8)
	for index: int in bytes.decode_s32(at):
		ghosts.append({"group": bytes.decode_u32(first), "kind": bytes.decode_u16(first + 4), "at": _square(bytes, first + 6)})
		first += GHOST
	for index: int in bytes.decode_s32(at + 4):
		triggers.append({
			"group": bytes.decode_u32(first), "way": bytes.decode_s16(first + 4), "shows": bytes.decode_s16(first + 6) != 0, "from": _square(bytes, first + 8),
			"size": _square(bytes, first + 14),
		})
		first += TRIGGER


static func holds(row: Dictionary, at: Vector3i) -> bool: ## Both ends count: `DistWorldBounds_AreCoordinatesInBounds`.
	var from: Vector3i = row.from
	var to: Vector3i = from + (row.size as Vector3i)
	return at.x >= from.x and at.y >= from.y and at.z >= from.z and at.x <= to.x and at.y <= to.y and at.z <= to.z


func slab_at(at: Vector3i, kind: int = Kind.NONE) -> int: ## The first there, of that kind if one is given; as many as there are for none.
	for index: int in slabs.size():
		if (kind == Kind.NONE or kind == slabs[index].kind) and holds(slabs[index], at):
			return index
	return slabs.size()


static func found(rows: Array[Dictionary], at: Vector3i, way: int) -> Dictionary: ## The first of [member leaps] or [member leans] for that square and way.
	for row: Dictionary in rows:
		if row.way == way and holds(row, at):
			return row
	return {}
