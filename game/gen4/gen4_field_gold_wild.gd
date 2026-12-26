class_name Gen4FieldGoldWild
extends Gen4FieldWild
## HeartGold and SoulSilver's wild Pokémon (`encounter_check.c`, `headbutt.c`): other tables, the radio's sounds,
## rocks, trees, and the abilities that Sinnoh got wrong set right.

const GOLD_NO_TABLE: int = 0xFF
const RATES: Dictionary[int, int] = {Kind.GRASS: 0, Kind.WATER: 1, Kind.ROCK: 2, Kind.OLD_ROD: 3, Kind.GOOD_ROD: 4, Kind.SUPER_ROD: 5}
const LEVELS: int = 8
const HOURS: Array[int] = [0x14, 0x2C, 0x2C, 0x44, 0x44] ## By [enum Gen4FieldClock.Part].
const RADIO: Dictionary[StringName, int] = {&"hoenn": 0x5C, &"sinnoh": 0x60} ## Where its two species are.
const RADIO_SLOT: int = 2 ## The first of the four they share.
const ROWS: Dictionary[int, Array] = { ## Where the rows begin, and what a draw stays below for each.
	Kind.WATER: [0x64, [60, 90, 95, 99, 100]], Kind.ROCK: [0x78, [80, 100]], Kind.OLD_ROD: [0x80, [40, 70, 85, 95, 100]],
	Kind.GOOD_ROD: [0x94, [40, 70, 85, 95, 100]], Kind.SUPER_ROD: [0xA8, [40, 70, 85, 95, 100]],
}
const LAND_SWARM: int = 0xBC
const WATER_SWARM: int = 0xBE
const NIGHT_FISH: int = 0xC0
const FISH_SWARM: int = 0xC2
const NIGHT_SLOTS: Dictionary[int, int] = {Kind.GOOD_ROD: 3, Kind.SUPER_ROD: 1}
const SWARM_SLOTS: Dictionary[int, Array] = {Kind.OLD_ROD: [2], Kind.GOOD_ROD: [0, 2, 3], Kind.SUPER_ROD: [0, 1, 2, 3, 4]}
const GOLD_SWARMS: int = 20
const TREE_ODDS: Array[int] = [50, 65, 80, 90, 95, 100]
const TREE_LISTS: Dictionary[String, int] = {"common": 4, "rare": 28, "secret": 52} ## In a map's member.
const TREE_KINDS: Dictionary[String, String] = {"C": "common", "R": "rare", "S": "secret"}
const TREE_SQUARES: int = 76
## Which trees have somebody, by how many the map has and the last digit of the Trainer ID.
const TREES: Dictionary[int, Array] = {
	1: ["C", "R", "C", "R", "C", "R", "C", "R", "C", "R"], 2: ["CR", "RC", "CR", "RC", "CR", "RC", "CR", "RC", "CR", "RC"],
	3: ["CR-", "C-R", "RC-", "R-C", "-CR", "-RC", "CR-", "C-R", "RC-", "R-C"],
	4: ["-CCR", "R-CC", "RR-C", "CRR-", "CCRR", "-CRC", "R-CR", "CR-C", "RCR-", "CRCR"],
	5: ["-CCRR", "R-CCR", "RR-CC", "CRR-C", "CCRR-", "-CRCR", "R-CRC", "CR-CR", "RCR-C", "CRCR-"],
}
const PUZZLES: Array[Array] = [[0x977, 0, 9], [0x978, 17, 21], [0x979, 10, 16], [0x97A, 22, 25]] ## A flag of the Ruins, and the letters it lets out.
const HALLS: Array[int] = [490, 491]
const MARKS: Array[int] = [26, 27]
const LETTERS_IN_ALL: int = 28
const FOLLOWER_HELP: Array[Vector2i] = [Vector2i(250, 50), Vector2i(200, 40), Vector2i(150, 30), Vector2i(100, 20)]


func rate(kind: int) -> int:
	var bytes: PackedByteArray = table()
	if bytes.is_empty():
		return 0
	var out: int = bytes[RATES[kind]]
	if kind < Kind.OLD_ROD or kind > Kind.SUPER_ROD or out == 0:
		return out
	if ability() in [Ability.STICKY_HOLD, Ability.SUCTION_CUPS]:
		out *= 2
	if _field.crowd.find(Gen4Object.MATE) != null:
		for step: Vector2i in FOLLOWER_HELP:
			if int(lead().friendship) >= step.x:
				return mini(out + step.y, 100)
	return mini(out, 100)


func draw(kind: int, held_back: bool = true) -> Dictionary:
	if not _field.state.flag(Gen4FieldFlags.SAFARI):
		return super(kind, held_back)
	method = METHODS[kind]
	var rows: Array[Vector2i] = Gen4FieldSafari.rows(_field, kind) # `FieldSystem_GenerateSafariEncounter`
	var slot: int = drawn_to(rows)
	if slot < 0:
		slot = _field.state.random.next() % rows.size()
	return _replaced(made(rows[strongest(rows, slot) if kind == Kind.GRASS else slot], held_back), held_back)


