class_name Gen5FieldTest
extends GutTest
## What the tests of Generation 5's field share: a made-up cartridge of a room, a yard and a bridge of two rails, ten steps north then ten steps east.

const ROOM: int = 1
const BRIDGE: int = 2
const YARD: int = 3
const DOOR := Vector2i(5, 3)
const CLERK: int = 1
const RESULT: int = 0x8010
const FLAG: int = 300
const POINTS: Array[Vector3i] = [Vector3i(0, 0, 160), Vector3i(0, 0, 0), Vector3i(160, 0, 0)]
const LINES: Array[Array] = [[0, 1, Gen5Rails.Way.UP, -1, 0, 10], [1, 2, Gen5Rails.Way.RIGHT, -1, 0, 10]]
const WIDE: int = 5


class Cartridge:
	extends GameData

	var members: Dictionary = {}
	var files: Gen4Files

	func gen4_files() -> Gen4Files:
		if files == null:
			files = Gen4Files.from_members(members)
		return files

	func gen4_text(bank: int) -> PackedStringArray:
		return PackedStringArray(range(900).map(func(index: int) -> String: return "%d:%d" % [bank, index]))

	func world_map_header(_group: int, number: int) -> Dictionary:
		return Gen5ZoneHeader.parse(members[&"zone_data"][0], clampi(number, 0, YARD))


static func rail_lines() -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(28 + 4 + 3 * Gen5Rails.POINT + 2 * Gen5Rails.LINE + Gen5Rails.CAMERA)
	var at: Array[int] = [28, 32]
	at.append(at[1] + 3 * Gen5Rails.POINT)
	at.append(at[2] + 2 * Gen5Rails.LINE)
	at.append(at[3] + Gen5Rails.CAMERA)
	at.append(at[4])
	for index: int in at.size():
		bytes.encode_u32(4 + index * 4, at[index])
	bytes.encode_s32(28, 0x1000)
	var links: Array[Array] = [[[0], [Gen5Rails.Way.UP]], [[0, 1], [Gen5Rails.Way.DOWN, Gen5Rails.Way.RIGHT]], [[1], [Gen5Rails.Way.LEFT]]]
	for index: int in 3:
		var start: int = 32 + index * Gen5Rails.POINT
		for slot: int in 4:
			var there: bool = slot < (links[index][0] as Array).size()
			bytes.encode_s32(start + slot * 4, links[index][0][slot] if there else -1)
			bytes.encode_s32(start + 16 + slot * 4, links[index][1][slot] if there else 0)
			bytes.encode_s32(start + 32 + slot * 4, Gen5Rails.STEP if there else 0)
		for axis: int in 3:
			bytes.encode_s32(start + 48 + axis * 4, POINTS[index][axis] << 12)
	for index: int in 2:
		for field: int in 6:
			bytes.encode_s32(at[2] + index * Gen5Rails.LINE + field * 4, LINES[index][field])
	return bytes


static func rail_squares() -> PackedByteArray: ## Free, but for a wall on the left of the first line's fourth step.
	var bytes := PackedByteArray()
	bytes.resize(4 + 2 * (4 + WIDE * 11 * 4))
	bytes.encode_u32(0, 2)
	for index: int in 2:
		var start: int = 4 + index * (4 + WIDE * 11 * 4)
		bytes.encode_u16(start, WIDE)
		bytes.encode_u16(start + 2, 11)
	bytes.encode_u32(8 + (WIDE * 4 + 1) * 4, 1 << 16)
	return bytes


static func land() -> PackedByteArray: ## A block of flat ground inside a wall, 12 squares wide, with the door in a wall of its own.
	var squares: Array = [0]
	for z: int in 32:
		for x: int in 32:
			var free: bool = x > 0 and x < 12 and z > 0 and z < 12 and Vector2i(x, z) != DOOR
			squares.append_array([0, 0 if free else Gen5FieldTiles.Flag.WALL << 16])
	var ground: PackedByteArray = Gen4FieldTest.bytes_of(squares, 4)
	return Gen4FieldTest.bytes_of([Gen5Land.GROUND, 1]) + Gen4FieldTest.bytes_of([20, 20, 20 + ground.size(), 24 + ground.size()], 4) + ground \
			+ Gen4FieldTest.bytes_of([0], 4)


static func matrix(cells: Array) -> PackedByteArray:
	return Gen4FieldTest.bytes_of([0, 0, cells.size(), 1]) + Gen4FieldTest.bytes_of(cells, 4)


static func events(people: Array = [], warps: Array = [], triggers: Array = []) -> PackedByteArray: ## Rows of halfwords, as the cartridge orders them.
	var out := PackedByteArray([0, 0, 0, 0, 0, people.size(), warps.size(), triggers.size()])
	for row: Array in people + warps + triggers:
		out.append_array(Gen4FieldTest.bytes_of(row))
	return out


