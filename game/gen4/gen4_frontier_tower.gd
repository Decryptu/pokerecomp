class_name Gen4FrontierTower
extends Gen4FrontierHall
## `battle_tower.c`: a challenge of the Battle Tower, seven trainers to a round. What outlives the challenge is
## `state.extra.frontier`: `stats` by `STAT_*`, `rooms` (rounds won in a row, by mode), `flags` (a mode's streak still
## stands), `trophies`, `seed`, and `tower`, the challenge itself, which a save in mid-round takes along.

enum Mode { SINGLE, DOUBLE, MULTI, LINK_MULTI, WIFI, TRIAL, WIFI_MULTI }
enum Ask { ENOUGH = 1, RESET, CLEAR, RUNNING, CLUB_OPEN, CLUB_SHUT, LATEST = 8, WIFI_LOSS, WIFI_RANK, DISCONNECT, DISCONNECTED, ABANDON = 14, WIFI_DATA, WIFI_WAIT,
	SELECT = 30, STORE, DUPLICATES, NEXT, WON_ONE, SEVEN, STREAK, LOST, WON, KEEP, TEAMS, LOOKS, FIGHT, MODE, SET_TYCOON, TYCOON, POINTS, MASTER, TYCOON_RIBBON, STREAK_RIBBON,
	SET_PARTNER, PARTNER, DRAW, SLOT, RANK_UP, PEOPLE, PARTNERS, SEED, CLEAR_BUFFER, UNUSED, NONE = 100 } ## `BT_FUNC_*`
const ROUND: int = 7
const PARTY: Array[int] = [3, 4, 2, 2, 3, 3, 2] ## By mode.
const TYPES: Array[int] = [0x81, 0x83, 0xCB, 0x8F, 0x81, 0x81, 0x8F]
const POINTS: Array[int] = [0, 3, 3, 4, 4, 5, 5, 7] ## Battle Points for a round, by rounds won in a row.
const TYCOON_POINTS: int = 20
const TYCOON: Dictionary[int, int] = {2: 305, 6: 306} ## Palmer, at the end of the third round and of the seventh.
const FIRST_PARTNER: Dictionary[StringName, int] = {&"diamond": 300, &"platinum": 300, &"heartgold": 300} ## Cheryl, then Mira, Riley, Marley and Buck.
const PARTNERS: int = 5
const CHALLENGES: Dictionary[StringName, int] = {&"diamond": 15, &"platinum": 15, &"heartgold": 16} ## Of [Gen4FieldRecords].
const VICTORIES: Dictionary[StringName, int] = {&"diamond": 29, &"platinum": 29, &"heartgold": 30}
const STREAKS: int = 0x35 ## Of [Gen4FieldRecords], where Diamond keeps the streaks.
const ROUND_SCORE: int = 14 ## `TRAINER_SCORE_EVENT_UNK_14`
const RIBBONS: Dictionary[int, int] = {Mode.DOUBLE: 3, Mode.MULTI: 4, Mode.LINK_MULTI: 5, Mode.WIFI: 6} ## Bits of a Pokémon's Sinnoh ribbons; the first and second are for beating Palmer once and twice.
const TROPHIES: Array[Vector2i] = [Vector2i(20, 85), Vector2i(50, 86), Vector2i(100, 87)] ## The best single streak, and the decoration it earns.
const RIBBON_STREAK: int = 50
const STREAK_FLAG: int = 8
const SPARE_TRIES: int = 50
const PLACE: int = 18 ## `BACKGROUND_BATTLE_TOWER` and `TERRAIN_BATTLE_TOWER`.

var _pools: PackedByteArray


func _init(data: GameData, state: Gen4State) -> void:
	super(data, state)
	run = memory.get("tower", {})
	_pools = Gen4Tables.of(_files, &"tower_pools")


func stat(number: int) -> int:
	return Gen4FieldRecords.value(_state, STREAKS + number) if family == &"diamond" else super(number)


func set_stat(number: int, value: int) -> void:
	if family == &"diamond":
		_state.extra.get_or_add("records", {})[STREAKS + number] = mini(value, MOST_STREAK)
	else:
		super(number, value)


