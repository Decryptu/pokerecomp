class_name Gen5Tournament
extends Gen5Hall
## The sequels' Pokémon World Tournament (`wbt_system.c`, `wbt_makematch.c`, `wbt_party.c`, `wbt_battle.c`): eight take part,
## the player among them, over three rounds. `state.extra.tournament` keeps how often each cup was won, who was fought and
## the last three opponents; what goes on now is only here, as on the cartridge.

enum Cup { NONE, CHAMPIONS, TYPE_EXPERT, DOWNLOADED, DRIFTVEIL, UNOVA, KANTO, JOHTO, HOENN, SINNOH, WORLD, DRIFTVEIL_FIRST, RENTAL, RENTAL_MASTER, MIX, MIX_MASTER }
enum Stage { NONE, PREVIEW, FIRST, SEMIFINAL, FINAL, COMPLETE }
enum Kind { FREE, STRICT, TYPE_EXPERT, DOWNLOADED = 4 }
enum Pick { OWN_FIRST, OWN_SECOND, FOE_FIRST, FOE_SECOND }
enum Words { FIRST_ROUND, SECOND_ROUND, FINAL_ROUND, WON, LOST, AFTER_LOSS, AFTER_WIN, GREETING }

const SEATS: int = 8
const STYLES: Array[int] = [3, 4, 6, 4] ## How many fight in single, double, triple and rotation battles.
const TRIPLE: int = 2
const ROW: int = 16 ## A trainer in `wbt_tool`.
const BITS: Array[Cup] = [Cup.DRIFTVEIL_FIRST, Cup.DRIFTVEIL, Cup.WORLD, Cup.RENTAL, Cup.MIX, Cup.RENTAL_MASTER, Cup.MIX_MASTER] ## Who of the table takes part in them.
const MASTERS: Array = [[3, 7]]
const QUOTAS: Dictionary = { ## How many of each rank come, the strongest first.
	Cup.DRIFTVEIL_FIRST: [[5, 1], [4, 1], [3, 1], [1, 4]], Cup.DRIFTVEIL: [[3, 2], [2, 1], [1, 4]],
	Cup.RENTAL: [[3, 2], [2, 2], [1, 3]], Cup.MIX: [[3, 2], [2, 2], [1, 3]], Cup.CHAMPIONS: [[5, 7], [4, 7], [3, 7], [2, 7], [1, 7]],
}
const ANY_TYPE: int = 17
const RECORDS: int = 29 ## The first seventeen are the Type Expert's, by type.
const MOST_WINS: int = 9999
const ALL_LEADERS: Array[Cup] = [Cup.UNOVA, Cup.KANTO, Cup.JOHTO, Cup.HOENN, Cup.SINNOH]
const WORLD_WINS: int = 10 ## Before the champions come.
const SPECIAL_AT: Array[StringName] = [&"pwt_rental_trainers", &"a_251", &"a_254"]
const TEAMS_AT: Array[StringName] = [&"a_249", &"a_252", &"a_255"]
const SETS_AT: Array[StringName] = [&"a_250", &"a_253", &"a_256"]
const RENTAL_SETS: StringName = &"a_257"
const RENTALS: Array[Array] = [[[1, 132], [209, 558]], [[133, 208], [559, 908]]] ## By pool, of the cup and of its masters.
const MIXED: int = 2
const FROM_SECOND: int = 3
const RENTAL_OWNER: int = 41122
const RENTAL_IVS: int = 20
const RENTAL_FOE: int = 12345
const RIVAL: int = 55 ## In the table; the team is the one of the story's rival.
const RIVAL_TEAMS: Array[int] = [368, 369, 370] ## By the player's first Pokémon.
const STARTER: int = 0x4030
const REMEMBERED: int = 54
const TRACKED: int = 64
const GYM_LEADER: int = 56 ## Cheren, as the first tournament has them.
const NOBODY: int = 0xFF
const FREE_RULES: int = 29
const STRICT_RULES: int = 33
const FIRST_RULES: int = 37
const DRIFTVEIL_LEVEL: int = 25
const SKY_DROP: int = 507
const SONG: int = 1254
const VICTORY_SONG: int = 1263
const SCORES: Array[Array] = [[3, 3, 4], [0, 0, 0], [1, 1, 1], [2, 2, 4], [3, 3, 4]]
const SCORE_WORDS: Array[int] = [8, 13, 18, 23, 28]
const PLAYER_LOOKS: Array[int] = [0xE7, 0xF0]

