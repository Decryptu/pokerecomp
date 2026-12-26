class_name Gen4CirclePush
extends RefCounted

## Circle Push (`ov96_021F1170` and what it calls): six times twelve Pokémon push each other over a stage, and whoever
## stands in a circle as the time is over has its points. Places are [Gen4Fixed] vectors.

const TEAM: int = 3
const TEAMS: int = 4
const ONE: int = Gen4Fixed.ONE
const PLACES: Array[Vector2i] = [Vector2i(40, 40), Vector2i(40, 72), Vector2i(88, 40), Vector2i(216, 40), Vector2i(168, 40), Vector2i(216, 72),
	Vector2i(40, 168), Vector2i(88, 168), Vector2i(40, 146), Vector2i(216, 168), Vector2i(216, 146), Vector2i(168, 168)] ## Of their feet.
const STAGE := Rect2i(16, 16, 224, 160) ## Whoever's feet leave it is out.
const REACH: int = 80 * ONE ## How far the pen can be from the one it takes.
const HASTE: int = 3 ## A step more than one that was just told to go pushes harder,
const HARDER: int = 2 * ONE ## by so much.
const TENTHS: int = 10
const DAZED_FOR: int = 60
const CRAWLS: int = ONE / 2
const RESTS: int = 2
const SLANTED: int = 2896 ## The cosine from which a push goes on as it is.

const ROUNDS: int = 6
const TICKS: Array[int] = [8, 6, 6, 4] ## Steps of each part of the time, by round,
const PARTS: int = 43 ## and how many there are.
const HOLDS: int = 20 ## Steps until the first points are told,
const APART: int = 6 ## and between those.
const PAUSE: int = 90
const ROLLED_AT: int = 60 ## Steps left of it when the next circles are chosen.
const LEVELS: Array[int] = [0, 1, 1, 2, 3] ## By round.
const GROUPS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 5), Vector2i(6, 4), Vector2i(10, 5)] ## The first arrangement of each level, and how many.
const CIRCLES: int = 4 ## Of an arrangement.
const ROW: int = 8 ## Bytes of one of them.
const ORDER: Array[int] = [11, 8, 7, 6, 5, 3, 4, 10, 12, 0, 1, 9, 13, 2, 14] ## Where the table has each arrangement (`ov96_0221DBC8`).
const RADII: Array[int] = [56, 32, 24, 16] ## By kind,
const POINTS: Array[int] = [1, 2, 3, 5] ## and what it gives.

const THINK_EVERY: int = 20 ## Steps.
const IDLES: int = 30 ## In a hundred.
const CELL: int = 32
const EDGE: int = 16
const CELLS := Vector2i(7, 5)
const AROUND: int = 5 ## Cells to a row of those a rival looks at.
const GOOD: int = 3 ## What is enough for a rival not to look further than the cells next to it.
const NOWHERE: int = -100

enum State { OUT, IN, RETURNS }


class Player:
	var state: State = State.IN
	var at: Vector2i ## The middle of its picture.
	var target: Vector2i
	var push := Vector2i.ZERO
	var pushes: bool = false
	var faces: Gen4Athlete.Way = Gen4Athlete.Way.DOWN
	var haste: int = 0
	var strength: int
	var most: int
	var dazed: int = 0
	var pace: int ## In tenths of a pixel,
	var force: int ## and what it pushes with.
	var strays: bool = false ## Its target is off the stage.
	var points: int = 0
	var home: Vector2i
	var feet: int ## How far these are below its middle,
	var lift: int ## and the middle of its circle.
	var girth: int
	var goes := Vector2i.ZERO ## What was left of its way before anyone was pushed.
	var met: Array[int] = []

	func stay() -> void:
		target = at

	func circle() -> Vector2i:
		return at + Vector2i(0, lift * ONE)

	func foot(of: Vector2i = at) -> Vector2i:
		return of / ONE + Vector2i(0, feet)

	func rest() -> void: ## `ov96_021F2AA4`
		if dazed > 0:
			dazed -= 1
			if dazed == 0:
				strength = most
			return
		strength = mini(strength + RESTS, most)


