class_name Gen3BattleTower
extends Gen3Facility # battle_tower.c in Ruby and Sapphire: who comes next, with which Pokémon, and what a streak earns. Emerald's is one of [Gen3Frontier]'s.

enum State { NONE, STARTED, PAUSED, GREETED, WON, LOST, PRIZE_LEFT } # `var_4AE`, a value to each level.

const ROWS: Dictionary = {
	"BattleTowerMapScript2": [&"_arrive"], "ChooseNextBattleTowerTrainer": [&"_choose_trainer"], "CheckPartyBattleTowerBanlist": [&"_check_party"],
	"PrintBattleTowerTrainerGreeting": [&"_greet"], "SetBattleTowerProperty": [&"_set_property"], "BattleTowerUtil": [&"_tell_property"],
	"SetBattleTowerParty": [&"_bring_party"], "SaveBattleTowerProgress": [&"_keep_progress"], "DetermineBattleTowerPrize": [&"_choose_prize"],
	"GiveBattleTowerPrize": [&"_give_prize"], "AwardBattleTowerRibbons": [&"_award_ribbons"], "GetBestBattleTowerStreak": [&"_best_streak"],
	"ShowBattleTowerRecords": [&"_show_records"], "TryEnableBravoTrainerBattleTower": [&"_nothing"],
}
const BATTLES: int = 7 # To a challenge.
const MOST_CHALLENGES: int = 1430
const PARTY: int = 3
const LEVELS: Array[int] = [50, 100]
const TIERS: Array = [[20, 6, 0], [30, 9, 30], [40, 12, 60], [50, 15, 90], [60, 18, 120], [70, 21, 150], [80, 31, 180], [100, 31, 200]] # Trainers up to, their Pokémon's IVs and the first they pick from.
const POOL: int = 60
const LAST_POOL: int = 100
const LONG_STREAK: int = 5
const STAT_BEST: int = 32
const EMPTY: Dictionary = {"states": [0, 0], "level": 0, "battles": [0, 0], "challenges": [0, 0], "trainer": 0, "fought": [], "chosen": [], "prize": 0, "wins": 0, "saved": 0,
	"records": [0, 0], "streaks": [0, 0], "best": 0, "last_level": 0}

var _before: int = 0 # `gBattleStruct->unk160FB`, the state a refused save puts back.


func rows() -> Dictionary:
	return ROWS


static func of(from: Gen3EventData) -> Dictionary:
	from.frontier.merge(EMPTY.duplicate(true))
	return from.frontier


static func streak(tower: Dictionary, level: int) -> int: # `GetCurrentBattleTowerWinStreak`.
	var won: int = (int(tower["challenges"][level]) - 1) * BATTLES - 1 + int(tower["battles"][level])
	return MOST_WINS if won & 0xFFFF > MOST_WINS else won


func _nothing() -> void:
	pass


func _arrive() -> void: # `sub_8134548`: what the receptionist has to say, by how the last challenge was left.
	var tower: Dictionary = of(events)
	var told: bool = false
	for level: int in 2:
		var says: int = {State.STARTED: 1, State.WON: 2, State.LOST: 3, State.PAUSED: 4}.get(int(tower["states"][level]), 5)
		if int(tower["states"][level]) in [State.GREETED, State.PRIZE_LEFT]:
			continue
		if says in [1, 5]:
			_reset(tower, level)
		if says != 5 or not told:
			events.var_set(VAR_TEMP_0, says)
		told = told or says != 5
	if tower["states"].all(func(state: Variant) -> bool: return int(state) in [State.GREETED, State.PRIZE_LEFT]):
		events.var_set(VAR_TEMP_0, 5)


func _reset(tower: Dictionary, level: int) -> void:
	tower["states"][level] = State.NONE
	tower["battles"][level] = 1
	tower["challenges"][level] = 1