var cup: Cup = Cup.NONE
var style: int = 0
var type: int = 0 ## Of the Type Expert.
var category: int = 0
var stage: int = Stage.NONE
var from_box: bool = false
var forgets: bool = false ## The last opponents do not wait in the lobby.
var pool: int = 0
var entrants: Array[Dictionary] = [] ## `{player, number, name, class, class_name, look, female, rank, type, ivs, special}` by seat.
var matches: Array[Dictionary] = [] ## `{first_won, score}`: four, then two.
var own: Array = []
var entered: Array = [] ## The team as it was entered: Mix tournaments lend it out.
var rentals: Array = []
var foes_team: Array = []
var picks: Array[int] = [NOBODY, NOBODY, NOBODY, NOBODY]
var left: Array[int] = [0, 0, 0] ## Who still stood after the final, the semifinal and the first round.


func _init(data: GameData, state: Gen4State) -> void:
	super(data, state, "tournament")


func open(forget: bool) -> void:
	cup = Cup.NONE
	style = 0
	stage = Stage.NONE
	from_box = false
	forgets = forget
	entrants.clear()
	matches.clear()
	left = [0, 0, 0]


# The cups.


func _row(of: int) -> PackedByteArray: ## `name, record, category, kind, archive, points by style`
	var number: int = of if of > Cup.NONE and of <= Cup.MIX_MASTER else Cup.DRIFTVEIL
	return Gen5Tables.of(_files, &"tournaments").slice((number - 1) * 10, number * 10)


func cup_name(of: int) -> String:
	return _texts(&"tournament_names")[_row(of).decode_u16(0)]


func cup_kind(of: int = cup) -> int:
	return _row(of)[4]


func in_category(of: int) -> bool:
	return _row(of)[3] == category


func size() -> int:
	return STYLES[style]


func record_of(of: int, for_type: int = 0) -> int:
	return for_type if of == Cup.TYPE_EXPERT else _row(of)[2]


func wins(record: int) -> int:
	return int((memory.get("wins", {}) as Dictionary).get(str(record), 0))


func count_wins(of: int, for_type: int) -> int: ## Of every cup for one that there is not, of every type for [constant ANY_TYPE].
	var from: Array = range(RECORDS)
	if of == Cup.TYPE_EXPERT:
		from = range(ANY_TYPE) if for_type == ANY_TYPE else [for_type]
	elif of > Cup.NONE and of <= Cup.MIX_MASTER:
		from = [record_of(of)]
	return mini(from.reduce(func(sum: int, record: int) -> int: return sum + wins(record), 0), MOST_WINS)


func record_win() -> void:
	var record: int = record_of(cup, type)
	if record < RECORDS:
		(memory.get_or_add("wins", {}) as Dictionary)[str(record)] = mini(wins(record) + 1, MOST_WINS)
	if cup == Cup.CHAMPIONS:
		(_state.extra.get_or_add("feats", {}) as Dictionary)["tournament"] = true


func is_open(of: int, more: int = -1) -> bool: ## As if the cup of the record [param more] had been won once more.
	var won: Callable = func(which: int) -> int: return wins(record_of(which)) + int(record_of(which) == more)
	var led: bool = ALL_LEADERS.all(func(which: Cup) -> bool: return won.call(which) > 0)
	match of:
		Cup.CHAMPIONS:
			return won.call(Cup.WORLD) >= WORLD_WINS
		Cup.DRIFTVEIL_FIRST:
			return won.call(Cup.DRIFTVEIL) == 0
		Cup.DOWNLOADED, Cup.DRIFTVEIL, Cup.RENTAL, Cup.MIX:
			return won.call(Cup.DRIFTVEIL) > 0
		Cup.UNOVA:
			return _state.flag(Gen5ScriptProgress.HALL_OF_FAME)
		Cup.KANTO, Cup.JOHTO, Cup.HOENN, Cup.SINNOH:
			return won.call(Cup.UNOVA) > 0
		Cup.RENTAL_MASTER:
			return led and won.call(Cup.RENTAL) > 0
		Cup.MIX_MASTER:
			return led and won.call(Cup.MIX) > 0
		Cup.TYPE_EXPERT, Cup.WORLD:
			return led
	return false


