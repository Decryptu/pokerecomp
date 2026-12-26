class_name Gen4AthleticsRun
extends RefCounted

## A course of the Pokéathlon as it is run (`PokeathlonCourseData`): its events, the four teams, what each scored,
## and what the closing ceremony adds. The player's team is the first of them.

const TEAMS: int = 4
const OPPONENTS: StringName = &"a/2/5/8"
const NAMES: int = 310
const PER_COURSE: int = 5 ## Opponents,
const ADVANCED: int = 50 ## and how many are before those of the advanced courses.
enum Row { NAME = 6, LINE } ## Of an opponent's member, after three species: a line of [constant NAMES], and one of those said at the opening.
enum Did { FAILED, JUMPED, SCORED, TACKLED, FELL, DASHED, SWITCHED, IMPEDED } ## Counted for each athlete, in the order of [enum Gen4Athletics.Counter].
const MOST: int = 999 ## Points of a course, and of most events.
const MOST_DID: int = 9999
const MOST_POINTS: int = 200 ## Of an event.
const PLACE_POINTS: Array[int] = [100, 80, 70, 60] ## Of Goal Roll, besides those for each goal.
const GOAL_ROLL: int = 9
const CHALLENGE: int = 75 ## The bonus of a team without a star.
const FLAWLESS: int = 10
const LEADER: int = 20
const EFFORT: int = 10
const EFFORTS: Array[Did] = [Did.JUMPED, Did.TACKLED, Did.FAILED, Did.DASHED]
const FAULTS: Array[Did] = [Did.FAILED, Did.FELL, Did.IMPEDED]
const NO_EFFORT: int = 4

var data: GameData
var random: Gen3Random
var course: int
var events: Array[int] = []
var teams: Array[Dictionary] = [] ## `{name, picture, line, mons, stars, did}`; `picture` is a map person's, -1 for the player's own.
var results: Array[Dictionary] = [] ## `{event, scores, points}` of the events done, each by team.
var orders: int = 0 ## Touches.
var bonuses: int = 0 ## Prizes the player's athletes won.
var totals: Array[int] = [0, 0, 0, 0] ## The closing ceremony's.
var winner: int = -1


func _init(state: Gen4State, game_data: GameData, number: int, advanced: bool, mons: Array[Dictionary], day: int) -> void:
	data = game_data
	random = state.random
	course = number
	events.assign(Gen4Athletics.EVENTS_OF[course])
	var stars: Array = mons.map(func(mon: Dictionary) -> Array: return Gen4Performance.stars(data, mon, day, mon.get("aprijuice", [])).map(func(row: Dictionary) -> int: return row["stars"]))
	teams.append({"name": state.player_name, "picture": -1, "line": -1, "mons": mons, "stars": stars, "did": _nothing_done()})
	var left: Array = range(PER_COURSE)
	for index: int in TEAMS - 1:
		var drawn: int = random.next() % left.size()
		teams.append(_opponent(course * PER_COURSE + int(left[drawn]) + ADVANCED * int(advanced)))
		left[drawn] = left[-1]
		left.pop_back()


func _opponent(number: int) -> Dictionary: ## `ov96_021E8484`
	var files: Gen4Files = data.gen4_files()
	var row: PackedByteArray = files.member(OPPONENTS, number)
	var mons: Array[Dictionary] = []
	for index: int in Gen4Athletics.TEAM:
		var species: int = row.decode_u16(index * 2)
		mons.append({"species": species, "form": 0, "personality": 0xFF, "trainer_id": 0, "nickname": data.gen4_names(&"species_names")[species]}) ## A personality that is a female's only where all are.
	return {
		"name": data.gen4_text(NAMES)[row[Row.NAME]], "picture": files.member(&"table/athlete_pictures").decode_u16(number * 2), "line": row[Row.LINE],
		"mons": mons, "stars": mons.map(usual), "did": _nothing_done(),
	}


static func _nothing_done() -> Array:
	var out: Array = []
	for index: int in Gen4Athletics.TEAM:
		out.append(PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0]))
	return out


func usual(mon: Dictionary) -> Array: ## The stars it has by its species, by [enum Gen4Performance.Stat].
	var row: PackedByteArray = member(mon)
	return Gen4Performance.BASES.map(func(place: int) -> int: return row[place])


