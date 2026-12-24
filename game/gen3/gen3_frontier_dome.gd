class_name Gen3FrontierDome
extends Gen3FrontierPike # battle_dome.c: sixteen trainers in a tourney of four rounds, whose other battles are decided as the player's own go by.

enum Weigh { GOOD, BAD, BOTH } # `EFFECTIVENESS_MODE_*`: for the best answers to a party, for the safest, or between two that nobody plays.

const DOME_ROWS: Dictionary = {
	"CallBattleDomeFunction": [&"_ask_at", "dome", [&"_begin_challenge", &"_tell_dome", &"_set_dome", &"_tell_round", &"_tell_match", &"_nothing", &"_show_card", &"_show_tree", &"_show_last_tree",
		&"_send_rival", &"_show_rival", &"_show_round", &"_settle", &"_save_challenge", &"_raise_streak", &"_nothing", &"_forget_two", &"_return_two", &"_send_two",
		&"_compare_seeds", &"_tell_champion", &"_draw_old_results", &"_draw_trainers"]],
	"DoDomeConfetti": [&"_throw_confetti"],
}
const SEEDS: int = 16
const ROUNDS: int = 4
const FINAL: int = 3
const PLAYER: int = 1023 # `TRAINER_PLAYER`.
const ORDER: Array[int] = [0, 8, 12, 4, 7, 15, 11, 3, 2, 10, 14, 6, 5, 13, 9, 1] # `sTourneyTreeTrainerIds`: the seeds down the left side, then down the right.
const EARLY: int = 5 # As many are drawn as for a streak one longer.
const FIELDS: Dictionary = {2: "tried_0_0", 3: "tried_0_1", 4: "won_0_0", 5: "won_0_1"} # `DOME_DATA_*`, by mode and level.
const DOME_STREAK: int = 0
const DOME_LIVE: int = 1
const DOME_TRIED: int = 6
const DOME_WON: int = 7
const DOME_TWO: int = 8
const DOME_LAST_KIND: int = 9
const WON_MATCH: int = 1
const RETIRED: int = 9
const MATCH_TEAM: int = 2
const NEUTRAL: int = 20 # A type's effect on two types, in twentieths.
const WEIGHTS: Array = [{20: 2, 40: 4, 80: 8}, {0: 8, 5: 4, 10: 2, 40: -2, 80: -4}, {0: -16, 5: -8, 20: 4, 40: 12, 80: 20}] # By [enum Weigh].
const PLAIN_POWER: int = 40 # What a move without power counts for, then one whose power varies.
const ODD_POWER: int = 60
const BLASTS: Array[int] = [120, 153] # Selfdestruct and Explosion, by half.
const WAYS: int = 31
const STYLE_POINTS: int = 16
const GOOD_STAT: int = 29 # Percent of a team's training.
const PAIRS: Array[int] = [0, 5, 9, 12, 14] # `sStatTextOffsets`: where the texts on two stats begin, by the first.
const ONE_GOOD: int = 15
const TWO_BAD: int = 21
const ONE_BAD: int = 36
const BALANCED: int = 42
const BOY_CLASS: int = 0x3C # `FACILITY_CLASS_BRENDAN`, for a girl too.

var _chart := PackedInt32Array()


func rows() -> Dictionary:
	return super().merged(DOME_ROWS)


func _challenge() -> int:
	return _streak() if _site() == Site.DOME else super()


func _tourney() -> Dictionary: # The last one drawn: its `level` and `mode`, the player's `party` as it entered, and sixteen `trainers`, best first.
	return of(events)["dome"]


func _entrants() -> Array:
	return _tourney().get("trainers", [])


func _seed_of(id: int) -> int:
	return _entrants().find_custom(func(entrant: Dictionary) -> bool: return int(entrant["id"]) == id)


static func _entrant(id: int, mons: Array) -> Dictionary: # `at` is the round one is out in, `move` what beat them.
	return {"id": id, "mons": mons, "out": false, "at": 0, "forfeited": false, "move": 0}


func _tell_dome() -> void:
	var field: int = events.var_get(0x8005)
	match field:
		DOME_STREAK: result(_streak())
		DOME_LIVE: result(int(of(events)["streaks_live"].has(_here())))
		DOME_TWO: events.chosen_party.assign(of(events)["dome_two"])
		DOME_LAST_KIND: result(int(_tourney().get("level", 0)) * 2 + int(_tourney().get("mode", 0)))
		_: result(int(of(events)["dome_record"].get(_record(field), 0)))


