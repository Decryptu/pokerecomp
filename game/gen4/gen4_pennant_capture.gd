class_name Gen4PennantCapture
extends Gen4AthleticsArena

## Pennant Capture (`ov96_022055AC` and what it calls): for a minute four teams of three pick up pennants and carry
## them home, where the next one takes over. Who runs into another from behind takes two of theirs.

const TIME: int = 1800
const MOST_SCORE: int = 999
const MOST_CARRIED: int = 9
const SHOWN: int = 5 ## Pennants there are at a time,
const PLACES: int = 20 ## and places they come up at, in turn.
const PARASOLS: int = 10 ## Which are only seen.
enum Number { FORCE, SKILL, SPEED, REST, MOST } ## Rows by stars of `a/1/7/0`'s fifth member.
enum Way { UP = 1, DOWN, LEFT, RIGHT }
enum Did { SCORED, COUNTED, SWITCHED, PICKED, FULL, FLICKED, FAILED, BUMPED } ## What happened to a team, or where two bumped.

const FIELD := Rect2i(144, 104, 224, 288) ## Pixels; under it is home,
const HOME := Rect2i(208, 392, 96, 24)
const HOME_FROM: int = 408 ## where who is farther down than this has arrived.
const FIRST := Vector2i(208, 416)
const APART: int = 32
const SEEN_AT := Vector2i(128, 96) ## Where the touch screen shows the player's.
const NEAR := Rect2i(-160, -128, 320, 256) ## Walls so close to one are looked at.
const SIDE: int = 32 ## Of a wall.
const BOUNCE: float = -0.3
const DRAG: int = 2457
const PENNANT: int = 8 ## Its radius.
const TAKEN: int = 2
const ROUNDS: int = 10 ## Of counting what was brought, one pennant in each,
const ROUND: int = 4 ## with so many steps between two.
const AWAY: Array[int] = [44, 43, 43, 43] ## Steps until the next has been called,
const RETURNS: int = 35 ## and until it runs.

const THINK_EVERY: int = 6
const CELL: int = 32 ## The rivals look at six by eight squares around them.
const CELLS := Vector2i(6, 8)
const LOOKS_FROM := Vector2i(-96, -128)
const GOOD: Array[int] = [19, 22] ## The squares beside and before them.
const AHEAD: int = 0 ## The rows of squares that lead back to the middle of the field.
const BEHIND: int = 5
const MIDDLE := Vector2i(256, 256)
enum Worth { GOOD = 4, PENNANT = 7, SOMEONE = -3, PARASOL = -2, OUTSIDE = -100, MIDDLE = 3, HOME = 2 }


class Runner extends Racer:
	var way: Way = Way.UP
	var carried: int = 0
	var score: int = 0
	var left: int = 0 ## Of what it brought, still to be counted.
	var counting: bool = false ## From its arrival until the next one runs.
	var rounds: int = 0
	var wait: int = 0
	var down: int = 0 ## Steps knocked out.
	var touched: Array[bool] = [false, false, false, false, false] ## The pennants it stands at.


var runners: Array[Runner] = []
var walls: Array[Vector2i] = []
var parasols: Array[Vector2i] = []
var places: Array[Vector2i] = []
var pennants: Array[int] = [-1, -1, -1, -1, -1] ## The place of each, or -1.
var _avoided: Array[Vector2i] = []
var _numbers: PackedByteArray
var _next: int = 0
var _touching: Dictionary[int, bool] = {} ## Pairs of teams that have bumped and are not apart yet.
var _bumps: int = 0


func _init(random: Gen3Random, course: PackedByteArray, numbers: PackedByteArray) -> void:
	_random = random
	_numbers = numbers
	clock = TIME
	var spots: Array[Vector2i] = []
	for index: int in course.size() / 2:
		spots.append(Vector2i(course[index * 2], course[index * 2 + 1]) * 8)
	parasols = _until_none(spots.slice(0, PARASOLS))
	walls = _until_none(spots.slice(PARASOLS, PARASOLS + PLACES))
	places = spots.slice(PARASOLS + PLACES)
	_avoided = _until_none(spots.slice(0, PLACES)) # The rivals take the parasols for walls, and know the first half of the walls only.
	for team: int in TEAMS:
		runners.append(Runner.new())
		runners[team].at = (FIRST + Vector2i(APART * team, 0)) * Gen4Fixed.ONE
	_racers.assign(runners)
	_put_pennants()


