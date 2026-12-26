class_name Gen4RelayRun
extends Gen4AthleticsArena

## Relay Run (`ov96_021FD4D0` and what it calls): four teams of three run laps for a minute and a half, one of each
## at a time. A flick makes one faster, which tires; who is spent stands still.

const TIME: int = 2700
const LAP: int = 1024 * Gen4Fixed.ONE
const MOST_LAPS: int = 60
const TOP: int = 32 * Gen4Fixed.ONE
const BOTTOM: int = 168 * Gen4Fixed.ONE
const FIRST_LANE: int = 67
const LANE: int = 27
enum Number { FORCE, STAMINA, SKILL, SPEED, REST, MOST, MOST_TIRED, MOST_ROUGH } ## Rows by stars of `a/1/7/0`'s third member.
enum State { FRESH, TIRED, SPENT }
enum Gait { STANDS, RUNS, FAST, FASTEST }
enum Did { DASHED, SPENT, SWITCHED, ARRIVED, BUMPED } ## What happened to a team, or where two bumped.

const SWITCH := Rect2i(0, 0, 64, 32)
const RUNS_AT: int = 80 ## The column of the touch screen where the player's is seen.
const BACKWARD: int = -16 * Gen4Fixed.ONE ## A flick farther back switches.
const AWAY: Array[int] = [32, 31, 31, 31] ## Steps until the next has been called,
const RETURNS: int = 23 ## and until it runs.

const REST_LEVEL: float = 40.0 ## Of stamina: at most this much makes one tired.
const TIRES: float = 0.5
const DRAG: int = 1638
const SEAM: int = 256 * Gen4Fixed.ONE

const NEAR_BEHIND: int = 112 ## Obstacles so close are looked at.
const NEAR_AHEAD: int = 208
const ROUGH: int = 3 ## An obstacle's kind: this one is run through, slowly;
const LARGE: int = 1 ## the others are walls, of two sizes.
const SIDES: Array[int] = [32, 48, 32, 64] ## By kind.
const DOWN: int = 32 ## Rows over the track.
const THINK_EVERY: int = 10
const CELL: int = 40 ## The rivals look at four by four squares before them.
const CELLS: int = 4
const SIGHT: int = CELLS * CELL
const COLUMNS: Array[int] = [2, 4, 9, 9] ## What each column is worth.
const LATE: int = 864 ## From here on they look at everything shifted, the obstacles the other way.
const WEAK: float = 20.0


class Mon extends Member:
	var stamina: float
	var state: State = State.FRESH
	var run: int = 0 ## How far, for its team.

	func _init(of: Array[int], rows: Vector2i, radius: int) -> void:
		super(of, rows, radius)
		stamina = numbers[Number.STAMINA]


class Runner extends Racer:
	var laps: int = 0
	var behind: bool = false ## Behind the line it began at.
	var gait: Gait = Gait.STANDS
	var breathless: bool = false ## Since its last was spent: stamina rises to [constant REST_LEVEL] only.
	var rest: int = 0
	var rough: bool = false

	func one() -> Mon:
		return mons[mon]

	func far() -> int: ## Pixels run in all.
		return laps * (LAP / Gen4Fixed.ONE) + at.x / Gen4Fixed.ONE

	func spend(number: int, rests: int) -> void:
		mons[number].stamina = 0.0
		mons[number].state = State.SPENT
		rest = rests


var runners: Array[Runner] = []
var obstacles: Array[Vector3i] = [] ## Column, row and kind.
var pressed: int = 0 ## How the switch looks: usable, for a tired one, pressed, and the same when it does nothing.
var _numbers: PackedByteArray


func _init(random: Gen3Random, course: PackedByteArray, numbers: PackedByteArray) -> void: ## Words of [param course]: kind, row, column.
	_random = random
	_numbers = numbers
	clock = TIME
	for index: int in course.size() / 4:
		if course[index * 4] == 0:
			break
		obstacles.append(Vector3i(course.decode_u16(index * 4 + 2), course[index * 4 + 1] + DOWN, course[index * 4]))
	for team: int in TEAMS:
		runners.append(Runner.new())
		runners[team].at = Vector2i(0, FIRST_LANE + LANE * team) * Gen4Fixed.ONE
	_racers.assign(runners)