func would_open(of: int) -> bool: ## Winning the cup of now lets people into this one.
	return not is_open(of) and is_open(of, record_of(cup))


func points() -> int:
	if cup in [Cup.CHAMPIONS, Cup.WORLD]:
		return left[0] + left[1] + left[2]
	return _row(cup)[6 + style]


# Who may enter.


func rules_number() -> int:
	if cup == Cup.DRIFTVEIL_FIRST:
		return FIRST_RULES
	return style + (STRICT_RULES if cup_kind() in [Kind.STRICT, Kind.TYPE_EXPERT] else FREE_RULES)


func rules() -> Gen5Regulation:
	var out := Gen5Regulation.new(_files, rules_number())
	if cup in [Cup.DRIFTVEIL_FIRST, Cup.DRIFTVEIL]:
		out.level = DRIFTVEIL_LEVEL
	return out


func is_rental() -> bool:
	return cup in [Cup.RENTAL, Cup.RENTAL_MASTER]


func is_expert() -> bool:
	return cup_kind() == Kind.TYPE_EXPERT


func barred_move() -> int:
	return SKY_DROP if cup_kind() in [Kind.STRICT, Kind.TYPE_EXPERT] else 0


func roster() -> Array: ## Where the team is picked from.
	return rentals if is_rental() else _state.extra.get("battle_box", []) if from_box else _state.party


func rent(from_pool: int) -> void:
	pool = from_pool
	rentals = _rented(6, {"trainer_id": RENTAL_OWNER, "ivs": RENTAL_IVS}, [])


func enter(team: Array) -> void:
	entered = team.duplicate(true)
	give_back()


func give_back() -> void: ## Everybody has their own again.
	own = entered.duplicate(true)


# The eight.


func _trainer(number: int) -> Dictionary:
	var row: PackedByteArray = _files.member(&"wbt_tool", 0).slice(number * ROW, number * ROW + ROW)
	return {"player": false, "number": number, "name": _texts(&"tournament_trainers")[number] if number != RIVAL else _state.rival_name,
		"class": row[4], "class_name": _texts(&"tournament_classes")[number], "look": row.decode_u16(2), "female": row[1] == 1, "rank": row[8] & 7, "ivs": row[8] >> 3,
		"type": row[0], "special": row.decode_u16(14) != 0, "song": row.decode_u16(10), "victory_song": row.decode_u16(12), "bits": row[5], "cup": row[6], "expert": row[7]}


func look_of(number: int) -> int: ## Of one worth remembering, or 0.
	var who_is: Dictionary = _trainer(number) if number < _files.member(&"wbt_tool", 0).size() / ROW else {"rank": 0}
	return who_is["look"] if int(who_is["rank"]) >= 3 else 0


func _takes_part(trainer: Dictionary) -> bool:
	if cup == Cup.TYPE_EXPERT:
		return int(trainer["expert"]) in [type, ANY_TYPE]
	return int(trainer["bits"]) >> BITS.find(cup) & 1 == 1 if cup in BITS else int(trainer["cup"]) == cup


