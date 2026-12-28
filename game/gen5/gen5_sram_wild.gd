class_name Gen5SramWild
extends RefCounted
## What a Generation 5 save keeps of the wild: who roams, where many appear, the repellent, N's friends and the boulders that fell.

const ROAMER: int = 0x14
const ROAMERS_AT: int = 4
const ROUTES_AT: int = 0x2C
const MOODS_AT: int = 0x2E
const ROAMING: Dictionary = {"nature": [2, 1], "personality": [8, 4], "hp": [0xE, 2], "status": [0x11, 1]}
const IVS_AT: int = 4
const IVS: int = 6
const NO_ZONE: int = 0xFFFF
const SWARM_AT: Dictionary[StringName, int] = {Gen5Layout.FIRST: 0x30, Gen5Layout.SECOND: 0x2C}
const REPEL_ITEM_AT: int = 0x2E
const FRIENDS_AT: int = 0x30
const FRIENDS: int = 16
const BOULDER_ROW: int = 8 ## The zone, the number there and the place in the list.
const NOWHERE: int = 0x7FFF
const NO_POINT: int = 0xFFFFFFFF
const AXES: int = 3

var _parts: Gen5SramParts
var _block: Gen5SramBlock
var _writing: bool


func _init(parts: Gen5SramParts) -> void:
	_parts = parts
	_block = parts.block("wild")
	_writing = parts.writing


func run(row: Dictionary) -> void:
	var field: Dictionary = row["extra"]["field"]
	var swarm_at: int = SWARM_AT[_parts.family]
	_block.fields(field, {"swarm": [swarm_at, 1], "repel": [swarm_at + 1, 1]}, 0)
	if _parts.later:
		_block.fields(field, {"repel_item": [REPEL_ITEM_AT, 2]}, 0)
		_block.marks(field, "n_caught", FRIENDS_AT, FRIENDS)
	else:
		_roamers(field.get_or_add("roamers", {}))
	_boulders(field.get_or_add("boulders", {}))


func _roamers(kept: Dictionary) -> void:
	for which: int in Gen5FieldRoamers.WHO.size():
		var at: int = ROAMERS_AT + which * ROAMER
		if not _writing:
			if _block.bytes[MOODS_AT + which] != Gen5FieldRoamers.Mood.ASLEEP:
				var packed: int = _block.peek(at + IVS_AT, 4)
				var row: Dictionary = {"mood": _block.bytes[MOODS_AT + which], "at": _block.bytes[ROUTES_AT + which],
					"ivs": range(IVS).map(func(stat: int) -> int: return packed >> stat * 5 & 0x1F)}
				_block.fields(row, ROAMING, at)
				kept[str(which)] = row
		elif kept.has(str(which)):
			_send_out(kept[str(which)], which, at)


func _send_out(row: Dictionary, which: int, at: int) -> void:
	_block.put(MOODS_AT + which, 1, row["mood"])
	var awake: bool = int(row["mood"]) == Gen5FieldRoamers.Mood.AWAKE
	_block.put(ROUTES_AT + which, 1, int(row["at"]) if awake else Gen5FieldRoamers.NOWHERE)
	if not awake:
		return
	var packed: int = 0
	for stat: int in IVS:
		packed |= int(row["ivs"][stat]) << stat * 5
	_block.fields(row, ROAMING, at)
	_block.put(at + IVS_AT, 4, packed)
	_block.put(at, 2, Gen5FieldRoamers.ROUTES[int(row["at"])] if int(row["at"]) < Gen5FieldRoamers.ROUTES.size() else NO_ZONE)
	_block.put(at + 0xC, 2, row.get("species", Gen5FieldRoamers.WHO[which]))
	_block.put(at + 0x10, 1, row.get("level", Gen5FieldRoamers.LEVEL))
	_block.put(at + 0x12, 2, 0x101)


func _boulders(kept: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("boulders")
	var rows: PackedByteArray = Gen5Tables.of(_parts.data.gen4_files(), &"boulders")
	for at: int in range(0, rows.size(), BOULDER_ROW):
		var name: String = "%d:%d" % [rows.decode_u16(at), rows.decode_u16(at + 2)]
		var held: Array = _lies(block, rows, at)
		if not _writing:
			if not held.is_empty():
				kept[name] = held
			continue
		var now: Array = (kept.get(name, []) as Array).map(func(part: Variant) -> int: return int(part))
		if now != held:
			_lay(block, rows.decode_u16(at + 4), now)


func _lies(block: Gen5SramBlock, rows: PackedByteArray, at: int) -> Array: ## Where, to the sixteenth of a unit; nowhere for one that stands. The sequels keep the square alone.
	var slot: int = rows.decode_u16(at + 4)
	if not _parts.later:
		return [] if block.peek(slot * 12, 4) == NO_POINT else range(AXES).map(func(axis: int) -> int: return block.bytes.decode_s32(slot * 12 + axis * 4))
	var many: int = block.bytes.size() / AXES / 2
	var square: Array = range(AXES).map(func(axis: int) -> int: return block.bytes.decode_s16((many * axis + slot) * 2))
	if square.all(func(part: int) -> bool: return part == NOWHERE):
		return []
	var sunk: int = Gen5FieldPushing.DEPTHS[int(_look(rows.decode_u16(at), rows.decode_u16(at + 2)) != Gen5FieldPushing.BOULDERS[0])]
	return [Gen4FieldGround.centre(square[0]), (square[1] + (1 if square[1] <= 0 else 2) << 16) - sunk * Gen4Object.UNIT, Gen4FieldGround.centre(square[2])]


func _look(zone: int, id: int) -> int:
	var events: int = int(_parts.data.world_map_header(0, zone)["events"])
	for person: Dictionary in Gen5Events.parse(_parts.data.gen4_files().member(&"zone_event", events)).people:
		if int(person["id"]) == id:
			return person["gfx"]
	return Gen5FieldPushing.BOULDERS[0]


func _lay(block: Gen5SramBlock, slot: int, at: Array) -> void:
	var many: int = block.bytes.size() / AXES / 2
	for axis: int in AXES:
		if _parts.later:
			block.put((many * axis + slot) * 2, 2, int(at[axis]) / 0x10000 if not at.is_empty() else NOWHERE)
		else:
			block.put(slot * 12 + axis * 4, 4, int(at[axis]) if not at.is_empty() else NO_POINT)
