class_name Gen4GoalRoll
extends RefCounted

## Goal Roll (`ov96_02211B94` and what it calls): for a minute and a half four teams push balls into each other's
## goals, one in each corner of the field, whose number is that of its team. Places are [Gen4Fixed] vectors.

const TIME: int = 2700
const TEAMS: int = 4
const TEAM: int = 3
const ONE: int = Gen4Fixed.ONE
const SECOND_BALL: int = 900 ## Steps left when it comes.
const PLACES: Array[Vector2i] = [Vector2i(88, 80), Vector2i(48, 80), Vector2i(72, 56), Vector2i(168, 80), Vector2i(208, 80), Vector2i(184, 56),
	Vector2i(88, 128), Vector2i(48, 128), Vector2i(72, 152), Vector2i(168, 128), Vector2i(208, 128), Vector2i(184, 152)]
const MIDDLE := Vector2i(128, 104) ## Of the field,
const BALLS_AT := Vector2i(80, 88) ## where the first of fifteen places for balls is,
const BALLS_APART := Vector2i(24, 16)
const BALLS_ACROSS: int = 5
const BALL_PLACES: int = 15
const RADII: Array[int] = [0, 8, 12] ## By [enum Kind].
const BALL: int = 8 ## The radius that counts at walls and between two balls.
const NOBODY: int = TEAMS * TEAM
const EDGES := Rect2i(0, 16, 255, 167) ## The walls,
const POST: int = 8 ## what they are nearer at the sides, and the radius of a goal's posts.
const CORNERS: Array[Rect2i] = [Rect2i(-32, 112, 128, -128), Rect2i(160, -16, 128, 128), Rect2i(96, 224, -128, -128), Rect2i(288, 96, -128, 128)] ## Lines in the goals' mouths, from a place and how far,
const INWARD: Array[Vector2i] = [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)] ## and where the field is.
const GOALS: Array[Rect2i] = [Rect2i(64, 16, -64, 64), Rect2i(256, 80, -64, -64), Rect2i(0, 128, 64, 64), Rect2i(192, 192, 64, -64)] ## Lines a ball has to pass.
const POSTS: Array[Vector2i] = [Vector2i(64, 24), Vector2i(192, 24), Vector2i(64, 184), Vector2i(192, 184), Vector2i(8, 80), Vector2i(248, 80), Vector2i(8, 128), Vector2i(248, 128)]
const HALVES := Vector2i(128, 112) ## Whose goal a ball is near,
const QUARTERS := Vector2i(128, 96) ## and who is where, as the rivals see it.

const ROLLS: int = 30 ## Steps of a ball that was touched, and the length of a row of its speeds.
const HARD: Array[int] = [7, 7, 6, 5, 4] ## How fast one still hurts, by the stars for power of who kicked it.
const TIRED: int = 30 ## Strength left when one can only drag itself along,
const DRAGS: int = 2 * ONE ## and its speed.
const RESTS: int = 10
const DOWN: int = 90
const KICKED := Vector2i(3, 0) ## Steps one is pushed back, and those until it can move again.
const HURT := Vector2i(7, 30)
const SCORED_FOR: int = 10
const RETURNS_FOR: int = 8
const GOLDEN: Array[Vector2i] = [Vector2i(1200, 0), Vector2i(600, 5), Vector2i(300, 10), Vector2i(0, 25)] ## Per cent for a golden ball, by the steps left,
const HUNDRED: int = 100 ## and one more for each that was not.
const MOST: int = 99
const QUICK: int = 8 ## Steps of the pen for a dash.
const LONGEST: int = 20

const SPOTS: Array[Vector2i] = [Vector2i(208, 64), Vector2i(184, 48), Vector2i(224, 88), Vector2i(48, 144), Vector2i(72, 160), Vector2i(32, 120), Vector2i(208, 144), Vector2i(184, 160), Vector2i(224, 120)] ## Three of each rival team before its goal.
const OUTSIDE := Vector2i(2048, 2056) ## Read from behind [constant SPOTS] for a fourth team.
const NEAR: int = 8
const FRESH: int = 50 ## Strength of the one in front of the goal that lets another leave it.
const CLEARS_BY_DASH: int = 80 ## Per cent.
const WAIT: int = 6 ## Turns until one thinks again,
const SHORT_WAIT: int = 3
const LONG_WAIT: int = 10

