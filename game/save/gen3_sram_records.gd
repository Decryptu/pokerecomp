class_name Gen3SramRecords
extends RefCounted # What a cartridge save remembers beyond the journey itself, for [Gen3SramWorld]: words, decorations, rematches, contests, races and the battle facilities.

const PHRASES: Array[String] = ["profile", "start", "won", "lost"]
const PHRASE_WORDS: int = 6
const TRENDY_WORDS: int = 33
const DESKS: Array[int] = [10, 10, 10, 30, 30, 10, 40, 10] # `decorationDesks` to `decorationCushions`, by category.
const BASE_DECOR: int = 0x12 # Into `struct SecretBase`.
const REMATCH_ROWS: int = 100
const REGISTERED: int = 0x15C # `FLAG_MATCH_CALL_REGISTERED`, a flag to each rematch row.
const HALL_TEAMS: int = 50
const HALL_MON: int = 20
const FAME_PEOPLE: int = 16
const RACES: int = 4
const WALDA_LETTERS: int = 16
const FRONTIER: int = 0xCA8 # Where Emerald's `frontier` stops being other people's records.
const STREAKS: Dictionary = { # By [Gen3Frontier]'s table: site, modes and the place of their pairs of levels.
	"streaks_won": [[0, 4, 0xCE0], [1, 2, 0xD0C], [2, 2, 0xDC8], [3, 1, 0xDDA], [4, 2, 0xDE2], [5, 1, 0xE04], [6, 1, 0xE1A]],
	"streaks_best": [[0, 4, 0xCF0], [1, 2, 0xD14], [2, 2, 0xDD0], [3, 1, 0xDDE], [4, 2, 0xDEA], [5, 1, 0xE08], [6, 1, 0xE1E]],
	"cleared": [[1, 2, 0xD1C], [5, 1, 0xE0C]],
	"rents": [[4, 2, 0xDF2]], "rents_best": [[4, 2, 0xDFA]],
}
const LIVE: Array = [[0, 0], [1, 0], [2, 0], [3, 0], [4, 0], [5, 0], [6, 0], [0, 1], [0, 2], [0, 3], [1, 1], [2, 1], [4, 1]] # `winStreakActiveFlags`: site and mode, two levels each.
const LIVE_AT: int = 0xCDC
const HEARD_AT: int = 0xD00
const DOME_FLAGS: int = 0xD08
const PRIZES: Dictionary = {"palace": 0xDC6, "arena": 0xDD8, "pike": 0xE02, "pyramid": 0xE18, "verdanturf": 0xE6A, "fallarbor": 0xE6C, "slateport": 0xE6E}
const BAGS_AT: int = 0xE2C
const RENTALS_AT: int = 0xE70
const RENTAL_BYTES: int = 12
const TOWER_PLACES: int = 20
const DOME_ENTRANTS: int = 16
const DOME_MON_BYTES: int = 16
const DOME_HERO: int = 1023 # `TRAINER_PLAYER`.
const DOME_TITLED: int = 1022 # `TRAINER_FRONTIER_BRAIN`; for these two `domeMonIds` holds species.
const TOWER: int = 0x554 # Where Ruby's `battleTower` stops being other people's records.

var _data: GameData
var _engine: StringName
var _at: Dictionary
var _first: Gen3SramBlock
var _second: Gen3SramBlock
var _writing: bool


func _init(data: GameData, engine: StringName, places: Dictionary, first: Gen3SramBlock, second: Gen3SramBlock) -> void:
	_data = data
	_engine = engine
	_at = places
	_first = first
	_second = second
	_writing = second.writing


func run(events: Dictionary) -> void:
	_words(events.get_or_add("easy_chat", {}))
	_rematches(events)
	_roamer(events)
	if _at.has("base"):
		_decorations(events)
		_contests(events)
	if _at.has("fame"):
		_fame(events.get_or_add("fame_checker", {}))
	if _at.has("races"):
		_races(events.get_or_add("trainer_tower", {}))
	if _at.has("walda"):
		_walda(events.get_or_add("walda", {}))
	if _engine == &"ruby":
		_battle_tower(events.get_or_add("frontier", {}))
	elif _engine == &"emerald":
		_frontier(events)