class Ring: ## One of the circles.
	var kind: int
	var at: Vector2i

	func holds(place: Vector2i) -> bool: ## Of [Gen4Fixed].
		return Gen4Fixed.length(place - at * ONE) < RADII[kind] * ONE


class Cell: ## A part of the stage as a rival judges it.
	var number: int = -1
	var spot: Vector2i
	var worth: int = NOWHERE


class Walk: ## How a push goes on from one to those it touches: whom it still has to reach.
	var to: Array[int] = []
	var ways: Array[Vector2i] = []
	var next: int = 0


var mons: Array[Player] = []
var scores: Array[int] = [0, 0, 0, 0]
var round: int = 0
var part: int = 0 ## Of the time.
var rings: Array[Ring] = []
var arrangement: int = 0
var next_arrangement: int = 0
var is_over: bool = false ## Nobody can be moved until the next round.
var ended: bool = false ## The time is over on this step.
var told := Vector2i(-1, 0) ## Whose points are told on this step, and the kind of the circle.
var events: Array[Vector2i] = [] ## Who did what of [enum Gen4AthleticsRun.Did] on this step.
var _random: Gen3Random
var _table: PackedByteArray
var _tick: int = 0
var _holds: int = 0
var _apart: int = 0
var _pause: int = 0
var _starts: bool = false
var _earned: Array[Vector2i] = [] ## Who stood in a circle, and in which kind.
var _taken: int = -1 ## By the pen,
var _held: bool = false ## which is on the screen,
var _just: bool = false ## since this step.
var _thinks: int = THINK_EVERY
var _turn: int = 0 ## Of the three rival teams,
var _which: int = TEAM - 1 ## and whose Pokémon it is.
var _awake: bool = false


func _init(random: Gen3Random, table: PackedByteArray) -> void: ## [param table] is `table/athletic_circles`.
	_random = random
	_table = table
	arrange(0)


func add(at: Vector2i, stars: Vector3i, numbers: PackedByteArray, feet: int, lift: int, girth: int) -> void: ## [param stars] for power, stamina and speed; [param at] is its middle.
	var one := Player.new()
	one.home = at * ONE
	one.at = one.home
	one.target = one.home
	one.force = numbers.decode_s32(stars.x * 4)
	one.most = numbers.decode_s32((Gen4AthleticsArena.STARS + stars.y) * 4)
	one.pace = numbers.decode_s32((Gen4AthleticsArena.STARS * 2 + stars.z) * 4)
	one.strength = one.most
	one.feet = feet
	one.lift = lift
	one.girth = girth
	mons.append(one)


func arrange(number: int) -> void:
	arrangement = number
	next_arrangement = number
	rings.clear()
	for place: int in CIRCLES:
		var from: int = (ORDER[number] * CIRCLES + place) * ROW
		if _table.decode_u32(from) > 0:
			var ring := Ring.new()
			ring.kind = _table.decode_u32(from) - 1
			ring.at = Vector2i(_table.decode_u16(from + 4), _table.decode_u16(from + 6))
			rings.append(ring)


func done() -> bool:
	return round >= ROUNDS


# --- A step --------------------------------------------------------------------------------------------------------------

func step(pen: Vector2i) -> void:
	events.clear()
	told.x = -1
	ended = false
	var rolls: bool = _pause == ROLLED_AT + 1
	_run_round()
	if not is_over:
		_steer(pen)
		_think()
	_move()
	_meet()
	if ended:
		_count()
	if rolls:
		next_arrangement = _roll(LEVELS[mini(round, LEVELS.size() - 1)])


func _run_round() -> void:
	if _starts:
		part = 0
		is_over = false
		_starts = false
	elif _pause > 0:
		_pause -= 1
		round += int(_pause == ROLLED_AT)
		_starts = _pause == 0
	elif is_over:
		part = PARTS + 1
		if _holds > 0:
			_holds -= 1
		elif _apart > 0:
			_apart -= 1
		elif _earned.is_empty():
			_bring_back()
			_pause = PAUSE
		else:
			_tell(_earned.pop_front())
	else:
		_tick += 1
		if _tick >= TICKS[mini(round, TICKS.size() - 1)]:
			_tick = 0
			part += 1
			if part >= PARTS:
				_end()