enum Kind { NONE, PLAIN, GOLDEN }
enum Ball { ROLLS, IN_GOAL, HARD, RETURNS }
enum State { STANDS, DASHES, DOWN, TIRED }
enum Push { NONE, KICKED, HURT = 3 }
enum Number { STRENGTH = 10, WALK = 15, DASH = 20, POWER = 25 } ## Where the rows by stars of `a/1/7/0`'s ninth member begin.
enum Sees { NOTHING, TOUCHED, ELSEWHERE, HERE, READY } ## How a ball is to one that wants to push it,
enum Duty { NONE, WAITS, CLEARS } ## and to one before its goal.


class Roll:
	var kind: Kind = Kind.NONE
	var state: Ball = Ball.ROLLS
	var at := MIDDLE * ONE
	var pace := Vector2i.ZERO
	var way := Vector2i.ZERO
	var speed: int = 0
	var row: int = -1 ## Of the speeds, five for a dash's and five for a walk's: -1 once it stands.
	var rolled: int = 0
	var lasts: int = 0
	var by: int = NOBODY
	var power: int = 0
	var hard: int = 0 ## The stars for power of who kicked it.
	var waits: int = 0
	var place: int = 7
	var bounced: bool = false
	var touching: Array[bool] = []

	func _init() -> void:
		touching.resize(NOBODY)

	func rolls() -> bool:
		return kind != Kind.NONE and state in [Ball.ROLLS, Ball.HARD]


class Player:
	var at: Vector2i
	var target: Vector2i
	var way := Vector2i.ZERO ## Where it moves on this step.
	var faces: Gen4Athlete.Way = Gen4Athlete.Way.DOWN
	var state: State = State.STANDS
	var push: Push = Push.NONE
	var pushed := Vector2i.ZERO
	var pushes: int = 0
	var stays: int = 0
	var down: int = 0
	var rested: int = 0
	var strength: int
	var fresh: int
	var walk: int
	var dash: int
	var power: int
	var skill: int ## Stars.
	var force: int
	var lift: int ## The middle of its circle over that of its picture, which is its place,
	var girth: int ## and its radius.
	var points: int = 0


var clock: int = TIME
var balls: Array[Roll] = [Roll.new(), Roll.new()]
var mons: Array[Player] = []
var scores: Array[int] = [0, 0, 0, 0]
var events: Array[Vector2i] = [] ## Who did what of [enum Gen4AthleticsRun.Did] on this step.
var _random: Gen3Random
var _speeds: PackedByteArray
var _roles: Array[Array] = [] ## Of each team: who stays before the goal, who goes for the balls, and the third.
var _waits: Dictionary = {}
var _turn := Vector2i(1, 0) ## The rival team that thinks, and which of its three.
var _luck: int = 0
var _held: int = -1
var _down: bool = false
var _for: int = 0
var _met := Vector2i.ZERO


func _init(random: Gen3Random, speeds: PackedByteArray) -> void:
	_random = random
	_speeds = speeds
	balls[0].kind = Kind.PLAIN


func add(at: Vector2i, stars: Vector4i, numbers: PackedByteArray, lift: int, girth: int) -> void: ## The twelve in turn, their stars for power, speed, stamina and skill.
	var one := Player.new()
	one.at = at * ONE
	one.target = one.at
	one.force = stars.x
	one.skill = stars.w
	one.fresh = numbers.decode_s32((Number.STRENGTH + stars.z) * 4)
	one.strength = one.fresh
	one.walk = numbers.decode_s32((Number.WALK + stars.y) * 4) * ONE / 10
	one.dash = numbers.decode_s32((Number.DASH + stars.y) * 4) * ONE / 10
	one.power = numbers.decode_s32((Number.POWER + stars.x) * 4)
	one.lift = lift
	one.girth = girth
	mons.append(one)
	if mons.size() % TEAM == 0:
		_roles.append(_shared_out(mons.size() - TEAM))


