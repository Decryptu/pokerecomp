class_name Gen3FrontierFactory
extends Gen3FrontierHalls # battle_factory.c, and the tent in Slateport: Pokémon to rent, and to swap with those just beaten.

const FACTORY_ROWS: Dictionary = {
	"CallBattleFactoryFunction": [&"_ask_at", "factory", [&"_begin_factory", &"_tell_factory", &"_set_factory", &"_save_challenge", &"_nothing", &"_nothing", &"_rent", &"_swap", &"_note_swap",
		&"_keep_foes", &"_rebuild", &"_show_opponent", &"_draw_opponent", &"_draw_rentals", &"_tell_type", &"_tell_style", &"_restore_rented_items"]],
	"CallSlateportTentFunction": [&"_ask_at", "slateport", [&"_begin_visit", &"_tell_prize", &"_set_prize", &"_save_challenge", &"_draw_tent_prize", &"_give_prize", &"_rent", &"_swap",
		&"_draw_tent_opponent", &"_draw_rentals"]],
}
const LAID_OUT: int = 6
const RENTS: int = 3 # `FACTORY_DATA_WIN_STREAK_SWAPS`; the others are the Tower's.
const RANKS: Array[int] = [15, 22, 29, 36, 43] # Past how many rents one more Pokémon comes from the better range.
const RANGES: int = 8 # A level's rows of `rental_ranges`.
const LAST_IVS: int = 7
const OPEN_LEVEL: int = 100
const RETURN: int = 216
const UNOWN: int = 201
const TENT_MONS: int = 70
const LEAST_SET: int = 9 # A tent trainer with fewer Pokémon is not sent.
const TYPES: int = 18
const STYLES: Array[int] = [1, 6, 5, 4, 3, 2, 7] # `FACTORY_STYLE_*` of each list in `style_moves`.
const STYLE_COUNTS: Array[int] = [0, 3, 3, 3, 2, 2, 2, 2] # Moves a team needs to have one.
const MANY_STYLES: int = 8
const AI_LEVELS: Array[int] = [0, 1, 7] # None, then `AI_SCRIPT_CHECK_BAD_MOVE`, then with `TRY_TO_FAINT` and `CHECK_VIABILITY`.


func rows() -> Dictionary:
	return super().merged(FACTORY_ROWS)


func _rows_out() -> Array: # `rentalMons`: the player's three as `[row, IV, personality, ability]`, then the last opponent's.
	var out: Array = of(events)["rentals"]
	while out.size() < LAID_OUT:
		out.append([])
	return out


func _begin_factory() -> void:
	if not of(events)["streaks_live"].has(_here()):
		of(events)["rents"][_here()] = 0
	_begin_challenge()
	of(events)["rentals"] = []
	events.rented = {}


func _tell_factory() -> void:
	if events.var_get(0x8005) == RENTS:
		result(int(of(events)["rents"].get(_here(), 0)))
	else:
		_tell_tower()


func _set_factory() -> void:
	if events.var_get(0x8005) != RENTS:
		_set_tower()
	elif events.rented.get("swapped", false):
		of(events)["rents"][_here()] = events.var_get(0x8006)
		events.rented["swapped"] = false


func _note_swap() -> void:
	events.rented["swapped"] = true


func _challenge() -> int:
	return _streak() / BATTLES


func _in_tent() -> bool:
	return _tent() != ""


func _ranged(better: bool) -> int: # `GetFactoryMonId`.
	var at: int = mini(_challenge() + int(better), RANGES - 1) + (0 if int(of(events)["level_mode"]) == 0 else RANGES)
	var table: PackedByteArray = _assets.bytes("rental_ranges")
	var first: int = table.decode_u16(at * 4)
	return events.random.next() % (table.decode_u16(at * 4 + 2) - first + 1) + first


func _rank() -> int: # `GetNumPastRentalsRank`.
	var rents: int = int(of(events)["rents"].get(_here(), 0))
	return RANKS.filter(func(most: int) -> bool: return rents >= most).size()


func _draw_rentals() -> void: # `GenerateInitialRentalMons`, which lets one species come twice.
	var out: Array = _rows_out()
	var drawn: Array = []
	var twice: int = 0
	while drawn.size() < LAID_OUT:
		var row: int = events.random.next() % TENT_MONS if _in_tent() else _ranged(drawn.size() < _rank())
		var species: int = _species_of(row)
		if not _in_tent() and species == UNOWN:
			continue
		var barred: bool = false
		for other: int in drawn:
			barred = other == row or _species_of(other) == species and twice != 0
			if barred:
				break
			if _species_of(other) == species:
				twice = species
		if barred:
			continue
		if _item_of(row) != 0 and drawn.any(func(other: int) -> bool: return _item_of(other) == _item_of(row)):
			twice = 0 if species == twice else twice
			continue
		drawn.append(row)
	for place: int in LAID_OUT:
		out[place] = [drawn[place], 0, 0, 0]