func make_match() -> void:
	var able: Array = range(_files.member(&"wbt_tool", 0).size() / ROW).map(_trainer).filter(_takes_part)
	var out: Array[Dictionary] = []
	var quotas: Array = QUOTAS.get(cup, MASTERS)
	if cup == Cup.TYPE_EXPERT:
		quotas = [[3, 7], [2, 7], [1, 7]]
	for quota: Array in quotas:
		_call_up(able.filter(func(trainer: Dictionary) -> bool: return trainer["rank"] == quota[0]), mini(quota[1], SEATS - 1 - out.size()), out)
	_seat(out)
	matches.clear()
	for pair: int in 4:
		matches.append(_played(entrants[pair * 2], entrants[pair * 2 + 1]))
	for pair: int in 2:
		matches.append(_played(entrants[_first_winner(pair * 2)], entrants[_first_winner(pair * 2 + 1)]))


func _call_up(able: Array, wanted: int, into: Array[Dictionary]) -> void: ## First those who were never met.
	for turn: int in mini(wanted, able.size()):
		var fresh: Array = able.filter(func(trainer: Dictionary) -> bool: return int(trainer["number"]) < TRACKED and not has_met(int(trainer["number"])))
		var one: Dictionary = _one_of(able if fresh.is_empty() else fresh)
		able.erase(one)
		into.append(one)


func _one_of(from: Array) -> Variant:
	return from[_draw() % from.size()]


func _shuffled(from: Array) -> Array:
	var out: Array = from.duplicate()
	for index: int in range(out.size() - 1, 0, -1):
		var other: int = _draw() % (index + 1)
		var held: Variant = out[index]
		out[index] = out[other]
		out[other] = held
	return out


## The strongest waits in the final, the next in the semifinal, the third first.
func _seat(others: Array[Dictionary]) -> void:
	var seat: int = _draw() % SEATS
	var ranked: Array = _shuffled(others)
	ranked.sort_custom(func(one: Dictionary, other: Dictionary) -> bool: return int(one["rank"]) > int(other["rank"]))
	entrants.resize(SEATS)
	entrants.fill({})
	entrants[seat] = _player()
	entrants[(seat ^ 4) & 4 | _draw() % 4] = ranked[0]
	entrants[(seat ^ 2) & 6 | _draw() % 2] = ranked[1]
	entrants[seat ^ 1] = ranked[2]
	var rest: Array = _shuffled(ranked.slice(3))
	for index: int in SEATS:
		if entrants[index].is_empty():
			entrants[index] = rest.pop_back()
	if is_rental() or cup in [Cup.MIX, Cup.MIX_MASTER]:
		for one: Dictionary in entrants:
			one["type"] = ANY_TYPE


func _player() -> Dictionary:
	var gender: int = _state.gender
	return {"player": true, "number": 0, "name": _state.player_name, "class": gender, "class_name": _texts(&"tournament_classes")[0], "look": PLAYER_LOOKS[gender],
		"female": gender == 1, "rank": 4 if count_wins(Cup.CHAMPIONS, 0) > 0 else 3, "type": _main_type()}


func _main_type() -> int:
	var counts: Array[int] = []
	counts.resize(ANY_TYPE)
	for mon: Dictionary in own:
		var types: Array = Gen5Mon.record(_data, int(mon["species"]), int(mon["form"]))["types"]
		for at: int in 2 if types[0] != types[1] else 1:
			counts[int(types[at])] += 1
	return _one_of(range(ANY_TYPE).filter(func(kind: int) -> bool: return counts[kind] == counts.max()))


# The other matches: rank decides, then type, then luck.


func _played(one: Dictionary, other: Dictionary) -> Dictionary:
	var ranks: int = int(one["rank"]) - int(other["rank"])
	var edge: int = signi(_effect(one["type"], other["type"]) - _effect(other["type"], one["type"]))
	var first: bool = ranks > 0
	if ranks == 0:
		first = _draw() % 2 == 0 if edge == 0 else (edge > 0) != (_draw() % 10 >= 7)
	if one["player"] or other["player"]:
		first = one["player"]
	var lead: int = ranks if first else -ranks
	var how: int = 0 if mini(one["rank"], other["rank"]) >= 4 else 1 if lead >= 2 else 2 if lead == 1 else 3 if lead == 0 else 4
	return {"first_won": first, "score": SCORES[how][1 + (-edge if first else edge)]}


