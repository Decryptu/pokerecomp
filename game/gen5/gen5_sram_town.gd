class_name Gen5SramTown
extends RefCounted
## Black City or White Forest in a Generation 5 save, and the teams of the Hall of Fame, which the flash keeps beside the journey.

const FOREST_AT: int = 2
const OWNER_AT: int = 4
const RESIDENTS_AT: int = 8
const GONE_AT: int = 0xF8
const RESIDENT: int = 0x18
const HOST_NAME: int = 8
const GIFTS_AT: int = 0x1E8
const NO_GIFT: int = 0xFFFF
const TALLY: Dictionary = {"counter": [0x1FC, 2], "goal": [0x1FE, 2]}
const HALL: int = 0x155C
const TEAM: int = 0x16C
const TEAMS: int = 15
const MEMBERS: int = 6
const MEMBER: int = 0x3C
const MEMBER_FIELDS: Dictionary = {"species": [0, 2], "level": [2, 1], "personality": [4, 4], "ot_id": [8, 4]}
const NICKNAME_AT: int = 0xC
const NICKNAME: int = 11
const TRAINER_AT: int = 0x22
const TRAINER: int = 8
const MOVES_AT: int = 0x32
const MOVES: int = 4
const DATE_AT: int = 0x168
const NEXT_AT: int = 0x1554
const COUNT_AT: int = 0x1558

var _parts: Gen5SramParts
var _writing: bool


func _init(parts: Gen5SramParts) -> void:
	_parts = parts
	_writing = parts.writing


func run(row: Dictionary) -> void:
	var extra: Dictionary = row["extra"]
	if not _parts.later and (not _writing or extra.has(Gen5City.RECORD)):
		_city(extra.get_or_add(Gen5City.RECORD, {}), row)
	_hall(extra)
	if not _parts.later:
		_first_team(extra)


