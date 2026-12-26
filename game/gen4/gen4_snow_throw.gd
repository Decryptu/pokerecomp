class_name Gen4SnowThrow
extends RefCounted

## Snow Throw (`ov96_0220223C` and what it calls): for a minute twelve Pokémon around a field of snow make balls and
## throw them at each other. Places are vectors of [Gen4Fixed] in a field of [constant SIDE] by as many.

const TIME: int = 1800
const TEAMS: int = 4
const TEAM: int = 3
const SIDE: int = 64
const MOST: int = 999
const STAMINA: int = 120
const TIRED: int = 100
const PLACES: Array[Vector2i] = [Vector2i(25, 61), Vector2i(33, 61), Vector2i(41, 61), Vector2i(61, 41), Vector2i(61, 33), Vector2i(61, 25),
	Vector2i(41, 5), Vector2i(33, 5), Vector2i(25, 5), Vector2i(5, 25), Vector2i(5, 33), Vector2i(5, 41)]
const REACHED: int = 4 * Gen4Fixed.ONE ## By the pen, from a Pokémon,
const MEET: int = 4 * Gen4Fixed.ONE ## by a ball from another,
const HIT: int = 3 * Gen4Fixed.ONE ## and from whom it hits.
const GROWN: int = 4 ## How often a ball is made larger.
const FORCES: Array[float] = [1.0, 20.0, 50.0, 100.0] ## By its size.
const COSTS: int = 30 ## Of stamina, by any ball,
const DAZES: int = 40 ## and what has to be lost for one to be dazed.
const BREAKS: int = 8
const WEAKNESS: Array[Vector2] = [Vector2(60, 0.5), Vector2(70, 0.6), Vector2(80, 0.7), Vector2(90, 0.8)] ## What is left of a throw, up to so much stamina.
const UNDER: int = 288 ## Rows from the field's top to the touch screen's.
const TURN: int = 182 ## A degree.

const THINK_EVERY: int = 40
const LUCK: int = 51
const WHIM: int = 21
const BY_POINTS: int = 20
const RIVAL_SPREAD: int = 3
enum Ball { NONE, FLIES, HELD, BREAKS }
enum Look { WELL, DAZED, TIRED }
enum Number { REST, FORCE, SPREAD, WEAKNESS } ## Rows by stars of `a/1/7/0`'s fourth member: what a throw lacks of its speed, what it does, how far it goes astray, and what one suffers.


class Snow: ## The ball of one of the twelve.
	var state: Ball = Ball.NONE
	var at := Vector2i.ZERO
	var pace := Vector2i.ZERO
	var from := Vector2i.ZERO ## Where the pen came down in the field,
	var pen := Vector2i.ZERO ## and on the screen.
	var grown: int = 0
	var size: int = 0
	var broken: int = 0
	var hit: bool = false ## Somebody, on this step.


class Thrower:
	var numbers: Array[float] = []
	var points: int = 0
	var stamina: int = STAMINA
	var dazed: int = 0
	var look: Look = Look.WELL
	var hit: bool = false


var clock: int = TIME
var balls: Array[Snow] = []
var mons: Array[Thrower] = []
var events: Array[int] = [] ## Who was dazed on this step.
var _random: Gen3Random
var _held: int = -1 ## Whose ball the player holds.
var _down: bool = false
var _pen := Vector2i.ZERO
var _due: int = THINK_EVERY
var _thinks := Vector2i(-1, 0) ## Which rival is to act, and which of its three.


func _init(random: Gen3Random) -> void:
	_random = random


func add(stars: Array[int], numbers: PackedByteArray) -> void: ## The twelve in turn, their stars in the order of [enum Number].
	var one := Thrower.new()
	for row: int in Number.size():
		var number: int = numbers.decode_s32((row * Gen4AthleticsArena.STARS + stars[row]) * 4)
		one.numbers.append(_single(number / 10.0) if row < Number.SPREAD else float(number))
	mons.append(one)
	balls.append(Snow.new())


func points(team: int) -> int:
	return mini(mons[team * TEAM].points + mons[team * TEAM + 1].points + mons[team * TEAM + 2].points, MOST)


func step(pen: Vector2i) -> void: ## [constant Gen4Pad.NO_TOUCH] while it is up.
	events.clear()
	clock = maxi(clock - 1, 0)
	_command(pen)
	_think()
	for one: Thrower in mons:
		_rest(one)
	for ball: Snow in balls:
		_move(ball)
	_meet()
	for index: int in mons.size():
		_be_hit(index)