func _effect(attack: int, defence: int) -> int:
	return 4 if ANY_TYPE in [attack, defence] else Gen5Tables.of(_files, &"type_chart")[attack * ANY_TYPE + defence]


func _first_winner(pair: int) -> int:
	return pair * 2 + int(not matches[pair]["first_won"])


func player_seat() -> int:
	return entrants.find_custom(func(one: Dictionary) -> bool: return one["player"])


func opponent() -> Dictionary: ## Of this round.
	var seat: int = player_seat()
	match stage:
		Stage.SEMIFINAL:
			return entrants[_first_winner(seat / 2 ^ 1)]
		Stage.FINAL:
			var half: int = seat / 4 ^ 1
			return entrants[_first_winner(half * 2 + int(not matches[4 + half]["first_won"]))]
		Stage.COMPLETE:
			return entrants[0]
	return entrants[seat ^ 1]


func tree() -> Dictionary: ## For the page that shows it.
	return {"round": clampi(stage - Stage.PREVIEW, 0, 2), "name": cup_name(cup), "style": _texts(&"tournament_names")[style], "entrants": entrants,
		"matches": matches.map(func(played: Dictionary) -> Dictionary: return played.merged({"message": SCORE_WORDS[played["score"]]}))}


# The teams.


func make_foes_team() -> void:
	var foe_is: Dictionary = opponent()
	if is_rental():
		foes_team = _rented(size(), {"trainer_id": RENTAL_FOE, "ivs": foe_is["ivs"]}, own)
	elif int(foe_is["number"]) == RIVAL:
		foes_team = Gen5Mon.trainer_party(_data, RIVAL_TEAMS[_state.variable(STARTER) % RIVAL_TEAMS.size()])
	else:
		foes_team = _team_of(foe_is)


func _team_of(one: Dictionary) -> Array:
	var from: int = _row(cup)[5]
	var chosen: Array[int] = []
	if one["special"]:
		chosen.append(_files.member(SPECIAL_AT[from], int(one["number"]) + 1).decode_u16(4))
	var able: PackedByteArray = _files.member(TEAMS_AT[from], int(one["number"]) + 1)
	var numbers: Array = range(able.decode_u16(2)).map(func(at: int) -> int: return able.decode_u16(4 + at * 2))
	_choose(numbers, size(), chosen, [], SETS_AT[from], cup_kind() == Kind.FREE)
	return _made(chosen, SETS_AT[from], {"trainer_id": one["number"], "ivs": one["ivs"]})


func _rented(count: int, who_is: Dictionary, beside: Array) -> Array:
	var master: int = int(cup == Cup.RENTAL_MASTER)
	var chosen: Array[int] = []
	var species: Array = beside.map(func(mon: Dictionary) -> int: return int(mon["species"]))
	for from: Array in [[1, FROM_SECOND], [0, count]] if pool == MIXED else [[pool, count]]:
		var span: Array = RENTALS[from[0]][master]
		_choose(range(span[0], span[1] + 1), mini(from[1], count), chosen, species, RENTAL_SETS, false)
	return _made(chosen, RENTAL_SETS, who_is)


## Adds sets to [param into] until there are [param wanted]: none twice, none of an item that is there already, nor of a species unless [param twins].
func _choose(from: Array, wanted: int, into: Array[int], species: Array, sets: StringName, twins: bool) -> void:
	var there: Callable = func(number: int, at: int) -> int: return _files.member(sets, number).decode_u16(at)
	while into.size() < wanted:
		var kinds: Array = species + into.map(there.bind(0))
		var items: Array = into.map(there.bind(12))
		var able: Array = from.filter(func(number: int) -> bool:
			return number not in into and (there.call(number, 12) == 0 or there.call(number, 12) not in items) and (twins or there.call(number, 0) not in kinds))
		if able.is_empty():
			return
		into.append(_one_of(able))


func _made(sets: Array[int], from: StringName, who_is: Dictionary) -> Array:
	return sets.map(func(number: int) -> Dictionary:
		var row: PackedByteArray = _files.member(from, number)
		return _mon(row, int(who_is["trainer_id"]), 0, int(who_is["ivs"]), row.decode_u16(12)))