func _city(kept: Dictionary, row: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("city")
	if _writing:
		block.put(FOREST_AT, 2, int(_parts.data.id == RomRegistry.WHITE))
		block.put(OWNER_AT, 4, int(row["trainer_id"]))
	_residents(block, kept, "people", RESIDENTS_AT, row)
	_residents(block, kept, "gone", GONE_AT, row)
	block.fields(kept, TALLY, 0)
	var gifts: Array = kept.get("gifts", [])
	for place: int in Gen5City.MOST:
		var at: int = GIFTS_AT + place * 2
		if _writing:
			var here: Array = gifts.filter(func(gift: Array) -> bool: return int(gift[0]) == place)
			block.put(at, 2, NO_GIFT if here.is_empty() else int(here[0][1]))
		elif block.peek(at, 2) != NO_GIFT:
			gifts.append([place, block.peek(at, 2)])
	kept["gifts"] = gifts


func _residents(block: Gen5SramBlock, kept: Dictionary, list: String, from: int, row: Dictionary) -> void:
	var before: Dictionary = {}
	for index: int in Gen5City.MOST:
		var at: int = from + index * RESIDENT
		if block.bytes[at] & 0xF != 0:
			before[block.bytes[at + 1]] = block.raw(at, RESIDENT)
	if not _writing:
		kept[list] = before.values().map(func(bytes: PackedByteArray) -> Dictionary:
			return {"id": bytes[1], "mood": bytes[2], "marks": bytes[3], "host": bytes[0] >> 4 != 0})
		return
	for index: int in Gen5City.MOST:
		var at: int = from + index * RESIDENT
		var one: Dictionary = kept[list][index] if index < kept[list].size() else {}
		if one.is_empty():
			if block.bytes[at] & 0xF != 0:
				block.put_raw(at, PackedByteArray([0, 0, 0, 0]))
			continue
		block.put_raw(at, before.get(int(one["id"]), _newcomer(row)))
		block.put_raw(at, PackedByteArray([1 | int(bool(one["host"])) << 4, int(one["id"]), int(one["mood"]), int(one["marks"])]))


func _newcomer(row: Dictionary) -> PackedByteArray: ## The player is their host.
	var out := PackedByteArray([0, 0, 0, 0]) + Gen5Text.name_bytes(String(row["player_name"]), HOST_NAME)
	out.resize(RESIDENT)
	out.encode_u32(RESIDENT - 4, int(row["trainer_id"]))
	return out


func _hall(extra: Dictionary) -> void:
	var beside: Gen5SramBeside = _parts.beside(Gen5SramBeside.Which.HALL_OF_FAME, HALL)
	var bytes: PackedByteArray = beside.read()
	var held: Array = _teams(bytes)
	var kept: Array = extra.get_or_add("hall_of_fame", [])
	if not _writing:
		kept.append_array(held)
		return
	if kept.is_empty() or JSON.stringify(Gen3Mon.integers(kept)) == JSON.stringify(held):
		return
	if bytes.is_empty():
		bytes.resize(HALL)
	var block := Gen5SramBlock.new(_parts.data, bytes, true)
	for team: Dictionary in kept.slice(-TEAMS):
		_enter(block, (int(team["number"]) - 1) % TEAMS * TEAM, team)
	block.put(NEXT_AT, 4, int(kept.back()["number"]) % TEAMS)
	block.put(COUNT_AT, 4, int(kept.back()["number"]))
	beside.write(block.bytes)
	if _parts.later and int(kept[0]["number"]) == 1:
		_enter(_parts.block("first_team"), 0, kept[0])


func _first_team(extra: Dictionary) -> void: ## That of the first adventure's end, which the sequels only write behind the Hall of Fame's.
	var block: Gen5SramBlock = _parts.block("first_team")
	var held: Dictionary = _team(Gen5SramBlock.new(_parts.data, block.bytes, false), 0)
	if not _writing and not held["team"].is_empty():
		extra["first_team"] = held
	elif _writing and extra.has("first_team") and JSON.stringify(Gen3Mon.integers(extra["first_team"])) != JSON.stringify(held):
		_enter(block, 0, extra["first_team"])


func _teams(bytes: PackedByteArray) -> Array: ## The oldest first.
	var out: Array = []
	if bytes.is_empty():
		return out
	var block := Gen5SramBlock.new(_parts.data, bytes, false)
	var count: int = block.peek(COUNT_AT, 4)
	for back: int in range(mini(count, TEAMS) - 1, -1, -1):
		out.append({"number": count - back}.merged(_team(block, posmod(block.peek(NEXT_AT, 4) - 1 - back, TEAMS) * TEAM)))
	return out


func _team(block: Gen5SramBlock, at: int) -> Dictionary:
	var team: Array = []
	for place: int in MEMBERS:
		if block.peek(at + place * MEMBER, 2) != 0:
			var mon: Dictionary = {}
			member(block, mon, at + place * MEMBER)
			team.append(mon)
	return {"date": [2000 + block.peek(at + DATE_AT, 2), block.bytes[at + DATE_AT + 2], block.bytes[at + DATE_AT + 3]], "team": team}


func _enter(block: Gen5SramBlock, at: int, team: Dictionary) -> void:
	for index: int in MEMBERS * MEMBER:
		block.bytes[at + index] = 0
	for place: int in team["team"].size():
		member(block, team["team"][place], at + place * MEMBER)
	block.put(at + DATE_AT, 2, int(team["date"][0]) % 100)
	block.put(at + DATE_AT + 2, 1, int(team["date"][1]))
	block.put(at + DATE_AT + 3, 1, int(team["date"][2]))


static func member(block: Gen5SramBlock, mon: Dictionary, at: int) -> void:
	block.fields(mon, MEMBER_FIELDS, at)
	block.bits(mon, "form", at + 3, 0, 6, 1)
	var sex: Dictionary = {"sex": Gen5Mon.gender_of(block.data, int(mon["species"]), int(mon["personality"]))}
	block.bits(sex, "sex", at + 3, 6, 2, 1)
	block.text(mon, "nickname", at + NICKNAME_AT, NICKNAME)
	block.text(mon, "ot_name", at + TRAINER_AT, TRAINER)
	block.numbers(mon, "moves", at + MOVES_AT, MOVES, 2)
