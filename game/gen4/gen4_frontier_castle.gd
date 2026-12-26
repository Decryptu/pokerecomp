class_name Gen4FrontierCastle
extends Gen4FrontierHall
## `battle_castle.c`, `battle_castle_helpers.c` and what `applications/frontier/battle_castle` sells: seven trainers to
## a round, met with a party that nothing heals but Castle Points. `state.extra.frontier.castle` is the round, its
## `party` the copies that fight, whose own held items stay at home.

enum Mode { SINGLE, DOUBLE, MULTI, WIFI }
enum Ask { STREAK = 4, WON_ONE, RESET = 7, KEPT = 9, KEEP, NEXT = 14, SPECIES, MOVE, MODE, ROUND = 19, LOOKS, LOST, WON,
	BATTLE, FAINTED = 25, EARNED = 27, READY, TURN = 30, SECOND = 34, SEVERAL, EMBLEM, POINTS = 38, HEARD_DARACH, KIND, SEEN_VALET = 43 } ## `BC_FUNC_*`
enum Lobby { ENOUGH, RUNNING, FORGET = 3, SELECT } ## `BC_LOBBY_FUNC_*`
enum Stat { BEST, LATEST, POINTS, SPENT, BEST_POINTS, HEALING, RENTALS, KNOWLEDGE }
enum Heal { HP, PP, ALL }
enum Shift { NONE, UP, DOWN } ## `LEVEL_ADJUSTMENT_*`

const ROUND: int = 7
const TYPES: Array[int] = [0x81, 0x83]
const TEAM: int = 3
const FIRST_STAT: int = 70
const STATS: int = 8 ## Of each mode.
const DARACH: Dictionary[int, int] = {21: 313, 49: 314} ## By the battle of a single streak.
const DARACH_POINTS: int = 20
const POINTS: Array[int] = [0, 3, 3, 4, 4, 5, 5, 7, 7]
const PLACE: int = 21 ## `BACKGROUND_BATTLE_CASTLE` and `TERRAIN_BATTLE_CASTLE`.
const RECEIVED: Dictionary[StringName, int] = {&"platinum": 65, &"heartgold": 66} ## Of [Gen4FieldRecords].
const FIRST_RANK: int = 1
const START_POINTS: int = 10
const SPENT_PP: Array[Vector2i] = [Vector2i(5, 8), Vector2i(10, 6), Vector2i(15, 4)] ## At most so much, for so many points.
const RAISED_POINTS: int = 7
const HEAL_COSTS: Array[int] = [10, 8, 12]
const RANK_COSTS: Dictionary[int, Array] = {Stat.HEALING: [100, 100], Stat.RENTALS: [100, 150], Stat.KNOWLEDGE: [50]}
const STEP: int = 5 ## Levels.
const RENTED: Array[StringName] = [&"castle_berries", &"castle_items"]
const ON_OFFER: Array = [[8, 8, 32], [0, 12, 27]] ## How many of either, by rank.

var known: Array[Dictionary] = [] ## What was paid for of each of the trainer's Pokémon: `seen`, `stats`, `moves`, and `shift`.
var fainted: bool = false ## One of the party, in the last battle.
var _pp: int = 0 ## Of the party as the battle began.


func _init(data: GameData, state: Gen4State) -> void:
	super(data, state)
	run = memory.get("castle", {})
	_forget_foes()


static func eligible(state: Gen4State, needed: int) -> bool: ## What they hold stays at home, and may be the same.
	return _kinds(state.party.filter(may_enter)) >= needed


static func refusal(mons: Array) -> int: ## `CheckEqualityInArray`, a [enum Gen4PartyPage.Entry].
	return Gen4PartyPage.Entry.IDENTICAL if _kinds(mons) < mons.size() else 0


static func _kinds(mons: Array) -> int:
	var species: Dictionary = {}
	for mon: Dictionary in mons:
		species[int(mon["species"])] = true
	return species.size()


func mode() -> Mode:
	return int(run["mode"]) as Mode


static func _place(of: int) -> int:
	return FIRST_STAT + of * STATS


func at(which: Stat) -> int:
	return stat(_place(mode()) + which)


func _put(which: Stat, value: int) -> void:
	set_stat(_place(mode()) + which, value)


func active(of: int) -> bool: ## The streak goes on: its last round was won.
	return int(memory.get("castle_flags", 0)) >> of & 1 == 1


func _set_standing(of: int, on: bool) -> void:
	memory["castle_flags"] = int(memory.get("castle_flags", 0)) & ~(1 << of) | int(on) << of


func forget(of: int) -> void: ## `BattleCastle_ClearActiveStreak`
	_set_standing(of, false)
	for which: Stat in [Stat.LATEST, Stat.POINTS]:
		set_stat(_place(of) + which, 0)
	_reset_ranks(of)


func _reset_ranks(of: int) -> void:
	for which: Stat in RANK_COSTS:
		set_stat(_place(of) + which, FIRST_RANK)