func _set_dome() -> void:
	var field: int = events.var_get(0x8005)
	match field:
		DOME_STREAK: of(events)["streaks_won"][_here()] = events.var_get(0x8006)
		DOME_LIVE: _set_live()
		DOME_TWO: of(events)["dome_two"] = events.chosen_party.duplicate()
		_: of(events)["dome_record"][_record(field)] = events.var_get(0x8006)


func _record(field: int) -> String:
	if FIELDS.has(field):
		return FIELDS[field]
	return "%s_%d_%d" % ["tried" if field == DOME_TRIED else "won", int(_mode() == Mode.DOUBLES), int(int(of(events)["level_mode"]) != 0)]


func _round_name() -> String:
	var bytes: PackedByteArray = data.gen3_assets(&"dome").bytes("text_round_%d" % clampi(int(of(events)["battle"]), 0, FINAL))
	return Gen3Text.decode_fixed(data.id, bytes, 0, bytes.size())


func _tell_round() -> void:
	services.strings[0] = _round_name()


func _tell_match() -> void:
	services.strings[0] = _round_name()
	services.strings[1] = _called(battle.opponent_a)


func _called(id: int) -> String:
	return events.player_name if id == PLAYER else String(_brain_row(Site.DOME)["name"]) if id == BRAIN else _name_of(id)


func _draw_trainers() -> void: # `InitDomeTrainers`, where the easier five come first.
	var own: Array = (of(events)["chosen"] as Array).slice(0, TEAM).map(func(index: Variant) -> Dictionary: return events.party[int(index)])
	var entered: Array = own.map(func(mon: Dictionary) -> Dictionary:
		return {"species": int(mon["species"]), "moves": Array(mon["moves"]).duplicate(), "evs": Array(mon["evs"]).duplicate(), "nature": Gen3Mon.nature(mon)})
	var totals: Array = own.map(func(mon: Dictionary) -> int: return Array(mon["stats"]).reduce(func(sum: int, value: Variant) -> int: return sum + int(value), 0))
	var drawn: Array = [_entrant(PLAYER, [])]
	var last: Array = [0, 0, 0]
	while drawn.size() < SEEDS:
		var id: int = _random_trainer(0, int(drawn.size() <= EARLY))
		if not drawn.any(func(other: Dictionary) -> bool: return other["id"] == id):
			drawn.append(_entrant(id, _three_of(id, last)))
	var species: Array = entered.map(func(mon: Dictionary) -> int: return mon["species"])
	var scores: Array = [totals.reduce(func(sum: int, value: int) -> int: return sum + value, 0) + _variety(species)]
	scores.append_array(drawn.slice(1).map(_score))
	_seat(drawn, scores)
	of(events)["dome"] = {"level": int(of(events)["level_mode"]), "mode": _mode(), "party": entered, "trainers": drawn}
	if _brain_status() != 0:
		drawn[int(ORDER.find(_seed_of(PLAYER)) < SEEDS / 2)].merge({"id": BRAIN, "mons": range(TEAM).map(func(place: int) -> int: return _brain_mon(place)["species"])}, true)


func _draw_old_results() -> void: # `InitRandomTourneyTreeResults`: who fought before the player ever came, or after a challenge cut short.
	var state: Dictionary = of(events)
	if not _entrants().is_empty() and int(state["status"]) != Status.SAVING:
		return
	var level: int = int(state["level_mode"])
	var drawn: Array = []
	var last: Array = [0, 0, 0]
	state["level_mode"] = 0
	while drawn.size() < SEEDS:
		var place: int = drawn.size()
		var id: int = events.random.next() % (20 if place >= 5 and place < 15 else 10) + (0 if place < 5 else 10 if place < 15 else 30)
		if not drawn.any(func(other: Dictionary) -> bool: return other["id"] == id):
			drawn.append(_entrant(id, _three_of(id, last)))
	_seat(drawn, drawn.map(_score))
	state["dome"] = {"level": 0, "mode": 0, "party": [], "trainers": drawn}
	for at: int in ROUNDS:
		_decide(at)
	state["level_mode"] = level


func _three_of(id: int, last: Array) -> Array: # Rows of `mons`. [param last] keeps the species of whoever was drawn before, which bar the new ones too.
	var bytes: PackedByteArray = _assets.bytes("mons")
	var item: Callable = func(row: int) -> int: return bytes[row * Gen3BattleTowerAssets.MON_BYTES + 10]
	var out: Array = []
	while out.size() < TEAM:
		var row: int = _drawn(id)
		var species: int = _species_of(row)
		if not out.any(func(other: int) -> bool: return other == row or species == last[0] or species == last[1] or item.call(other) == item.call(row)):
			last[out.size()] = species
			out.append(row)
	return out