static func _until_none(spots: Array[Vector2i]) -> Array[Vector2i]:
	for index: int in spots.size():
		if spots[index].x == 0 or spots[index].y == 0:
			return spots.slice(0, index)
	return spots


func add(team: int, stars: Array[int], rows: Vector2i, girth: int) -> void: ## Stars for power, skill, speed and stamina.
	runners[team].mons.append(Member.new(_by_stars(_numbers, [stars[0], stars[1], stars[2], stars[3], stars[2]]), rows, girth))


func total(team: int) -> int:
	return mini(runners[team].score + runners[team].left, MOST_SCORE)


func step(pen: Vector2i) -> void: ## [constant Gen4Pad.NO_TOUCH] while it is up.
	events.clear()
	clock = maxi(clock - 1, 0)
	_think(THINK_EVERY)
	for team: int in TEAMS:
		_command(team, pen if team == 0 else Gen4Pad.NO_TOUCH)
	_move()
	_put_pennants()


func _tell(what: Did, team: int, more: Variant = 0) -> void:
	events.append([what, team, runners[team].mon, more])


# --- What moves them -------------------------------------------------------------------------------------------------

func _is_free(racer: Racer) -> bool:
	var one: Runner = racer
	return not one.counting and one.still == 0 and one.down == 0


func _is_begun(pen: Vector2i) -> bool:
	return Vector2(SEEN_AT + Vector2i(0, runners[0].mons[runners[0].mon].middle)).distance_to(pen) < REACH


func _go_on(team: int) -> void:
	var one: Runner = runners[team]
	if one.swapping == 0:
		return
	one.counting = not _swap(one, AWAY[team], RETURNS)
	if one.swapping == 0 or one.swapping > AWAY[team]:
		one.way = Way.UP


func _run_on(team: int) -> void:
	var one: Runner = runners[team]
	var numbers: Array[int] = one.mons[one.mon].numbers
	one.pace = Gen4Fixed.limited(one.pace + Gen4Fixed.scaled(one.to - one.from, numbers[Number.SKILL] * numbers[Number.SPEED] * Gen4Fixed.ONE / 800), numbers[Number.MOST] * Gen4Fixed.ONE)
	one.way = _way_of(one.pace)
	_tell(Did.FLICKED, team, one.at / Gen4Fixed.ONE)


static func _way_of(pace: Vector2i) -> Way: ## `ov96_022079B8`
	var toward: Vector2i = Gen4Fixed.unit(pace)
	if toward == Vector2i.ZERO:
		return Way.UP
	if absi(toward.x) >= absi(toward.y):
		return Way.RIGHT if toward.x > 0 else Way.LEFT
	return Way.DOWN if toward.y > 0 else Way.UP


# --- How they move ---------------------------------------------------------------------------------------------------

func _move() -> void: ## `ov96_02205E30`
	var waits: Array = runners.map(func(one: Runner) -> bool: return one.still > 0)
	_bumps = 0
	for one: Runner in runners:
		one.still = maxi(one.still - 1, 0)
	for team: int in TEAMS:
		var one: Runner = runners[team]
		if waits[team]:
			continue
		if one.carried > 0 and one.down == 0 and one.at.y > HOME_FROM * Gen4Fixed.ONE and _is_over_home(one.at.x):
			_arrive(team)
		if one.counting:
			_count(team)
		else:
			_advance(one)
			_bump_all()
			_slow_down(one, DRAG)
			one.down = maxi(one.down - 1, 0)
			_pick_up(team)


static func _is_over_home(x: int) -> bool:
	return x >= HOME.position.x * Gen4Fixed.ONE and x <= HOME.end.x * Gen4Fixed.ONE