func _three(draw: Callable, barred: Callable) -> Array: # Rows of three species and items.
	var out: Array = []
	var team: Array = []
	while out.size() < TEAM:
		var row: int = draw.call()
		var mon: Dictionary = {"species": _species_of(row), "item": _item_of(row)}
		if not barred.call(row) and not _twins(mon, team):
			out.append(row)
			team.append(mon)
	return out


func _laid_out(row: int) -> bool:
	return _rows_out().any(func(rental: Array) -> bool: return not rental.is_empty() and _species_of(int(rental[0])) == _species_of(row))


func _draw_opponent() -> void: # `GenerateOpponentMons`.
	_next_opponent(int(of(events)["battle"]))
	events.rented["drawn"] = _three(_ranged.bind(false), func(row: int) -> bool: return _species_of(row) == UNOWN or _laid_out(row) or int(of(events)["level_mode"]) == 0 and row > HIGH_TIER)


func _draw_tent_opponent() -> void:
	var own: Array[int] = []
	while own.size() < LEAST_SET:
		_next_opponent(int(of(events)["battle"]))
		own = Gen3BattleTowerAssets.mon_set(_assets, battle.opponent_a, _tent())
	events.rented["drawn"] = _three(func() -> int: return own[events.random.next() % own.size()], _laid_out)


func _show_opponent() -> void: # `SetOpponentGfxVar`.
	events.var_set(VAR_PERSON, _person(_class_of(battle.opponent_a)))


func _ivs(challenge: int, last: bool) -> int: # `GetFactoryMonFixedIV`, whose ninth row lies past its table: above 31 they are rolled.
	return _assets.bytes("factory_ivs")[(LAST_IVS if challenge > RANGES else challenge) * 2 + int(last)]


func _rental_level() -> int:
	return LEAST_TENT if _in_tent() else LEVEL_LIMIT if int(of(events)["level_mode"]) == 0 else OPEN_LEVEL


func _rental(row: int, level: int, iv: int, made: Array = []) -> Dictionary: # One of `mons` as the Factory lends it; [param made] is its personality and ability when it was out before.
	var bytes: PackedByteArray = _assets.bytes(_tent() + "mons")
	var at: int = row * Gen3BattleTowerAssets.MON_BYTES
	var moves: Array = _moves_of(row).map(func(move: int) -> int: return FRUSTRATION if move == RETURN else move)
	var mon: Dictionary = Gen3Mon.create(data, _species_of(row), level, events.random, {"iv": iv, "personality": _personality(bytes[at + 12]) if made.is_empty() else int(made[0]), "ot_id": events.trainer_id,
		"ot_name": events.player_name, "ot_gender": events.gender, "item": _item_of(row), "moves": moves})
	mon["rental"] = true
	if not made.is_empty():
		mon["ability_num"] = int(made[1])
	return _train(mon, _spread(bytes[at + 11]), 0)


static func _noted(row: int, mon: Dictionary) -> Array:
	return [row, int(mon["ivs"][1]), int(mon["personality"]), int(mon["ability_num"])]


func _rent() -> void: # `SelectInitialRentalMons`.
	var level: int = _rental_level()
	var mons: Array = range(LAID_OUT).map(func(place: int) -> Dictionary:
		return _rental(int(_rows_out()[place][0]), level, 0 if _in_tent() else _ivs(_challenge() + int(place < _rank()), false)))
	events.party.clear()
	screen("DoBattleFactorySelectScreen", {"mons": mons})


func rent(mons: Array, chosen: Array) -> void: # `Select_CopyMonsToPlayerParty`.
	var before: Array = _rows_out().duplicate()
	events.party.assign(chosen.map(func(index: int) -> Dictionary: return mons[index]))
	for place: int in chosen.size():
		_rows_out()[place] = _noted(int(before[chosen[place]][0]), events.party[place])


func _swap() -> void:
	screen("DoBattleFactorySwapScreen", {"party": events.party, "foes": events.rented.get("foes", [])})


func swap(given: int, taken: int) -> void: # `CopySwappedMonData`.
	var mon: Dictionary = (events.rented["foes"][taken] as Dictionary).duplicate(true)
	mon["friendship"] = 0
	events.party[given] = mon
	_rows_out()[given] = _noted(int(_rows_out()[TEAM + taken][0]), mon)
	_rows_out()[given][1] = int(_rows_out()[TEAM + taken][1])


