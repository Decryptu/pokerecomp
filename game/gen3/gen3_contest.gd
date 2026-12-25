class_name Gen3Contest
extends Gen3ContestAi # contest.c's rules without its screen: who enters, the order they appeal in, and what each appeal and each round is worth.

enum Entry { BARRED, FITS, OVER, EGG, FAINTED } # `CANT_ENTER_CONTEST` and the rest.

const PLAYER: int = SEATS - 1
const SCARVES: int = 0xFE # Red, blue, pink, green and yellow: one for each trait.
const SCARF_POINTS: int = 20
const MOST_TRAIT: int = 255
const HALVES: Array[Array] = [[4, 1], [0, 2], [1, 3], [2, 4], [3, 0]] # `CalculateContestantRound1Points`: the two traits that count half, by category.
const MEMBER_BYTES: int = 0x40
const NAME_LENGTH: int = 10
const TRAINER_LENGTH: int = 7
const POOL_BIT: int = 2
const NOT_AFTER: int = 1 # `CONTEST_FILTER_*`: gone once the game is cleared, or only met then.
const ONLY_AFTER: int = 2
const FULL_CROWD: int = 5
const LOOKS: Array[int] = [216, 217] # `OBJ_EVENT_GFX_LINK_BRENDAN` and MAY's.
const ATTENTION: Array[int] = [0, 29, 59, 79] # The most each level under the best takes.
const NO_MOVE: int = 5

var rank: int = 0
var party_index: int = 0
var portrait: Dictionary = {} # `gCurContestWinner`, as the artist has painted it.
var excitement: int = 0
var crowd_bonus: int = 0


func _init(data: GameData, stream: Gen3Random, type: int, level: int) -> void:
	var assets: Gen3Assets = data.gen3_assets(&"contest")
	var moves: Gen3Assets = data.gen3_assets(&"summary_ui")
	engine = Gen3FieldInput.ENGINES[data.id]
	_data = data
	random = stream
	category = type
	rank = level
	_moves = moves.bytes("contest_moves")
	_effects = moves.bytes("contest_effects")
	_starters = assets.bytes("combo_starters")
	_excitement = assets.bytes("excitement")
	_script = assets.bytes("scripts")
	_script_base = assets.base("scripts")


static func entry(mon: Dictionary, type: int, level: int) -> Entry: # `GetContestEntryEligibility`.
	if bool(mon.get("egg", false)):
		return Entry.EGG
	if int(mon["hp"]) == 0:
		return Entry.FAINTED
	var won: int = int((mon.get("ribbons", {}) as Dictionary).get(Gen3Ribbons.CONTESTS[type], 0))
	return Entry.OVER if won > level else (Entry.FITS if won == level else Entry.BARRED)


func invite(data: GameData, cleared: bool) -> void: # `SetContestants`' three opponents.
	var assets: Gen3Assets = data.gen3_assets(&"contest")
	var rows: PackedByteArray = assets.bytes("opponents")
	var filter: PackedByteArray = assets.bytes("opponent_filter")
	var barred: int = NOT_AFTER if cleared else ONLY_AFTER
	var able: Array[int] = []
	for index: int in rows.size() / MEMBER_BYTES:
		var pools: int = rows[index * MEMBER_BYTES + 0x1C]
		if pools & 3 == rank and pools >> (POOL_BIT + category) & 1 != 0 and (filter.is_empty() or filter[index] != barred):
			able.append(index)
	seats.clear()
	for _seat: int in PLAYER:
		seats.append(_opponent(data, rows, able.pop_at(random.next() % able.size()) * MEMBER_BYTES))