func land_rows(map: int = _field.map) -> Array[Vector2i]:
	var bytes: PackedByteArray = table(map)
	var at: int = HOURS[_field.clock.part()]
	var out: Array[Vector2i] = []
	for slot: int in GRASS_ODDS.size():
		out.append(Vector2i(bytes.decode_u16(at + slot * 2), bytes[LEVELS + slot]))
	var sounds: int = RADIO.get(StringName(str(_field.memory.get("radio", ""))), 0)
	if sounds != 0:
		for index: int in 4:
			out[RADIO_SLOT + index].x = bytes.decode_u16(sounds + index / 2 * 2)
	if _swarm_kind() == 0:
		out[0].x = bytes.decode_u16(LAND_SWARM)
		out[1].x = bytes.decode_u16(LAND_SWARM)
	return out


func swarm_species() -> int:
	var bytes: PackedByteArray = table(swarm_map())
	return bytes.decode_u16(LAND_SWARM) if not bytes.is_empty() else 0


func swarm_map() -> int:
	return _field.files.member(&"table/swarm_maps").decode_u16(_field.clock.daily_number() % GOLD_SWARMS * 4)


func _swarm_kind() -> int: ## 0 on land, 1 in the water, 2 for the rod, -1 for no swarm here.
	return _field.files.member(&"table/swarm_maps").decode_u16(_field.clock.daily_number() % GOLD_SWARMS * 4 + 2) if swarming() else -1


func water_rows(kind: int) -> Array[Vector3i]:
	var bytes: PackedByteArray = table()
	var out: Array[Vector3i] = []
	for slot: int in ROWS[kind][1].size():
		var at: int = int(ROWS[kind][0]) + slot * 4
		out.append(Vector3i(bytes.decode_u16(at + 2), bytes[at], bytes[at + 1]))
	if kind == Kind.WATER and _swarm_kind() == 1:
		out[0].x = bytes.decode_u16(WATER_SWARM)
	if NIGHT_SLOTS.has(kind) and _field.clock.night():
		out[NIGHT_SLOTS[kind]].x = bytes.decode_u16(NIGHT_FISH)
	if SWARM_SLOTS.has(kind) and _swarm_kind() == 2:
		for slot: int in SWARM_SLOTS[kind]:
			out[slot].x = bytes.decode_u16(FISH_SWARM)
	return out


func _in_water(kind: int) -> Vector2i:
	return _of_ranges(water_rows(kind), Array(ROWS[kind][1], TYPE_INT, &"", null))


func _of_ranges(rows: Array[Vector3i], odds: Array[int]) -> Vector2i:
	var plain: Array[Vector2i] = []
	for row: Vector3i in rows:
		plain.append(Vector2i(row.x, row.y))
	var slot: int = drawn_to(plain)
	return level_between(rows[slot if slot >= 0 else slot_of(odds)])


func made(row: Vector2i, held_back: bool) -> Dictionary: ## Unown stay away until a puzzle of the Ruins is solved.
	if row.x == UNOWN and letters().is_empty():
		return {}
	return super(row, held_back)


func letters() -> Array[int]:
	if _field.map == HALLS[0] or _field.map == HALLS[1]:
		return MARKS
	var out: Array[int] = []
	for puzzle: Array in PUZZLES:
		if _field.state.flag(puzzle[0]):
			for letter: int in range(puzzle[1], int(puzzle[2]) + 1):
				out.append(letter)
	return out


func form_of(species: int) -> int:
	if species != UNOWN:
		return 0
	var here: Array[int] = letters()
	if here.is_empty():
		return _field.below(LETTERS_IN_ALL)
	var missing: Array[int] = here.filter(func(letter: int) -> bool: return not _field.knows_letter(letter))
	if _field.memory.get("radio", "") == "unown" and not missing.is_empty() and _field.below(100) < 50:
		here = missing
	return here[_field.below(here.size())]


func from_tree(x: int, z: int) -> Dictionary: ## `Task_TryHeadbuttEncounter`: whoever falls out of the tree on that square.
	var bytes: PackedByteArray = _field.files.member(&"headbutt", _field.map)
	if bytes.size() < TREE_SQUARES:
		return {}
	var tree: String = _tree(bytes, x, z)
	if not TREE_KINDS.has(tree):
		return {}
	var rows: Array[Vector3i] = []
	var odds: Array[int] = []
	for row: Dictionary in _field.data.treemon_set(_field.map)[TREE_KINDS[tree]]:
		rows.append(Vector3i(row["species"], row["min_level"], row["max_level"]))
		odds.append(int(row["percent"]) + (odds[-1] if not odds.is_empty() else 0))
	method = METHODS[Kind.TREE]
	return _replaced(made(_of_ranges(rows, odds), false), false)


func from_contest(held_back: bool) -> Dictionary: ## `FieldSystem_GenerateBugContestEncounter_Internal`
	method = METHODS[Kind.CONTEST]
	var row: Vector2i = _field.contest.somebody()
	return _replaced(create(row.x, row.y), held_back) if not (held_back and repelled(row.y)) else {}


func _tree(bytes: PackedByteArray, x: int, z: int) -> String: ## Each tree has six squares; the secret ones follow the others.
	var regular: int = bytes.decode_u16(0)
	for square: int in (regular + bytes.decode_u16(2)) * 6:
		var at: int = TREE_SQUARES + square * 4
		if bytes.decode_s16(at) != x or bytes.decode_s16(at + 2) != z:
			continue
		if square >= regular * 6:
			return "S"
		var row: String = TREES[clampi(regular, 1, 5)][_field.state.trainer_id % 10]
		return row[square / 6 % row.length()]
	return ""