func _choose_trainer() -> void:
	var tower: Dictionary = of(events)
	var level: int = int(tower["level"])
	var battle: int = int(tower["battles"][level])
	var challenge: int = int(tower["challenges"][level])
	var fought: Array = (tower["fought"] as Array).slice(0, battle - 1)
	var number: int = -1
	while number < 0 or number in fought:
		var roll: int = events.random.next() & 0xFF
		if challenge > BATTLES:
			number = (roll * 30 >> 8) + 70
		elif battle == BATTLES:
			number = (roll * 5 >> 7) + (challenge - 1) * 10 + 20
		else:
			number = (roll * 5 >> 6) + (challenge - 1) * 10
	tower["trainer"] = number
	if battle < BATTLES:
		tower["fought"] = fought + [number]
	events.var_set(VAR_PERSON, _person(_trainer_class(number)))


func _trainer_class(number: int) -> int:
	return _assets.bytes("trainers")[number * Gen3BattleTowerAssets.TRAINER_BYTES]


func _greet() -> void:
	var at: int = int(of(events)["trainer"]) * Gen3BattleTowerAssets.TRAINER_BYTES + 12
	var words: Array = range(6).map(func(word: int) -> int: return _assets.bytes("trainers").decode_u16(at + word * 2))
	services.field_text = _scrolled(Gen3EasyChat.new(data, events).lines(words, 2, 3))


func opponent() -> Dictionary: # `FillBattleTowerTrainerParty`, and how the battle names and shows them.
	var number: int = int(of(events)["trainer"])
	return _shown(_name_of(number), _trainer_class(number), _team(number))


func _name_of(number: int) -> String:
	return Gen3Text.decode_fixed(data.id, _assets.bytes("trainers"), number * Gen3BattleTowerAssets.TRAINER_BYTES + 1, 8)


func _team(number: int) -> Array[Dictionary]:
	var level: int = int(of(events)["level"])
	var table: PackedByteArray = _assets.bytes("mons_%d" % LEVELS[level])
	var tier: Array = TIERS.filter(func(row: Array) -> bool: return number < int(row[0]))[0]
	var asked: int = _assets.bytes("trainers")[number * Gen3BattleTowerAssets.TRAINER_BYTES + 9]
	var friendship: int = 255
	var out: Array[Dictionary] = []
	while out.size() < PARTY:
		var row: int = ((events.random.next() & 0xFF) * (LAST_POOL if tier == TIERS.back() else POOL) / 256 + int(tier[2])) * Gen3BattleTowerAssets.MON_BYTES
		var species: int = data.gen3_species_number(table.decode_u16(row))
		var item: int = _assets.bytes("items").decode_u16(table[row + 2] * 2)
		if table[row + 3] & asked != asked or _twins({"species": species, "item": item}, out):
			continue
		var moves: Array = range(4).map(func(slot: int) -> int: return table.decode_u16(row + 4 + slot * 2))
		if FRUSTRATION in moves:
			friendship = 0
		var mon: Dictionary = Gen3Mon.create(data, species, LEVELS[level], events.random, {"iv": int(tier[1]), "ot_id": events.trainer_id, "item": item, "moves": moves})
		out.append(_train(mon, _spread(table[row + 12]), friendship))
	return out


func _check_party() -> void: # Three that may enter together; if there are not, the names of those kept out.
	var level: int = events.var_get(Gen3ScriptServices.VAR_RESULT)
	var refused: bool = _able(level) < PARTY
	events.var_set(0x8004, int(refused))
	if refused:
		services.strings[0] = _kept_out()
	else:
		of(events)["level"] = level


func _set_property() -> void:
	var tower: Dictionary = of(events)
	var level: int = int(tower["level"])
	var value: int = events.var_get(0x8005)
	match events.var_get(0x8004):
		0:
			_before = int(tower["states"][level])
			tower["states"][level] = value
		1: tower["level"] = value
		2: tower["battles"][level] = value
		3: tower["challenges"][level] = value
		4: tower["trainer"] = value
		5: tower["chosen"] = events.chosen_party.duplicate()
		6:
			tower["wins"] = mini(int(tower["wins"]) + 1, MOST_WINS)
			tower["battles"][level] = int(tower["battles"][level]) + 1
			_keep_streak(tower)
			result(int(tower["battles"][level]))
			services.strings[0] = str(int(tower["battles"][level]))
		7:
			tower["challenges"][level] = mini(int(tower["challenges"][level]) + 1, MOST_CHALLENGES)
			_keep_streak(tower)
			result(int(tower["challenges"][level]))
		8: tower["saved"] = value
		11 when int(tower["states"][level]) != State.GREETED: _reset(tower, level)
		var asked: _close_property(tower, asked)


