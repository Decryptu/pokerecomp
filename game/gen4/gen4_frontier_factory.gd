class_name Gen4FrontierFactory
extends Gen4FrontierHall
## `battle_factory.c` and `battle_factory_helpers.c`: seven trainers to a round, fought with rented Pokémon, one of
## which may be traded for one of the last trainer's. `state.extra.frontier.factory` is the round.

enum Mode { SINGLE, DOUBLE, MULTI, WIFI }
enum Ask { OPEN = 1, SET_MODE, PICKED, STREAK, WON_ONE, RESET = 7, KEPT = 9, KEEP, NEXT = 14, SPECIES, MOVE, TYPE, COMMON, ROUND, LOOKS, LOST, WON, BATTLE, LINK = 27, SEVERAL, MODE,
	FLOOR, CORRIDOR, CORRIDOR_STOPS, TRAINERS, RENTED, POINTS, TRADED, KIND, PARTNERS, FOES, RENTALS, SEEN_HEAD } ## `BF_FUNC_*`
enum Stat { BEST, LATEST, BEST_TRADES, TRADES }

const ROUND: int = 7
const ROUNDS: int = 8 ## Those with trainers and Pokémon of their own.
const RENTALS: int = 6
const PARTY: Array[int] = [3, 3, 2, 2]
const FOES: Array[int] = [3, 3, 4, 4]
const TYPES: Array[int] = [0x81, 0x83, 0x8F, 0x8F]
const FIRST_STAT: int = 10
const HEAD: Dictionary[int, int] = {21: 309, 49: 310} ## Thorton, by the battle of a single streak.
const HEAD_POINTS: int = 20
const POINTS: Array[int] = [0, 5, 5, 5, 5, 7, 7, 8, 9]
const TRADES: Dictionary[StringName, int] = {&"platinum": 0x40, &"heartgold": 0x41}
const UPGRADES: Array[int] = [6, 13, 20, 27, 34] ## So many trades make one more rental come out of the next round's Pokémon.
const PLACE: int = 19 ## `BACKGROUND_BATTLE_FACTORY` and `TERRAIN_BATTLE_FACTORY`.
const UNKNOWN: Dictionary[StringName, int] = {&"platinum": 363, &"heartgold": 193} ## The text bank of who owns a rental.
const POOL_SIZE: int = 8
const POOLS: int = 10
const OPEN_RENTALS: int = 64 ## Where the pools begin: behind the trainers of eight rounds.
const FIFTY: int = 144
const OPEN_FOES: int = 224
const NO_TYPE: int = 0xFF

var rentals: Array = [] ## `{set, ivs, mon}`: the six on offer, or after a battle those the trainer had.
var next_foes: Array = [] ## Of the trainer to come, whom the party of `run.foes` still hides.
var _tables: PackedByteArray


func _init(data: GameData, state: Gen4State) -> void:
	super(data, state)
	run = memory.get("factory", {})
	_tables = Gen4Tables.of(_files, &"factory_pools")


func level() -> int:
	return 100 if bool(run["open"]) else LEVEL


func mode() -> Mode:
	return int(run["mode"]) as Mode


func _at(which: Stat) -> int:
	return _place(mode(), int(run["open"])) + which


static func _place(of: int, open: int) -> int:
	return FIRST_STAT + of * 8 + open * 4


func _flag() -> int:
	return 1 << (int(run["open"]) * 4 + mode())


func forget(of: int, open: int) -> void: ## `ScrCmd_DeleteActiveBattleFactoryStreak`
	memory["factory_flags"] = int(memory.get("factory_flags", 0)) & ~(1 << (open * 4 + of))
	set_stat(_place(of, open) + Stat.LATEST, 0)
	set_stat(_place(of, open) + Stat.TRADES, 0)


func start(of: Mode, open: bool) -> void: ## `BattleFactory_Init`
	run = {"mode": of, "open": int(open), "battle": 0, "trainers": [], "party": [], "foes": [], "streak": 0, "trades": 0, "kept": false}
	if int(memory.get("factory_flags", 0)) & _flag() != 0:
		run["streak"] = stat(_at(Stat.LATEST))
		run["trades"] = stat(_at(Stat.TRADES))
	run["round"] = int(run["streak"]) / ROUND
	memory["factory"] = run