func member(mon: Dictionary) -> PackedByteArray:
	return Gen4Performance.member(data.gen4_files(), int(mon["species"]), int(mon["form"]))


func stars(team: int, mon: int, stat: Gen4Performance.Stat) -> int:
	return int(teams[team]["stars"][mon][stat])


func did(team: int, mon: int, what: Did, amount: int = 1) -> void:
	var counts: PackedInt32Array = teams[team]["did"][mon]
	counts[what] = mini(counts[what] + amount, MOST_DID)
	teams[team]["did"][mon] = counts


func count(team: int, mon: int, what: Did) -> int:
	return teams[team]["did"][mon][what]


# --- An event ----------------------------------------------------------------------------------------------------

func finish(event: int, scores: Array[int]) -> void: ## Keeps what each team scored and the points it gets for it.
	var points: Array = scores.map(func(score: int) -> int: return points_for(event, score))
	if event == GOAL_ROLL:
		for team: int in TEAMS:
			points[team] = mini(PLACE_POINTS[scores.filter(func(other: int) -> bool: return other >= scores[team]).size() - 1] + 5 * scores[team], MOST_POINTS)
	results.append({"event": event, "scores": scores, "points": points})


static func points_for(event: int, score: int) -> int: ## `ov96_0221A640` and those after it.
	var out: float = score
	match event:
		0: out = 11500.0 / (score / 30.0)
		1, 2, 8: out = score * 3.0
		4: out = 150.0 - 120.0 / (1.0 + pow(score * 0.08, 2.0))
		5: out = score / 3.5
		6: out = score / 1024.0 * 10.0
		7: out = score * 1.5
	return mini(int(out), MOST_POINTS)


static func places(scores: Array, least: bool = false) -> Array: ## How many are ahead of each.
	return scores.map(func(mine: int) -> int: return scores.filter(func(other: int) -> bool: return other < mine if least else other > mine).size())


static func ranking(ranks: Array) -> Array: ## The teams from the first to the last.
	var out: Array = range(ranks.size())
	out.sort_custom(func(one: int, other: int) -> bool: return ranks[one] < ranks[other] or ranks[one] == ranks[other] and one < other)
	return out


func event_places(index: int) -> Array:
	return places(results[index]["scores"], int(results[index]["event"]) == Gen4Athletics.HURDLES)


# --- The closing ceremony ----------------------------------------------------------------------------------------

func challenge(team: int) -> int: ## `ov96_021ED954`: the fewer stars its athletes usually have, the more.
	var held: int = 0
	for mon: Dictionary in teams[team]["mons"]:
		for lit: int in usual(mon):
			held += lit + 1
	return clampi(CHALLENGE - held, 0, CHALLENGE)


func athletes(chosen: Callable) -> Array[Vector2i]: ## A team and which of its three, of all [param chosen] says yes to.
	var out: Array[Vector2i] = []
	for team: int in TEAMS:
		for mon: int in Gen4Athletics.TEAM:
			if chosen.call(team, mon):
				out.append(Vector2i(team, mon))
	return out


func flawless() -> Array[Vector2i]:
	return athletes(func(team: int, mon: int) -> bool: return FAULTS.all(func(what: Did) -> bool: return count(team, mon, what) == 0))


func foremost(what: Did) -> Array[Vector2i]: ## Whoever did most of it.
	var most: int = athletes(func(_team: int, _mon: int) -> bool: return true).reduce(func(so_far: int, at: Vector2i) -> int: return maxi(so_far, count(at.x, at.y, what)), 0)
	return athletes(func(team: int, mon: int) -> bool: return count(team, mon, what) == most)


func effort() -> int: ## Which of [constant EFFORTS] has a prize, [constant NO_EFFORT] if nobody did any.
	var first: int = random.next() & 3
	for index: int in EFFORTS.size():
		var kind: int = (first + index) % EFFORTS.size()
		if not athletes(func(team: int, mon: int) -> bool: return count(team, mon, EFFORTS[kind]) > 0).is_empty():
			return kind
	return NO_EFFORT


func award(team: int, points: int) -> void:
	totals[team] = mini(totals[team] + points, MOST)


func prize(team: int, points: int) -> void: ## One an athlete wins.
	award(team, points)
	bonuses += int(team == 0)


func tied() -> bool: ## Whether more than one team is first.
	return places(totals).count(0) > 1