func add(team: int, stars: Array[int], rows: Vector2i, girth: int) -> void: ## Stars for power, stamina, skill and speed.
	runners[team].mons.append(Mon.new(_by_stars(_numbers, [stars[0], stars[1], stars[2], stars[3], stars[1], stars[3], stars[3], stars[3]]), rows, girth))


func step(pen: Vector2i) -> void: ## [constant Gen4Pad.NO_TOUCH] while it is up.
	events.clear()
	clock -= 1
	for team: int in TEAMS:
		_command(team, pen if team == 0 else Gen4Pad.NO_TOUCH)
	_think(THINK_EVERY)
	_move()


func _tell(what: Did, team: int) -> void:
	events.append([what, team, runners[team].mon])


# --- What moves them -------------------------------------------------------------------------------------------------

func _command(team: int, pen: Vector2i) -> void:
	if team == 0:
		_press(pen != Gen4Pad.NO_TOUCH, SWITCH.has_point(pen))
	super(team, pen)


func _is_free(one: Racer) -> bool:
	return one.swapping == 0 and one.still == 0 and (one as Runner).one().state != State.SPENT


func _is_begun(pen: Vector2i) -> bool:
	if SWITCH.has_point(pen):
		_call_next(0)
		return false
	return Vector2(RUNS_AT, runners[0].at.y / Gen4Fixed.ONE + runners[0].one().middle).distance_to(pen) < REACH


func _press(down: bool, on: bool) -> void: ## `ov96_021FFE5C`
	var one: Runner = runners[0]
	var looks: int = int(one.one().state == State.TIRED)
	if not _is_free(one):
		looks = 3
	if on and down and not _down:
		pressed = 4 if looks == 3 else 2
	elif not on or not down:
		pressed = looks


func _call_next(team: int) -> void:
	runners[team].swapping = 1
	_tell(Did.SWITCHED, team)


func _go_on(team: int) -> void:
	if _swap(runners[team], AWAY[team], RETURNS):
		runners[team].breathless = false


func _run_on(team: int) -> void:
	var one: Runner = runners[team]
	var numbers: Array[int] = one.one().numbers
	var most: int = numbers[Number.MOST_ROUGH if one.rough else Number.MOST_TIRED if one.one().stamina <= REST_LEVEL else Number.MOST] * Gen4Fixed.ONE
	var by: Vector2i = one.to - one.from
	if by.x < 0:
		if by.x < BACKWARD:
			_call_next(team)
		by = Vector2i.ZERO
	by = Gen4Fixed.scaled(by, numbers[Number.SKILL] * numbers[Number.SPEED] * Gen4Fixed.ONE / 800)
	one.pace = Vector2i(one.pace.x + by.x, one.pace.y + by.y if Gen4Fixed.times(one.pace.y, by.y) >= 0 else by.y)
	one.pace = Gen4Fixed.limited(one.pace, most)
	if Gen4Fixed.length(one.pace) >= (numbers[Number.MOST] - 3) * Gen4Fixed.ONE:
		_tell(Did.DASHED, team)


# --- How they move ---------------------------------------------------------------------------------------------------

func _move() -> void: ## `ov96_021FDE7C`
	var waits: Array = runners.map(func(one: Runner) -> bool: return one.still > 0)
	for team: int in TEAMS:
		runners[team].still = maxi(runners[team].still - 1, 0)
	for team: int in TEAMS:
		if waits[team]:
			continue
		var one: Runner = runners[team]
		var before: Vector2i = one.at
		one.at += one.pace
		one.one().run += one.pace.x
		one.at.y = clampi(one.at.y, TOP, BOTTOM)
		_stop_at_walls(one, before)
		for index: int in TEAMS:
			_bump(index)
		_count_laps(one, team)
		_slow_down(one, DRAG)
		if one.swapping == 0:
			_tire(one, team)


func _count_laps(one: Runner, team: int) -> void:
	if one.at.x >= LAP:
		one.at.x -= LAP
		if not one.behind and one.laps < MOST_LAPS:
			one.laps += 1
			_tell(Did.ARRIVED, team)
		one.behind = false
	elif one.at.x < 0:
		one.at.x += LAP
		one.behind = one.laps == 0
		one.laps = maxi(one.laps - 1, 0)


