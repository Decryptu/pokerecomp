class_name Gen4FrontierHall
extends RefCounted
## What the halls of the Battle Frontier share: the challenger's record, the trainers and the Pokémon they bring
## (`frontier_opponents.c`). `state.extra.frontier` holds `stats` by `STAT_*`, and each hall's challenge under its name.

const NAMES: Dictionary[StringName, int] = {&"diamond": 16, &"platinum": 21, &"heartgold": 27} ## Text banks: the trainers' names, and three lines each.
const LINES: Dictionary[StringName, int] = {&"diamond": 555, &"platinum": 614, &"heartgold": 724}
const BANNED: Array[int] = [150, 151, 249, 250, 251, 382, 383, 384, 385, 386, 483, 484, 487, 489, 490, 491, 492, 493] ## `sBattleFrontierBanlist`
const LEVEL: int = 50
const MOST_STREAK: int = 9999
const MOST_POINTS: int = 9999
const AI: int = 7
const FRUSTRATION: int = 218
const POOLED_ROUNDS: int = 8 ## Those of the Factory and the Castle with trainers of their own.
const LAST_BATTLE: int = 6 ## Of such a round, from 0.
const SPARE_TRIES: int = 50 ## At sets whose items differ, before all of them get spare ones.

var memory: Dictionary
var run: Dictionary ## Empty outside a challenge.
var foes: Array[Dictionary] = [] ## `{number, class, name, party}`, two in a multi battle.
var family: StringName
var sets_from: StringName = &"btdpm" ## The archive of the Pokémon trainers draw from.
var _data: GameData
var _state: Gen4State
var _files: Gen4Files


func _init(data: GameData, state: Gen4State, record: String = "frontier") -> void:
	_data = data
	_state = state
	_files = data.gen4_files()
	family = Gen4Layout.family(data.id)
	memory = memory_of(state, record)


static func memory_of(state: Gen4State, record: String = "frontier") -> Dictionary:
	return state.extra.get_or_add(record, {})


static func eligible(state: Gen4State, needed: int) -> bool: ## `BattleTower_CheckIfPartyIsEligible`: that many, no two of a species nor holding the same item.
	return _fits(state.party.filter(may_enter), needed, 0, [])


static func may_enter(mon: Dictionary) -> bool:
	return not bool(mon.get("egg", false)) and int(mon["species"]) not in BANNED


static func refusal(mons: Array) -> int: ## `CheckDuplicateValues`, a [enum Gen4PartyPage.Entry].
	return [0, Gen4PartyPage.Entry.IDENTICAL, Gen4PartyPage.Entry.SAME_ITEMS][clash(mons)]


static func clash(mons: Array) -> int: ## 1 for two of a species, 2 for two of an item.
	for index: int in mons.size():
		for before: int in index:
			if not _apart(mons[index], mons[before]):
				return 1 if int(mons[index]["species"]) == int(mons[before]["species"]) else 2
	return 0


static func _fits(able: Array, needed: int, from: int, taken: Array) -> bool:
	if taken.size() == needed:
		return true
	for index: int in range(from, able.size()):
		if taken.all(func(other: Dictionary) -> bool: return _apart(other, able[index])) and _fits(able, needed, index + 1, taken + [able[index]]):
			return true
	return false


static func _apart(first: Dictionary, second: Dictionary) -> bool:
	return int(first["species"]) != int(second["species"]) and (int(first.get("item", 0)) == 0 or int(first["item"]) != int(second.get("item", 0)))


func _cell(list: String, index: int) -> int:
	var row: Array = memory.get(list, [])
	return int(row[index]) if index < row.size() else 0


func _set_cell(list: String, index: int, value: int) -> void:
	var row: Array = memory.get_or_add(list, [])
	while row.size() <= index:
		row.append(0)
	row[index] = value


func stat(number: int) -> int:
	return _cell("stats", number)


func set_stat(number: int, value: int) -> void:
	_set_cell("stats", number, mini(value, MOST_STREAK))


func _mon(row: PackedByteArray, trainer_id: int, personality: int, ivs: int, item: int, level: int = LEVEL) -> Dictionary: ## `BattleTower_InitFrontierPokemon`
	var trained: Array = range(6).filter(func(stat_index: int) -> bool: return row[10] >> stat_index & 1 == 1)
	var moves: Array = range(4).map(func(slot: int) -> int: return row.decode_u16(2 + slot * 2)).filter(func(move: int) -> bool: return move != 0)
	var mon: Dictionary = _created(row, level, {"iv": ivs, "personality": personality, "ot_id": trainer_id, "form": row.decode_u16(14), "moves": moves,
		"item": item, "friendship": 0 if FRUSTRATION in moves else Gen4Mon.MAX_FRIENDSHIP})
	for stat_index: int in trained:
		mon["evs"][stat_index] = mini(Gen4Mon.MAX_TOTAL_EVS / trained.size(), Gen4Mon.MAX_STAT_EVS)
	Gen4Mon.calculate_stats(_data, mon)
	Gen4Mon.heal(_data, mon)
	return mon