static func person(id: int, at: Vector2i, script: int, look: int = 10, data: Array = [0, 0, 0]) -> Array:
	return [id, look, 0, 0, 0, script, Gen4Object.Way.SOUTH] + data + [0, 0, 0, 0, at.x, at.y, 0, 0]


static func warp(at: Vector2i, zone: int, number: int, transition: Gen5Events.Transition) -> Array: ## One that faces south.
	return [zone, number, transition << 8 | Gen4Object.Way.SOUTH + 1, 0, at.x << 4 | 8, 0, at.y << 4 | 8, 1, 1, 0]


static func trigger(at: Vector2i, script: int, variable: int = 0, value: int = 0) -> Array:
	return [script, value, variable, Gen5Events.Trigger.STEP, 0, at.x, at.y, 1, 1, 0, 0]


static func written(family: StringName, scripts: Array) -> PackedByteArray:
	return Gen4FieldTest.compiled(Gen5Script.of(family, ROOM), scripts)


static func header(zone: int) -> PackedByteArray:
	var out: PackedByteArray = Gen4FieldTest.bytes_of([0, 0, zone, zone * 2, zone * 2 + 1, zone, 0, 0, 0, 0, Gen5ZoneHeader.NO_ENCOUNTERS, zone, zone, zone, 0, 0xC00, 0xFFFF])
	out.resize(Gen5ZoneHeader.SIZE)
	return out


static func looks() -> PackedByteArray: ## One square large, whatever they are.
	var out: PackedByteArray = Gen4FieldTest.bytes_of([11, 0])
	for code: int in 11:
		var row: PackedByteArray = Gen4FieldTest.bytes_of([code])
		row.resize(Gen5ActorLooks.ROW)
		out.append_array(row)
	return out


static func camera() -> PackedByteArray:
	return Gen4FieldTest.bytes_of([0x10D000, -0x2A00, 0, 0, 0x5C10000, 0x1000, 0x400000, 1, 0, 0, 0], 4)


## The room's [param scripts], those that begin by themselves as `[when, number]`, and what stands in it; the yard has the way [param back].
static func cartridge(id: StringName, scripts: Array, by_themselves: Array = [], in_room: PackedByteArray = events(),
		back: Gen5Events.Transition = Gen5Events.Transition.DOOR) -> Cartridge:
	var out := Cartridge.new()
	out.id = id
	out.generation = 5
	var family: StringName = Gen5Layout.family(id)
	var none: PackedByteArray = written(family, [[["end"]]])
	var starts: Array = []
	for row: Array in by_themselves:
		starts += [row[0], row[1], 0]
	var init: PackedByteArray = Gen4FieldTest.bytes_of(starts + [0, 0, 0])
	var quiet: PackedByteArray = Gen4FieldTest.bytes_of([0, 0, 0])
	var zones := PackedByteArray()
	for zone: int in YARD + 1:
		zones.append_array(header(zone))
	var yard: PackedByteArray = events([], [warp(DOOR, ROOM, 0, back)])
	out.members = {
		&"zone_data": [zones], &"map_matrix": [matrix([-1]), matrix([0]), matrix([-1]), matrix([0])], &"land_data": [land()],
		&"scr_seq": [none, quiet, written(family, scripts), init, none, quiet, none, quiet], &"zone_event": [events(), in_room, events(), yard],
		&"table/map_types": [Gen4FieldTest.bytes_of([32 << 16] + range(17).map(func(_index: int) -> int: return 0), 4)],
		&"table/terrain_slopes": [Gen4FieldTest.bytes_of([0, 0x1000, 0])], &"table/terrain_offsets": [Gen4FieldTest.bytes_of([0], 4)],
		&"mm_list": [looks()], &"field_camera_default": [camera()],
		&"table/season_hours": [PackedByteArray([5, 10, 17, 20, 0, 4, 9, 19, 21, 0, 6, 10, 17, 20, 0, 7, 11, 17, 19, 0])],
		&"table/zone_rails": [Gen4FieldTest.bytes_of([BRIDGE])], &"rail_headers": [Gen4FieldTest.bytes_of([0, 0xFFFF])], &"rail_data": [rail_lines(), rail_squares()],
	}
	return out


static func field(from: GameData, at: Vector2i = Vector2i(5, 6), zone: int = ROOM) -> Gen5Field:
	var state := Gen5State.new(from.id)
	state.place = {"map": zone, "x": at.x, "y": 0, "z": at.y, "facing": Gen4Object.Way.SOUTH}
	return opened(from, state)


static func opened(from: GameData, state: Gen4State) -> Gen5Field:
	var out := Gen5Field.new(from, state)
	out.sounding = func(_kind: StringName) -> bool: return false
	out.begin()
	Gen4FieldTest.run(out)
	return out


static func again(from: GameData, was: Gen5Field) -> Gen5Field: ## Saved, switched off and gone on with.
	was.store()
	return opened(from, Gen5State.from_dict(JSON.parse_string(JSON.stringify(was.state.to_dict()))))