func start(mode: Mode) -> void: ## `BattleTower_Init`
	run = {"mode": mode, "next": 1, "won": 0, "slots": [], "trainers": [], "seed": 0, "partner": 0, "partners": [], "tycoon": 0, "ribbon": false, "kept": false}
	_count_from()
	memory["tower"] = run


func _count_from() -> void: ## Where the streak stood when the round began.
	run["streak"] = latest(mode()) if standing(mode()) else 0
	run["room"] = room(mode()) if standing(mode()) else 0


func resume() -> void:
	run["kept"] = false
	_count_from()
	if run.has("met"): # A cartridge keeps only which Pokémon the partner brought.
		var met: Dictionary = run["met"]
		run["partners"] = range(PARTNERS).map(func(_index: int) -> Dictionary: return {})
		run["partners"][int(run["partner"])] = _entered(int(FIRST_PARTNER[family]) + int(run["partner"]), met["sets"], int(met["trainer_id"]), met["spares"], met["personalities"])
		run.erase("met")
	run["won"] = int(run["next"]) - 1


func clear() -> void:
	run = {}
	memory.erase("tower")


func mode() -> Mode:
	return int(run.get("mode", Mode.SINGLE)) as Mode


func size() -> int:
	return PARTY[mode()]


func latest(of: Mode) -> int:
	return stat(of * 2 + 1) if of < Mode.TRIAL else 0


func standing(of: Mode) -> bool: ## The streak goes on: its last round was won.
	return int(memory.get("flags", 0)) >> (STREAK_FLAG + of) & 1 == 1


func _set_standing(of: Mode, on: bool) -> void:
	var bit: int = 1 << (STREAK_FLAG + of)
	memory["flags"] = int(memory.get("flags", 0)) & ~bit | (bit if on else 0)


func room(of: Mode) -> int:
	return _cell("rooms", of)


func _set_room(of: Mode, value: int) -> void:
	_set_cell("rooms", of, value)


func _draw() -> int: ## `BattleTower_GetRandom`
	run["seed"] = _next(int(run["seed"]))
	return int(run["seed"]) / 0xFFFF & 0xFFFF


static func _next(seed_now: int) -> int:
	return (seed_now * 48828125 + 1) & 0xFFFFFFFF


func set_seed() -> int: ## `BattleTower_SetRngSeeds`: a standing streak meets the same trainers again after a reset.
	if not memory.has("seed"):
		memory["seed"] = Gen4Mon.random_long(_state.random)
	if not standing(mode()):
		memory["seed"] = (int(memory["seed"]) * 1566083941 + 1) & 0xFFFFFFFF
	var out: int = _next(int(memory["seed"]))
	if standing(mode()):
		for step: int in room(mode()) * 24:
			out = _next(out)
	run["seed"] = out
	return out / 0xFFFF & 0xFFFF


func choose(slots: Array) -> void: ## The party's places, in the order they fight.
	run["slots"] = slots.map(func(slot: Variant) -> int: return int(slot))


func chosen() -> Array:
	return (run["slots"] as Array).map(func(slot: Variant) -> Dictionary: return _state.party[int(slot)])


func duplicates() -> int: ## 1 for two of a species, 2 for two of an item.
	return clash(chosen())


func draw_trainers() -> void: ## `BattleTower_PickOpponentTrainers`
	var trainers: Array = []
	var pairs: int = 2 if mode() in [Mode.MULTI, Mode.LINK_MULTI, Mode.WIFI_MULTI] else 1
	while trainers.size() < ROUND * pairs:
		var number: int = _trainer(trainers.size() / pairs)
		if number not in trainers:
			trainers.append(number)
	run["trainers"] = trainers


func _trainer(battle: int) -> int: ## `BattleTower_GetOpponentTrainerID`
	var round_now: int = int(run["room"])
	if mode() == Mode.SINGLE and battle == ROUND - 1 and TYCOON.has(round_now):
		return TYCOON[round_now]
	var row: int = 8 + (32 if battle == ROUND - 1 and round_now < 7 else 0) + mini(round_now, 7) * 4
	var first: int = _pools.decode_u16(row)
	return first + _draw() % (_pools.decode_u16(row + 2) - first + 1)


