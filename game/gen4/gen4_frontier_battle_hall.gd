class_name Gen4FrontierBattleHall
extends Gen4FrontierHall
## The Battle Hall's rules (`battle_hall.c`, `battle_hall_helpers.c`): ten battles a round with one Pokémon, or two of
## a species, each against a type chosen from a grid whose rank rises as it is beaten. A square of the grid counts
## from 0 to 19; the ranks count the last of them as 17.

enum Ask {
	SET_MODE = 2, SQUARE, STREAK, WON_ONE, RESET = 7, KEPT = 9, KEEP, NEXT = 14, SPECIES, MODE = 17, ROUND = 19, LOOKS, LOST, WON, BATTLE,
	RISE = 28, LINKED = 30, LIGHTS, RANK = 33, POINTS, CAP, LEVEL_ROOT, KIND,
}
enum Lobby { ENOUGH, RUNNING, SPECIES, FORGET, SELECT }
enum Mode { SINGLE, DOUBLE, MULTI }
enum Stat { STREAK, LATEST, SPECIES, RANKS } ## `STAT_HALL_*`, twelve for each mode; two ranks share a number.
enum Kind { NORMAL, SILVER, GOLD }

const FIRST_STAT: int = 34
const STATS: int = 12
const ROUND: int = 10
const MOST_ROUNDS: int = 18
const MOST_RANK: int = 10
const TYPES: int = 18 ## Those the ranks count, the matron's last.
const GRID: Array[int] = [0, 10, 11, 13, 12, 15, 1, 3, 4, 2, 14, 6, 5, 7, 16, 17, 8, SUMMARY, SUMMARY, 9] ## `sBattleHallAppGridOrder`
const SUMMARY: int = 254
const HEAD: Dictionary[int, int] = {50: 307, 170: 308} ## Argenta by the streak a win brings.
const HEAD_LOOKS: int = 216
const POINTS: Array[int] = [0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 6, 6, 8, 8, 10, 10, 12]
const HEAD_POINTS: int = 20
const LEAST_LEVEL: int = 30
const TRAINERS: int = 300
const RANK_CLASSES: int = 144 ## Where the classes by rank begin, behind those by square.
const GROUPS: Array[Vector2i] = [Vector2i(1, 154), Vector2i(155, 270), Vector2i(271, 375), Vector2i(376, 477)] ## `sMatchupGroupRanges`, of the sets in `bsdpm`.
const BY_RANK: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 1), Vector2i(0, 1), Vector2i(1, 2), Vector2i(1, 2), Vector2i(1, 2), Vector2i(2, 3), Vector2i(2, 3)] ## The first and last of [constant GROUPS] to meet.
const FIRST_IVS: int = 8 ## Two more each rank.
const HEAD_IVS: int = 31
const MOVED: int = 25 * 10001 ## Between two personalities of a nature.
const BATTLES: Array[int] = [0x81, 0x83]
const BACKGROUND: int = 22
const TERRAIN: int = 22

var square: int = 0 ## Of the grid, as last chosen.
var _classes: PackedByteArray


func _init(data: GameData, state: Gen4State) -> void:
	super(data, state)
	run = memory.get("hall", {})
	_classes = Gen4Tables.of(_files, &"hall_trainers")


static func eligible(state: Gen4State, needed: int) -> bool: ## `CheckPartyIsBattleHallEligible`
	var species: Array = state.party.filter(may_enter).map(func(mon: Dictionary) -> int: return int(mon["species"]))
	return not species.is_empty() if needed < 2 else species.any(func(one: int) -> bool: return species.count(one) > 1)


static func may_enter(mon: Dictionary) -> bool:
	return not bool(mon.get("egg", false)) and int(mon["level"]) >= LEAST_LEVEL and int(mon["species"]) not in BANNED


static func place(of: int, which: int) -> int:
	return FIRST_STAT + of * STATS + which


func mode() -> Mode:
	return int(run["mode"]) as Mode


func size() -> int:
	return 2 if mode() == Mode.DOUBLE else 1


func active(of: int) -> bool:
	return int(memory.get("hall_flags", 0)) & 1 << of != 0


func forget(of: int) -> void: ## `BattleHall_ClearActiveStreak`
	memory["hall_flags"] = int(memory.get("hall_flags", 0)) & ~(1 << of)
	set_stat(place(of, Stat.LATEST), 0)