func _opponent(data: GameData, rows: PackedByteArray, at: int) -> Gen3Contestant:
	var out := Gen3Contestant.new()
	out.species = data.gen3_species_number(rows.decode_u16(at))
	out.nickname = Gen3Text.decode_fixed(data.id, rows, at + 2, NAME_LENGTH)
	out.trainer = Gen3Text.decode_fixed(data.id, rows, at + 0xD, TRAINER_LENGTH)
	out.graphics = rows[at + 0x15]
	out.scripts = rows.decode_u32(at + 0x18)
	for slot: int in 4:
		out.moves[slot] = rows.decode_u16(at + 0x1E + slot * 2)
	for quality: int in 6:
		out.traits[quality] = rows[at + 0x26 + quality]
	out.personality = rows.decode_u32(at + 0x38)
	out.ot_id = rows.decode_u32(at + 0x3C)
	return out


func enter(mon: Dictionary, player_name: String, gender: int) -> void: # `CreateContestMonFromParty`.
	var out := Gen3Contestant.new()
	out.species = int(mon["species"])
	out.nickname = String(mon["nickname"])
	out.trainer = player_name
	out.graphics = LOOKS[gender]
	out.personality = int(mon["personality"])
	out.ot_id = int(mon["ot_id"])
	for slot: int in mini((mon["moves"] as Array).size(), 4):
		out.moves[slot] = int(mon["moves"][slot])
	for quality: int in 6:
		var worn: int = SCARF_POINTS if int(mon.get("item", 0)) == SCARVES + quality and quality < Gen3Contestant.SHEEN else 0
		out.traits[quality] = mini(int(mon["contest"][quality]) + worn, MOST_TRAIT)
	seats.append(out)
	for seat: Gen3Contestant in seats:
		seat.first_points = first_points(seat)


func first_points(seat: Gen3Contestant) -> int:
	var halves: Array = HALVES[category]
	return seat.traits[category] + (seat.traits[halves[0]] + seat.traits[halves[1]] + seat.traits[Gen3Contestant.SHEEN]) / 2


func begin() -> void: # `InitContestResources`: the best first round goes first.
	appeal_number = 0
	applause = 0
	frozen = false
	var luck: Array[int] = _lots()
	var order: Array[Gen3Contestant] = seats.duplicate()
	order.sort_custom(func(a: Gen3Contestant, b: Gen3Contestant) -> bool:
		if a.first_points != b.first_points:
			return a.first_points > b.first_points
		return luck[seats.find(a)] > luck[seats.find(b)])
	for turn: int in SEATS:
		order[turn].turn = turn


func choose(slot: int) -> void: # `GetAllChosenMoves`.
	for seat: Gen3Contestant in seats:
		if seat.out():
			seat.move = 0
		else:
			seat.move = seat.moves[slot if seat == seats[PLAYER] else pick(seat)]


func at(turn: int) -> Gen3Contestant:
	return _at(turn)


func appeal(who: Gen3Contestant) -> void: # `CalculateAppealMoveImpact`.
	who.appeal = 0
	who.base_appeal = 0
	if who.out():
		return
	who.repeated = who.move == who.last_move and who.move != 0
	who.repeats = who.repeats + 1 if who.repeated else 0
	who.base_appeal = appeal_of(who.move)
	who.appeal = who.base_appeal
	for seat: Gen3Contestant in seats:
		seat.jam = 0
		seat.unnerved = false
	who.watched = who.watched and combo(who.last_move, who.move)
	_act(who)
	if who.mood == Gen3Contestant.Mood.GAINED:
		who.appeal += who.condition - 10
	else:
		who.appeal += who.condition * (3 if who.tripled else 1)
	_combine(who)
	if who.repeated:
		who.repeat_jam = (who.repeats + 1) * 10
	if who.nervous:
		who.watched = false
		who.appeal = 0
		who.base_appeal = 0
	excitement = 1 if who.excites else excitement_of(who.move)
	crowd_bonus = 0 if excitement <= 0 else (60 if applause + excitement >= FULL_CROWD else 10)
	var others: Array[Gen3Contestant] = seats.filter(func(seat: Gen3Contestant) -> bool: return seat != who)
	who.target = seats.find(others[random.next() % others.size()])


