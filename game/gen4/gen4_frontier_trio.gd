class_name Gen4FrontierTrio
extends Gen4FrontierHall
## What the Battle Castle and the Battle Arcade share: copies of three of the challenger's own, whose held items stay
## at home, against seven trainers a round, the hall's master among them at two battles of a single streak.

enum Mode { SINGLE, DOUBLE, MULTI, WIFI }
enum Lobby { ENOUGH, RUNNING, FORGET = 3, SELECT } ## `BC_LOBBY_FUNC_*` and `BA_LOBBY_FUNC_*`

const ROUND: int = 7
const TYPES: Array[int] = [0x81, 0x83]
const TEAM: int = 3
const MASTER_POINTS: int = 20

var _called: String ## The hall's name in the record.
var _masters: Dictionary[int, int] ## By the battle of a single streak.
var _pay: Array[int] ## Battle Points by rounds won.
var _places: Vector2i ## The first statistic, and how many for each mode: the best streak, the latest, and more.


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


func _place(of: int) -> int:
	return _places.x + of * _places.y


func _latest(of: int) -> int:
	return _place(of) + 1


func _flags() -> int:
	return int(memory.get("%s_flags" % _called, 0))


func active(of: int) -> bool: ## The streak goes on: its last round was won.
	return _flags() >> of & 1 == 1


func _set_standing(of: int, on: bool) -> void:
	memory["%s_flags" % _called] = _flags() & ~(1 << of) | int(on) << of


func forget(of: int) -> void: ## `BattleCastle_ClearActiveStreak` and `BattleArcade_ClearActiveStreak`
	_set_standing(of, false)
	set_stat(_latest(of), 0)


func start(of: Mode, slots: Array) -> void: ## `BattleCastle_Init` and `BattleArcade_Init`
	run = {"mode": of, "battle": 0, "trainers": [], "streak": stat(_latest(of)) if active(of) else 0, "slots": slots.slice(0, TEAM), "party": [], "sets": [], "kept": false}
	run["round"] = int(run["streak"]) / ROUND
	for slot: int in run["slots"]:
		var mon: Dictionary = _leveled(_state.party[slot])
		mon["item"] = 0
		run["party"].append(mon)
	memory[_called] = run


func load_round(resuming: bool) -> void: ## `BattleCastle_LoadTrainersForRound`; the foes of a round that goes on are drawn as it does.
	if resuming:
		_resume()
		return
	run["trainers"] = []
	while run["trainers"].size() < ROUND * 2:
		var number: int = _trainer(run["trainers"].size())
		if number not in run["trainers"]:
			run["trainers"].append(number)
	draw_foes()


func _resume() -> void: ## A cartridge's save tells only what a round changes in the party.
	run["kept"] = false
	run["streak"] = stat(_latest(mode()))
	run["round"] = int(run["streak"]) / ROUND
	for index: int in run["party"].size():
		var told: Dictionary = run["party"][index]
		if not told.has("species"):
			var mon: Dictionary = _leveled(_state.party[int(run["slots"][index])])
			mon.merge(told, true)
			mon["pp"] = mon["pp"].slice(0, mon["moves"].size())
			run["party"][index] = mon


func _trainer(battle: int) -> int:
	var met: int = int(run["round"]) * ROUND + battle + 1
	return _masters[met] if mode() == Mode.SINGLE and _masters.has(met) else _pooled(int(run["round"]), battle)


func trainer(beside: int = 0) -> int:
	return int(run["trainers"][int(run["battle"]) + beside * ROUND])


func looks(beside: int) -> int:
	return looks_of(int(who(trainer(beside))["class"]))


func draw_foes() -> void: ## `BattleFrontier_GetPokemonForTrainers`: none of a species or an item of another.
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


func _against(own: Dictionary, player: Array, enemy: Array, place: int) -> Dictionary: ## A [Gen4BattleSetup]; [param place] is both `BACKGROUND_*` and `TERRAIN_*`.
	var ai: int = AI if mode() == Mode.SINGLE and trainer() in _masters.values() else round_ai(int(run["round"]))
	return own.merged({"type": TYPES[mode()], "player": player, "enemy": enemy, "trainer_a": trainer(), "background": place, "terrain": place, "trainers": {1: _named(foes[0], ai)}}, true)


func won_one() -> void:
	run["streak"] = mini(int(run["streak"]) + 1, MOST_STREAK)


func beat_one() -> int:
	run["battle"] = int(run["battle"]) + 1
	return int(run["battle"])


func next_kind() -> int: ## 0, or 1 and 2 for the hall's master.
	return _masters.keys().find(int(run["streak"]) + 1) + 1 if mode() == Mode.SINGLE else 0


func keep() -> void: ## `BattleCastle_Save` and `BattleArcade_Save` in mid-round.
	set_stat(_latest(mode()), int(run["streak"]))
	run["kept"] = true


func finish(won: bool) -> void: ## `BattleCastle_SaveOnLoss` or `BattleCastle_SaveOnCompletingRound`, and the Arcade's.
	if won:
		run["round"] = mini(int(run["round"]) + 1, POOLED_ROUNDS)
		run["battle"] = 0
	var streak: int = int(run["streak"])
	set_stat(_latest(mode()), streak)
	set_stat(_place(mode()), maxi(stat(_place(mode())), streak))
	_set_standing(mode(), won)


func points() -> int: ## `BattleCastle_GetEarnedBP` and `BattleArcade_GetEarnedBP`, once the round is entered in the records.
	return MASTER_POINTS if mode() == Mode.SINGLE and _masters.has(int(run["streak"])) else _pay[mini(int(run["round"]), POOLED_ROUNDS)]