func _created(row: PackedByteArray, level: int, options: Dictionary) -> Dictionary:
	return Gen4Mon.create(_data, row.decode_u16(0), level, _state.random, options)


func _draw() -> int:
	return _state.random.next()


func _draw_trainer_id() -> int:
	var low: int = _draw()
	return low | _draw() << 16


## Which of a trainer's sets come, `{sets, spares}`: none of the species of [param beside], nor of its items as far as fifty tries go.
func _draw_sets(trainer: PackedByteArray, wanted: int, beside: Array) -> Dictionary:
	var rows: Array[PackedByteArray] = []
	var numbers: Array[int] = []
	var tries: int = 0
	while rows.size() < wanted:
		var number: int = trainer.decode_u16(4 + _draw() % trainer.decode_u16(2) * 2)
		var drawn: PackedByteArray = _files.member(sets_from, number)
		if _holds(rows, 0, drawn.decode_u16(0)) or beside.any(func(mon: Dictionary) -> bool: return int(mon["species"]) == drawn.decode_u16(0)):
			continue
		var item: int = drawn.decode_u16(12)
		if tries < SPARE_TRIES and item != 0 and (_holds(rows, 12, item) or beside.any(func(mon: Dictionary) -> bool: return int(mon.get("item", 0)) == item)):
			tries += 1
			continue
		rows.append(drawn)
		numbers.append(number)
	return {"sets": numbers, "spares": tries >= SPARE_TRIES}


static func _holds(rows: Array[PackedByteArray], at: int, value: int) -> bool:
	return rows.any(func(row: PackedByteArray) -> bool: return row.decode_u16(at) == value)


func _personality(trainer_id: int, nature: int) -> int:
	while true:
		var out: int = _draw()
		out |= _draw() << 16
		if out % Gen4Mon.NATURES == nature and not Gen4Mon.shiny_pair(trainer_id, out):
			return out
	return 0


func _named(foe: Dictionary, ai: int = AI) -> Dictionary:
	return _seated(foe, ai, line(foe["number"], 1), line(foe["number"], 2))


func _seated(foe: Dictionary, ai: int, won: String, lost: String) -> Dictionary: ## With the last words of whoever won or lost.
	return {"class": foe["class"], "class_name": _class_name(int(foe["class"])), "name": foe["name"], "ai_flags": ai, "items": [], "won": won, "lost": lost}


func _class_name(number: int) -> String:
	return Gen4Records.texts(_data.id, _files, &"trainer_classes")[number]


func _leveled(mon: Dictionary) -> Dictionary: ## A copy, whose level nothing earned here raises, down to 50.
	var out: Dictionary = mon.duplicate(true)
	if int(out["level"]) > LEVEL:
		out["exp"] = Gen4Mon.exp_for_level(_data, int(out["species"]), LEVEL)
		Gen4Mon.calculate_stats(_data, out)
	return out


func who(number: int) -> Dictionary:
	return {"number": number, "class": _files.member(&"btdtr", number).decode_u16(0), "name": _data.gen4_text(NAMES[family])[number]}


func _pooled(round_now: int, battle: int) -> int: ## `BattleFactory_GetOpponentTrainerID` and `BattleCastle_GetOpponentTrainerID`, whose tables are the same.
	var pools: PackedByteArray = Gen4Tables.of(_files, &"factory_pools")
	var row: int = mini(round_now, POOLED_ROUNDS - 1) * 8 + (4 if battle % (LAST_BATTLE + 1) == LAST_BATTLE else 0)
	var first: int = pools.decode_u16(row)
	return first + _draw() % (pools.decode_u16(row + 2) - first)


static func round_ai(round_now: int) -> int: ## `BattleFactory_GetAIMask` and `BattleCastle_GetAIMask`
	return [0, 0, 1, 1][round_now] if round_now < 4 else AI


static func ivs_of(number: int) -> int: ## `GetIVsForTrainer`
	return mini(3 + maxi(0, (number - 80) / 20) * 3, 21) if number < 220 else 31


func looks_of(trainer_class: int, otherwise: int = 2) -> int: # `OBJ_EVENT_GFX_SCHOOL_KID_M`
	var people: PackedByteArray = Gen4Tables.of(_files, &"tower_people")
	for at: int in range(0, people.size(), 4):
		if people.decode_u16(at) == trainer_class:
			return people.decode_u16(at + 2)
	return otherwise


func line(number: int, which: int = 0) -> String: ## What a trainer says before the battle, on winning it, on losing it.
	return _data.gen4_text(LINES[family])[number * 3 + which]


func pay(points: int) -> int:
	_state.extra["battle_points"] = clampi(int(_state.extra.get("battle_points", 0)) + points, 0, MOST_POINTS)
	if points > 0:
		Gen4TelevisionNews.points_won(_state, points)
	if points > 0 and Gen4FieldRecords.POINTS_WON.has(family):
		Gen4FieldRecords.add(_state, Gen4FieldRecords.POINTS_WON[family], points)
	return points