func start(of: Mode, slots: Array) -> void: ## `BattleCastle_Init`
	run = {"mode": of, "battle": 0, "trainers": [], "streak": 0, "slots": slots.slice(0, TEAM), "party": [], "sets": [], "kept": false}
	if active(of):
		run["streak"] = at(Stat.LATEST)
	else:
		_put(Stat.POINTS, 0)
		_put(Stat.SPENT, 0)
		_reset_ranks(of)
	run["round"] = int(run["streak"]) / ROUND
	_put(Stat.POINTS, at(Stat.POINTS) + START_POINTS)
	for slot: int in run["slots"]:
		var mon: Dictionary = _leveled(_state.party[slot])
		mon["item"] = 0
		run["party"].append(mon)
	memory["castle"] = run


func load_round(resuming: bool) -> void: ## `BattleCastle_LoadTrainersForRound`; the foes of a round that goes on are drawn as it does.
	if resuming:
		_resume()
		return
	_pp = _pp_left()
	run["trainers"] = []
	while run["trainers"].size() < ROUND * 2:
		var number: int = _trainer(run["trainers"].size())
		if number not in run["trainers"]:
			run["trainers"].append(number)
	draw_foes()


func _resume() -> void: ## A cartridge's save tells only what a round changes in the party.
	run["kept"] = false
	run["streak"] = at(Stat.LATEST)
	run["round"] = int(run["streak"]) / ROUND
	for index: int in run["party"].size():
		var told: Dictionary = run["party"][index]
		if not told.has("species"):
			var mon: Dictionary = _leveled(_state.party[int(run["slots"][index])])
			mon.merge(told, true)
			mon["pp"] = told["pp"].slice(0, mon["moves"].size())
			run["party"][index] = mon


func _trainer(battle: int) -> int:
	var met: int = int(run["round"]) * ROUND + battle + 1
	return DARACH[met] if mode() == Mode.SINGLE and DARACH.has(met) else _pooled(int(run["round"]), battle)


func trainer(beside: int = 0) -> int:
	return int(run["trainers"][int(run["battle"]) + beside * ROUND])


func looks(beside: int) -> int:
	return looks_of(int(who(trainer(beside))["class"]))


func draw_foes() -> void: ## `BattleFrontier_GetPokemonForTrainers` and `BattleCastle_SetupOpponentsParty`: none of a species or an item of another.
	var row: PackedByteArray = _files.member(&"btdtr", trainer())
	var sets: Array[PackedByteArray] = []
	run["sets"] = []
	while sets.size() < TEAM:
		var number: int = row.decode_u16(4 + _draw() % row.decode_u16(2) * 2)
		var drawn: PackedByteArray = _files.member(&"btdpm", number)
		if sets.all(func(other: PackedByteArray) -> bool: return other.decode_u16(0) != drawn.decode_u16(0) and other.decode_u16(12) != drawn.decode_u16(12)):
			sets.append(drawn)
			run["sets"].append(number)
	var party: Array = []
	for drawn: PackedByteArray in sets:
		var trainer_id: int = _draw()
		trainer_id |= _draw() << 16
		party.append(_mon(drawn, trainer_id, _personality(trainer_id, drawn[11]), ivs_of(trainer()), drawn.decode_u16(12)))
	foes = [who(trainer()).merged({"party": party})]


func setup(own: Dictionary) -> Dictionary: ## `BattleCastle_SetupBattle`. The battle leaves the party as it ends.
	for mon: Dictionary in foes[0]["party"]:
		Gen4Mon.heal(_data, mon)
	var ai: int = AI if mode() == Mode.SINGLE and trainer() in DARACH.values() else round_ai(int(run["round"]))
	return own.merged({"type": TYPES[mode()], "player": run["party"], "enemy": foes[0]["party"], "trainer_a": trainer(), "background": PLACE, "terrain": PLACE,
		"trainers": {1: _named(foes[0], ai)}}, true)


func _pp_left() -> int:
	return run["party"].reduce(func(sum: int, mon: Dictionary) -> int: return sum + mon["pp"].reduce(func(own: int, left: Variant) -> int: return own + int(left), 0), 0)


func earn() -> int: ## `BattleCastle_CalcCPEarnedFromBattle`
	var out: int = 0
	fainted = false
	for mon: Dictionary in run["party"]:
		var hp: int = int(mon["hp"])
		var most: int = Gen4Mon.max_hp(mon)
		if hp == 0:
			fainted = true
			continue
		out += 3 + (3 if hp == most else 2 if hp >= most / 2 else 1) + int(int(mon["status"]) == 0)
	for row: Vector2i in SPENT_PP:
		if _pp - _pp_left() <= row.x:
			out += row.y
			break
	out += known.filter(func(row: Dictionary) -> bool: return row["shift"] == Shift.UP).size() * RAISED_POINTS
	return maxi(out, 1)