static func _single(value: float) -> float: ## As it is kept in 32 bits.
	return Vector2(value, 0.0).x


# --- The player ------------------------------------------------------------------------------------------------------

static func field(pen: Vector2i) -> Vector2i: ## `ov96_0220404C`
	var y: float = pen.y + UNDER
	return Vector2i(Vector2((0.19375 * pen.x + y / 8.0 - 15.5 - 10.0) / (y / 512.0 + 0.39402173913043476), 22.53846153846154 + 5.0 * y / 52.0) * Gen4Fixed.ONE)


static func _reached(at: Vector2i) -> int: ## Which of the player's three, or -1.
	for index: int in TEAM:
		if Gen4Fixed.length(at - PLACES[index] * Gen4Fixed.ONE) <= REACHED:
			return index
	return -1


func _command(pen: Vector2i) -> void:
	var down: bool = pen != Gen4Pad.NO_TOUCH
	var first: bool = down and not _down
	_down = down
	if down:
		_pen = pen
	if first:
		_take(field(pen))
	elif not down and _held >= 0:
		_let_go(field(_pen))
		_held = -1


func _take(at: Vector2i) -> void:
	var index: int = _reached(at)
	if index < 0 or mons[index].dazed > 0 or balls[index].state not in [Ball.NONE, Ball.HELD]:
		return
	var ball: Snow = balls[index]
	_held = index
	ball.from = at
	ball.pen = _pen
	if ball.state == Ball.NONE:
		_make(ball, index)
		ball.grown = 0
		ball.size = 0


static func _make(ball: Snow, index: int) -> void:
	ball.state = Ball.HELD
	ball.at = PLACES[index] * Gen4Fixed.ONE


static func _grow(ball: Snow) -> void:
	ball.grown += 1
	ball.size = clampi(ball.grown - 1, 0, FORCES.size() - 1)


func _let_go(at: Vector2i) -> void: ## Makes the ball larger, or throws it. How long the pen was down counts for nothing: the idle pens of the other three undo the count.
	var ball: Snow = balls[_held]
	if _reached(at) == _held:
		if ball.grown < GROWN:
			_grow(ball)
		return
	if _pen.y > ball.pen.y:
		return
	var one: Thrower = mons[_held]
	var by: float = 1.0
	for row: Vector2 in WEAKNESS:
		if one.stamina <= int(row.x):
			by = row.y
			break
	ball.pace = at - ball.from
	var far: float = clampf(Gen4Fixed.length(ball.pace) / Gen4Fixed.ONE, 1.0, 2.0)
	far = clampf(_single(by * (far * (2.0 - one.numbers[Number.REST]))), 1.0, 3.0)
	_throw(ball, far, one.numbers[Number.SPREAD])


func _throw(ball: Snow, by: float, spread: float) -> void:
	ball.pace = _astray(Gen4Fixed.resized(ball.pace, int(_single(by * Gen4Fixed.ONE))), int(spread))
	ball.state = Ball.FLIES


func _astray(way: Vector2i, spread: int) -> Vector2i: ## `ov96_02204320`; the best throw straight, a rest by nought being nought there (`_s32_div_f`).
	var luck: int = _random.next()
	var angle: float = ((spread - luck % maxi(spread * 2, 1)) * TURN >> 4 & 0xFFF) * TAU / 4096.0
	var across := Vector2i(roundi(cos(angle) * Gen4Fixed.ONE), roundi(sin(angle) * Gen4Fixed.ONE))
	return Vector2i(way.x * across.x + way.y * across.y >> Gen4Fixed.BITS, way.y * across.x - way.x * across.y >> Gen4Fixed.BITS)


# --- The rivals ------------------------------------------------------------------------------------------------------

func _think() -> void: ## `ov96_022043C0`: one of each team, then the next.
	_due += 1
	if _due >= THINK_EVERY:
		_due = 0
		_thinks.x = maxi(_thinks.x, 0)
	if _thinks.x < 0:
		return
	var index: int = (_thinks.x + 1) * TEAM + _thinks.y
	if balls[index].state in [Ball.NONE, Ball.HELD] and mons[index].look != Look.DAZED:
		_decide(index)
	_thinks.x += 1
	if _thinks.x == TEAMS - 1:
		_thinks = Vector2i(-1, (_thinks.y + 1) % TEAM)