func _list(row: Dictionary, name: String) -> Array: # [param row]'s list, made anew for an import.
	if not _writing:
		row[name] = []
	return row.get_or_add(name, [])


func _words(chat: Dictionary) -> void:
	for index: int in PHRASES.size():
		if not _writing or chat.has(PHRASES[index]):
			_second.numbers(chat, PHRASES[index], int(_at["phrases"]) + index * PHRASE_WORDS * 2, PHRASE_WORDS, 2)
	var known: Dictionary = {}
	for word: int in chat.get("trendy", []):
		known[word] = true
	_second.flags(known, _at["trendy"], 0, TRENDY_WORDS)
	chat["trendy"] = known.keys()
	if not _at.has("trends") or _writing and not chat.has("trends"):
		return
	var trends: Array = _list(chat, "trends")
	for index: int in Gen3DewfordTrend.COUNT:
		if not _writing:
			trends.append({})
		var at: int = int(_at["trends"]) + index * 8
		_second.bits(trends[index], "now", at, 0, 7, 2)
		_second.bits(trends[index], "most", at, 7, 7, 2)
		_second.switch(trends[index], "rising", at, 14, 2)
		_second.number(trends[index], "rand", at + 2, 2)
		_second.numbers(trends[index], "words", at + 4, 2, 2)


func _decorations(events: Dictionary) -> void:
	var base: int = _at["base"]
	var home: Dictionary = {"id": (events.get("secret_bases", []) as Array).front() if not (events.get("secret_bases", []) as Array).is_empty() else 0}
	_second.number(home, "id", base)
	if _writing and int(home["id"]) != 0:
		_second.bits(events, "gender", base + 1, 4, 1, 1)
		_second.text(events, "player_name", base + 2, 7)
		for index: int in 4:
			_second.bytes[base + 9 + index] = int(events["trainer_id"]) >> index * 8 & 0xFF
	elif not _writing:
		events["secret_bases"] = [home["id"]]
	_placed(_list(events, "base_decorations"), base + BASE_DECOR, Gen3Decor.BASE_LIMIT)
	_placed(_list(events, "room_decorations"), _at["room"], Gen3Decor.ROOM_LIMIT)
	var owned: Array = _list(events, "decorations")
	var at: int = _at["decor"]
	for category: int in DESKS.size():
		var held: Array = owned.filter(func(id: int) -> bool: return _writing and int(Gen3FieldAssets.decoration(_data, id)["category"]) == category)
		for place: int in DESKS[category]:
			if _writing:
				_second.bytes[at + place] = held[place] if place < held.size() else 0
			elif _second.bytes[at + place] != 0:
				owned.append(int(_second.bytes[at + place]))
		at += DESKS[category]


func _placed(rows: Array, at: int, count: int) -> void: # The decorations, then a nibble each for where they stand.
	for index: int in count:
		if _writing:
			var row: Array = rows[index] if index < rows.size() else [0, 0, 0]
			_second.bytes[at + index] = int(row[0])
			_second.bytes[at + count + index] = int(row[1]) << 4 | int(row[2])
		elif _second.bytes[at + index] != 0:
			rows.append([int(_second.bytes[at + index]), _second.bytes[at + count + index] >> 4, _second.bytes[at + count + index] & 15])


func _contests(events: Dictionary) -> void:
	_second.numbers(events, "blender_records", _at["blender"], 3, 2)
	var blocks: Array = _list(events, "pokeblocks")
	for slot: int in Gen3Pokeblocks.SLOTS:
		var row: Dictionary = {"block": blocks[slot] if slot < blocks.size() else Gen3Pokeblocks.NONE}
		_second.numbers(row, "block", int(_at["pokeblocks"]) + slot * 8, Gen3Pokeblocks.NONE.size())
		if not _writing and int(row["block"][Gen3Pokeblocks.COLOR]) != 0:
			blocks.append(row["block"])
	if _writing and (events.get("contest_winners", []) as Array).is_empty():
		return
	var winners: Array = _list(events, "contest_winners")
	for slot: int in Gen3ContestWinners.SLOTS:
		var at: int = int(_at["winners"]) + slot * Gen3ContestWinners.ROW
		var row: Dictionary = winners[slot] if slot < winners.size() else {}
		_second.number(row, "personality", at, 4)
		_second.number(row, "ot_id", at + 4, 4)
		_second.species(row, "species", at + 8)
		_second.number(row, "category", at + 0xA)
		_second.text(row, "nickname", at + 0xB, Gen3ContestWinners.NICKNAME_LENGTH + 1)
		_second.text(row, "trainer", at + 0x16, Gen3ContestWinners.TRAINER_LENGTH + 1)
		_second.number(row, "rank", at + 0x1E)
		if not _writing:
			winners.append(row if int(row["species"]) != 0 else {})