func _end() -> void:
	ended = true
	is_over = true
	_holds = HOLDS
	_taken = -1
	for one: Player in mons:
		one.stay()
		one.push = Vector2i.ZERO
		one.strength = one.most
		one.dazed = 0
		one.haste = 0


func _tell(row: Vector2i) -> void:
	told = row
	scores[row.x / TEAM] += POINTS[row.y]
	_apart = APART
	events.append(Vector2i(row.x, Gen4AthleticsRun.Did.SCORED))


func _bring_back() -> void: ## `ov96_021F2A00`
	for one: Player in mons:
		if one.state == State.OUT:
			one.state = State.RETURNS
			one.at = one.home
			one.stay()
			one.faces = Gen4Athlete.Way.DOWN


func _count() -> void: ## `ov96_021F2834`: told circle by circle.
	for ring: Ring in rings:
		for index: int in mons.size():
			var one: Player = mons[index]
			if one.state == State.IN and _ring_at(one.foot()) == ring:
				one.points += POINTS[ring.kind]
				_earned.append(Vector2i(index, ring.kind))
	_apart = 0


func stands_in_ring(one: Player) -> bool:
	return _ring_at(one.foot()) != null


func _ring_at(foot: Vector2i) -> Ring:
	for ring: Ring in rings:
		if ring.holds(foot * ONE):
			return ring
	return null


func _roll(level: int) -> int: ## `ov96_021F30F8`: never the same twice in a row.
	var group: Vector2i = GROUPS[level]
	if arrangement < group.x or arrangement >= group.x + group.y:
		return group.x + _random.next() % group.y
	return group.x + (arrangement - group.x + 1 + _random.next() % (group.y - 1)) % group.y


# --- Who goes where ------------------------------------------------------------------------------------------------------

func _steer(pen: Vector2i) -> void: ## The one nearest to where the pen comes down follows it.
	var on: bool = pen != Gen4Pad.NO_TOUCH
	_just = on and not _held
	_held = on
	if not on:
		_taken = -1
	elif _just:
		if mons.slice(0, TEAM).any(func(one: Player) -> bool: return one.state != State.OUT):
			var near: int = _nearest(pen * ONE)
			if near >= 0:
				_taken = near
				mons[near].haste = HASTE
	elif _taken >= 0:
		var one: Player = mons[_taken]
		one.target = pen * ONE
		one.strays = is_off(one, one.target)


func _nearest(pen: Vector2i) -> int: ## `ov96_021F20C4`
	var out: int = -1
	var least: int = REACH
	for index: int in TEAM:
		var far: int = Gen4Fixed.length(mons[index].at / ONE * ONE - pen)
		if far < least:
			least = far
			out = index
	return out


static func is_off(one: Player, at: Vector2i) -> bool: ## Whether its feet are off the stage there.
	return not STAGE.has_point(one.foot(at))


func _move() -> void: ## `ov96_021F1CC0`
	for index: int in mons.size():
		var one: Player = mons[index]
		one.haste = maxi(one.haste - 1, 0)
		if one.state != State.OUT and is_off(one, one.at):
			one.state = State.OUT
			one.dazed = 0
			for did: int in [Gen4AthleticsRun.Did.FELL, Gen4AthleticsRun.Did.FAILED] + ([Gen4AthleticsRun.Did.IMPEDED] if one.strays else []):
				events.append(Vector2i(index, did))
			one.strays = false
	for one: Player in mons:
		if one.state == State.RETURNS and not mons.any(func(other: Player) -> bool: return other != one and other.state != State.OUT and touch(one, other)):
			one.state = State.IN
	for one: Player in mons:
		if one.state != State.OUT:
			one.pushes = false
			one.push = Vector2i.ZERO
			_go(one)
	_push_on()