func draw_partners() -> void: ## `BattleTower_InitAllStatTrainers`
	run["partners"] = range(PARTNERS).map(func(index: int) -> Dictionary: return _opponent(int(FIRST_PARTNER[family]) + index, chosen()))


func partner() -> Dictionary:
	return (run["partners"] as Array)[int(run["partner"])] if not (run["partners"] as Array).is_empty() else {}


func draw_foes() -> void: ## `BattleTower_CreateOpponentParties`
	var at: int = int(run["next"]) - 1
	foes.clear()
	if mode() in [Mode.MULTI, Mode.LINK_MULTI, Mode.WIFI_MULTI]:
		foes.append(_opponent(int(run["trainers"][at * 2]), []))
		foes.append(_opponent(int(run["trainers"][at * 2 + 1]), foes[0]["party"]))
	else:
		foes.append(_opponent(int(run["trainers"][at]), []))


func _opponent(number: int, beside: Array) -> Dictionary: ## `BattleTower_CreateRandomTrainerParty`: none of the species of [param beside], nor of its items as far as fifty tries go.
	var row: PackedByteArray = _files.member(&"btdtr", number)
	var sets: Array[PackedByteArray] = []
	var numbers: Array[int] = []
	var tries: int = 0
	while sets.size() < size():
		var set_number: int = row.decode_u16(4 + _draw() % row.decode_u16(2) * 2)
		var drawn: PackedByteArray = _files.member(&"btdpm", set_number)
		if _holds(sets, 0, drawn.decode_u16(0)) or beside.any(func(mon: Dictionary) -> bool: return int(mon["species"]) == drawn.decode_u16(0)):
			continue
		var item: int = drawn.decode_u16(12)
		if tries < SPARE_TRIES and item != 0 and (_holds(sets, 12, item) or beside.any(func(mon: Dictionary) -> bool: return int(mon.get("item", 0)) == item)):
			tries += 1
			continue
		sets.append(drawn)
		numbers.append(set_number)
	var trainer_id: int = _draw()
	trainer_id |= _draw() << 16
	return _entered(number, numbers, trainer_id, tries >= SPARE_TRIES)


func _entered(number: int, sets: Array, trainer_id: int, spares: bool, personalities: Array = []) -> Dictionary:
	var ivs: int = ivs_of(number)
	var party: Array = []
	for index: int in sets.size():
		var drawn: PackedByteArray = _files.member(&"btdpm", int(sets[index]))
		var personality: int = int(personalities[index]) if not personalities.is_empty() else _personality(trainer_id, drawn[11])
		party.append(_mon(drawn, trainer_id, personality, ivs, _pools.decode_u16(index * 2) if spares else drawn.decode_u16(12)))
	return who(number).merged({"party": party, "sets": sets, "spares": spares})


static func _holds(sets: Array[PackedByteArray], at: int, value: int) -> bool:
	return sets.any(func(row: PackedByteArray) -> bool: return row.decode_u16(at) == value)


func setup(own: Dictionary) -> Dictionary: ## `BattleTower_SetupBattle`, over [method Gen4FieldBattles.own].
	var out: Dictionary = own.merged({"type": TYPES[mode()], "player": chosen().map(_leveled), "enemy": foes[0]["party"], "trainer_a": foes[0]["number"],
		"trainers": {1: _named(foes[0])}}, true)
	if family != &"diamond": # Its rooms are maps, with a scenery of their own.
		out.merge({"background": PLACE, "terrain": PLACE}, true)
	if foes.size() > 1:
		out.merge({"trainer_b": foes[1]["number"], "enemy_b": foes[1]["party"]}, true)
		out["trainers"][3] = _named(foes[1])
	if mode() == Mode.MULTI:
		out["partner"] = {"trainer": partner()["number"], "party": partner()["party"].duplicate(true)}
		out["trainers"][2] = _named(partner())
	return out