func _rematches(events: Dictionary) -> void: # `trainerRematchStepCounter` and `trainerRematches`; FireRed's VS Seeker counts in both halves of the first.
	var row: Dictionary = events.get_or_add("registered_trainers", {})
	var at: int = _at["rematches"]
	if _engine == &"firered":
		_second.number(row, Gen3Rematches.WALKED, at)
		_second.number(row, Gen3VsSeeker.WAITED, at + 1)
	else:
		_second.number(row, Gen3Rematches.WALKED, at, 2)
	var ready: Dictionary = row.get_or_add(Gen3Rematches.READY, {})
	for index: int in REMATCH_ROWS:
		if _writing:
			_second.bytes[at + 2 + index] = int(ready.get(index, 0))
		elif _second.bytes[at + 2 + index] != 0:
			ready[index] = int(_second.bytes[at + 2 + index])
	if _engine != &"emerald":
		return
	var table: PackedByteArray = _data.gen3_assets(&"match_call").bytes("rematches")
	for index: int in table.size() / Gen3Rematches.ROW:
		var trainer: int = table.decode_u16(index * Gen3Rematches.ROW)
		var known: Dictionary = {"it": row.has(trainer)}
		_second.switch(known, "it", int(_at["flags"][0]) + (REGISTERED + index) / 8, (REGISTERED + index) % 8)
		if known["it"]:
			row[trainer] = true


func _roamer(events: Dictionary) -> void: # `struct Roamer`; where it is no save keeps, and both start it over.
	var at: int = _at["roamer"]
	var out: Dictionary = events.get("roamer", {})
	if _writing:
		_second.bytes[at + 0x13] = int(not out.is_empty())
		if out.is_empty():
			return
	elif _second.bytes[at + 0x13] == 0:
		events["roamer"] = {}
		return
	var mon: Dictionary = out.get("mon", {})
	var row: Dictionary = mon.duplicate(true)
	row["bits"] = range((row.get("ivs", []) as Array).size()).reduce(func(sum: int, stat: int) -> int: return sum | int(row["ivs"][stat]) << stat * 5, 0)
	_second.number(row, "bits", at, 4)
	_second.number(row, "personality", at + 4, 4)
	_second.species(row, "species", at + 8)
	_second.number(row, "hp", at + 0xA, 2)
	_second.number(row, "level", at + 0xC)
	_second.number(row, "status", at + 0xD)
	_second.numbers(row, "contest", at + 0xE, 5)
	if _writing:
		return
	mon = Gen3Mon.create(_data, row["species"], row["level"], Gen3Random.new(), {"personality": row["personality"], "ot_id": events["trainer_id"], "ot_name": events["player_name"], "ot_gender": events["gender"]})
	mon["ivs"] = range(6).map(func(stat: int) -> int: return int(row["bits"]) >> stat * 5 & 31)
	Gen3Mon.calculate_stats(_data, mon)
	mon.merge({"hp": row["hp"], "status": row["status"], "contest": row["contest"] + [0]}, true)
	events["roamer"] = {"mon": mon, "number": 0, "history": [-1, -1, -1]}


func _fame(people: Dictionary) -> void:
	for person: int in FAME_PEOPLE:
		var row: Dictionary = people.get(person, {"state": 0, "texts": 0})
		_second.bits(row, "state", int(_at["fame"]) + person * 4, 0, 2, 2)
		_second.bits(row, "texts", int(_at["fame"]) + person * 4, 2, 12, 2)
		if int(row["state"]) != 0 or int(row["texts"]) != 0:
			people[person] = row


