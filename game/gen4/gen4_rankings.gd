class_name Gen4Rankings
extends RefCounted
## The best records of the friends whose own were mixed with the player's (`rankings.c`, HeartGold's
## `save_rankings.c`): six for each [enum Record] among everybody met, and six more among the player's group. The state
## keeps the block as the cartridge has it once somebody is in it. The player's own record only ever stands beside them.

enum Record { SINGLE, DOUBLE, MULTI, LINK, WIFI, STREAK, FAINTED, CAUGHT, HATCHED, FISHED, CONTESTS, CONTEST_RATE, RIBBONS }

const KEY: String = "rankings"
const KINDS: Array[Vector2i] = [Vector2i(0, 6), Vector2i(6, 4), Vector2i(10, 3)] ## The first record of the Battle Tower's, the Pokémon's and the contests', and how many.
const PLACES: int = 6
const ENTRY: int = 24 ## `RankingEntry`: the group's number, the value and the name.
const VALUE_AT: int = 4
const NAME_AT: int = 8
const SIZE: int = 26 * PLACES * ENTRY
const END_OF_TEXT: int = 0xFFFF
const OWN: int = -1 ## The player's place among the entries kept.
const MOST: Array[int] = [9999, 9999, 9999, 9999, 9999, 7, 999999, 999999, 999999, 999999, 9999, 100, 65535]
const DIGITS: Array[int] = [4, 4, 4, 4, 4, 1, 6, 6, 6, 6, 4, 4, 5]
const COUNTED: Dictionary[StringName, Array] = { ## Of [Gen4FieldRecords]: the Tower's victories and challenges, four of the Pokémon, the contests won and entered, and the ribbons.
	&"diamond": [29, 15, 41, 9, 11, 10, 65, 66, 63, 64, 67],
	&"platinum": [29, 15, 41, 9, 11, 10, 92, 93, 90, 91, 94],
	&"heartgold": [30, 16, 42, 10, 12, 11, 93, 94, 91, 92, 95],
}


static func anybody(block: PackedByteArray) -> bool:
	return range(0, block.size(), ENTRY).any(func(at: int) -> bool: return _is_taken(block, at))


static func _is_taken(block: PackedByteArray, at: int) -> bool:
	return at + ENTRY <= block.size() and block.decode_u16(at + NAME_AT) not in [0, END_OF_TEXT]


static func own(state: Gen4State, family: StringName, record: Record) -> int: ## `GetRecordValues`
	if record < Record.STREAK:
		return Gen4FieldRecords.best_streak(state, family, Gen4FieldRecords.STREAKS[record])
	var counts: Array = COUNTED[family].map(func(number: int) -> int: return Gen4FieldRecords.value(state, number))
	var contests: int = counts[6] + counts[7]
	match record:
		Record.STREAK:
			return counts[0] / counts[1] if counts[1] > 0 else 0
		Record.CONTESTS:
			return contests
		Record.CONTEST_RATE:
			return contests * 100 / maxi(counts[8] + counts[9], 1)
		Record.RIBBONS:
			return counts[10]
	return counts[record - Record.FAINTED + 2]


## What a board shows: rows of `rank`, `name`, `value` and `place`, the last for [method remove]. The player stands
## before whoever has as much, and equal values share their rank.
static func board(state: Gen4State, family: StringName, record: Record, group: bool) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var kept: PackedByteArray = _kept(state)
	for place: int in PLACES:
		var at: int = _entry(record, group, place)
		if _is_taken(kept, at):
			rows.append({"name": Gen4Text.decode(kept.slice(at + NAME_AT, at + ENTRY)), "value": kept.decode_u32(at + VALUE_AT), "place": place})
	var mine: int = own(state, family, record)
	var before: int = 0
	while before < rows.size() and rows[before]["value"] > mine:
		before += 1
	rows.insert(before, {"name": state.player_name, "value": mine, "place": OWN})
	for index: int in rows.size():
		rows[index]["value"] = mini(rows[index]["value"], MOST[record])
		rows[index]["rank"] = 1 if index == 0 else rows[index - 1]["rank"] + int(rows[index]["value"] < rows[index - 1]["value"])
	return rows.slice(0, PLACES)


static func remove(state: Gen4State, record: Record, group: bool, place: int) -> void: ## `Rankings_RemoveEntry`: those after move up.
	var kept: PackedByteArray = _kept(state)
	var first: int = _entry(record, group, place)
	var last: int = _entry(record, group, PLACES - 1)
	var empty: PackedByteArray = []
	empty.resize(ENTRY)
	for index: int in range(NAME_AT, ENTRY):
		empty[index] = 0xFF
	state.extra[KEY] = Marshalls.raw_to_base64(kept.slice(0, first) + kept.slice(first + ENTRY, last + ENTRY) + empty + kept.slice(last + ENTRY))


static func _kept(state: Gen4State) -> PackedByteArray:
	return Marshalls.base64_to_raw(String(state.extra.get(KEY, "")))


static func _entry(record: Record, group: bool, place: int) -> int:
	return ((record + int(group) * Record.size()) * PLACES + place) * ENTRY