func _variety(species: Array) -> int: # What a team's different types add to its score.
	var types: Dictionary = {}
	for number: int in species:
		for type: Variant in data.species(number)["types"]:
			types[int(type)] = true
	return types.size() * _level() / 20


func _score(entrant: Dictionary) -> int: # `CalcDomeMonStats` over a team, whose training it misses.
	var bytes: PackedByteArray = _assets.bytes("mons")
	var iv: int = _ivs_of(int(entrant["id"]))
	var level: int = _level()
	var sum: int = 0
	for row: int in entrant["mons"]:
		var base: Dictionary = data.species(_species_of(row)).get("stats", {})
		for stat: int in 6:
			var value: int = (2 * int(base.get(Gen3Mon.STAT_KEYS[stat], 0)) + iv) * level / 100
			if stat == 0:
				sum += 1 if _species_of(row) == Gen3Mon.SHEDINJA else value + level + 10
			else:
				sum += (value + 5) * (100 + 10 * Gen3Mon.nature_effect(bytes[row * Gen3BattleTowerAssets.MON_BYTES + 12], stat)) / 100 & 0xFF
	return sum + _variety(entrant["mons"].map(_species_of))


static func _seat(drawn: Array, scores: Array) -> void: # Best first; between equals the player, then the lower number.
	for ahead: int in drawn.size() - 1:
		for behind: int in range(ahead + 1, drawn.size()):
			var even: bool = scores[ahead] == scores[behind]
			if scores[ahead] < scores[behind] or even and (drawn[behind]["id"] == PLAYER or drawn[ahead]["id"] > drawn[behind]["id"]):
				for list: Array in [drawn, scores]:
					var moved: Variant = list[ahead]
					list[ahead] = list[behind]
					list[behind] = moved


static func block(rank: int, at: int) -> Array: # The seeds from among which round [param at] leaves one, [param rank] with them.
	var size: int = 2 << at
	var first: int = ORDER.find(rank) / size * size
	return ORDER.slice(first, first + size)


static func rival(trainers: Array, rank: int, at: int) -> int: # `TournamentIdOfOpponent`: whom [param rank] meets in round [param at], or -1.
	for other: int in block(rank, at):
		if other != rank and not trainers[other]["out"]:
			return other
	return -1


func _mons_of(rank: int) -> Array: # Each `species`, its `moves`, `evs` and `nature`.
	var entrant: Dictionary = _entrants()[rank]
	match int(entrant["id"]):
		PLAYER: return _tourney()["party"]
		BRAIN: return range(TEAM).map(func(place: int) -> Dictionary: return _brain_mon(place).merged({"species": int(entrant["mons"][place])}, true))
	return entrant["mons"].map(_facts)


func _facts(from: Variant) -> Dictionary:
	var row: int = int(from)
	var bytes: PackedByteArray = _assets.bytes("mons")
	var at: int = row * Gen3BattleTowerAssets.MON_BYTES
	return {"species": _species_of(row), "moves": _moves_of(row), "evs": _spread(bytes[at + 11]), "nature": bytes[at + 12]}


func _brain_mon(place: int) -> Dictionary:
	var table: PackedByteArray = _assets.bytes("brain_mons")
	var at: int = ((Site.DOME * 2 + _stake()) * TEAM + place) * BRAIN_MON_BYTES
	return {"species": data.gen3_species_number(table.decode_u16(at)), "moves": range(4).map(func(slot: int) -> int: return table.decode_u16(at + 12 + slot * 2)),
		"evs": Array(table.slice(at + 6, at + 12)), "nature": table[at + 5]}


func _effect(type: int, species: int) -> int: # In twentieths.
	var types: Array = data.species(species)["types"]
	if _chart.is_empty():
		_chart = data.gen3_type_chart()
	var power: int = NEUTRAL
	for at: int in range(0, _chart.size() - 2, 3):
		if _chart[at] == type and (_chart[at + 1] == int(types[0]) or _chart[at + 1] == int(types[1])): # Once for two types that are the same.
			power = power * _chart[at + 2] / 10
	return power