func _races(races: Dictionary) -> void: # FireRed's four courses each keep a row; Emerald's Trainer Hill keeps one, for the course last run.
	var kanto: bool = _engine == &"firered"
	var at: int = _at["races"]
	if kanto:
		_second.number(races, "challenge", at, 4)
	else:
		_second.bits(races, "challenge", at + 0xA, 6, 2, 2)
	for number: int in RACES:
		var row: Dictionary = races.get("record_%d" % number, {"timer": 0, "best": Gen3TimeAttack.MOST_TIME, "cleared": 0, "set": 0, "prize": false, "checked": false, "met_owner": false, "lost": false})
		if kanto:
			_race(row, at + 4 + number * 12)
			_second.number(row, "set", at + 4 + number * 12 + 9)
			_second.number(row, "best", at + 4 + number * 12 + 4, 4, _second.key)
		else:
			if number == int(races.get("challenge", 0)):
				_race(row, at)
				if _writing:
					_second.number(row, "best", at + 4, 4)
			_second.number(row, "best", int(_at["hill_times"]) + number * 4, 4) # In the clear, unlike FireRed's.
		row["best"] = mini(int(row["best"]), Gen3TimeAttack.MOST_TIME)
		races["record_%d" % number] = row


func _race(row: Dictionary, at: int) -> void:
	_second.number(row, "timer", at, 4)
	_second.number(row, "cleared", at + 8)
	for index: int in 4:
		_second.switch(row, ["prize", "checked", "met_owner", "lost"][index], at + 0xA, index)


func _walda(row: Dictionary) -> void:
	if _writing and row.is_empty():
		return
	var at: int = _at["walda"]
	_second.numbers(row, "colors", at, 2, 2)
	_second.text(row, "phrase", at + 4, WALDA_LETTERS)
	_second.number(row, "icon", at + 0x14)
	_second.number(row, "pattern", at + 0x15)
	_second.switch(row, "liked", at + 0x16)


func hall(events: Dictionary, held: PackedByteArray) -> PackedByteArray: # `struct HallofFameTeam`, the first clear first; what to write over it.
	var teams: Array = _list(events, "hall_of_fame")
	var block := Gen3SramBlock.new(_data, held, _writing)
	if _writing:
		block.bytes = PackedByteArray()
		block.bytes.resize(Gen3SramImage.HALL_BYTES)
		if teams.is_empty():
			return PackedByteArray()
	elif held.is_empty():
		return held
	for number: int in HALL_TEAMS if not _writing else mini(teams.size(), HALL_TEAMS):
		var team: Array = []
		for slot: int in Gen3Mon.PARTY_SIZE:
			var row: Dictionary = teams[number][slot] if _writing and slot < (teams[number] as Array).size() else {}
			if _writing and row.is_empty():
				continue
			_champion(block, row, (number * Gen3Mon.PARTY_SIZE + slot) * HALL_MON)
			if int(row["species"]) != 0:
				team.append(row)
		if not _writing and not team.is_empty():
			teams.append(team)
	return block.bytes


func _champion(block: Gen3SramBlock, row: Dictionary, at: int) -> void:
	var word: Dictionary = {"id": _data.gen3_species_id(int(row.get("species", 0))) if not bool(row.get("egg", false)) else Gen3Layout.SPECIES_EGG}
	block.number(row, "ot_id", at, 4)
	block.number(row, "personality", at + 4, 4)
	block.bits(word, "id", at + 8, 0, 9, 2)
	block.bits(row, "level", at + 8, 9, 7, 2)
	block.text(row, "nickname", at + 0xA, 10)
	if not _writing:
		row["species"] = _data.gen3_species_number(int(word["id"]))
		row["egg"] = int(word["id"]) == Gen3Layout.SPECIES_EGG


func _battle_tower(tower: Dictionary) -> void: # `struct BattleTowerData`.
	tower.merge(Gen3BattleTower.EMPTY.duplicate(true))
	_first.bits(tower, "level", TOWER, 0, 1, 1)
	_first.bits(tower, "saved", TOWER, 1, 1, 1)
	_first.numbers(tower, "states", TOWER + 2, 2)
	_first.numbers(tower, "battles", TOWER + 4, 2, 2)
	_first.numbers(tower, "challenges", TOWER + 8, 2, 2)
	_first.numbers(tower, "records", TOWER + 0xC, 2, 2)
	_first.number(tower, "trainer", TOWER + 0x10)
	_chosen(tower, TOWER + 0x11, 3, 1)
	_first.number(tower, "prize", TOWER + 0x14, 2)
	_first.numbers(tower, "fought", TOWER + 0x16, 6)
	_first.number(tower, "wins", TOWER + 0x1C, 2)
	_first.number(tower, "best", TOWER + 0x1E, 2)
	_first.numbers(tower, "streaks", TOWER + 0x20, 2, 2)
	_first.number(tower, "last_level", TOWER + 0x24)