func _arrive(team: int) -> void:
	var one: Runner = runners[team]
	one.left = one.carried
	one.carried = 0
	one.counting = true
	one.pace = Vector2i.ZERO
	one.way = Way.DOWN
	one.rounds = ROUNDS
	_tell(Did.SCORED, team, one.left)


func _count(team: int) -> void:
	var one: Runner = runners[team]
	if one.rounds == 0:
		return
	if one.wait > 0:
		one.wait -= 1
		return
	if one.left > 0:
		one.left -= 1
		one.score = mini(one.score + 1, MOST_SCORE)
		_tell(Did.COUNTED, team)
	one.rounds -= 1
	if one.rounds > 0:
		one.wait = ROUND
	else:
		one.swapping = 1
		_tell(Did.SWITCHED, team)


func _advance(one: Runner) -> void:
	var before: Vector2i = one.at
	var end: int = HOME.end.y if _is_over_home(one.at.x + one.pace.x) else FIELD.end.y
	one.at += one.pace
	one.at.y = clampi(one.at.y, FIELD.position.y * Gen4Fixed.ONE, end * Gen4Fixed.ONE)
	var across: Rect2i = HOME if one.at.y > FIELD.end.y * Gen4Fixed.ONE else FIELD
	one.at.x = clampi(one.at.x, across.position.x * Gen4Fixed.ONE, across.end.x * Gen4Fixed.ONE)
	var by: int = Met.NOTHING
	for wall: Vector2i in walls:
		var ahead: Vector2i = wall - before / Gen4Fixed.ONE
		if by == Met.NOTHING and ahead == ahead.clamp(NEAR.position, NEAR.end):
			by = _stop_at(one, before, Rect2i(wall - Vector2i(SIDE, SIDE) / 2, Vector2i(SIDE, SIDE)))
	one.stopped_by = by
	if by < Met.INSIDE:
		var turned: Vector2i = one.pace * OUTWARD[by]
		one.pace = Vector2i(int(one.pace.x * BOUNCE) if turned.x < 0 else one.pace.x, int(one.pace.y * BOUNCE) if turned.y < 0 else one.pace.y)


func _bump_all() -> void: ## `ov96_02207418`: everybody against everybody, whoever has just moved.
	for team: int in TEAMS:
		for index: int in TEAMS:
			if index != team and not runners[team].counting and not runners[index].counting and _bump(team, index):
				break


func _bump(team: int, index: int) -> bool:
	var one: Runner = runners[team]
	var other: Runner = runners[index]
	var pair: int = mini(team, index) * TEAMS + maxi(team, index)
	var here: Vector2i = one.core() * Gen4Fixed.ONE
	var apart: Vector2i = other.core() * Gen4Fixed.ONE - here
	var girth: int = one.mons[one.mon].girth
	if Gen4Fixed.length(apart) >= (girth + other.mons[other.mon].girth) * Gen4Fixed.ONE:
		_touching.erase(pair)
		return false
	if _touching.has(pair):
		return false
	_touching[pair] = true
	if not _tackle(team, index):
		one.still = BUMPED_FOR
		other.still = BUMPED_FOR
	one.pace = Gen4Fixed.limited(one.pace, BUMP_MOST)
	other.pace = Gen4Fixed.limited(other.pace, BUMP_MOST)
	_tell(Did.BUMPED, team, [index, (here + Gen4Fixed.resized(apart, girth * Gen4Fixed.ONE)) / Gen4Fixed.ONE, _bumps == 0])
	_bumps += 1
	return true