func _shared_out(first: int) -> Array[int]: ## `ov96_02214ABC`: the strongest stays.
	var stays: int = 0
	for index: int in range(1, TEAM):
		if mons[first + index - 1].skill + mons[first + index - 1].fresh < mons[first + index].skill + mons[first + index].fresh:
			stays = index
	var others: Array = range(TEAM).filter(func(index: int) -> bool: return index != stays)
	if mons[first + others[0]].skill + mons[first + others[0]].force < mons[first + others[1]].skill + mons[first + others[1]].force:
		others.reverse()
	return [first + stays, first + others[0], first + others[1]]


func step(pen: Vector2i) -> void: ## [constant Gen4Pad.NO_TOUCH] while it is up.
	events.clear()
	clock = maxi(clock - 1, 0)
	_command(pen)
	_think()
	var before: Array = mons.map(func(one: Player) -> Vector2i: return one.at)
	for one: Player in mons:
		_move(one)
	for index: int in mons.size():
		_keep_in(mons[index], before[index])
	_bring_second()
	for ball: Roll in balls:
		_roll(ball)
	_collide()
	for ball: Roll in balls:
		if ball.rolls():
			_be_pushed(ball)
			_meet_posts(ball)
	for ball: Roll in balls:
		if ball.rolls():
			_score(ball)
	for one: Player in mons:
		if one.state != State.DOWN and one.strength < TIRED:
			one.state = State.TIRED
		elif one.state == State.TIRED:
			one.state = State.STANDS


static func whole(at: Vector2i) -> Vector2i:
	return at / ONE


# --- The player ------------------------------------------------------------------------------------------------------

func _command(pen: Vector2i) -> void:
	var down: bool = pen != Gen4Pad.NO_TOUCH
	if down and not _down:
		var index: int = _reached(pen)
		if index >= 0 and mons[index].state not in [State.DASHES, State.DOWN] and mons[index].push == Push.NONE:
			_held = index
			_for = 0
	elif down and _held >= 0:
		_for = mini(_for + 1, LONGEST)
		mons[_held].target = pen * ONE
	elif _held >= 0:
		_let_go(_held)
		_held = -1
	_down = down


func _reached(pen: Vector2i) -> int:
	var least: int = Gen4Athlete.REACH * ONE
	var out: int = -1
	for index: int in TEAM:
		var far: int = Gen4Fixed.length((whole(mons[index].at) - pen) * ONE)
		if far < least:
			least = far
			out = index
	return out


func _let_go(index: int) -> void:
	var one: Player = mons[index]
	if one.state in [State.DOWN, State.TIRED]:
		return
	if _for > QUICK:
		one.state = State.STANDS
	elif one.target != one.at:
		one.state = State.DASHES
		events.append(Vector2i(index, Gen4AthleticsRun.Did.DASHED))


# --- The Pokémon ------------------------------------------------------------------------------------------------------

func _move(one: Player) -> void: ## `ov96_022124F8`
	one.way = Vector2i.ZERO
	if one.push != Push.NONE:
		_be_moved(one)
	if one.state == State.DOWN or one.down > 0:
		one.down -= 1
		if one.down == 0:
			one.state = State.STANDS
			one.strength = one.fresh
	elif one.push == Push.NONE:
		_walk(one)


static func _be_moved(one: Player) -> void:
	if one.push == Push.HURT:
		one.stays = maxi(one.stays - 1, 0)
	if one.pushes == 0 and one.stays == 0:
		one.push = Push.NONE
		return
	one.at += Gen4Fixed.scaled(one.pushed, one.pushes * ONE)
	one.target = one.at
	one.pushes = maxi(one.pushes - 1, 0)
	if one.state != State.DOWN and one.push == Push.HURT:
		one.faces = {Gen4Athlete.Way.UP: Gen4Athlete.Way.RIGHT, Gen4Athlete.Way.RIGHT: Gen4Athlete.Way.DOWN, Gen4Athlete.Way.DOWN: Gen4Athlete.Way.LEFT, Gen4Athlete.Way.LEFT: Gen4Athlete.Way.UP}[one.faces]