func _chosen(row: Dictionary, at: int, count: int, size: int, name: String = "chosen") -> void: # `selectedPartyMons` counts from 1.
	var picked: Dictionary = {"it": range(count).map(func(place: int) -> int: return int(row[name][place]) + 1 if place < (row[name] as Array).size() else 0)}
	_first.numbers(picked, "it", at, count, size)
	row[name] = (picked["it"] as Array).filter(func(number: int) -> bool: return number != 0).map(func(number: int) -> int: return number - 1)


func _frontier(events: Dictionary) -> void: # `struct BattleFrontier`, but for the apprentices and what other players left.
	var row: Dictionary = events.get_or_add("frontier", {})
	row.merge(Gen3Frontier.EMPTY.duplicate(true))
	_first.number(row, "status", FRONTIER)
	_first.bits(row, "level_mode", FRONTIER + 1, 0, 2, 1)
	_first.bits(row, "paused", FRONTIER + 1, 2, 1, 1)
	_first.number(row, "battle", 0xCB2, 2)
	_first.number(row, "points", 0xEB8, 2)
	_first.number(row, "card_points", 0xEBA, 2)
	_chosen(row, 0xCAA, 4 if int((events["vars"] as Dictionary).get(Gen3Frontier.VAR_SITE, 0)) != Gen3Frontier.Site.DOME else 3, 2)
	_streaks(row)
	_first.bits(row, "no_healing", 0xE10, 7, 1, 1)
	var hint: Dictionary = {"door": row["hinted"][0], "kind": row["hinted"][1]}
	_first.bits(hint, "door", 0xE10, 0, 3, 1)
	_first.bits(hint, "kind", 0xE10, 3, 4, 1)
	row["hinted"] = [hint["door"], hint["kind"]]
	_first.numbers(row, "held", 0xE12, Gen3Frontier.TEAM, 2)
	if _writing:
		var trainers: Array = row["trainers"]
		for place: int in TOWER_PLACES:
			_first.put(0xCB4 + place * 2, 2, int(trainers[place]) if place < trainers.size() else Gen3FrontierTower.NOBODY)
	else:
		_first.numbers(row, "trainers", 0xCB4, TOWER_PLACES, 2)
	var maze: Dictionary = row["pyramid"]
	_first.numbers(maze, "randoms", 0xE22, 4, 2)
	_first.number(maze, "beaten", 0xE2A)
	_first.number(maze, "light", 0xE68)
	_bags(row["bags"])
	_rentals(_list(row, "rentals"))
	_dome(row, events)


func _streaks(row: Dictionary) -> void:
	for table: String in STREAKS:
		for run_of: Array in STREAKS[table]:
			for index: int in int(run_of[1]) * 2:
				_tally(row[table], Gen3Frontier.key(run_of[0], index / 2, index % 2), int(run_of[2]) + index * 2, 0, 16, 2)
	for index: int in LIVE.size() * 2:
		_tally(row["streaks_live"], Gen3Frontier.key(LIVE[index / 2][0], LIVE[index / 2][1], index % 2), LIVE_AT, index, 1, 4)
	for index: int in Gen3Frontier.Site.size() * 2:
		_tally(row["heard"], "%d_%d" % [index / 2, index % 2], HEARD_AT, index, 1, 2)
	for prize: String in PRIZES:
		_tally(row["prizes"], prize, PRIZES[prize], 0, 16, 2)
	for index: int in 8: # Two modes of two deeds at two levels.
		_tally(row["dome_record"], "%s_%d_%d" % ["won" if index & 2 != 0 else "tried", index >> 2, index & 1], DOME_FLAGS, index, 1, 1)


func _tally(row: Dictionary, name: String, at: int, shift: int, width: int, size: int) -> void: # A number the row leaves out while it is 0.
	_first.bits(row, name, at, shift, width, size)
	if int(row.get(name, 0)) == 0:
		row.erase(name)


