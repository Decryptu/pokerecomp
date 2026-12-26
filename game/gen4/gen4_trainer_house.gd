class_name Gen4TrainerHouse
extends Gen4FrontierHall
## The Trainer House of Viridian City (`overlay_25.c`): one battle a day against its host, and against each of those that
## other players' records brought along (`save_trainer_house.c`), whose block the state keeps as the cartridge has it.

const KEY: String = "trainer_house"
const GUESTS: int = 10 ## The host's number comes after theirs.
const GUEST: int = 0x180
const TYPE: int = Gen4BattleIds.BATTLE_TYPE_TRAINER | Gen4BattleIds.BATTLE_TYPE_FRONTIER | Gen4BattleIds.BATTLE_TYPE_TRAINER_HOUSE
const PARTY: int = 6
const PARTY_AT: int = 0x30
const MON: int = 0x38
const NICKNAME_AT: int = 0x24
const NAME_AT: int = 8
const NAME: int = 16
const BACKGROUND: int = 6 ## `BATTLE_BG_BUILDING_1`
const TERRAIN: int = 9
const HOST_NAME := Vector2i(726, 3) ## The table has a Japanese one.
const TEMPLATE: int = 8 ## Three `MailMessageTemplate` stand before the host in his table, in the order of [enum Said].
const GROUP_NONE: int = 0xFF
const PEOPLE: int = 8 ## Boys, then as many girls: a picture, a class and the class again.
enum Said { BEFORE, WON, LOST }
const SAID_AT: Array[int] = [0x18, 0x20, 0x28] ## A guest's own words.

var number: int
var _bytes: PackedByteArray


func _init(data: GameData, state: Gen4State, which: int) -> void:
	super(data, state)
	number = which
	_bytes = Gen4Tables.of(_files, &"trainer_house").slice(TEMPLATE * Said.size()) if number >= GUESTS \
			else Marshalls.base64_to_raw(String(state.extra.get(KEY, ""))).slice(number * GUEST, (number + 1) * GUEST)


static func anybody(block: PackedByteArray) -> bool:
	return range(0, block.size(), GUEST).any(func(at: int) -> bool: return block.decode_u16(at + PARTY_AT) != 0)


func present() -> bool:
	return _bytes.size() == GUEST and _bytes.decode_u16(PARTY_AT) != 0


func picture() -> int:
	return _bytes[4] if present() else 0


func says(what: Said) -> String:
	if number < GUESTS:
		return Gen4Sentence.read(_bytes, SAID_AT[what]).text(_data)
	var row: PackedByteArray = Gen4Tables.of(_files, &"trainer_house").slice(what * TEMPLATE)
	var words: Array = [0, 1].map(func(index: int) -> int:
		return Gen4Sentence.NONE if row[2 + index] == GROUP_NONE else Gen4Words.first_of(_data, row[2 + index]) + row.decode_u16(4 + index * 2))
	return Gen4Sentence.create(row[0], row[1], words[0], words[1]).text(_data)


func setup(own: Dictionary) -> Dictionary: ## `TrainerHouse_NewBattleSetup`
	return own.merged({"type": TYPE, "player": _state.party.map(_leveled), "enemy": _party(), "trainer_a": _bytes.decode_u32(0), "background": BACKGROUND, "terrain": TERRAIN,
		"trainers": {1: _seated({"class": _class(), "name": _name()}, AI, says(Said.WON), says(Said.LOST))}}, true)


func _name() -> String:
	return _data.gen4_text(HOST_NAME.x)[HOST_NAME.y] if number >= GUESTS else Gen4Text.decode(_bytes.slice(NAME_AT, NAME_AT + NAME))


func _class() -> int: ## `GetUnionRoomAvatarAttrBySprite`
	var people: PackedByteArray = Gen4Tables.of(_files, &"union_people")
	var from: int = _bytes[7] * PEOPLE
	for person: int in range(from, from + PEOPLE):
		if people[person * 3] == _bytes[4]:
			return people[person * 3 + 2]
	return people[2]


func _party() -> Array:
	var out: Array = []
	for index: int in PARTY:
		var row: PackedByteArray = _bytes.slice(PARTY_AT + index * MON, PARTY_AT + (index + 1) * MON)
		if row.decode_u16(0) == 0:
			break
		out.append(_brought(row))
	return out


func _brought(row: PackedByteArray) -> Dictionary: ## `TrainerHouse_CopyToPokemon`
	var species: int = row.decode_u16(0) & 0x7FF
	var how: Dictionary = {"form": row.decode_u16(0) >> 11, "item": row.decode_u16(2), "moves": range(4).map(func(slot: int) -> int: return row.decode_u16(4 + slot * 2)),
		"ot_id": row.decode_u32(12), "personality": row.decode_u32(16), "ivs": range(6).map(func(stat_index: int) -> int: return row.decode_u32(20) >> stat_index * 5 & 31), "friendship": row[33]}
	if number < GUESTS:
		how["nickname"] = Gen4Text.decode(row.slice(NICKNAME_AT))
	var mon: Dictionary = Gen4Mon.create(_data, species, mini(row[34], LEVEL), _state.random, how)
	mon["evs"] = Array(row.slice(24, 30))
	mon["ability"] = row[32]
	mon["pp_ups"] = range((mon["moves"] as Array).size()).map(func(slot: int) -> int: return row[30] >> slot * 2 & 3)
	Gen4Mon.calculate_stats(_data, mon)
	Gen4Mon.heal(_data, mon)
	return mon