func start(of: Mode, slots: Array) -> void: ## `BattleHall_Init`
	run = {"mode": of, "battle": 0, "slots": slots.slice(0, 2 if of == Mode.DOUBLE else 1), "trainers": [], "sets": [], "streak": 0, "ranks": [], "kept": false}
	for type: int in TYPES:
		run["ranks"].append(stat(place(of, Stat.RANKS + type / 2)) >> type % 2 * 4 & 0xF if active(of) else 0)
	for list: String in ["trainers", "sets"]:
		run[list].resize(ROUND * 2)
		run[list].fill(0)
	if active(of):
		run["streak"] = stat(place(of, Stat.LATEST))
	run["round"] = int(run["streak"]) / ROUND
	memory["hall"] = run


func resume() -> void:
	run["kept"] = false


func fighters() -> Array: ## The challengers.
	return run["slots"].map(func(slot: int) -> Dictionary: return _state.party[slot])


func type_index() -> int:
	return mini(square, TYPES - 1)


func rank(type: int = type_index()) -> int:
	return int(run["ranks"][type])


func rise() -> void:
	run["ranks"][type_index()] = mini(rank() + 1, MOST_RANK)


func cap() -> void: ## `BattleHall_CapTypeRanks`: with nothing left to choose, the last rank opens again.
	var types: Array = run["ranks"].slice(0, TYPES - 1)
	if types.all(func(one: int) -> bool: return one >= MOST_RANK):
		for type: int in TYPES - 1:
			run["ranks"][type] = MOST_RANK - 1


func level() -> int: ## The higher of the challengers'.
	return fighters().map(func(mon: Dictionary) -> int: return int(mon["level"])).max()


func foe_level() -> int: ## `BattleHall_CalcOpponentsLevel`, whose square root has twelve bits behind the point.
	var most: int = level()
	var root: float = floorf(sqrt(most) * 4096.0) / 4096.0
	var types: int = range(TYPES).filter(func(type: int) -> bool: return type != type_index() and rank(type) > 0).size()
	return mini(ceili(most - root * 3.0 + rank() * most / (root * 5.0) + types * 0.5), most)


func head() -> Kind: ## Whether the next battle is the matron's.
	if mode() == Mode.SINGLE and HEAD.has(int(run["streak"]) + 1):
		return Kind.SILVER if HEAD.keys()[0] == int(run["streak"]) + 1 else Kind.GOLD
	return Kind.NORMAL


func draw_next() -> void: ## `BattleHall_SetupNextOpponent`
	run["level"] = foe_level() if head() == Kind.NORMAL else level()
	var at: int = int(run["battle"]) * 2
	var beside: int = 1 if mode() == Mode.SINGLE else 2
	for index: int in beside:
		run["trainers"][at + index] = _class()
	for index: int in beside:
		run["trainers"][at + index] = _trainer(at + index)
	if head() != Kind.NORMAL:
		run["trainers"][at] = HEAD[int(run["streak"]) + 1]
	run["sets"][at] = _foe_set()


func _class() -> int: ## `BattleHall_PickOpponentTrainerClasses`
	var drawn: int = _draw() % 12
	return _classes.decode_u16(RANK_CLASSES + mini(rank(), MOST_RANK - 1) * 16 + drawn * 2 if drawn < 8 else type_index() * 8 + (drawn - 8) * 2)


func _trainer(at: int) -> int: ## `BattleHall_PickOpponentTrainers`: of the class drawn, or of another when all of it were met this round.
	var wanted: int = int(run["trainers"][at])
	while true:
		var first: int = _draw() % TRAINERS
		for step: int in TRAINERS:
			var number: int = (first + step) % TRAINERS
			if _files.member(&"btdtr", number).decode_u16(0) == wanted and number not in run["trainers"].slice(0, at):
				return number
		var other: int = wanted
		while other == wanted:
			other = _classes.decode_u16(RANK_CLASSES + mini(rank(), MOST_RANK - 1) * 16 + _draw() % 8 * 2)
		wanted = other
	return 0


func _foe_set() -> int: ## `BattleHall_PickNextOpponentPokemon`: one the round has not shown, else only not the last.
	var own: int = int(fighters()[0]["species"])
	var among: Vector2i = _group(own)
	var at: int = int(run["battle"]) * 2
	var first: int = _draw() % (among.y - among.x + 1)
	var fitting: Array = []
	for step: int in among.y - among.x + 1:
		var number: int = among.x + (first + step) % (among.y - among.x + 1)
		if step > 0 and number == among.y: # Only the draw itself reaches the last.
			continue
		var row: PackedByteArray = _files.member(&"bsdpm", number)
		if row.decode_u16(0) != own and (head() != Kind.NORMAL or float(GRID[square]) in Gen4Mon.record(_data, row.decode_u16(0), row.decode_u16(14))["types"]):
			fitting.append(number)
	for number: int in fitting:
		if number not in run["sets"].slice(0, at):
			return number
	for number: int in fitting:
		if at == 0 or number != int(run["sets"][at - 2]):
			return number
	return fitting[0]