static func _walk(one: Player) -> void:
	var toward: Vector2i = one.target - one.at
	var far: int = Gen4Fixed.length(toward)
	if far <= 0:
		_rest(one)
		return
	one.way = Gen4Fixed.unit(toward)
	var pace: int = {State.DASHES: one.dash, State.TIRED: DRAGS}.get(one.state, one.walk)
	one.at = one.target if far <= pace else one.at + Gen4Fixed.scaled(one.way, pace)
	var seen: Vector2i = Gen4Fixed.unit(one.way)
	if absi(seen.x) >= absi(seen.y):
		one.faces = Gen4Athlete.Way.RIGHT if seen.x > 0 else Gen4Athlete.Way.LEFT
	else:
		one.faces = Gen4Athlete.Way.DOWN if seen.y > 0 else Gen4Athlete.Way.UP


static func _rest(one: Player) -> void:
	one.rested += 1
	if one.rested >= RESTS:
		one.rested = 0
		one.strength = mini(one.strength + 2, one.fresh)


func _keep_in(one: Player, before: Vector2i) -> void:
	if one.at != before and _stopped(one.at, before, one.girth, true) > 0:
		one.at = _met
		one.target = _met
	if one.at == one.target and one.state == State.DASHES:
		one.state = State.STANDS


# --- The walls --------------------------------------------------------------------------------------------------------

func _stopped(at: Vector2i, before: Vector2i, radius: int, cornered: bool) -> int: ## `ov96_02213728`: 1 and 2 for a wall at a side, 3 and 4 for one above or below, more for a goal's mouth. It is met at [member _met].
	var was: Vector2i = whole(before)
	var corner: int = 0
	var passed: bool = false
	var mouth := Rect2i()
	_met = Vector2i.ZERO
	if cornered:
		var index: int = int(at.x >= HALVES.x * ONE) + 2 * int(at.y >= HALVES.y * ONE)
		var inward: Vector2i = Gen4Fixed.scaled(Gen4Fixed.unit(INWARD[index] * ONE), radius * ONE)
		mouth.position = whole(CORNERS[index].position * ONE + inward)
		mouth.end = whole(CORNERS[index].end * ONE + inward)
		var crossed: Array = Gen4Fixed.crossing(mouth.position, mouth.end, was, whole(at))
		if not crossed.is_empty():
			corner = 5 + index
			passed = not Gen4Fixed.left_of(mouth.position, mouth.end, crossed[0])
			_met = before if passed else crossed[0] * ONE
	for side: int in [4 if at.y >= HALVES.y * ONE else 3, 2 if at.x >= HALVES.x * ONE else 1]:
		var wall: Rect2i = _wall(side, radius)
		if _is_held(side, at, before, wall.position * ONE, radius):
			_met = before
			return side
		var there: Array = _at_wall(wall, before, at)
		if there.is_empty():
			continue
		if not passed and (corner == 0 or not _is_before(side, _met, there[0])):
			_met = before if cornered and not Gen4Fixed.crossing(mouth.position, mouth.end, was, whole(there[0])).is_empty() else there[0]
			return side
		return corner
	return corner


static func _wall(side: int, radius: int) -> Rect2i: ## From one end to the other.
	match side:
		1: return Rect2i(EDGES.position.x + POST + radius, EDGES.end.y, 0, -EDGES.size.y)
		2: return Rect2i(EDGES.end.x - POST - radius, EDGES.position.y, 0, EDGES.size.y)
		3: return Rect2i(POST, EDGES.position.y + radius, EDGES.end.x - POST * 2, 0)
	return Rect2i(EDGES.end.x - POST, EDGES.end.y - radius, POST * 2 - EDGES.end.x, 0)


