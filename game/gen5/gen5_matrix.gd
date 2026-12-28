class_name Gen5Matrix
extends Gen4Matrix
## A `map_matrix` member with the changes that `map_replace` asks for: by season, by version, or after an event.

const NO_CELL: int = 0xFFFFFFFF
const ROW: int = 16
const FIRST_EVENT: int = 3 ## The rows that wait for a variable name its event from here on.
const EVENT_VARS: int = 0x4031
const EVENT_MARKS: Array[int] = [0x1220, 0x224, 0x206, 0x1209, 0x316, 0x1227, 0x830, 0x408, 0x120, 0x1028]


static func parse(bytes: PackedByteArray) -> Gen5Matrix:
	var out := Gen5Matrix.new()
	if bytes.size() < 8:
		return out
	out.width = bytes.decode_u16(4)
	out.height = bytes.decode_u16(6)
	var cells: int = out.width * out.height
	for index: int in cells:
		var member: int = bytes.decode_u32(8 + index * 4)
		out.lands.append(NO_LAND if member == NO_CELL else member)
	if bytes.decode_u16(0) == 1:
		for index: int in cells:
			out.headers.append(bytes.decode_u32(8 + (cells + index) * 4))
	return out


static func of(files: Gen4Files, number: int, season: int, white: bool, state: Gen4State) -> Gen5Matrix:
	var rows: PackedByteArray = files.member(&"map_replace", 0)
	var swaps: Array[Vector2i] = []
	for at: int in range(0, rows.size() - ROW + 1, ROW):
		if rows.decode_u16(at) != number:
			continue
		var choice: int = _choice(rows[at + 3], season, white, state)
		var swap := Vector2i(rows.decode_u16(at + 4), rows.decode_u16(at + 4 + choice * 2))
		if swap.x != swap.y and rows[at + 2] == 0:
			swaps.append(swap)
		elif swap.x != swap.y and rows[at + 2] == 1:
			number = swap.y
	var out: Gen5Matrix = parse(files.member(&"map_matrix", number))
	for swap: Vector2i in swaps:
		for index: int in out.lands.size():
			if out.lands[index] == swap.x:
				out.lands[index] = swap.y
	return out


static func changes(files: Gen4Files, number: int) -> bool:
	var rows: PackedByteArray = files.member(&"map_replace", 0)
	return range(0, rows.size() - ROW + 1, ROW).any(func(at: int) -> bool: return rows.decode_u16(at) == number and rows[at + 3] >= FIRST_EVENT)


static func _choice(condition: int, season: int, white: bool, state: Gen4State) -> int:
	match condition:
		0:
			return season
		1:
			return int(white)
		2:
			return season + 1 if white else 0
	return int(is_marked(state, condition - FIRST_EVENT))


static func is_marked(state: Gen4State, event: int) -> bool: ## `GameData_IsMapReplaceEventSet`
	return event < EVENT_MARKS.size() and state.variable(EVENT_VARS + event) == EVENT_MARKS[event]


static func mark(state: Gen4State, event: int, on: bool) -> void: ## `GameData_SetEventMapReplace`
	if event < EVENT_MARKS.size():
		state.set_variable(EVENT_VARS + event, EVENT_MARKS[event] if on else 0)


func header(block_x: int, block_z: int, otherwise: int) -> int:
	var at: int = cell(block_x, block_z)
	return headers[at] if at >= 0 and not headers.is_empty() and headers[at] != NO_CELL else otherwise