func _group(own: int) -> Vector2i:
	match head():
		Kind.GOLD:
			return GROUPS.back()
		Kind.SILVER:
			for number: int in range(1, GROUPS.back().y + 1):
				if _files.member(&"bsdpm", number).decode_u16(0) == own:
					for group: Vector2i in GROUPS:
						if number <= group.y:
							return group
			return GROUPS.back()
	var ranks: Vector2i = BY_RANK[mini(rank(), MOST_RANK - 1)]
	return Vector2i(GROUPS[ranks.x].x, GROUPS[ranks.y].y)


func trainer(beside: int = 0) -> int:
	return int(run["trainers"][int(run["battle"]) * 2 + beside])


func who(number: int) -> Dictionary:
	return {"number": number, "class": _files.member(&"btdtr", number).decode_u16(0), "name": _data.gen4_text(NAMES[family])[number]}


func setup(own: Dictionary) -> Dictionary: ## `BattleHall_SetupBattle`: both of a pair are the same Pokémon.
	var ivs: int = FIRST_IVS + mini(rank(), MOST_RANK - 1) * 2 if head() == Kind.NORMAL else HEAD_IVS
	var row: PackedByteArray = _files.member(&"bsdpm", int(run["sets"][int(run["battle"]) * 2]))
	var trainer_id: int = _draw()
	trainer_id |= _draw() << 16
	var personality: int = _personality(trainer_id, row[11])
	var enemy: Array = []
	for index: int in size():
		personality = _moved(trainer_id, personality)
		enemy.append(_mon(row, trainer_id, personality, ivs, row.decode_u16(12), int(run["level"])))
	return own.merged({"type": BATTLES[mode()], "player": fighters().map(func(mon: Dictionary) -> Dictionary: return mon.duplicate(true)), "enemy": enemy,
		"trainer_a": trainer(), "background": BACKGROUND, "terrain": TERRAIN, "trainers": {1: _named(who(trainer()), _ai())}}, true)


static func _moved(trainer_id: int, personality: int) -> int: ## `BattleHall_SetMonsPersonality`
	while true:
		personality += -MOVED if personality > MOVED else MOVED
		if not Gen4Mon.shiny_pair(trainer_id, personality):
			break
	return personality


func _ai() -> int:
	if head() != Kind.NORMAL or rank() + 1 >= 8:
		return AI
	return 1 if rank() + 1 >= 4 else 0


func beat_one() -> int:
	run["battle"] = int(run["battle"]) + 1
	return int(run["battle"])


func finish(won: bool) -> void: ## `BattleHall_SaveOnCompletingRound` and `BattleHall_SaveOnLoss`
	if won:
		run["round"] = mini(int(run["round"]) + 1, MOST_ROUNDS)
		run["battle"] = 0
	else:
		run["ranks"].fill(0)
	keep_count()
	set_stat(place(mode(), Stat.STREAK), int(run["streak"]))
	memory["hall_flags"] = int(memory.get("hall_flags", 0)) & ~(1 << mode()) | int(won) << mode()


func keep_count() -> void:
	set_stat(place(mode(), Stat.LATEST), int(run["streak"]))
	set_stat(place(mode(), Stat.SPECIES), int(fighters()[0]["species"]))
	for pair: int in TYPES / 2:
		set_stat(place(mode(), Stat.RANKS + pair), rank(pair * 2) | rank(pair * 2 + 1) << 4)


func points() -> int: ## `BattleHall_GetEarnedBP`
	return HEAD_POINTS if mode() == Mode.SINGLE and HEAD.has(int(run["streak"])) else POINTS[mini(int(run["round"]), MOST_ROUNDS)]


# --- The longest streaks of each species (`battle_hall_win_records.c`) ------------------------------------------

func record(of: int, species: int) -> int:
	return int(_records(of).get(species, 0))


func _records(of: int) -> Dictionary:
	return memory.get_or_add("hall_records", {}).get_or_add(of, {})


func enter_record() -> bool: ## Whether the streak just saved is not the one on record.
	var species: int = stat(place(mode(), Stat.SPECIES))
	var streak: int = stat(place(mode(), Stat.STREAK))
	var before: int = record(mode(), species)
	if streak > before:
		_records(mode())[species] = streak
	return streak != before


func total() -> int: ## Of all single challenges.
	return _records(Mode.SINGLE).values().reduce(func(sum: int, streak: int) -> int: return sum + streak, 0)


func species_on_record() -> int:
	var all: Dictionary = {}
	for of: int in Mode.values():
		all.merge(_records(of))
	return all.size()