func _weigh(move: int, species: int, how: Weigh) -> int: # `GetTypeEffectivenessPoints`, which means to spare Wonder Guard and forgets to answer for Levitate.
	var row: Dictionary = data.move(move)
	if move == 0 or int(row.get("power", 0)) == 0:
		return 0
	var ability: int = int(data.species(species).get("abilities", [0])[0])
	if ability == Gen3BattleIds.ABILITY_LEVITATE and int(row["type"]) == Gen3BattleIds.TYPE_GROUND:
		return WEIGHTS[how].get(NEUTRAL, 0)
	return WEIGHTS[how].get(NEUTRAL if ability == Gen3BattleIds.ABILITY_WONDER_GUARD else _effect(int(row["type"]), species), 0)


func _odds(mon: Dictionary, species: Array, how: Weigh) -> int:
	var sum: int = 0
	for move: int in mon["moves"]:
		for number: int in species:
			sum += _weigh(move, number, how)
	return sum


func _strength(rank: int, against: int) -> int: # What a trainer brings to a match that is only decided.
	var species: Array = _mons_of(against).map(func(mon: Dictionary) -> int: return mon["species"])
	var sum: int = 0
	for mon: Dictionary in _mons_of(rank):
		sum += _odds(mon, species, Weigh.BOTH)
		sum += Gen3Mon.STAT_KEYS.reduce(func(total: int, stat: String) -> int: return total + int(data.species(mon["species"]).get("stats", {}).get(stat, 0)), 0) / 10
	return sum + (events.random.next() & 0x1F) + rank


func _decide(at: int) -> void: # `DecideRoundWinners`, where each match starts from the points of the one before.
	var trainers: Array = _entrants()
	var points: Array[int] = [0, 0]
	for rank: int in SEEDS:
		var other: int = -1 if trainers[rank]["out"] or int(trainers[rank]["id"]) == PLAYER else rival(trainers, rank, at)
		if other < 0:
			continue
		if int(trainers[rank]["id"]) == BRAIN or int(trainers[other]["id"]) == BRAIN:
			_beat(rank, other, int(trainers[rank]["id"]) == BRAIN, at)
			continue
		points[0] += _strength(rank, other)
		points[1] += _strength(other, rank)
		_beat(rank, other, points[0] > points[1] or points[0] == points[1] and rank > other, at)


func _beat(first: int, second: int, won: bool, at: int) -> void:
	var winner: int = first if won else second
	var loser: int = second if won else first
	_entrants()[loser].merge({"out": true, "at": at, "move": _winning_move(winner, loser, at)}, true)


func _winning_move(winner: int, loser: int, at: int) -> int: # `GetWinningMove`: the hardest hitter, but for one that has won this trainer a match before the last.
	var targets: Array = _mons_of(loser)
	var scores: Dictionary = {}
	for mon: Dictionary in _mons_of(winner):
		for move: int in mon["moves"]:
			scores[move] = maxi(int(scores.get(move, 0)), targets.reduce(func(sum: int, target: Dictionary) -> int: return sum + _harm(move, target["species"]), 0))
	var used: Array[int] = []
	for before: int in maxi(at - 1, 0):
		for other: int in block(winner, before):
			if other != winner and _entrants()[other]["out"] and int(_entrants()[other]["at"]) == before:
				used.append(int(_entrants()[other]["move"]))
	var fresh: Array = scores.keys().filter(func(move: int) -> bool: return move not in used)
	var better: Callable = func(best: int, move: int) -> int: return move if [scores[move], move] > [scores[best], best] else best
	var pick: int = fresh.reduce(better) if not fresh.is_empty() else 0
	return pick if int(scores.get(pick, 0)) != 0 else scores.keys().reduce(better)


func _harm(move: int, species: int) -> int:
	var row: Dictionary = data.move(move)
	var power: int = int(row.get("power", 0))
	var strikes: bool = power != 0
	power = PLAIN_POWER if power == 0 else ODD_POWER if power == 1 else power / 2 if move in BLASTS else power
	if move == Gen3BattleIds.MOVE_STRUGGLE:
		return power
	var ability: int = int(data.species(species).get("abilities", [0, 0])[events.random.next() & 1])
	var effect: int = 0 if ability == Gen3BattleIds.ABILITY_LEVITATE and int(row.get("type", 0)) == Gen3BattleIds.TYPE_GROUND else _effect(int(row.get("type", 0)), species)
	if effect == 0 or strikes and ability == Gen3BattleIds.ABILITY_WONDER_GUARD and effect <= NEUTRAL:
		return 0
	return power if not strikes or effect == NEUTRAL else power * 2 if effect > NEUTRAL else power / 2