func load_round(resuming: bool) -> void: ## `BattleFactory_LoadTrainersAndRentalsForRound`
	if resuming:
		run["kept"] = false
		return
	run["trainers"] = []
	while run["trainers"].size() < ROUND * 2:
		var trainer: int = _trainer(run["trainers"].size())
		if trainer not in run["trainers"]:
			run["trainers"].append(trainer)
	rentals = _entered(_drawn(_rental_pool(), RENTALS, [], int(run["trades"])))
	for from: int in [4, 5]:
		var to: int = _draw() % RENTALS
		var moved: Dictionary = rentals[from]
		rentals[from] = rentals[to]
		rentals[to] = moved
	next_foes = _entered(_drawn(_foe_pool(), FOES[mode()], rentals))


func _trainer(battle: int) -> int: ## `BattleFactory_GetOpponentTrainerID`
	var round_now: int = mini(int(run["round"]), ROUNDS - 1)
	if mode() == Mode.SINGLE and HEAD.has(round_now * ROUND + battle + 1):
		return HEAD[round_now * ROUND + battle + 1]
	var row: int = round_now * 8 + (4 if battle % ROUND == ROUND - 1 else 0)
	var first: int = _tables.decode_u16(row)
	return first + _draw() % (_tables.decode_u16(row + 2) - first)


func _rental_pool() -> int:
	return (OPEN_RENTALS if bool(run["open"]) else FIFTY) + mini(int(run["round"]), ROUNDS - 1) * POOL_SIZE


func _foe_pool() -> int:
	var from: int = OPEN_FOES if bool(run["open"]) else FIFTY
	for index: int in POOLS - 1:
		if trainer() < _tables.decode_u16(from + index * POOL_SIZE):
			return from + index * POOL_SIZE
	return from + (POOLS - 1) * POOL_SIZE


func _drawn(pool: int, count: int, beside: Array, trades: int = 0) -> Array: ## `BattleFactory_SelectPokemonFromPool`: `{set, ivs}`, none of a species or an item of another or of [param beside].
	var better: int = 0 if trades == 0 else UPGRADES.filter(func(needed: int) -> bool: return trades > needed).size()
	var out: Array = []
	var taken: Array = beside.map(func(row: Dictionary) -> Vector2i: return Vector2i(int(row["mon"]["species"]), int(row["mon"]["item"])))
	while out.size() < count:
		var from: int = pool + (POOL_SIZE if out.size() >= count - better and _tables[pool + 7] == 1 else 0)
		var last: int = _tables.decode_u16(from + 4)
		var number: int = last - _draw() % (last - _tables.decode_u16(from + 2) + 1)
		var row: PackedByteArray = _files.member(&"btdpm", number)
		var pair := Vector2i(row.decode_u16(0), row.decode_u16(12))
		if taken.any(func(other: Vector2i) -> bool: return other.x == pair.x or other.y == pair.y):
			continue
		taken.append(pair)
		out.append({"set": number, "ivs": _tables[from + 6]})
	return out


func _entered(drawn: Array) -> Array: ## `BattleFrontier_LoadFrontierPokemon`; their trainer is unknown.
	for taken: Dictionary in drawn:
		var row: PackedByteArray = _files.member(&"btdpm", int(taken["set"]))
		var trainer_id: int = _draw()
		trainer_id |= _draw() << 16
		taken["mon"] = _mon(row, trainer_id, _personality(trainer_id, row[11]), int(taken["ivs"]), row.decode_u16(12), level())
		taken["mon"]["ot_name"] = _data.gen4_text(UNKNOWN[family])[0]
	return drawn


func trainer(beside: int = 0) -> int:
	return int(run["trainers"][int(run["battle"]) + beside * ROUND])