func _tackle(team: int, index: int) -> bool: ## Whether the faster runs into the other's back. `ov96_02207A34`
	var by: int = Gen4Fixed.length(runners[team].pace) - Gen4Fixed.length(runners[index].pace)
	var fast: Runner = runners[team] if by > 0 else runners[index]
	var slow: Runner = runners[index] if by > 0 else runners[team]
	if by == 0 or fast.way != slow.way or fast.way != _way_of(fast.pace) or fast.down > 0:
		return false
	var taken: int = mini(slow.carried, TAKEN)
	slow.carried -= taken
	fast.carried = mini(fast.carried + taken, MOST_CARRIED)
	slow.down = slow.mons[slow.mon].numbers[Number.REST] + Gen4Fixed.length(fast.pace) / Gen4Fixed.ONE
	slow.pace = Gen4Fixed.scaled(fast.pace, fast.mons[fast.mon].numbers[Number.FORCE] * Gen4Fixed.ONE / 10)
	fast.pace = Vector2i.ZERO
	fast.still = BUMPS_FOR
	slow.still = BUMPED_FOR
	_tell(Did.FAILED, runners.find(slow))
	return true


# --- Pennants --------------------------------------------------------------------------------------------------------

func _put_pennants() -> void:
	for slot: int in SHOWN:
		if pennants[slot] < 0:
			pennants[slot] = _next
			_next = (_next + 1) % PLACES


func _pick_up(team: int) -> void: ## `ov96_022078B0`
	var one: Runner = runners[team]
	var reach: int = (one.mons[one.mon].girth + PENNANT) * Gen4Fixed.ONE
	for slot: int in SHOWN:
		if pennants[slot] < 0 or Gen4Fixed.length(one.at - places[pennants[slot]] * Gen4Fixed.ONE) >= reach:
			one.touched[slot] = false
			continue
		if one.carried < MOST_CARRIED:
			one.carried += 1
			pennants[slot] = -1
			_tell(Did.PICKED, team)
		elif not one.touched[slot]:
			_tell(Did.FULL, team)
		one.touched[slot] = true
		return


# --- The rivals ------------------------------------------------------------------------------------------------------

func _decide(team: int) -> void: ## `ov96_02208BB8`
	var one: Runner = runners[team]
	if not _is_free(one):
		return
	var here: Vector2i = one.core()
	var spots: Array[Vector2i] = []
	for cell: int in CELLS.x * CELLS.y:
		var across: int = _random.next() % CELL
		spots.append(here + LOOKS_FROM + Vector2i(cell % CELLS.x * CELL + across, cell / CELLS.x * CELL + _random.next() % CELL))
	var worth: Array[int] = []
	for cell: int in spots.size():
		worth.append(_weigh(spots[cell], team) + _lead(cell, one))
	one.from = (here + Vector2i(0, one.mons[one.mon].middle)) * Gen4Fixed.ONE
	one.to = spots[_best(worth)] * Gen4Fixed.ONE
	one.asked = true


func _weigh(spot: Vector2i, team: int) -> int: ## By what is there.
	var box := Rect2i(spot - Vector2i(CELL, CELL) / 2, Vector2i(CELL, CELL))
	var out: int = 0
	for place: int in pennants:
		out += Worth.PENNANT * int(place >= 0 and box.has_point(places[place]))
	for index: int in TEAMS:
		out += Worth.SOMEONE * int(index != team and box.has_point(runners[index].core()))
	for spot_taken: Vector2i in _avoided:
		out += Worth.PARASOL * int(box.has_point(spot_taken))
	var across: Rect2i = HOME if spot.y > FIELD.end.y else FIELD
	return out if spot.y >= FIELD.position.y and spot.x >= across.position.x and spot.x <= across.end.x else out + Worth.OUTSIDE


func _lead(cell: int, one: Runner) -> int: ## By where it is.
	var at: Vector2i = one.at / Gen4Fixed.ONE
	var row: int = cell / CELLS.x
	var is_left: bool = cell % CELLS.x < CELLS.x / 2
	var out: int = Worth.GOOD if cell >= GOOD[0] and cell <= GOOD[1] else 0
	if row == BEHIND and at.y > MIDDLE.y or row == AHEAD and at.y < MIDDLE.y:
		out += Worth.MIDDLE
	if row == BEHIND and one.carried > 0:
		out += one.carried + (Worth.HOME if at.x > MIDDLE.x and is_left or at.x < MIDDLE.x and not is_left else 0)
	return out