# The exchange of Mix tournaments.


func reset_picks() -> void:
	give_back()
	picks = [_draw() % size(), NOBODY, NOBODY, NOBODY]


func pick_any(which: int) -> void:
	var beside: int = picks[which - 1] if which in [Pick.OWN_SECOND, Pick.FOE_SECOND] else NOBODY
	picks[which] = _one_of(range(size()).filter(func(slot: int) -> bool: return slot != beside))


func picked(which: int) -> Dictionary:
	var team: Array = own if which < Pick.FOE_FIRST else foes_team
	return team[picks[which]] if picks[which] < team.size() else {}


func is_picked(slot: int, of_foe: bool) -> bool:
	return slot in picks.slice(Pick.FOE_FIRST if of_foe else Pick.OWN_FIRST).slice(0, 2)


func swap_picked() -> void:
	for pair: int in 2 if style == TRIPLE else 1:
		var lent: Dictionary = own[picks[pair]]
		own[picks[pair]] = foes_team[picks[Pick.FOE_FIRST + pair]]
		foes_team[picks[Pick.FOE_FIRST + pair]] = lent


# The battles.


func words_at(which: int) -> int: ## In the bank of what trainers say.
	var number: int = int(opponent()["number"])
	return Gen5Tables.of(_files, &"tournament_lines").decode_u16((number if number < 78 else 0) * 4 + 2 * int(is_rental())) + which


func setup() -> Dictionary: ## The battle's request; its `player` tells who is still up afterwards.
	var sheet: Gen5Regulation = rules()
	var foe_is: Dictionary = opponent()
	var ready: Callable = func(mon: Dictionary) -> Dictionary: return sheet.levelled(_data, mon)
	var final: bool = stage == Stage.FINAL
	var out: Dictionary = battle(own.map(func(mon: Dictionary) -> Dictionary: return mon.duplicate(true) if cup == Cup.DRIFTVEIL_FIRST else sheet.levelled(_data, mon)),
		[foe_is.merged({"party": foes_team.map(ready)})], style)
	var own_song: bool = not final or cup == Cup.CHAMPIONS
	return out.merged({"music": foe_is["song"] if own_song else SONG, "win_music": foe_is["victory_song"] if own_song else VICTORY_SONG,
		"terrain": 14, "background": 19, "final": final}, true)


func end_battle(fought: Dictionary, result: int) -> int: ## 0 lost, 1 won, 2 neither.
	var out: int = result if result in [Gen5FieldBattles.Result.VICTORY, Gen5FieldBattles.Result.DRAW] else Gen5FieldBattles.Result.DEFEAT
	var place: int = clampi(Stage.FINAL - stage, 0, 2)
	left[place] = (fought["player"] as Array).filter(func(mon: Dictionary) -> bool: return int(mon["hp"]) > 0).size()
	var number: int = int(opponent()["number"])
	if cup == Cup.DRIFTVEIL_FIRST and number == GYM_LEADER:
		_meet(0)
	elif number < REMEMBERED:
		_set_last(place, number if number < REMEMBERED - 1 else NOBODY)
		_meet(number)
	if out == Gen5FieldBattles.Result.DEFEAT or forgets:
		memory.erase("last")
	return out


func has_met(number: int) -> bool:
	return (memory.get("met", []) as Array).any(func(known: Variant) -> bool: return int(known) == number)


func _meet(number: int) -> void:
	if not has_met(number):
		(memory.get_or_add("met", []) as Array).append(number)


func last(place: int) -> int: ## One of the last three opponents.
	return int((memory.get("last", [NOBODY, NOBODY, NOBODY]) as Array)[place])


func _set_last(place: int, number: int) -> void:
	var all: Array = [last(0), last(1), last(2)]
	all[place] = number
	memory["last"] = all


func _named(foe_is: Dictionary, ai: int = THINKS) -> Dictionary:
	return _seated(foe_is, ai, "", "").merged({"class_name": foe_is["class_name"]}, true)