static func _is_held(side: int, at: Vector2i, before: Vector2i, wall: Vector2i, radius: int) -> bool: ## It already stood there; the wall above looks for that on its wrong side.
	match side:
		1: return at.x < wall.x and before.x == wall.x
		2: return at.x > wall.x and before.x == wall.x
		3: return at.y < wall.y and before.y == (EDGES.position.y - radius) * ONE
	return at.y > wall.y and before.y == wall.y


static func _is_before(side: int, corner: Vector2i, wall: Vector2i) -> bool: ## Whether the goal's mouth is met first.
	match side:
		1: return corner.x >= wall.x
		2: return corner.x <= wall.x
		3: return corner.y >= wall.y
	return corner.y <= wall.y


static func _at_wall(wall: Rect2i, before: Vector2i, at: Vector2i) -> Array: ## `ov96_02213D2C`
	if not Gen4Fixed.crosses(wall.position, wall.end, whole(before), whole(at)):
		return []
	var axis: int = Vector2i.AXIS_Y if wall.size.y == 0 else Vector2i.AXIS_X
	var edge: int = wall.position[axis] * ONE
	var one: int = absi(edge - before[axis])
	var other: int = absi(edge - at[axis])
	if other == 0:
		return []
	var out: Vector2i = before
	out[axis] = edge
	return [out + Gen4Fixed.scaled(Gen4Fixed.unit(wall.size * ONE), Gen4Fixed.ratio(one, one + other))]


# --- The balls --------------------------------------------------------------------------------------------------------

func _bring_second() -> void:
	if balls[1].kind == Kind.NONE and clock <= SECOND_BALL:
		balls[1].kind = Kind.PLAIN
		balls[1].state = Ball.RETURNS


func _roll(ball: Roll) -> void: ## `ov96_02212B94`
	if ball.kind == Kind.NONE:
		return
	match ball.state:
		Ball.RETURNS:
			ball.waits += 1
			if ball.waits >= RETURNS_FOR:
				ball.waits = 0
				ball.state = Ball.ROLLS
		Ball.IN_GOAL:
			ball.waits -= 1
			if ball.waits == 0:
				_put_back(ball)
		_:
			if ball.speed > 0:
				_go_on(ball)
			else:
				_stand(ball)


static func _stand(ball: Roll) -> void:
	ball.state = Ball.ROLLS
	ball.power = 0
	ball.hard = 0
	ball.row = -1


func _put_back(ball: Roll) -> void:
	var free: Array = range(BALL_PLACES).filter(func(place: int) -> bool: return balls[0].place != place and balls[1].place != place)
	var next := Roll.new()
	next.state = Ball.RETURNS
	next.place = free[_random.next() % free.size()]
	next.at = (BALLS_AT + BALLS_APART * Vector2i(next.place % BALLS_ACROSS, next.place / BALLS_ACROSS)) * ONE
	next.kind = Kind.PLAIN
	next.bounced = ball.bounced
	if ball == balls[0]:
		var chance: int = _luck
		for row: Vector2i in GOLDEN:
			if clock >= row.x:
				chance += row.y
				break
		if _random.next() % HUNDRED < mini(chance, HUNDRED):
			next.kind = Kind.GOLDEN
			_luck = 0
		else:
			_luck = mini(_luck + 1, HUNDRED)
	balls[balls.find(ball)] = next


func _go_on(ball: Roll) -> void:
	var before: Vector2i = ball.at
	ball.at += ball.pace
	ball.state = Ball.ROLLS
	if ball.speed < HARD[ball.hard]:
		ball.power = 0
	elif _is_kicked(ball):
		ball.state = Ball.HARD
	ball.speed = _speeds[ball.row * ROLLS + ball.rolled]
	_send(ball, ball.way)
	ball.rolled += 1
	if ball.rolled >= ball.lasts or ball.speed == 0:
		ball.speed = 0
		ball.way = Vector2i.ZERO
		ball.pace = Vector2i.ZERO
		ball.row = -1
	var side: int = _stopped(ball.at, before, BALL, false)
	ball.bounced = side > 0
	if ball.bounced:
		var axis: int = Vector2i.AXIS_X if side <= 2 else Vector2i.AXIS_Y
		ball.at = _met
		ball.way[axis] *= -1
		ball.pace[axis] *= -1