func _combine(who: Gen3Contestant) -> void:
	who.combo_done = false
	who.combo_move = false
	if not who.combines():
		return
	if who.watched and combo(who.last_move, who.move):
		who.combo_done = true
		who.combo_move = true
		who.watched = false
		who.combo_bonus = who.base_appeal
		who.combo_ever = true
	else:
		who.watched = starter_of(who.move) != 0
		who.combo_move = who.watched


func ignored(who: Gen3Contestant) -> bool: # The crowd still looks at whoever froze it.
	return frozen and who != seats[freezer]


func applaud(who: Gen3Contestant) -> int: # What the move is worth to the crowd, once it has reacted.
	var change: int = 0 if excitement > 0 and who.repeated else excitement
	applause = maxi(applause + change, 0)
	return change


func settle_crowd() -> bool: # Whether it had been filled, which empties it.
	if applause < FULL_CROWD:
		return false
	applause = 0
	return true


func end_round() -> void: # `RankContestants` and `SetAttentionLevels`.
	for seat: Gen3Contestant in seats:
		seat.total += seat.appeal
		seat.attention = NO_MOVE if seat.move == 0 else ATTENTION.bsearch(seat.appeal)
	for seat: Gen3Contestant in seats:
		seat.ranking = seats.reduce(func(above: int, other: Gen3Contestant) -> int: return above + int(other.total > seat.total), 0)
		seat.turn = seat.ranking + seats.slice(0, seats.find(seat)).filter(func(other: Gen3Contestant) -> bool: return other.total == seat.total).size()
	var luck: Array[int] = _lots()
	for from: int in SEATS - 1: # Only neighbors by seat ever trade a tied place.
		for index: int in range(SEATS - 1, from, -1):
			var one: Gen3Contestant = seats[index - 1]
			var other: Gen3Contestant = seats[index]
			if one.ranking == other.ranking and one.turn < other.turn and luck[index - 1] < luck[index]:
				var turn: int = one.turn
				one.turn = other.turn
				other.turn = turn
	_line_up()


func _line_up() -> void: # `ApplyNextTurnOrder`: whoever was promised a turn has it, and the rest keep their order around them.
	var free: Array[Gen3Contestant] = seats.filter(func(seat: Gen3Contestant) -> bool: return seat.next_turn == Gen3Contestant.NOBODY)
	free.sort_custom(func(a: Gen3Contestant, b: Gen3Contestant) -> bool: return a.turn < b.turn)
	var promised: Dictionary = {}
	for seat: Gen3Contestant in seats:
		if seat.next_turn != Gen3Contestant.NOBODY:
			promised[seat.next_turn] = seat
	for turn: int in SEATS:
		var seat: Gen3Contestant = promised[turn] if promised.has(turn) else free.pop_front()
		seat.turn = turn
	for seat: Gen3Contestant in seats:
		seat.next_turn = Gen3Contestant.NOBODY
		seat.turn_sign = 0


func next_round() -> bool: # Whether there is another.
	for seat: Gen3Contestant in seats:
		seat.rest()
	frozen = false
	appeal_number += 1
	return appeal_number < APPEALS


func finish() -> void: # `CalculateFinalScores`.
	for seat: Gen3Contestant in seats:
		seat.second_points = seat.total * 2
		seat.points = seat.first_points + seat.second_points
	var luck: Array[int] = _lots()
	var order: Array[Gen3Contestant] = seats.duplicate()
	order.sort_custom(func(a: Gen3Contestant, b: Gen3Contestant) -> bool:
		if a.points != b.points:
			return a.points > b.points
		if a.first_points != b.first_points:
			return a.first_points > b.first_points
		return luck[seats.find(a)] > luck[seats.find(b)])
	for place: int in SEATS:
		order[place].place = place


func winner() -> int:
	return seats.find_custom(func(seat: Gen3Contestant) -> bool: return seat.place == 0)


func _lots() -> Array[int]: # Four different draws, which settle ties.
	var out: Array[int] = []
	while out.size() < SEATS:
		var lot: int = random.next()
		if not out.has(lot):
			out.append(lot)
	return out