func _go(one: Player) -> void:
	var way: Vector2i = one.target - one.at
	var far: int = Gen4Fixed.length(way)
	if far == 0:
		one.rest()
		return
	var ahead: Vector2i = Gen4Fixed.unit(way)
	var pace: int = CRAWLS * TENTHS if one.dazed > 0 else one.pace * ONE ## In tenths.
	var to: Vector2i = one.target
	if far * TENTHS > pace:
		way = Gen4Fixed.scaled(ahead, pace / TENTHS)
		to = one.at + way
	one.faces = Gen4Athlete.facing(ahead)
	if one.state == State.RETURNS:
		one.strength = 0
	elif _is_blocked(one, way):
		if one.dazed == 0:
			one.pushes = true
			one.push = Gen4Fixed.scaled(ahead, one.force * ONE / TENTHS + HARDER * int(one.haste > 0))
			one.strength = maxi(one.strength - 1, 0)
		return
	else:
		one.rest()
	one.at = to


func _is_blocked(one: Player, way: Vector2i) -> bool: ## `ov96_021F22FC`
	return one.met.any(func(other: int) -> bool: return Gen4Fixed.dot(way, mons[other].at - one.at) > 0)


static func touch(one: Player, other: Player) -> bool: ## `ov96_021F218C`
	return Gen4Fixed.length(one.circle() - other.circle()) <= (one.girth + other.girth) * ONE


func _meet() -> void: ## `ov96_021F21EC`: whom each touches on the next step.
	for one: Player in mons:
		one.met.clear()
	for index: int in mons.size():
		for other: int in range(index + 1, mons.size()):
			if mons[index].state == State.IN and mons[other].state == State.IN and touch(mons[index], mons[other]):
				mons[index].met.append(other)
				mons[other].met.append(index)


# --- Pushing ---------------------------------------------------------------------------------------------------------------

func _push_on() -> void: ## `ov96_021F234C`
	var by: Array[Player] = mons.filter(func(one: Player) -> bool: return one.pushes and one.state == State.IN)
	if by.is_empty():
		return
	for one: Player in mons:
		one.goes = one.target - one.at
	var pushed: Array[Array] = []
	for one: Player in by:
		pushed.append(_spread(mons.find(one)))
	for row: int in by.size():
		for index: int in mons.size():
			mons[index].at += pushed[row][index]
			if pushed[row][index] != Vector2i.ZERO and Gen4Fixed.length(pushed[row][index]) > 0 and not mons[index].pushes:
				mons[index].stay()
		if by[row].strength == 0:
			_daze(by[row])
	for one: Player in mons: ## Nobody goes back to where it was pushed past.
		if Gen4Fixed.dot(one.goes, one.target - one.at) < 0:
			one.stay()


func _daze(one: Player) -> void:
	if _taken >= 0 and mons[_taken] == one:
		_taken = -1
	one.dazed = DAZED_FOR
	one.stay()
	one.push = Vector2i.ZERO
	one.pushes = false


func _spread(from: int) -> Array[Vector2i]: ## By how much one's push moves each: it goes on to all that those it reaches touch.
	var out: Array[Vector2i] = []
	out.resize(mons.size())
	var walks: Dictionary[int, Walk] = {} ## Of those on the way from [param from].
	var path: Array[int] = [from]
	var push: Vector2i = mons[from].push
	while not path.is_empty():
		var index: int = path.back()
		if not walks.has(index):
			walks[index] = _walk(index, push)
			out[index] += push
		var walk: Walk = walks[index]
		if walk.next == walk.to.size():
			walks.erase(index)
			path.pop_back()
			continue
		var to: int = walk.to[walk.next]
		if not walks.has(to):
			push = _passed_on(out[index], walk.ways[walk.next])
			path.append(to)
		walk.next += 1
	return out


func _walk(index: int, push: Vector2i) -> Walk:
	var out := Walk.new()
	for other: int in mons[index].met:
		var way: Vector2i = mons[other].at - mons[index].at
		if Gen4Fixed.dot(push, way) > 0:
			out.to.append(other)
			out.ways.append(way)
	return out


static func _passed_on(push: Vector2i, way: Vector2i) -> Vector2i: ## `ov96_021F27B8`
	var part_of: int = Gen4Fixed.dot(Gen4Fixed.unit(push), Gen4Fixed.unit(way))
	return push if part_of >= SLANTED else Gen4Fixed.scaled(Gen4Fixed.unit(way), Gen4Fixed.times(part_of, Gen4Fixed.length(push)))