static func _is_kicked(ball: Roll) -> bool:
	return ball.row >= 0 and ball.row < Gen4AthleticsArena.STARS


static func _send(ball: Roll, toward: Vector2i) -> void: ## `ov96_022134D4`
	ball.way = Gen4Fixed.unit(toward)
	ball.pace = Gen4Fixed.scaled(ball.way, ball.speed * ONE)


func _collide() -> void: ## `ov96_02212F0C`
	var one: Roll = balls[0]
	var other: Roll = balls[1]
	if not one.rolls() or not other.rolls() or Gen4Fixed.length(one.at - other.at) > (RADII[one.kind] + BALL) * ONE:
		return
	var was := [one.state, one.rolled, one.lasts, one.row, one.speed, one.by]
	_be_struck(one, [other.state, other.rolled, other.lasts, other.row, other.speed, other.by], one.at - other.at if one.at != other.at else Vector2i(0, -ONE))
	_be_struck(other, was, other.at - one.at if one.at != other.at else Vector2i(0, ONE))


static func _be_struck(ball: Roll, by: Array, toward: Vector2i) -> void: ## A quick ball hands a slow one what it has.
	var takes: bool = ball.speed <= 3 and by[4] > 3
	ball.state = by[0] if takes else Ball.ROLLS
	ball.rolled = by[1] if takes else 0
	ball.lasts = by[2] if takes else ROLLS
	ball.row = by[3] if takes else Gen4AthleticsArena.STARS
	ball.speed = by[4] if takes else 3
	_send(ball, toward)
	if by[5] < NOBODY:
		ball.by = by[5]


func _be_pushed(ball: Roll) -> void: ## `ov96_022127F4`
	for index: int in mons.size():
		var one: Player = mons[index]
		var away: Vector2i = ball.at - (one.at - Vector2i(0, one.lift * ONE))
		if Gen4Fixed.length(away) > (one.girth + RADII[ball.kind]) * ONE:
			ball.touching[index] = false
			continue
		if ball.touching[index] and ball.bounced or one.push == Push.HURT:
			continue
		away = Gen4Fixed.unit(away)
		if ball.state == Ball.HARD:
			if ball.by == index:
				continue
			_be_hurt(index, ball, away)
		else:
			_kick(ball, index, away)
		ball.touching[index] = true


func _be_hurt(index: int, ball: Roll, away: Vector2i) -> void:
	var one: Player = mons[index]
	one.strength = maxi(one.strength - ball.power, 0)
	_push(one, Push.HURT, HURT, away)
	if one.strength == 0:
		one.state = State.DOWN
		one.down = DOWN
		events.append(Vector2i(index, Gen4AthleticsRun.Did.FAILED))


static func _push(one: Player, how: Push, lasts: Vector2i, away: Vector2i) -> void:
	one.push = how
	one.pushed = -away
	one.pushes = lasts.x
	one.stays = lasts.y


func _kick(ball: Roll, index: int, away: Vector2i) -> void:
	var one: Player = mons[index]
	if Gen4Fixed.length(one.way) > 0:
		ball.row = one.skill
		ball.rolled = 0
		ball.lasts = ROLLS
		if one.state == State.DASHES:
			ball.state = Ball.HARD
			ball.power = one.power
			ball.hard = one.force
			_push(one, Push.KICKED, KICKED, away)
			one.state = State.STANDS
			events.append(Vector2i(index, Gen4AthleticsRun.Did.TACKLED))
		else:
			ball.row += Gen4AthleticsArena.STARS
		ball.speed = _speeds[ball.row * ROLLS]
		ball.rolled = 1
	_send(ball, away)
	ball.by = index


