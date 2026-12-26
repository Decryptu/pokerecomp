class_name Gen4FrontierCastle
extends Gen4FrontierTrio
## `battle_castle.c`, `battle_castle_helpers.c` and what `applications/frontier/battle_castle` sells: a party that
## nothing heals but Castle Points. `state.extra.frontier.castle` is the round, its `party` the copies that fight.

enum Ask { STREAK = 4, WON_ONE, RESET = 7, KEPT = 9, KEEP, NEXT = 14, SPECIES, MOVE, MODE, ROUND = 19, LOOKS, LOST, WON,
	BATTLE, FAINTED = 25, EARNED = 27, READY, TURN = 30, SECOND = 34, SEVERAL, EMBLEM, POINTS = 38, HEARD_DARACH, KIND, SEEN_VALET = 43 } ## `BC_FUNC_*`
enum Stat { BEST, LATEST, POINTS, SPENT, BEST_POINTS, HEALING, RENTALS, KNOWLEDGE }
enum Heal { HP, PP, ALL }
enum Shift { NONE, UP, DOWN } ## `LEVEL_ADJUSTMENT_*`

const FIRST_STAT: int = 70
const STATS: int = 8 ## Of each mode.
const DARACH: Dictionary[int, int] = {21: 313, 49: 314} ## By the battle of a single streak.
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
	_called = "castle"
	_masters = DARACH
	_pay = POINTS
	_places = Vector2i(FIRST_STAT, STATS)
	run = memory.get(_called, {})
	_forget_foes()


func at(which: Stat) -> int:
	return stat(_place(mode()) + which)


func _put(which: Stat, value: int) -> void:
	set_stat(_place(mode()) + which, value)


func forget(of: int) -> void:
	super(of)
	set_stat(_place(of) + Stat.POINTS, 0)
	_reset_ranks(of)


func _reset_ranks(of: int) -> void:
	for which: Stat in RANK_COSTS:
		set_stat(_place(of) + which, FIRST_RANK)


func start(of: Mode, slots: Array) -> void:
	super(of, slots)
	if not active(of):
		_put(Stat.POINTS, 0)
		_put(Stat.SPENT, 0)
		_reset_ranks(of)
	_put(Stat.POINTS, at(Stat.POINTS) + START_POINTS)


func load_round(resuming: bool) -> void:
	super(resuming)
	if not resuming:
		_pp = _pp_left()


func setup(own: Dictionary) -> Dictionary: ## `BattleCastle_SetupBattle`. The battle leaves the party as it ends.
	for mon: Dictionary in foes[0]["party"]:
		Gen4Mon.heal(_data, mon)
	return _against(own, run["party"], foes[0]["party"], PLACE)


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


func finish(won: bool) -> void:
	if not won:
		_reset_ranks(mode())
	var best: int = at(Stat.BEST)
	super(won)
	if int(run["streak"]) >= best:
		_put(Stat.BEST_POINTS, maxi(at(Stat.POINTS), at(Stat.BEST_POINTS) if int(run["streak"]) == best else 0))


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