func _slow_down(one: Racer, by: int) -> void:
	if one.swapping == 0 and one.rough:
		one.pace = Gen4Fixed.limited(one.pace, one.one().numbers[Number.MOST_ROUGH] * Gen4Fixed.ONE)
	super(one, by)
	var pace: int = Gen4Fixed.length(one.pace)
	var fastest: int = one.one().numbers[Number.MOST]
	one.gait = Gait.RUNS
	if pace >= (fastest - 1) * Gen4Fixed.ONE:
		one.gait = Gait.FASTEST
	elif pace >= (fastest - 3) * Gen4Fixed.ONE:
		one.gait = Gait.FAST
	elif pace == 0:
		one.gait = Gait.STANDS


func _tire(one: Runner, team: int) -> void:
	for number: int in TEAM:
		var mon: Mon = one.mons[number]
		var most: float = mon.numbers[Number.STAMINA]
		if number == one.mon:
			if mon.state == State.SPENT:
				one.rest -= 1
				if one.rest != 0:
					continue
				mon.stamina = REST_LEVEL
			else:
				mon.stamina = minf(mon.stamina + (TIRES if one.gait == Gait.STANDS else -TIRES), REST_LEVEL if one.breathless else most)
		else:
			mon.stamina = minf(mon.stamina + TIRES, most)
		if mon.stamina > 0.0:
			mon.state = State.TIRED if mon.stamina <= REST_LEVEL else State.FRESH
		else:
			one.spend(number, mon.numbers[Number.REST])
			one.breathless = true
			_tell(Did.SPENT, team)


func _bump(team: int) -> void: ## Whether it runs into another, `ov96_021FF764`.
	var one: Runner = runners[team]
	if one.swapping > 0 or one.still > 0:
		return
	for index: int in TEAMS:
		var other: Runner = runners[index]
		if index == team or other.swapping > 0:
			continue
		var here: Vector2i = one.core() * Gen4Fixed.ONE
		var there: Vector2i = other.core() * Gen4Fixed.ONE
		if one.at.x > LAP - SEAM and other.at.x < SEAM:
			there.x += LAP
		elif other.at.x > LAP - SEAM and one.at.x < SEAM:
			here.x += LAP
		var apart: Vector2i = there - here
		if Gen4Fixed.length(apart) < (one.one().girth + other.one().girth) * Gen4Fixed.ONE and Gen4Fixed.dot(apart, one.pace) > 0:
			_push(team, index, here, apart)
			return


func _push(team: int, index: int, here: Vector2i, apart: Vector2i) -> void:
	var one: Runner = runners[team]
	var other: Runner = runners[index]
	other.pace = Gen4Fixed.scaled(one.pace, one.one().numbers[Number.FORCE] * Gen4Fixed.ONE / 10)
	other.pace = Gen4Fixed.limited(other.pace, BUMP_MOST)
	one.pace = Vector2i.ZERO
	for each: Runner in [other, one] as Array[Runner]: # The other's that has the same number is spent, whoever of them runs.
		if each.mons[one.mon].state == State.TIRED:
			each.spend(one.mon, each.mons[one.mon].numbers[Number.REST])
			_tell(Did.SPENT, runners.find(each))
	other.still = BUMPED_FOR
	one.still = BUMPS_FOR
	var spot: Vector2i = here + Gen4Fixed.resized(apart, one.one().girth * Gen4Fixed.ONE)
	events.append([Did.BUMPED, team, index, Vector2i(spot.x % LAP, spot.y) / Gen4Fixed.ONE])


# --- Walls -----------------------------------------------------------------------------------------------------------