static func _meet_posts(ball: Roll) -> void:
	for post: Vector2i in POSTS:
		if Gen4Fixed.length(post * ONE - ball.at) > (POST + RADII[ball.kind]) * ONE:
			continue
		var toward: Vector2i = Gen4Fixed.unit(post * ONE - ball.at)
		var against: int = Gen4Fixed.dot(ball.pace, toward)
		if against > 0:
			ball.pace += Gen4Fixed.scaled(toward, -against * 2)
			ball.way = Gen4Fixed.unit(ball.pace)
		return


func _score(ball: Roll) -> void: ## `ov96_022130EC`
	var at: Vector2i = whole(ball.at)
	var goal: int = goal_near(at)
	if not Gen4Fixed.left_of(GOALS[goal].position, GOALS[goal].end, at):
		return
	ball.state = Ball.IN_GOAL
	ball.waits = SCORED_FOR
	if ball.by == NOBODY:
		return
	var team: int = ball.by / TEAM
	if team == goal:
		mons[ball.by].points = maxi(mons[ball.by].points - 1, 0)
		events.append_array([Vector2i(ball.by, Gen4AthleticsRun.Did.IMPEDED), Vector2i(ball.by, Gen4AthleticsRun.Did.FAILED)])
	else:
		scores[team] = scores[team] + ball.kind if scores[team] + ball.kind <= MOST else scores[team]
		mons[ball.by].points = mons[ball.by].points + ball.kind if mons[ball.by].points + ball.kind <= MOST else mons[ball.by].points
		events.append(Vector2i(ball.by, Gen4AthleticsRun.Did.SCORED))
	scores[goal] = maxi(scores[goal] - 1, 0)


static func goal_near(at: Vector2i) -> int:
	return int(at.x >= HALVES.x) + 2 * int(at.y >= HALVES.y)


# --- The rivals ------------------------------------------------------------------------------------------------------

func _think() -> void: ## `ov96_02214B84`: one of them on each step.
	var index: int = _roles[_turn.x][_turn.y]
	var wait: int = _waits.get(index, 0)
	if wait > 0:
		_waits[index] = wait - 1
	elif mons[index].state == State.STANDS and mons[index].push == Push.NONE:
		_waits[index] = [_guard, _attack, _help][_turn.y].call(index)
	_turn.x += 1
	if _turn.x == TEAMS:
		_turn = Vector2i(1, (_turn.y + 1) % TEAM)


static func _quarter(at: Vector2i, of: Vector2i = QUARTERS) -> int:
	return int(at.x >= of.x) + 2 * int(at.y >= of.y)


static func _ball_quarter(ball: Roll) -> int: ## -1 while it is not to be had.
	return _quarter(whole(ball.at)) if ball.kind != Kind.NONE and ball.state == Ball.ROLLS else -1


func _dashes(index: int, wait: int) -> int:
	if mons[index].state == State.DASHES:
		events.append(Vector2i(index, Gen4AthleticsRun.Did.DASHED))
	return wait


func _attack(index: int) -> int: ## `ov96_02214C3C`
	var seen: Array = balls.map(func(ball: Roll) -> Sees: return _seen(index, ball))
	var which: int = 0 if seen[0] >= seen[1] else 1
	return _dashes(index, _go_for(index, balls[which], seen[which]))


func _seen(index: int, ball: Roll) -> Sees:
	var one: Player = mons[index]
	var quarter: int = _ball_quarter(ball)
	if quarter < 0:
		return Sees.NOTHING
	if Gen4Fixed.length(one.at - ball.at) < (one.girth + RADII[ball.kind]) * ONE:
		return Sees.TOUCHED
	if _quarter(whole(one.at)) != quarter:
		return Sees.ELSEWHERE
	return Sees.READY if _is_behind(index, ball) else Sees.HERE


func _is_behind(index: int, ball: Roll) -> bool: ## `ov96_02215650`: between it and the team's own goal, or a corner of the field.
	var at: Vector2i = whole(mons[index].at)
	var quarter: int = _quarter(at)
	return _quarter(at, whole(ball.at)) == (quarter if quarter == index / TEAM else 3 - quarter)