func decide() -> void: ## A tie is settled by a drawing, and the winner is a point ahead of the others then.
	var first: Array = athletes(func(team: int, mon: int) -> bool: return mon == 0 and int(places(totals)[team]) == 0).map(func(at: Vector2i) -> int: return at.x)
	winner = int(first[random.next() % first.size()])


func place() -> int: ## The player's, once [method decide] was called.
	var out: int = places(totals)[0]
	return 1 if out == 0 and winner != 0 else out


func is_record(book: Gen4Athletics) -> bool:
	return winner == 0 and totals[0] > book.total(course)


# --- What is kept of it --------------------------------------------------------------------------------------------

## `ov96_021E7718`: the records, medals, counters and Athlete Points, in [param book]. Answers `{points, earned, place}`.
func keep(book: Gen4Athletics) -> Dictionary:
	var kept: Dictionary = book.own()
	var team: Array = teams[0]["mons"]
	var won: bool = winner == 0
	if won:
		for mon: Dictionary in team:
			kept["medals"][int(mon["species"])] = book.medals(int(mon["species"])) | 1 << course
		book.reach(Gen4Athletics.GOALS[1], team.any(func(mon: Dictionary) -> bool: return book.medals(int(mon["species"])) == Gen4Athletics.ALL_MEDALS))
		if is_record(book):
			kept["courses"][course] = {"scores": Gen4Athletics.EVENTS_OF[course].map(_points_in), "total": totals[0], "mons": team.map(_likeness)}
		book.reach(Gen4Athletics.GOALS[0], range(Gen4Athletics.COURSES).all(func(number: int) -> bool: return book.total(number) > 0))
		kept["statues"] = team.map(_likeness)
	for index: int in results.size():
		_keep_event(book, index, team.map(func(mon: Dictionary) -> Array: return [int(mon["species"]), int(mon["form"])]))
	book.reach(Gen4Athletics.GOALS[2], range(Gen4Athletics.EVENTS).all(book.has_trophy))
	_keep_counts(book, won)
	book.state.extra["athlete_points"] = mini(int(book.state.extra.get("athlete_points", 0)) + totals[0], Gen4ScriptGoods.MOST_ATHLETE_POINTS)
	return {"points": totals[0], "earned": totals[0], "place": place()}


func _points_in(event: int) -> int: ## The player's; none where the course went without that event.
	for row: Dictionary in results:
		if row["event"] == event:
			return row["points"][0]
	return 0


func _likeness(mon: Dictionary) -> Dictionary:
	return {"species": int(mon["species"]), "form": int(mon["form"]), "gender": Gen4Mon.gender(data, mon), "shiny": Gen4Mon.is_shiny(mon), "personality": int(mon["personality"])}


func _keep_event(book: Gen4Athletics, index: int, mons: Array) -> void:
	var event: int = results[index]["event"]
	var kept: Dictionary = book.own()["solo"][event]
	var rows: Array = kept["rows"]
	var score: int = results[index]["scores"][0]
	var ranks: Array = event_places(index)
	kept["times"] = mini(int(kept["times"]) + 1, Gen4Athletics.MOST)
	if rows.is_empty() or Gen4Athletics.beats(event, score, int(rows[0]["score"])):
		book.own()["firsts"][event] = results[index]["points"][0]
	var at: int = rows.filter(func(row: Dictionary) -> bool: return not Gen4Athletics.beats(event, score, int(row["score"]))).size()
	rows.insert(at, {"score": score, "mons": mons})
	kept["rows"] = rows.slice(0, Gen4Athletics.BEST)
	if ranks[0] == 0:
		book.count(Gen4Athletics.Counter.EVENT_FIRSTS + event)
	elif ranks[0] == ranks.max():
		book.count(Gen4Athletics.Counter.EVENT_LASTS)


func _keep_counts(book: Gen4Athletics, won: bool) -> void:
	book.count(Gen4Athletics.Counter.JOINED)
	if won:
		book.count(Gen4Athletics.Counter.FIRSTS)
	elif totals[0] == totals.min():
		book.count(Gen4Athletics.Counter.LASTS)
	for mon: int in Gen4Athletics.TEAM:
		for what: int in Did.size():
			book.count(Gen4Athletics.Counter.FAILED + what, count(0, mon, what))
	book.count(Gen4Athletics.Counter.BONUSES, bonuses)
	book.count(Gen4Athletics.Counter.ORDERS, orders)