func _bags(bags: Dictionary) -> void:
	for level: int in 2:
		var slots: Array = bags.get(level, [])
		for place: int in Gen3PyramidBag.PLACES:
			var at: int = level * Gen3PyramidBag.PLACES + place
			var stack: Dictionary = {"item": slots[place][0], "count": slots[place][1]} if place < slots.size() else {}
			_first.number(stack, "item", BAGS_AT + at * 2, 2)
			_first.number(stack, "count", BAGS_AT + Gen3PyramidBag.PLACES * 4 + at)
			if not _writing:
				slots.append([stack["item"], stack["count"]])
		bags[level] = slots


func _rentals(rows: Array) -> void: # `[row, IV, personality, ability]` each.
	for place: int in Gen3Mon.PARTY_SIZE:
		var at: int = RENTALS_AT + place * RENTAL_BYTES
		var from: Array = rows[place] if place < rows.size() and not (rows[place] as Array).is_empty() else [0, 0, 0, 0]
		var row: Dictionary = {"mon": from[0], "iv": from[1], "personality": from[2], "ability": from[3]}
		_first.number(row, "mon", at, 2)
		_first.number(row, "personality", at + 4, 4)
		_first.number(row, "iv", at + 8)
		_first.number(row, "ability", at + 9)
		if not _writing:
			rows.append([row["mon"], row["iv"], row["personality"], row["ability"]])


func _dome(row: Dictionary, events: Dictionary) -> void:
	if int((events["vars"] as Dictionary).get(Gen3Frontier.VAR_SITE, 0)) == Gen3Frontier.Site.DOME:
		_chosen(row, 0xCB0, 2, 1, "dome_two")
	var dome: Dictionary = row["dome"]
	var kind: Dictionary = {"level": int(dome.get("level", -1)) + 1, "mode": int(dome.get("mode", -1)) + 1}
	_first.number(kind, "level", 0xD0A)
	_first.number(kind, "mode", 0xD0B)
	if int(kind["level"]) == 0:
		return
	if not _writing:
		dome.merge({"level": int(kind["level"]) - 1, "mode": int(kind["mode"]) - 1, "party": [], "trainers": []})
	for place: int in DOME_ENTRANTS:
		if not _writing:
			dome["trainers"].append({})
		_entrant(dome["trainers"][place], dome["party"], place)
	for place: int in Gen3Frontier.TEAM:
		var at: int = 0xEFC + place * DOME_MON_BYTES
		var mon: Dictionary = dome["party"][place] if place < (dome["party"] as Array).size() else {}
		_first.numbers(mon, "moves", at, 4, 2)
		_first.numbers(mon, "evs", at + 8, 6)
		_first.number(mon, "nature", at + 0xE)
		if not _writing:
			var hero: int = (dome["trainers"] as Array).find_custom(func(entrant: Dictionary) -> bool: return int(entrant["id"]) == DOME_HERO)
			mon["species"] = _data.gen3_species_number(_first.peek(0xD64 + (hero * Gen3Frontier.TEAM + place) * 2, 2)) if hero >= 0 else 0
			dome["party"].append(mon)


func _entrant(entrant: Dictionary, party: Array, place: int) -> void: # `struct BattleDomeTrainer`, its Pokémon and the move that beat it.
	var at: int = 0xD24 + place * 4
	_first.bits(entrant, "id", at, 0, 10, 2)
	_first.switch(entrant, "out", at, 10, 2)
	_first.bits(entrant, "at", at, 11, 2, 2)
	_first.switch(entrant, "forfeited", at, 13, 2)
	_first.number(entrant, "move", 0xEC0 + place * 2, 2)
	var id: int = int(entrant["id"])
	var mons: Array = party.map(func(mon: Dictionary) -> int: return int(mon["species"])) if id == DOME_HERO else entrant.get("mons", [])
	var row: Dictionary = {"mons": mons.map(func(mon: int) -> int: return _data.gen3_species_id(mon) if id >= DOME_TITLED else mon)}
	_first.numbers(row, "mons", 0xD64 + place * Gen3Frontier.TEAM * 2, Gen3Frontier.TEAM, 2)
	if not _writing:
		entrant["mons"] = [] if id == DOME_HERO else (row["mons"] as Array).map(func(mon: int) -> int: return _data.gen3_species_number(mon) if id == DOME_TITLED else mon)