# --- The rivals --------------------------------------------------------------------------------------------------------------

func _think() -> void: ## `ov96_021F342C`: one of each team, a step after the other.
	_thinks += 1
	if _thinks >= THINK_EVERY:
		_awake = true
		_thinks = 0
	if not _awake:
		return
	var index: int = (_turn + 1) * TEAM + _which
	_decide(index)
	mons[index].haste = HASTE
	_turn += 1
	if _turn == TEAMS - 1:
		_turn = 0
		_which = posmod(_which - 1, TEAM)
		_awake = false


func _decide(index: int) -> void: ## `ov96_021F350C`
	var one: Player = mons[index]
	if one.state == State.OUT or _random.next() % 100 < IDLES:
		return
	var foot: Vector2i = one.foot()
	var middle: Vector2i = (foot - Vector2i(EDGE, EDGE)) / CELL
	var around: Array[Cell] = []
	var next_to: Array[Cell] = []
	var others: Array[Cell] = []
	for place: int in AROUND * AROUND:
		var cell := Cell.new()
		var off := Vector2i(place % AROUND, place / AROUND) - Vector2i(AROUND, AROUND) / 2
		if Rect2i(Vector2i.ZERO, CELLS).has_point(middle + off):
			cell.number = (middle + off).x + (middle + off).y * CELLS.x
		around.append(cell)
		(next_to if maxi(absi(off.x), absi(off.y)) <= 1 else others).append(cell)
	_choose_spots(next_to)
	next_to[next_to.size() / 2].spot = foot
	var best: Array[Cell] = _best(index, next_to)
	if best[0].worth < GOOD:
		_choose_spots(others)
		best = _best(index, around)
	one.target = (best[_random.next() % best.size()].spot - Vector2i(0, one.feet)) * ONE


func _choose_spots(cells: Array[Cell]) -> void: ## `ov96_021F380C`
	for cell: Cell in cells:
		if cell.number >= 0:
			var x: int = _random.next() % CELL
			cell.spot = Vector2i(cell.number % CELLS.x, cell.number / CELLS.x) * CELL + Vector2i(x, _random.next() % CELL) + Vector2i(EDGE, EDGE)


func _best(index: int, cells: Array[Cell]) -> Array[Cell]: ## All that are worth most, in their order: `ov96_021F3888`, `ov96_021F3B38`
	var most: int = NOWHERE
	for cell: Cell in cells:
		if cell.number >= 0:
			_judge(index, cell)
		most = maxi(most, cell.worth)
	return cells.filter(func(cell: Cell) -> bool: return cell.worth == most)


func _judge(index: int, cell: Cell) -> void: ## `ov96_021F3930`
	var one: Player = mons[index]
	var middles: Array[Ring] = rings.filter(func(ring: Ring) -> bool: return cell_at(ring.at) == cell.number)
	var crowd: int = _crowd(index, cell.number)
	cell.worth = 5 * int(_ring_at(cell.spot) != null) + 4 * int(not middles.is_empty())
	if one.strength > 0 and one.state == State.IN:
		cell.worth += crowd
	else:
		cell.worth = 0 if crowd != 0 else cell.worth + 2 + 2 * int(cell_at(one.foot()) == cell.number)
		cell.worth += 4 * int(rings.any(func(ring: Ring) -> bool: return ring.holds(one.at)))
	if not middles.is_empty():
		cell.spot = middles[0].at


func _crowd(index: int, number: int) -> int: ## `ov96_021F39F0`: it keeps away from the strong ones of other teams.
	var out: int = 0
	if cell_at(mons[index].foot()) < 0:
		return out
	for other: int in mons.size():
		var one: Player = mons[other]
		if other != index and one.state != State.OUT and cell_at(one.circle() / ONE) == number:
			out -= 2 if mons[index].force < one.force and index / TEAM != other / TEAM else 1
	return out


static func cell_at(place: Vector2i) -> int: ## `ov96_021F38FC`
	var cell: Vector2i = (place - Vector2i(EDGE, EDGE)) / CELL
	var number: int = cell.x + cell.y * CELLS.x
	return number if cell.x >= 0 and cell.y >= 0 and number < CELLS.x * CELLS.y else -1