func _stop_at_walls(one: Runner, before: Vector2i) -> void: ## `ov96_021FF5A8`
	var column: int = before.x / Gen4Fixed.ONE
	var by: int = 0
	one.rough = false
	for wall: Vector3i in obstacles:
		var ahead: int = posmod(wall.x - column + 256, 1024) - 256
		if ahead < -NEAR_BEHIND or ahead > NEAR_AHEAD:
			continue
		var box := Rect2i(wall.x - SIDES[wall.z] / 2, wall.y - SIDES[wall.z] / 2, SIDES[wall.z], SIDES[wall.z])
		if wall.z == ROUGH:
			var inside: Vector2i = before - box.position * Gen4Fixed.ONE
			one.rough = one.rough or mini(inside.x, inside.y) > 0 and maxi(inside.x, inside.y) < SIDES[ROUGH] * Gen4Fixed.ONE
		elif by == 0:
			by = _stop_at(one, before, box)
	one.stopped_by = by
	if by < Met.INSIDE:
		var out: Vector2i = OUTWARD[by]
		one.pace = Vector2i(absi(one.pace.x) * out.x if out.x != 0 else one.pace.x, absi(one.pace.y) * out.y if out.y != 0 else one.pace.y)


# --- The rivals ------------------------------------------------------------------------------------------------------

func _decide(team: int) -> void: ## `ov96_02200F84`
	var one: Runner = runners[team]
	if not _is_free(one):
		return
	var places: Array[Vector2i] = []
	for each: Runner in runners:
		places.append(each.core())
	var shift: int = 0
	if places[team].x >= LATE:
		shift = SIGHT / 2
		for index: int in TEAMS:
			places[index].x = posmod(places[index].x - SIGHT, LAP / Gen4Fixed.ONE)
	var targets: Array[Vector2i] = []
	for cell: int in CELLS * CELLS:
		var across: int = _random.next() % CELL
		targets.append(Vector2i(places[team].x + cell % CELLS * CELL + across, DOWN + cell / CELLS * CELL + _random.next() % CELL))
	var worth: Array[int] = _weigh(team, places, shift)
	var least: int = 0
	if one.one().stamina <= WEAK:
		least = 8
		for cell: int in worth.size():
			worth[cell] -= 2 * int(cell % CELLS >= 2)
	if one.mons[(one.mon + 1) % TEAM].state == State.TIRED:
		least -= 5
	var picked: int = _best(worth)
	if worth[picked] < least:
		_call_next(team)
		return
	one.from = (places[team] + Vector2i(0, one.one().middle)) * Gen4Fixed.ONE
	one.to = targets[picked] * Gen4Fixed.ONE
	one.asked = true


func _weigh(team: int, places: Array[Vector2i], shift: int) -> Array[int]: ## Each square, by who and what is there.
	var out: Array[int] = []
	var rows: Array[int] = [0, 0, 0, 0]
	var own_row: int = (places[team].y - DOWN) / CELL
	for cell: int in CELLS * CELLS:
		out.append(COLUMNS[cell % CELLS])
	for row: int in CELLS:
		for index: int in TEAMS:
			var ahead: int = places[index].x - places[team].x
			var there: bool = (places[index].y - DOWN) / CELL == row
			if index == team or ahead > SIGHT or ahead < -SIGHT / 2:
				continue
			if ahead < 0 or ahead == SIGHT:
				rows[row] += 2 * int(there and row == own_row)
				continue
			if there:
				rows[row] -= 4 if row == own_row else 2
			out[row * CELLS + ahead / CELL] -= 3
		for index: int in obstacles.size(): # An obstacle spoils the row that has its own number in the list, wherever it is; the seventh ends up in the first team's place.
			var worse: int = _in_the_way(obstacles[index], row, places[team].x, shift)
			if index < CELLS:
				rows[index] -= worse
			elif index == TEAMS + 2:
				places[0].x -= worse
	for cell: int in out.size():
		out[cell] += rows[cell / CELLS]
	return out


func _in_the_way(wall: Vector3i, row: int, column: int, shift: int) -> int:
	var half: int = SIDES[wall.z] / 2
	var ahead: int = posmod(wall.x - half + shift, LAP / Gen4Fixed.ONE) - column if shift > 0 else wall.x - half - column
	var above: int = wall.y - half - DOWN - row * CELL
	if ahead <= 0 or ahead > SIGHT or above <= -SIDES[wall.z] or above >= CELL:
		return 0
	return 1 if wall.z == ROUGH else 6