func looks(foe: int) -> int: ## `BattleTower_GetObjectIDFromOpponentID`
	return looks_of(int(foes[foe]["class"]))


func beat_one() -> int:
	run["won"] = int(run["won"]) + 1
	run["seed"] = _next(int(run["seed"]))
	run["next"] = int(run["next"]) + 1
	return int(run["next"])


func round_won() -> bool:
	return int(run["next"]) > ROUND


func streak() -> int:
	return int(run["streak"]) + int(run["won"])


func finish(won: bool) -> void: ## `BattleTower_UpdateGameRecords...`: a round is over.
	var of: Mode = mode()
	if of == Mode.TRIAL:
		return
	set_stat(of * 2 + 1, streak())
	_tell(of, won, stat(of * 2))
	set_stat(of * 2, maxi(stat(of * 2), streak()))
	_set_standing(of, won)
	_set_room(of, room(of) + 1 if won else 0)
	Gen4FieldRecords.add(_state, VICTORIES[family], ROUND if won else int(run["won"]))
	Gen4FieldRecords.add(_state, CHALLENGES[family])
	if won:
		Gen4FieldRecords.score(_state, family, ROUND_SCORE)
	run["ribbon"] = bool(run["ribbon"]) or of in RIBBONS and streak() >= RIBBON_STREAK


func _tell(of: Mode, won: bool, record: int) -> void: ## `sub_0204A5A0` and `sub_0204A5EC`: of television, of those who come alone.
	if of not in [Mode.SINGLE, Mode.DOUBLE]:
		return
	var best: int = maxi(record, streak())
	if not won and best > 1 and (best > record or best % ROUND == 0):
		Gen4TelevisionNews.tower_record(_state, _data, best, chosen()[0], of == Mode.SINGLE)
	Gen4TelevisionNews.tower_round(_state, won, streak() if won else mini(streak() + 1, 9999))


func abandon() -> int: ## `sub_0204A064`: the console was switched off in mid-round.
	var of: Mode = mode()
	_set_standing(of, false)
	_set_room(of, 0)
	set_stat(of * 2 + 1, 0)
	return of


func points() -> int: ## `BattleTower_GiveBattlePointsReward`, once the round is entered in the records.
	if int(run["tycoon"]) != 0:
		return TYCOON_POINTS
	return POINTS[mini(room(mode()), 7)]


func give_ribbon(tycoon: bool) -> bool: ## `BattleTower_GiveBeatTycoonRibbon` or `BattleTower_TryGive50WinsRibbons`; whether anybody had none yet.
	var bit: int = 0
	if tycoon:
		bit = int(run["tycoon"]) if mode() == Mode.SINGLE else 0
	elif bool(run["ribbon"]):
		bit = RIBBONS.get(mode(), 0)
	var out: bool = false
	for mon: Dictionary in chosen():
		var ribbons: Dictionary = mon.get_or_add("ribbons", {})
		var worn: int = int(ribbons.get("sinnoh", 0))
		if bit != 0 and worn >> bit & 1 == 0:
			ribbons["sinnoh"] = worn | 1 << bit
			Gen4TelevisionNews.decorated(_state, _data, mon, int(Gen4SummaryRules.RIBBON_WORDS[0][0]) + bit)
			out = true
	return out


## `sub_0206BDBC`: which trophy the attendant gives, 1 to 3, or 4 when the PC has no place for it. Without
## [param giving], `sub_0206BF04`: whether she has one to give, 3 more once she could not.
func trophy(giving: bool, fits: Callable = Callable()) -> int:
	var given: int = int(memory.get("trophies", 0))
	var tried: int = int(memory.get("trophies_tried", 0))
	var best: int = stat(0)
	for index: int in TROPHIES.size():
		if best < TROPHIES[index].x:
			return 0
		if given >> index & 1 == 1:
			continue
		if not giving:
			return index + 1 + (3 if tried >> index & 1 == 1 else 0)
		if fits.call(TROPHIES[index].y):
			memory["trophies"] = given | 1 << index
			return index + 1
		memory["trophies_tried"] = tried | 1 << index
		return 4
	return 0