func rent(slots: Array) -> void: ## `BattleFactory_AddSelectedRentalsToParty`
	run["party"] = slots.slice(0, PARTY[mode()]).map(func(slot: int) -> Dictionary: return rentals[slot])
	run["foes"] = next_foes


func draw_next() -> void: ## `BattleFactory_SetupNextOpponent`: the last one's Pokémon are the ones to trade for.
	next_foes = _entered(_drawn(_foe_pool(), FOES[mode()], run["party"] + run["foes"]))


func trade(mine: int, theirs: int) -> void: ## `BattleFactory_ApplyTrade`
	run["party"][mine] = run["foes"][theirs]
	run["trades"] = mini(int(run["trades"]) + 1, MOST_STREAK)
	Gen4FieldRecords.add(_state, TRADES[family])


func meet_next() -> void: ## `BattleFactory_SetupNextOpponentsParty`
	run["foes"] = next_foes


func common_type() -> int: ## The one two or more of the next trainer's Pokémon have.
	var counts := PackedInt32Array()
	counts.resize(18)
	for row: Dictionary in next_foes:
		var types: Array = Gen4Mon.record(_data, int(row["mon"]["species"]), int(row["mon"].get("form", 0)))["types"]
		counts[int(types[0])] += 1
		if int(types[1]) != int(types[0]):
			counts[int(types[1])] += 1
	var most: int = 0
	for type: int in counts.size():
		if counts[type] > counts[most]:
			most = type
	return most if counts[most] > 1 else NO_TYPE


func next_kind() -> int: ## 0, or 1 and 2 for Thorton.
	return HEAD.keys().find(int(run["streak"]) + 1) + 1 if mode() == Mode.SINGLE else 0


func finish(won: bool) -> void: ## `BattleFactory_Save`: a round is over.
	if won:
		run["round"] = mini(int(run["round"]) + 1, ROUNDS)
		run["battle"] = 0
	keep_count()
	var best: int = stat(_at(Stat.BEST))
	if int(run["streak"]) >= best:
		set_stat(_at(Stat.BEST), int(run["streak"]))
		set_stat(_at(Stat.BEST_TRADES), maxi(int(run["trades"]), stat(_at(Stat.BEST_TRADES)) if int(run["streak"]) == best else 0))
	var flags: int = int(memory.get("factory_flags", 0)) & ~_flag()
	memory["factory_flags"] = flags | (_flag() if won else 0)


func keep_count() -> void:
	set_stat(_at(Stat.LATEST), int(run["streak"]))
	set_stat(_at(Stat.TRADES), int(run["trades"]))


func points() -> int: ## `BattleFactory_GetEarnedBP`
	return HEAD_POINTS if mode() == Mode.SINGLE and HEAD.has(int(run["streak"])) else POINTS[mini(int(run["round"]), ROUNDS)]


func setup(own: Dictionary) -> Dictionary: ## `BattleFactory_SetupBattle`
	var fresh := func(row: Dictionary) -> Dictionary: return (row["mon"] as Dictionary).duplicate(true)
	return own.merged({"type": TYPES[mode()], "player": run["party"].map(fresh), "enemy": run["foes"].map(fresh), "trainer_a": trainer(), "background": PLACE, "terrain": PLACE,
		"trainers": {1: _named(_who(trainer()), _ai())}}, true)


func _who(number: int) -> Dictionary:
	return {"number": number, "class": _files.member(&"btdtr", number).decode_u16(0), "name": _data.gen4_text(NAMES[family])[number]}


func looks(beside: int) -> int:
	return looks_of(int(_who(trainer(beside))["class"]))


func _ai() -> int: ## `BattleFactory_GetAIMask`
	if mode() == Mode.SINGLE and trainer() in HEAD.values():
		return AI
	return [0, 0, 1, 1][int(run["round"])] if int(run["round"]) < 4 else AI


func beat_one() -> int:
	run["battle"] = int(run["battle"]) + 1
	return int(run["battle"])


func heal() -> void: ## Before each battle, on both sides.
	for row: Dictionary in run["party"] + run["foes"]:
		Gen4Mon.heal(_data, row["mon"])