func _decide(index: int) -> void: ## `ov96_022044A0`: the more it has left, the sooner it throws.
	var one: Thrower = mons[index]
	var ball: Snow = balls[index]
	if one.stamina + _random.next() % LUCK > STAMINA or ball.grown >= GROWN:
		var toward: Vector2i = PLACES[_target(index / TEAM)] - PLACES[index]
		ball.pace = _astray(Gen4Fixed.unit(toward * Gen4Fixed.ONE), RIVAL_SPREAD)
		ball.pace = _astray(ball.pace, int(one.numbers[Number.SPREAD]))
		var by: float = clampf(_single(one.stamina / 50.0 + _random.next() % LUCK + (TIME - clock) / 40.0), 1.0, 2.0)
		ball.pace = Gen4Fixed.scaled(ball.pace, int(_single(by * Gen4Fixed.ONE)))
		_make(ball, index)
		ball.state = Ball.FLIES
	elif ball.state == Ball.NONE:
		_make(ball, index)
		ball.grown = 1
	else:
		_grow(ball)


func _target(team: int) -> int: ## Who has most points, is dazed or tired, or by chance.
	var worth: Array[int] = []
	for one: Thrower in mons:
		worth.append(one.points / BY_POINTS + _random.next() % WHIM + int(one.look == Look.DAZED) + (STAMINA - one.stamina) / BY_POINTS)
	var others: Array = range(mons.size()).filter(func(index: int) -> bool: return index / TEAM != team)
	var most: int = others.reduce(func(best: int, index: int) -> int: return maxi(best, worth[index]), 0)
	var best: Array = others.filter(func(index: int) -> bool: return worth[index] == most)
	return best[_random.next() % best.size()]


# --- What happens ----------------------------------------------------------------------------------------------------

static func _rest(one: Thrower) -> void:
	one.dazed = maxi(one.dazed - 1, 0)
	one.stamina = mini(one.stamina + 1, STAMINA)
	one.look = Look.DAZED if one.dazed > 0 else Look.TIRED if one.stamina <= TIRED else Look.WELL
	one.hit = false


static func _move(ball: Snow) -> void:
	ball.hit = false
	if ball.state == Ball.FLIES:
		ball.at += ball.pace
	elif ball.state == Ball.BREAKS:
		ball.broken += 1
		if ball.broken >= BREAKS:
			ball.broken = 0
			ball.state = Ball.NONE
	if ball.at != ball.at.clampi(Gen4Fixed.ONE, SIDE * Gen4Fixed.ONE):
		ball.state = Ball.NONE
		ball.pace = Vector2i.ZERO
		ball.from = Vector2i.ZERO


func _meet() -> void:
	var out: Array[Snow] = balls.filter(func(ball: Snow) -> bool: return ball.state in [Ball.FLIES, Ball.HELD])
	var met: Array[Snow] = out.filter(func(ball: Snow) -> bool: return out.any(func(other: Snow) -> bool: return other != ball and Gen4Fixed.length(other.at - ball.at) < MEET))
	for ball: Snow in met:
		_break(ball)


static func _break(ball: Snow) -> void:
	ball.state = Ball.BREAKS
	ball.size = 0
	ball.grown = 0


func _be_hit(index: int) -> void: ## `ov96_02203544`
	var one: Thrower = mons[index]
	for from: int in balls.size():
		var ball: Snow = balls[from]
		if ball.state != Ball.FLIES or from / TEAM == index / TEAM or Gen4Fixed.length(PLACES[index] * Gen4Fixed.ONE - ball.at) >= HIT:
			continue
		var force: float = _single(_single(Gen4Fixed.length(ball.pace) / Gen4Fixed.ONE * FORCES[ball.size]) * mons[from].numbers[Number.FORCE])
		_break(ball)
		ball.hit = true
		one.hit = true
		mons[from].points = mini(mons[from].points + 1, MOST)
		one.stamina = maxi(one.stamina - int(_single(one.numbers[Number.WEAKNESS] * force)) - COSTS, 0)
		var lost: int = STAMINA - one.stamina
		if one.dazed > 0 or lost > DAZES:
			one.dazed = one.dazed + lost & 0xFF
			events.append(index)