func _keep_foes() -> void: # `SetRentalsToOpponentParty`.
	for place: int in TEAM:
		var row: int = int(events.rented["drawn"][place])
		var mon: Dictionary = events.rented["foes"][place]
		_rows_out()[TEAM + place] = _noted(row, mon)
		mon["item"] = _item_of(row)


func _rebuild() -> void: # `SetPlayerAndOpponentParties`: 0 both, 1 the player's, 2 the opponent's.
	var asked: int = events.var_get(0x8005)
	var made: Callable = func(rental: Array) -> Dictionary: return _rental(int(rental[0]), _rental_level(), int(rental[1]), rental.slice(2)) if not rental.is_empty() else {}
	if asked < 2:
		events.party.assign(_rows_out().slice(0, TEAM).map(made))
	if asked in [0, 2]:
		events.rented["foes"] = _rows_out().slice(TEAM).map(made)


func _restore_rented_items() -> void:
	for place: int in mini(TEAM, events.party.size()):
		events.party[place]["item"] = _item_of(int(_rows_out()[place][0]))


func _tell_type() -> void: # `GetOpponentMostCommonMonType`; no answer when two are as common.
	var counts: Array = []
	counts.resize(TYPES)
	counts.fill(0)
	for row: int in events.rented["drawn"]:
		var types: Array = data.species(_species_of(row))["types"]
		for index: int in 1 if types[0] == types[1] else 2:
			counts[int(types[index])] += 1
	var most: int = counts.max()
	result(counts.find(most) if most > 0 and counts.count(most) == 1 else TYPES)


func _style_of(move: int) -> int:
	var lists: PackedByteArray = _assets.bytes("style_moves")
	var list: int = 0
	var found: Array[int] = []
	for at: int in lists.size() / 2:
		var listed: int = lists.decode_u16(at * 2)
		if listed == 0:
			list += 1
		elif listed == move:
			found.append(STYLES[list])
	return 0 if found.is_empty() else found.min()


func _tell_style() -> void: # `GetOpponentBattleStyle`: the last one there are moves enough for.
	var points: Array = []
	points.resize(STYLE_COUNTS.size())
	points.fill(0)
	for row: int in events.rented["drawn"]:
		for move: int in _moves_of(row):
			points[_style_of(move)] += 1
	var held: Array = range(1, STYLE_COUNTS.size()).filter(func(style: int) -> bool: return points[style] >= STYLE_COUNTS[style])
	result(MANY_STYLES if held.size() > 2 else 0 if held.is_empty() else held.back())


func _team(number: int, count: int, beside: Array[Dictionary]) -> Array[Dictionary]: # `FillFactoryFrontierTrainerParty`, which goes by the Battle Tower's streak, and `FillFactoryTentTrainerParty`.
	if _site() != Site.FACTORY:
		return super(number, count, beside)
	var tower_wins: int = int(of(events)["streaks_won"].get(key(Site.TOWER, _mode(), 0), 0))
	return _lent(events.rented["drawn"], 0 if _in_tent() else _ivs(tower_wins / BATTLES, int(of(events)["battle"]) >= BATTLES - 1))


func _lent(drawn: Array, iv: int) -> Array[Dictionary]:
	var level: int = _level()
	var out: Array[Dictionary] = []
	for row: int in drawn:
		out.append(_rental(row, level, iv))
	return out


func _brain_team(symbol: int) -> Array[Dictionary]: # `FillFactoryBrainParty`: drawn like anybody's, but trained for two challenges on.
	if _site() != Site.FACTORY:
		return super(symbol)
	var out: Array = _rows_out()
	var drawn: Array = _three(_ranged.bind(false), func(row: int) -> bool:
		return _species_of(row) == UNOWN or _level() == LEVEL_LIMIT and row > HIGH_TIER or out.any(func(rental: Array) -> bool: return not rental.is_empty() and int(rental[0]) == row))
	return _lent(drawn, _ivs(_challenge() + 2, false))


func opponent() -> Dictionary:
	var out: Dictionary = super()
	if _site() == Site.FACTORY:
		events.rented["foes"] = out["party"]
		out["ai_flags"] = _wits()
	return out


func _wits() -> int: # `GetAiScriptsInBattleFactory`.
	if _in_tent():
		return AI_LEVELS[0]
	return AI_LEVELS[2] if battle.opponent_a == BRAIN else AI_LEVELS[mini(_challenge() / 2, 2)]