func _close_property(tower: Dictionary, asked: int) -> void: # The rows both specials share.
	var level: int = int(tower["level"])
	match asked:
		10: events.stats[STAT_BEST] = int(tower["best"])
		12: tower["states"][level] = _before
		13: tower["streaks"][level] = streak(tower, level)
		14: tower["last_level"] = level


func _tell_property() -> void:
	var tower: Dictionary = of(events)
	var level: int = int(tower["level"])
	match events.var_get(0x8004):
		0: result(int(tower["states"][level]))
		1: result(level)
		2: result(int(tower["battles"][level]))
		3: result(int(tower["challenges"][level]))
		4: result(int(tower["trainer"]))
		8: result(int(tower["saved"]))
		9: result(streak(tower, level))
		11: _reset(tower, level)
		var asked: _close_property(tower, asked)


func _bring_party() -> void:
	events.chosen_party.assign(of(events)["chosen"])
	events.party.assign(events.chosen_party.map(func(index: int) -> Dictionary: return events.party[index]))


func _keep_streak(tower: Dictionary) -> void: # `SaveCurrentWinStreak`.
	var level: int = int(tower["level"])
	tower["records"][level] = maxi(int(tower["records"][level]), streak(tower, level))
	tower["best"] = mini(maxi(int(tower["records"][0]), int(tower["records"][1])), MOST_WINS)
	events.stats[STAT_BEST] = int(tower["best"])


func _keep_progress() -> void:
	var tower: Dictionary = of(events)
	var level: int = int(tower["level"])
	var state: int = events.var_get(0x8004)
	if state in [State.NONE, State.GREETED] and (int(tower["challenges"][level]) > 1 or int(tower["battles"][level]) > 1):
		_keep_streak(tower)
	_note_interview(_name_of(int(tower["trainer"])))
	if state != State.GREETED:
		tower["states"][level] = state
	events.var_set(VAR_TEMP_0, 0)
	tower["saved"] = 1
	requests.append({"kind": "save_progress"})


func interview() -> Dictionary:
	var level: int = int(of(events)["last_level"])
	return {"fights": streak(of(events), level), "level": str(LEVELS[level])}


func _choose_prize() -> void:
	var tower: Dictionary = of(events)
	var prizes: PackedByteArray = _assets.bytes("long_prizes" if int(tower["challenges"][int(tower["level"])]) - 1 > LONG_STREAK else "short_prizes")
	tower["prize"] = prizes.decode_u16(events.random.next() % (prizes.size() / 2) * 2)


func _give_prize() -> void:
	var tower: Dictionary = of(events)
	var given: bool = events.bag.add(int(tower["prize"]), 1)
	result(int(given))
	if given:
		services.strings[0] = String(data.item(int(tower["prize"])).get("name", ""))
	else:
		tower["states"][int(tower["level"])] = State.PRIZE_LEFT


func _award_ribbons() -> void:
	var tower: Dictionary = of(events)
	var level: int = int(tower["level"])
	_award(level, tower["chosen"] if streak(tower, level) > RIBBON_STREAK else [], events.party)


func _best_streak() -> int:
	return int(events.stats.get(STAT_BEST, 0))


func _show_records() -> void: # A streak still running is the current one, any other the last.
	var tower: Dictionary = of(events)
	var running: Array = tower["states"].map(func(state: Variant) -> bool: return int(state) in [State.PAUSED, State.GREETED, State.PRIZE_LEFT])
	requests.append({"kind": "tower_board", "running": running, "streaks": tower["streaks"], "records": tower["records"]})
