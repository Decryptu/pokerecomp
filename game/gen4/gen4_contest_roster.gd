class_name Gen4ContestRoster
extends RefCounted
## Whom a contest may draw (`contest_data`): the opponents with their Pokemon and what they wear for each theme, and
## the judges (`Contest_SelectOpponents`, `Contest_SelectJudges`, `Contestant_InitPokemon`).

enum Member { OPPONENTS, JUDGES, OUTFITS }
enum When { ALWAYS, BEFORE_THE_END, AFTER_IT, GUEST } ## `CONTESTANT_AVAILABILITY_*`

const NAMES: Dictionary[StringName, int] = {&"diamond": 192, &"platinum": 205}
const OPPONENT_SIZE: int = 48
const JUDGE_SIZE: int = 8
const OUTFIT_SIZE: int = 84
const THEMES: int = 12
const THEMES_BY_RANK: Array = [[2, 3, 4], [2, 3, 4, 0, 1, 5], [2, 3, 4, 0, 1, 5, 6, 7, 8]]
const LEVEL: int = 10
const SINGLE_BIT: int = 1 << 8
const PRACTICE_BIT: int = 1 << 9
const FIRST_KIND_BIT: int = 3

var _data: GameData
var _files: Gen4Files
var _random: Gen3Random


func _init(data: GameData, random: Gen3Random) -> void:
	_data = data
	_files = data.gen4_files()
	_random = random


static func draw_theme(rank: int, random: Gen3Random) -> int: ## `Contest_GetRandomDressUpTheme`
	if rank >= THEMES_BY_RANK.size():
		return random.next() % THEMES
	var from: Array = THEMES_BY_RANK[rank]
	return from[random.next() % from.size()]


func judges(rank: int, kind: int) -> Array[Dictionary]:
	return pick_judges(_files.member(&"contest_data", Member.JUDGES), rank, kind, _random)


static func pick_judges(rows: PackedByteArray, rank: int, kind: int, random: Gen3Random) -> Array[Dictionary]:
	var plain: Array[Dictionary] = []
	var heads: Array[Dictionary] = []
	for at: int in range(0, rows.size() - JUDGE_SIZE + 1, JUDGE_SIZE):
		var bits: int = rows.decode_u16(at + 4)
		var role: int = bits >> kind * 2 & 3
		if bits >> 10 & 3 == rank and role != 0:
			(heads if role > 1 else plain).append({"name": rows.decode_u16(at)})
	var head: Dictionary = heads[random.next() % heads.size()]
	return [plain[0], head, plain[1]]


func opponents(rank: int, kind: int, competition: int, postgame: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row: PackedByteArray in pick_opponents(_files.member(&"contest_data", Member.OPPONENTS), rank, kind, competition, postgame, _random):
		out.append(_entrant(row))
	return out


static func pick_opponents(rows: PackedByteArray, rank: int, kind: int, competition: int, postgame: bool, random: Gen3Random) -> Array[PackedByteArray]:
	var found: Array[PackedByteArray] = []
	for at: int in range(0, rows.size() - OPPONENT_SIZE + 1, OPPONENT_SIZE):
		if _suits(rows.decode_u16(at + 32), rank, kind, competition, postgame):
			found.append(rows.slice(at, at + OPPONENT_SIZE))
	if competition != Gen4SuperContest.Competition.FULL and competition not in Gen4SuperContest.PRACTICES:
		return found.slice(1, Gen4SuperContest.ENTRANTS) ## The first would stand in the player's place.
	var guests: Array[PackedByteArray] = found.filter(func(row: PackedByteArray) -> bool: return _when(row.decode_u16(32)) == When.GUEST)
	var guest := PackedByteArray() if guests.is_empty() else guests[random.next() % guests.size()]
	var out: Array[PackedByteArray] = []
	while out.size() < Gen4SuperContest.ENTRANTS - 1:
		var drawn: int = random.next() % found.size()
		if _when(found[drawn].decode_u16(32)) != When.GUEST:
			out.append(found.pop_at(drawn))
	if not guest.is_empty():
		out[random.next() % out.size()] = guest
	return out


static func _when(bits: int) -> int:
	return bits >> 10 & 3


static func _suits(bits: int, rank: int, kind: int, competition: int, postgame: bool) -> bool:
	if bits & 7 != rank or bits >> (FIRST_KIND_BIT + kind) & 1 == 0:
		return false
	if _when(bits) == When.BEFORE_THE_END if postgame else _when(bits) in [When.AFTER_IT, When.GUEST]:
		return false
	if competition == Gen4SuperContest.Competition.FULL:
		return bits & (SINGLE_BIT | PRACTICE_BIT) == 0
	return bits & (PRACTICE_BIT if competition in Gen4SuperContest.PRACTICES else SINGLE_BIT) != 0


func _entrant(row: PackedByteArray) -> Dictionary:
	var texts: PackedStringArray = _data.gen4_text(NAMES[Gen4Layout.family(_data.id)])
	var species: int = row.decode_u16(20)
	var bits: int = row.decode_u16(32)
	var gender: int = bits >> 12 & 3
	var trainer: String = texts[row.decode_u16(24)]
	var mon: Dictionary = Gen4Mon.create(_data, species, LEVEL, _random, {
		"personality": Gen4Mon.personality_with(_data, species, gender, 0), "no_shiny": true, "ot_name": trainer, "nickname": texts[row.decode_u16(22)],
		"moves": [row.decode_u16(12), row.decode_u16(14), row.decode_u16(16), row.decode_u16(18)],
	})
	mon["contest"] = Array(row.slice(26, 32))
	return {
		"mon": mon, "trainer": trainer, "gender": gender, "skill": bits >> 14 & 3, "fame": row[46], "people": row.decode_u16(8), "sprite": row.decode_u16(10),
		"dress": row.slice(34, 34 + THEMES),
	}


func outfit(number: int) -> PackedByteArray:
	return _files.member(&"contest_data", Member.OUTFITS).slice(number * OUTFIT_SIZE, (number + 1) * OUTFIT_SIZE)