func _settle() -> void: # `ResolveDomeRoundWinners`: the player's match is over, and so are the others of its round, or all there are left.
	var trainers: Array = _entrants()
	var how: int = events.var_get(0x8005)
	var at: int = int(of(events)["battle"])
	var fight: Dictionary = events.battle_results
	if how == WON_MATCH:
		trainers[_seed_of(battle.opponent_a)].merge({"out": true, "at": at, "move": int(fight.get("last_move", 0))}, true)
	else:
		trainers[_seed_of(PLAYER)].merge({"out": true, "at": at, "move": int(fight.get("foe_move", 0)),
			"forfeited": how == RETIRED or events.battle_outcome == Gen3TrainerBattle.Outcome.FORFEITED}, true)
	for coming: int in range(at, mini(at + 1, FINAL) if how == WON_MATCH else ROUNDS):
		_decide(coming)


func _send_rival() -> void:
	var rank: int = rival(_entrants(), _seed_of(PLAYER), int(of(events)["battle"]))
	battle.opponent_a = int(_entrants()[rank]["id"])


func _show_rival() -> void:
	if battle.opponent_a == BRAIN:
		_send_brain()
	else:
		_show_opponent()


func _compare_seeds() -> void: # A draw goes to the better seed.
	result(1 if _seed_of(battle.opponent_a) > _seed_of(PLAYER) else 2)


func _tell_champion() -> void:
	services.strings[0] = _called(int(_entrants().filter(func(entrant: Dictionary) -> bool: return not entrant["out"])[0]["id"]))


func _send_two() -> void: # `ReducePlayerPartyToSelectedMons`.
	events.party.assign(events.chosen_party.slice(0, MATCH_TEAM).map(func(index: int) -> Dictionary: return events.party[index]))


func _two() -> Array: # Their places in the party that was saved.
	return events.chosen_party.slice(0, MATCH_TEAM).map(func(index: int) -> int: return int(of(events)["chosen"][index]))


func _return_two() -> void:
	_restore_items(_two())


func _forget_two() -> void:
	_forget_sketched(_two())


func opponent() -> Dictionary:
	var out: Dictionary = super()
	if _site() == Site.DOME and battle.opponent_a == BRAIN:
		var own: Array = out["party"]
		out["party"] = _typed(_picked(_seed_of(BRAIN)).map(func(place: int) -> Dictionary: return own[place]))
	return out