func _go_for(index: int, ball: Roll, sees: Sees) -> int: ## `ov96_02214DBC`
	var one: Player = mons[index]
	var chance: int = _random.next() % HUNDRED
	var least: Vector2i = {Sees.ELSEWHERE: Vector2i(60, 80), Sees.HERE: Vector2i(20, 90), Sees.READY: Vector2i.ZERO}.get(sees, Vector2i(HUNDRED, HUNDRED))
	if sees == Sees.TOUCHED:
		var quarter: int = _quarter(whole(one.at))
		one.target = (SPOTS[(3 - quarter) * TEAM] if quarter > 0 else OUTSIDE) * ONE
	if chance < least.x:
		return 0
	one.target = ball.at
	if chance >= least.y:
		one.state = State.DASHES
	return {Sees.ELSEWHERE: LONG_WAIT, Sees.HERE: SHORT_WAIT}.get(sees, 0)


func _guard(index: int) -> int: ## `ov96_02214EB4`
	var team: int = index / TEAM
	var at: Vector2i = whole(mons[index].at)
	var duties: Array = balls.map(func(ball: Roll) -> Duty: return _duty(ball, team, _quarter(at) == team and _quarter(at, whole(ball.at)) != 3 - team))
	var which: int = _farther(index) if duties.count(Duty.CLEARS) != 1 else duties.find(Duty.CLEARS)
	return 0 if duties[which] == Duty.NONE else _keep(index, balls[which], duties[which])


func _help(index: int) -> int: ## `ov96_02215184`
	for ball: Roll in balls:
		if _seen(index, ball) == Sees.READY:
			return _go_for(index, ball, Sees.READY)
	var which: int = _farther(index)
	var duty: Duty = _duty(balls[which], index / TEAM, _is_behind(index, balls[which]))
	return _spread(index) if mons[_roles[index / TEAM][0]].strength >= FRESH or duty == Duty.NONE else _keep(index, balls[which], duty)


static func _duty(ball: Roll, team: int, ready: bool) -> Duty:
	var quarter: int = _ball_quarter(ball)
	if quarter < 0:
		return Duty.NONE
	return Duty.CLEARS if quarter == team and ready else Duty.WAITS


func _farther(index: int) -> int:
	return 0 if Gen4Fixed.length(mons[index].at - balls[0].at) >= Gen4Fixed.length(mons[index].at - balls[1].at) else 1


func _keep(index: int, ball: Roll, duty: Duty) -> int:
	if duty == Duty.WAITS:
		return _go_home(index)
	mons[index].target = ball.at
	if _random.next() % HUNDRED < CLEARS_BY_DASH:
		mons[index].state = State.DASHES
	return _dashes(index, LONG_WAIT)


func _go_home(index: int) -> int: ## `ov96_02215058`
	var spots: Array[Vector2i] = SPOTS.slice((index / TEAM - 1) * TEAM, index / TEAM * TEAM)
	var at: Vector2i = whole(mons[index].at)
	if spots.any(func(spot: Vector2i) -> bool: return maxi(absi(at.x - spot.x), absi(at.y - spot.y)) <= NEAR):
		return 0
	var spot: int = 0
	if _random.next() % 2 == 1:
		spot = 1 + _random.next() % 2
	var off := Vector2i(NEAR - _random.next() % (NEAR * 2 + 1), 0)
	off.y = NEAR - _random.next() % (NEAR * 2 + 1)
	mons[index].target = (spots[spot] + off) * ONE
	return WAIT


func _spread(index: int) -> int: ## `ov96_02215478`: to where fewer are.
	var many: Array[int] = [0, 0, 0, 0]
	for one: Player in mons:
		many[_quarter(whole(one.at))] += 1
	var quarter: int = 0
	for other: int in range(1, TEAMS):
		if many[other - 1] > many[other] and other != index / TEAM:
			quarter = other
	var x: int = _random.next() % (QUARTERS.x / 2)
	var y: int = _random.next() % 32
	mons[index].target = (QUARTERS + Vector2i(x, y) * -INWARD[quarter]) * ONE
	return LONG_WAIT
