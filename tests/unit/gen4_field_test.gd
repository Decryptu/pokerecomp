class_name Gen4FieldTest
extends GutTest # What the field's tests share: a cartridge of two rooms, whose scripts are written with the commands' names.

const ROOM: int = 1
const YARD: int = 3 # 2 is the Underground in every Sinnoh game.
const SCRIPTS: int = 5 # The room's member of `scr_seq`.
const WALL: int = 0x8000
const GRASS: int = 0x02
const DOOR := Vector2i(5, 9)
const CLERK: int = 1
const RESULT: int = 0x800C
const FLAG: int = 300
const MATE: int = 25


class Cartridge:
	extends GameData

	var members: Dictionary = {}
	var homes: int = -1 # The member of `enc_data` its maps share.
	var files: Gen4Files

	func gen4_files() -> Gen4Files:
		if files == null:
			files = Gen4Files.from_members(members)
		return files

	func gen4_text(bank: int) -> PackedStringArray:
		return PackedStringArray(range(900).map(func(index: int) -> String: return "%d:%d" % [bank, index]))

	func map_count() -> int:
		return YARD + 1

	func world_map_header(_group: int, number: int) -> Dictionary:
		number = ROOM if number == Gen4Field.STARTS[&"platinum"][0][0] else number # A new game wakes up in the first room.
		if number < 0 or number > YARD:
			return {}
		var header: Dictionary = {
			"area": 0, "models": 0, "matrix": number, "scripts": SCRIPTS + number - 1, "init_scripts": 0, "messages": 40 + number, "day_music": 1000 + number, "night_music": 1000 + number,
			"encounters": homes, "events": number, "label": number, "label_window": 0, "weather": 0, "camera": 0, "type": 0, "battle_bg": 0, "bike": true, "running": true,
			"escape_rope": false, "fly": false, "follow": Gen4FieldFollower.Mode.ANY, "kanto": false, "mom_call": 0, "calls_out": true, "calls_in": true, "radio": true,
		}
		return header.merged({"world_x": 7, "world_y": 2}) if id == RomRegistry.HEARTGOLD else header


static func bytes_of(words: Array, width: int = 2) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(words.size() * width)
	for index: int in words.size():
		if width == 2:
			out.encode_u16(index * 2, int(words[index]) & 0xFFFF)
		else:
			out.encode_s32(index * 4, int(words[index]))
	return out


static func land(marks: Dictionary = {}) -> PackedByteArray: # One block of flat ground inside a wall, 12 squares wide; [param marks] are other squares.
	var squares: Array = []
	for z: int in 32:
		for x: int in 32:
			squares.append(marks.get(Vector2i(x, z), 0 if x > 0 and x < 12 and z > 0 and z < 12 else WALL))
	var plates: PackedByteArray = heights([[-0x100000, -0x100000, 0x100000, 0x100000, 0]])
	var runs: PackedByteArray = bytes_of(squares)
	return bytes_of([runs.size(), 0, 0, plates.size()], 4) + runs + plates


static func heights(floors: Array) -> PackedByteArray: # Level plates `[x, z, x, z, height]` in the later format, in one strip.
	var points: Array = []
	var constants: Array = []
	var plates: Array = []
	for row: Array in floors:
		plates += [points.size() / 2, points.size() / 2 + 1, 0, constants.size()]
		points += row.slice(0, 4)
		constants.append(-int(row[4]))
	return "BDHC".to_ascii_buffer() + bytes_of([points.size() / 2, 1, constants.size(), floors.size(), 1, floors.size()]) + bytes_of(points + [0, 0x1000, 0] + constants, 4) \
			+ bytes_of(plates) + bytes_of([0x7FFFFFFF], 4) + bytes_of([floors.size(), 0] + range(floors.size()))


static func events(objects: Array, warps: Array, triggers: Array = [], signs: Array = []) -> PackedByteArray: # Rows of plain numbers, as the cartridge orders them.
	var out := PackedByteArray()
	for rows: Array in [signs, objects, warps, triggers]:
		out.append_array(bytes_of([rows.size()], 4))
		for row: Array in rows:
			out.append_array(bytes_of(row))
	return out


static func person(id: int, at: Vector2i, script: int, movement: int = 0) -> Array:
	return [id, 10, movement, 0, 0, script, 1, 0, 0, 0, 0, 0, at.x, at.y, 0, 0]


static func written(family: StringName, scripts: Array) -> PackedByteArray:
	return compiled(Gen4Script.of(family), scripts)