static func _typed(mons: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.assign(mons)
	return out


func _team(number: int, count: int, beside: Array[Dictionary]) -> Array[Dictionary]: # `CreateDomeOpponentMons`, who all get the poorest trainers' IVs: they go by the seed.
	if _site() != Site.DOME:
		return super(number, count, beside)
	var rank: int = _seed_of(number)
	var places: Array = _picked(rank)
	var ot_id: int = Gen3Mon.random_long(events.random)
	if events.random.next() % 10 <= 5:
		places.reverse()
	return _typed(places.map(func(place: int) -> Dictionary: return _mon(int(_entrants()[rank]["mons"][place]), number, ot_id, rank)))


func _picked(rank: int) -> Array: # `GetDomeTrainerSelectedMons`: the two that do best against the player's three, or suffer least.
	var how: Weigh = Weigh.GOOD if events.random.next() & 1 != 0 else Weigh.BAD
	var out: Array = _best_two(rank, how, false)
	return out if not out.is_empty() else _best_two(rank, Weigh.BAD if how == Weigh.GOOD else Weigh.GOOD, true)


func _best_two(rank: int, how: Weigh, any: bool) -> Array: # Their places in order; nothing between three equals, unless [param any] will do.
	var species: Array = (_tourney()["party"] as Array).map(func(mon: Dictionary) -> int: return int(mon["species"]))
	var points: Array = _mons_of(rank).map(func(mon: Dictionary) -> int: return _odds(mon, species, how))
	var places: Array = range(TEAM)
	if points[0] == points[1] and points[0] == points[2]:
		if not any:
			return []
		places.remove_at(events.random.next() % TEAM)
		return places
	for ahead: int in MATCH_TEAM:
		for behind: int in range(ahead + 1, TEAM):
			if points[places[ahead]] < points[places[behind]] or points[places[ahead]] == points[places[behind]] and events.random.next() & 1 != 0:
				var moved: int = places[ahead]
				places[ahead] = places[behind]
				places[behind] = moved
	places = places.slice(0, MATCH_TEAM)
	places.sort()
	return places


func bracket() -> Dictionary: # What the tourney's pages show.
	return {"battle": int(of(events)["battle"]), "trainers": range(_entrants().size()).map(_introduced)}


func _introduced(rank: int) -> Dictionary:
	var entrant: Dictionary = _entrants()[rank]
	var id: int = int(entrant["id"])
	var mons: Array = _mons_of(rank)
	var known: Dictionary = _brain_row(Site.DOME) if id == BRAIN else _shown("", BOY_CLASS if id == PLAYER else _class_of(id), [])
	return {"name": _called(id), "class_name": known["class_name"], "picture": int(known["picture"]), "player": id == PLAYER, "species": mons.map(func(mon: Dictionary) -> int: return int(mon["species"])),
		"out": bool(entrant["out"]), "at": int(entrant["at"]), "forfeited": bool(entrant["forfeited"]), "move": int(entrant["move"]),
		"potential": SEEDS if id == BRAIN else rank, "style": _way(mons), "stats": training(mons)}


func _way(mons: Array) -> int: # The first style whose points a team's moves add up to, or [constant WAYS].
	var points: PackedByteArray = _assets.bytes("dome_moves")
	var least: PackedByteArray = _assets.bytes("dome_styles")
	var sums: Array = range(STYLE_POINTS).map(func(kind: int) -> int:
		return mons.reduce(func(sum: int, mon: Dictionary) -> int:
			return sum + (mon["moves"] as Array).reduce(func(part: int, move: Variant) -> int: return part + points[int(move) * STYLE_POINTS + kind], 0), 0))
	for style: int in WAYS:
		if range(STYLE_POINTS).all(func(kind: int) -> bool: return sums[kind] >= least[style * STYLE_POINTS + kind]):
			return style
	return WAYS


static func training(mons: Array) -> int: # Which of the texts on a team's best or worst stats is its own.
	var sums: Array[int] = [0, 0, 0, 0, 0, 0]
	var hindered: Array[int] = [0, 0, 0, 0, 0, 0]
	for mon: Dictionary in mons:
		for stat: int in 6:
			var effect: int = Gen3Mon.nature_effect(int(mon["nature"]), stat)
			sums[stat] += int(mon["evs"][stat]) * (100 + 10 * effect) / 100
			hindered[stat] += int(effect < 0)
	var total: int = maxi(sums.reduce(func(sum: int, value: int) -> int: return sum + value, 0), 1)
	var good: Array = range(6).filter(func(stat: int) -> bool: return sums[stat] * 100 / total > GOOD_STAT).slice(-2)
	var bad: Array[int] = []
	for stat: int in 6:
		if sums[stat] * 100 / total == 0:
			_note_bad(bad, stat, hindered)
	if good.size() == 2:
		return PAIRS[good[0]] + good[1] - good[0] - 1
	if good.size() == 1:
		return ONE_GOOD + int(good[0])
	if bad.size() == 2:
		return TWO_BAD + PAIRS[bad[0]] + bad[1] - bad[0] - 1
	return ONE_BAD + bad[0] if bad.size() == 1 else BALANCED


static func _note_bad(bad: Array[int], stat: int, hindered: Array[int]) -> void: # A third takes a place for being hindered more.
	if bad.size() < 2:
		bad.append(stat)
	elif hindered[stat] >= 2 or hindered[stat] == 1 and hindered[bad[0]] == 0:
		bad.remove_at(0)
		bad.append(stat)
	elif hindered[stat] == 1 and hindered[bad[1]] == 0:
		bad[1] = stat


func _show_card() -> void:
	screen("ShowDomeOpponentInfo", {"bracket": bracket(), "rank": rival(_entrants(), _seed_of(PLAYER), int(of(events)["battle"]))})


func _show_tree() -> void:
	screen("ShowDomeTourneyTree", {"bracket": bracket()})


func _show_last_tree() -> void:
	of(events).merge({"level_mode": int(_tourney()["level"]), "battle": FINAL}, true)
	screen("ShowDomeTourneyTree", {"bracket": bracket(), "over": true})


func _show_round() -> void: # The names that go out and the lines that go on, before the next round.
	screen("ShowDomeTourneyTree", {"bracket": bracket(), "results": true})


func _throw_confetti() -> void:
	Gen3Confetti.over_field(avatar.objects.sprites, avatar.objects.events.random)