func receive(of: int, points: int) -> void: ## `BattleCastle_ReceiveCastlePoints`
	set_stat(_place(of) + Stat.POINTS, stat(_place(of) + Stat.POINTS) + points)
	Gen4FieldRecords.add(_state, RECEIVED[family], points)


func points_of(of: int) -> int:
	return stat(_place(of) + Stat.POINTS)


func spend(of: int, points: int) -> void: ## `BattleCastle_SpendCastlePoints`
	set_stat(_place(of) + Stat.POINTS, points_of(of) - points)
	set_stat(_place(of) + Stat.SPENT, stat(_place(of) + Stat.SPENT) + points)


func pay_for(cost: int) -> bool:
	if at(Stat.POINTS) < cost:
		return false
	spend(mode(), cost)
	return true


func make_ready() -> void: ## `BattleCastle_PrepForNextBattle`
	_pp = _pp_left()
	for mon: Dictionary in run["party"]:
		mon["hp"] = maxi(int(mon["hp"]), 1)
		mon["status"] = 0
	_forget_foes()


func _forget_foes() -> void:
	known = []
	for _slot: int in TEAM:
		known.append({"seen": false, "stats": false, "moves": false, "shift": Shift.NONE})


func won_one() -> void:
	run["streak"] = mini(int(run["streak"]) + 1, MOST_STREAK)


func beat_one() -> int:
	run["battle"] = int(run["battle"]) + 1
	return int(run["battle"])


func next_kind() -> int: ## 0, or 1 and 2 for Darach.
	return DARACH.keys().find(int(run["streak"]) + 1) + 1 if mode() == Mode.SINGLE else 0


func keep() -> void: ## `BattleCastle_Save` in mid-round.
	_put(Stat.LATEST, int(run["streak"]))
	run["kept"] = true


func finish(won: bool) -> void: ## `BattleCastle_SaveOnLoss` or `BattleCastle_SaveOnCompletingRound`
	if won:
		run["round"] = mini(int(run["round"]) + 1, POOLED_ROUNDS)
		run["battle"] = 0
	else:
		_reset_ranks(mode())
	var streak: int = int(run["streak"])
	_put(Stat.LATEST, streak)
	var best: int = at(Stat.BEST)
	if streak >= best:
		_put(Stat.BEST, streak)
		_put(Stat.BEST_POINTS, maxi(at(Stat.POINTS), at(Stat.BEST_POINTS) if streak == best else 0))
	_set_standing(mode(), won)


func points() -> int: ## `BattleCastle_GetEarnedBP`, once the round is entered in the records.
	return DARACH_POINTS if mode() == Mode.SINGLE and DARACH.has(int(run["streak"])) else POINTS[mini(int(run["round"]), POOLED_ROUNDS)]


# --- What the points buy ---------------------------------------------------------------------------------------

func most_rank(which: Stat) -> int:
	return FIRST_RANK + RANK_COSTS[which].size()


func rank_cost(which: Stat) -> int:
	return int(RANK_COSTS[which][at(which) - FIRST_RANK])


func rank_up(which: Stat) -> bool:
	if not pay_for(rank_cost(which)):
		return false
	_put(which, at(which) + 1)
	return true


func needs(slot: int, what: Heal) -> bool:
	var mon: Dictionary = run["party"][slot]
	var hurt: bool = int(mon["hp"]) < Gen4Mon.max_hp(mon)
	var spent: bool = range(mon["moves"].size()).any(func(move: int) -> bool: return int(mon["pp"][move]) < Gen4Mon.slot_max_pp(_data, mon, move))
	return hurt and what != Heal.PP or spent and what != Heal.HP


func mend(slot: int, what: Heal) -> void: ## `HealPokemon`
	var mon: Dictionary = run["party"][slot]
	var pp: Array = mon["pp"].duplicate()
	var hp: int = int(mon["hp"])
	Gen4Mon.heal(_data, mon)
	if what == Heal.HP:
		mon["pp"] = pp
	elif what == Heal.PP:
		mon["hp"] = hp


func offered(items: bool) -> Array[Vector2i]: ## The items or the Berries for rent at the present rank, each with its price.
	var table: PackedByteArray = Gen4Tables.of(_files, RENTED[int(items)])
	var out: Array[Vector2i] = []
	for index: int in int(ON_OFFER[int(items)][at(Stat.RENTALS) - FIRST_RANK]):
		out.append(Vector2i(table.decode_u16(index * 2), table.decode_u16(table.size() / 2 + index * 2)))
	return out


func rent(slot: int, item: int) -> void:
	run["party"][slot]["item"] = item


func shift(slot: int, to: Shift) -> void: ## `ApplyLevelChange`: the second change goes back to where the first began.
	var row: Dictionary = known[slot]
	row["shift"] = to if row["shift"] == Shift.NONE else Shift.NONE
	var mon: Dictionary = foes[0]["party"][slot]
	mon["exp"] = Gen4Mon.exp_for_level(_data, int(mon["species"]), LEVEL + [0, STEP, -STEP][int(row["shift"])])
	Gen4Mon.calculate_stats(_data, mon)