static func compiled(table: NdsScript, scripts: Array) -> PackedByteArray: # Each script is rows of a command's name and its operands, or `"label:"`; an operand of kind `o` is a label.
	var code := PackedByteArray()
	var places: Dictionary = {}
	var holes: Array = []
	var starts: Array[int] = []
	for script: Array in scripts:
		starts.append(code.size())
		for row: Array in script:
			if String(row[0]).ends_with(":"):
				places[String(row[0]).trim_suffix(":")] = code.size()
				continue
			if row[0] == "steps":
				code.append_array(bytes_of(row.slice(1) + [NdsScript.MOVEMENT_END, 0]))
				continue
			var opcode: int = table.names.find(row[0])
			code.append_array(bytes_of([opcode]))
			var kinds: String = table.kinds(opcode, int(row[1]) if row.size() > 1 and table.layouts[opcode].ends_with("*") else 0)
			for index: int in kinds.length():
				if kinds[index] == "o":
					holes.append([code.size(), row[index + 1]])
				var operand := PackedByteArray()
				operand.resize(4)
				operand.encode_s32(0, 0 if kinds[index] == "o" else int(row[index + 1]))
				code.append_array(operand.slice(0, NdsScript.WIDTHS[kinds[index]]))
	for hole: Array in holes:
		code.encode_s32(hole[0], places[hole[1]] - hole[0] - 4)
	var head: Array = []
	for index: int in starts.size():
		head.append((starts.size() - index - 1) * 4 + 2 + starts[index])
	return bytes_of(head, 4) + bytes_of([NdsScript.ENTRIES_END]) + code


static func cartridge(id: StringName, scripts: Array, objects: Array = [], triggers: Array = [], marks: Dictionary = {}) -> Cartridge:
	var out := Cartridge.new()
	out.id = id
	out.generation = 4
	var family: StringName = Gen4Layout.family(id)
	var world := PackedByteArray([30, 30, 0, 1, 0])
	world.resize(5 + 900 * 3)
	var room := PackedByteArray([1, 1, 0, 0, 0, 0, 0])
	var yard := PackedByteArray([1, 1, 0, 0, 0, 1, 0])
	var one: PackedByteArray = written(family, [[["end"]]])
	var members: Array = range(8).map(func(_index: int) -> PackedByteArray: return one)
	members[0] = PackedByteArray([0, 0, 0, 0])
	members[SCRIPTS] = written(family, scripts)
	var tiles := PackedByteArray()
	tiles.resize(256)
	tiles[GRASS] = Gen4FieldTiles.FLAG_WILD
	var forms := PackedByteArray()
	forms.resize(1000)
	out.members = {
		&"map_matrix": [world, room, room, yard], &"land_data": [land(marks), land()], &"scr_seq": members, &"table/tile_flags": [tiles],
		&"zone_event": [events([], []), events(objects, [[DOOR.x, DOOR.y, YARD, 0, 0, 0]], triggers), events([], []), events([], [[3, 3, ROOM, 0, 0, 0]])],
		&"table/follower_forms": [forms], &"table/follower_females": [forms], &"table/follower_models": [forms], &"tp_param": [PackedByteArray([0, 0, 0, 0])],
	}
	return out


static func field(from: Cartridge, at: Vector2i = Vector2i(5, 5), state: Gen4State = null) -> Gen4Field:
	if state == null:
		state = Gen4State.new(from.id)
		state.place = {"map": ROOM, "x": at.x, "y": 0, "z": at.y, "facing": Gen4Object.Way.SOUTH}
	var out := Gen4Field.new(from, state)
	out.sounding = func(_kind: StringName) -> bool: return false
	out.begin()
	run(out)
	return out


static func run(on: NdsField, answers: Array = [], limit: int = 600) -> Array[Dictionary]: # Until the player may walk; everything asked for, answered from [param answers] in turn, then with null.
	var out: Array[Dictionary] = []
	var pad := Gen4Pad.new()
	for frame: int in limit:
		on.step(pad)
		out.append_array(on.take())
		if on.asking:
			on.answer(answers.pop_front() if not answers.is_empty() else null)
		elif on.idle() and on.player.body.finished() and not on.fading():
			break
	return out


static func walk(on: NdsField, button: int, frames: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var held: Array[int] = [button]
	var pressed: Array[int] = [button]
	for frame: int in frames:
		on.step(Gen4Pad.new().step(held, pressed))
		pressed = []
		out.append_array(on.take())
	return out


static func kinds(rows: Array[Dictionary]) -> Array:
	return rows.map(func(row: Dictionary) -> String: return row.kind)
