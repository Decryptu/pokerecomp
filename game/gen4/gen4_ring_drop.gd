class_name Gen4RingDrop
extends RefCounted

## Ring Drop (`ov96_02215FC8` and what it calls): for a minute one Pokémon of each team tries to throw the others out of
## the ring, by walking, dashing and jumping into them. Places and paces are [Gen4Fixed] vectors.

const TEAMS: int = 4
const TEAM: int = 3
const ONE: int = Gen4Fixed.ONE
const TIME: int = 1800
const STARTS: Array[Vector2i] = [Vector2i(72, 96), Vector2i(184, 96), Vector2i(64, 136), Vector2i(192, 136)] ## Of their feet, by team.
const DOORS: Array[Vector2i] = [Vector2i(48, 48), Vector2i(208, 48), Vector2i(32, 144), Vector2i(224, 144)] ## Near which each can change,
const DOOR_REACH: int = 64 * ONE ## and how near.
const WAY_OUT: Array[Vector2i] = [Vector2i(48, 64), Vector2i(208, 64), Vector2i(32, 160), Vector2i(224, 160)] ## Where the rivals go to change.
const TOP: int = 64 ## Rows of the ring,
const END: int = 160
const LEFT: Array[Vector2i] = [Vector2i(32, 160), Vector2i(48, 64)] ## and its slanted sides.
const RIGHT: Array[Vector2i] = [Vector2i(208, 64), Vector2i(224, 160)]
const BUTTON := Rect2i(104, 0, 56, 32) ## Where the pen asks for the next Pokémon.
const REACH: int = 80 * ONE ## How far the pen can be from the one it takes.
const QUICK: int = 7 ## Steps of a tap, which is a jump, or of a stroke, which is a dash;
const STILL: int = 4 * ONE ## how far the first goes at most,
const STROKE: int = 12 * ONE ## and the second at least.
const MOST: int = 200 ## Points.

const TIRED: int = 30 * ONE ## Below which it is only half as fast.
const RESTS: int = 819 ## Strength that those who wait get back in a step.
const RESTED: int = 20 * ONE ## What one has after it could go on no longer,
const RESTS_FOR: int = 60 ## for so long.
const OUT_FOR: int = 60
const GUARDED_FOR: int = 60
const PAUSE: int = 4 ## After a hard blow.
const FASTEST: int = 12 * ONE
const SLOWS: int = 0xB33 ## What a blow loses in a step,
const SLOWS_MORE: int = ONE ## and one that came from a dash.
const NUDGE: int = 3 * ONE
const NEAR: int = 5 * ONE ## How much higher one can be than another it touches.
const DASH_REACH: int = 8
const DASH_FROM: int = 5 ## The first pace of a dash.
const DASH_GAINS: int = 0xB33
const AIMS_FOR: int = 4
const DASHES_FOR: int = 6
const RECOVERS_FOR: int = 16
const CROUCHES_FOR: int = 5
const HANGS_FOR: int = 10
const LANDS_FOR: int = 10
const HEIGHTS: Array[Array] = [[0, 0, 0, 0, 0, 0, 0, 0, 0, 0], [8, 14, 18, 20, 21, 22, 22, 23, 23, 24], [10, 18, 24, 28, 29, 30, 30, 31, 31, 32],
	[10, 19, 27, 33, 37, 38, 38, 39, 39, 40], [10, 19, 27, 34, 40, 44, 45, 46, 47, 48]] ## Of a jump, by its stars.
const DROPS_BY: Array[int] = [0, 8, 8, 8, 8]
const PULL: int = 2 * ONE ## On one that is hit in the air.
const SWAPPED: int = 25 ## Steps until the next one takes its place,
const CHANGED: int = 38 ## and until that one is in the ring.

const NEAR_RIVAL: int = 32 * ONE
const FAR_RIVAL: int = 48 * ONE
const LOOKS_EVERY: int = 3
const DASH_ODDS: Array[int] = [0, 10, 50, 80] ## In a hundred: at nobody, one that is near, one it faces from further, and one it faces from near.
const JUMP_ODDS: Array[int] = [0, 5, 10, 30] ## By how many are near,
const JUMP_MORE: int = 5 ## and with somebody a little further.
const CHASE_ODDS: int = 60
const WAIT_ODDS: int = 80
const WEAKEST_ODDS: int = 60
const WANDERS := Rect2i(56, 72, 145, 80)
const AFTER_DASH: int = 16
const AFTER_JUMP: int = 20
const AFTER_WALK: int = 10
const NOBODY: int = -1
const TIRES: Array[Vector2i] = [Vector2i(10, 100), Vector2i(20, 70), Vector2i(30, 50), Vector2i(40, 30), Vector2i(50, 10)] ## Below what part of its strength a rival changes, and how often.

enum State { NONE, WALKS, STAGGERS, FELL, RETURNS, AIMS, DASHES, RECOVERS, CROUCHES, RISES, HANGS, DROPS, LANDS }
enum Blow { NONE, DASH, JUMP }
enum Hint { CHANGE, TIRED, CHANGES, NONE, REFUSED } ## What the button for the next Pokémon says.


class Mon:
	var strength: int
	var most: int
	var pace: int
	var force: int ## Of a dash it threefold pushes with,
	var hurts: int ## and twice this it takes.
	var drop: int ## The same for a jump, as it is.
	var jump: int
	var feet: int ## How far these are below its middle,
	var lift: int ## and the middle of its circle.
	var girth: int


class Player: ## A team, by the one of its three that is in the ring.
	var team: int
	var mons: Array[Mon] = []
	var now: int = 0
	var state: State = State.WALKS
	var at: Vector2i ## The middle of its picture.
	var target: Vector2i
	var way := Vector2i.ZERO
	var speed := Vector2i.ZERO ## From blows, and of a dash.
	var faces: Gen4Athlete.Way = Gen4Athlete.Way.DOWN
	var height: int = 0
	var falls: int = 0
	var steps: int = 0 ## Of what it does, where that has an end.
	var stagger: int = 0
	var guard: int = 0
	var pause: int = 0
	var rest: int = 0
	var points: int = 0
	var pushed: bool = false
	var jumps: bool = false
	var dashes: bool = false
	var goal: Vector2i ## Of a dash, in pixels.
	var change: int = NOBODY ## Steps since it began to change.
	var hitter: int = NOBODY
	var hit_in: State ## What the one did that pushed it.
	var blow: Blow = Blow.NONE ## As it is seen,
	var blow_by: int = 0 ## from whom,
	var blow_for: int = 0 ## and for how long.
	var met: Array[int] = [] ## Those further on that it has already been pushed by.

	func mon() -> Mon:
		return mons[now]

	func enter(next: State) -> void: ## `ov96_02218578`
		guard = GUARDED_FOR if next == State.RETURNS else 0
		state = next
		if next == State.RECOVERS:
			steps = RECOVERS_FOR

	func stay() -> void:
		target = at

	func foot() -> Vector2i:
		return at / ONE + Vector2i(0, mon().feet)

	func circle() -> Vector2i:
		return at + Vector2i(0, mon().lift * ONE)

	func changes() -> bool:
		return change >= 0

	func strikes() -> bool:
		return state == State.DASHES or state == State.DROPS

	func can_act() -> bool: ## `ov96_02218688`
		return state == State.WALKS and not pushed and rest == 0 and not changes()

	func can_be_met() -> bool: ## `ov96_02218744`
		return not changes() and state not in [State.HANGS, State.RETURNS, State.FELL]


class Rival:
	var wait: int = 0
	var looks: int = 0
	var prey: int = 0
	var chases: bool = false
	var leaves: bool = false ## To let the next one in.


var teams: Array[Player] = []
var clock: int = TIME
var hint: Hint = Hint.NONE
var bumped: bool = false ## Whether two pushed each other softly on this step.
var events: Array[Vector3i] = [] ## The team, its Pokémon and what it did, a [enum Gen4AthleticsRun.Did].
var _luck: Gen3Random ## Of `MTRandom`.
var _rivals: Array[Rival] = []
var _pen := Vector2i.ZERO
var _from := Vector2i.ZERO ## Where it came down,
var _held: int = 0 ## for how many steps it has been,
var _near: bool = false ## and whether that was near the player's.


func _init(luck: Gen3Random) -> void:
	_luck = luck
	for team: int in TEAMS:
		var one := Player.new()
		one.team = team
		teams.append(one)
	for rival: int in TEAMS - 1:
		_rivals.append(Rival.new())


func add(team: int, stars: Vector4i, numbers: PackedByteArray, feet: int, lift: int, girth: int) -> void: ## [param stars] for power, speed, jump and stamina.
	var figures: Array[int] = [stars.x, 5 + stars.x, 10 + stars.w, 15 + stars.y, 25 + stars.z]
	figures.assign(figures.map(func(at: int) -> int: return numbers.decode_s32(at * 4) * ONE))
	var one := Mon.new()
	one.force = figures[0] / 10
	one.hurts = figures[1] / 10
	one.most = figures[2]
	one.strength = one.most
	one.pace = figures[3] / 10
	one.drop = figures[4] / 10
	one.jump = stars.z
	one.feet = feet
	one.lift = lift
	one.girth = girth
	teams[team].mons.append(one)
	if teams[team].mons.size() == 1:
		_place(teams[team])


func _place(one: Player) -> void: ## `ov96_02218A68`
	one.at = (STARTS[one.team] - Vector2i(0, one.mon().feet)) * ONE
	one.stay()
	one.speed = Vector2i.ZERO
	one.faces = Gen4Athlete.Way.DOWN
	one.pushed = false
	one.jumps = false
	one.dashes = false


func done() -> bool:
	return clock == 0


# --- A step --------------------------------------------------------------------------------------------------------------

func step(pen: Vector2i) -> void:
	events.clear()
	bumped = false
	clock -= 1
	var lasted: int = _take_pen(pen)
	_hint()
	for one: Player in teams:
		_step_change(one)
	for rival: int in _rivals.size():
		_think(_rivals[rival], teams[rival + 1])
	for one: Player in teams:
		if one.team == 0:
			_use_pen(one, lasted)
		_advance(one)
	_meet()
	for one: Player in teams:
		_breathe(one)
		if one.blow_for > 0:
			one.blow_for -= 1
		else:
			one.blow = Blow.NONE


func _did(one: Player, what: Gen4AthleticsRun.Did) -> void:
	events.append(Vector3i(one.team, one.now, what))


# --- The pen ---------------------------------------------------------------------------------------------------------------

func _take_pen(pen: Vector2i) -> int: ## For how many steps it has been down, once it is taken away.
	if pen == Gen4Pad.NO_TOUCH:
		var lasted: int = _held
		_held = 0
		return lasted
	_held += 1
	_pen = pen
	if _held == 1:
		_from = pen
	return 0


func _hint() -> void: ## `ov96_02219460`
	var plain: Hint = Hint.NONE
	if _at_door(teams[0]):
		plain = Hint.TIRED if teams[0].mon().strength < TIRED else Hint.CHANGE
	if _held == 0 or not BUTTON.has_point(_pen):
		hint = plain
	elif _held == 1:
		hint = Hint.REFUSED if plain == Hint.NONE else Hint.CHANGES


func _use_pen(one: Player, lasted: int) -> void: ## `ov96_022180CC`
	if _held == 1:
		if BUTTON.has_point(_pen):
			if _at_door(one):
				_start_change(one)
		elif not one.changes() and one.state != State.FELL and Gen4Fixed.length(_pen * ONE - one.at) <= REACH:
			_near = true
	elif not _near:
		return
	elif _held > 1:
		var off: Vector2i = (_pen - one.at / ONE).abs()
		if one.state == State.FELL:
			_near = false
		elif maxi(off.x, off.y) > 1:
			one.target = _pen * ONE
	else:
		_near = false
		if one.state in [State.WALKS, State.RETURNS] and one.rest == 0 and not one.changes() and lasted <= QUICK:
			_start(one, Gen4Fixed.length((_pen - _from) * ONE))


func _start(one: Player, far: int) -> void:
	if far <= STILL:
		one.jumps = true
		one.dashes = false
	elif far > STROKE:
		_aim(one, _pen)


func _aim(one: Player, goal: Vector2i) -> void:
	one.dashes = true
	one.jumps = false
	one.goal = goal


# --- The next one -----------------------------------------------------------------------------------------------------------

func _at_door(one: Player) -> bool: ## `ov96_0221862C`
	return one.can_act() and Gen4Fixed.length(one.at - DOORS[one.team] * ONE) <= DOOR_REACH


func _start_change(one: Player) -> void:
	one.change = 0
	one.stay()
	_did(one, Gen4AthleticsRun.Did.SWITCHED)


func _step_change(one: Player) -> void: ## What it waits for are the pictures of `ov96_02216AA4`.
	if not one.changes():
		return
	one.change += 1
	if one.change == SWAPPED:
		one.now = (one.now + 1) % TEAM
		_place(one)
	elif one.change == CHANGED:
		one.change = NOBODY
		one.enter(State.RETURNS)


# --- What they do ------------------------------------------------------------------------------------------------------------

func _advance(one: Player) -> void: ## `ov96_02218B1C`
	if one.pause > 0:
		one.pause -= 1
		if one.pause > 0:
			return
	if one.state == State.DASHES:
		one.speed += Gen4Fixed.scaled(one.way, DASH_GAINS)
		one.at += one.speed
	elif one.state in [State.WALKS, State.STAGGERS, State.FELL, State.RETURNS, State.RISES]:
		_walk(one)
	match one.state:
		State.WALKS, State.STAGGERS, State.RETURNS:
			_stand(one)
		State.FELL:
			one.steps -= 1
			if one.steps <= 0:
				one.mon().strength = one.mon().most
				one.now = (one.now + 1) % TEAM
				_place(one)
				one.enter(State.RETURNS)
		State.AIMS, State.DASHES, State.RECOVERS:
			_go_on_dashing(one)
		_:
			_go_on_jumping(one)
	if one.state not in [State.RISES, State.HANGS, State.DROPS]:
		_sink(one)


func _stand(one: Player) -> void:
	if is_off(one):
		_fall(one)
	elif one.state == State.STAGGERS:
		one.stagger -= 1
		if one.stagger <= 0:
			one.enter(State.WALKS)
	elif one.pushed:
		return
	elif one.jumps:
		one.jumps = false
		one.steps = CROUCHES_FOR
		if one.mon().jump > 0:
			_did(one, Gen4AthleticsRun.Did.JUMPED)
		one.enter(State.CROUCHES)
	elif one.dashes:
		_dash(one)
	elif one.state == State.RETURNS:
		one.guard -= 1
		if one.guard <= 0:
			one.enter(State.WALKS)


func _dash(one: Player) -> void: ## `ov96_02218DF8`
	one.dashes = false
	one.way = Gen4Fixed.unit(one.goal * ONE - one.at)
	one.speed = one.way * DASH_FROM
	if one.speed != Vector2i.ZERO:
		one.faces = Gen4Athlete.facing(one.way)
		one.steps = AIMS_FOR
		one.enter(State.AIMS)


func _go_on_dashing(one: Player) -> void:
	one.steps -= 1
	if one.steps > 0:
		return
	if one.state == State.AIMS:
		one.steps = DASHES_FOR
		one.enter(State.DASHES)
		return
	one.stay()
	one.speed = Vector2i.ZERO
	if one.state == State.DASHES:
		one.enter(State.RECOVERS)
		return
	one.enter(State.WALKS)
	if is_off(one):
		_fall(one)


func _go_on_jumping(one: Player) -> void:
	match one.state:
		State.RISES:
			one.height = HEIGHTS[one.mon().jump][one.steps] * ONE
			one.steps += 1
			if one.steps >= HEIGHTS[0].size():
				one.steps = HANGS_FOR
				one.enter(State.HANGS)
		State.DROPS:
			if one.height > 0:
				one.height = maxi(one.height - DROPS_BY[one.mon().jump] * ONE, 0)
				return
			one.steps = LANDS_FOR
			one.stay()
			one.enter(State.LANDS)
			if is_off(one):
				_fall(one)
		_:
			one.steps -= 1
			if one.steps <= 0:
				one.steps = 0
				one.enter({State.CROUCHES: State.RISES, State.HANGS: State.DROPS, State.LANDS: State.WALKS}[one.state])


func _sink(one: Player) -> void: ## `ov96_02218AF0`
	if one.height <= 0:
		one.falls = 0
		return
	one.height = maxi(one.height - one.falls, 0)
	one.falls += PULL


func _walk(one: Player) -> void: ## `ov96_022187A8`
	var way: Vector2i = one.target - one.at
	var far: int = Gen4Fixed.length(way)
	if one.pushed:
		_slide(one)
		if one.speed != Vector2i.ZERO:
			return
		one.met.clear()
		one.hitter = NOBODY
		one.pushed = false
	if one.rest > 0 or one.stagger > 0 or far == 0:
		return
	var ahead: Vector2i = Gen4Fixed.unit(way)
	one.faces = Gen4Athlete.facing(ahead)
	var pace: int = one.mon().pace if one.mon().strength >= TIRED else Gen4Fixed.times(one.mon().pace, Gen4Fixed.HALF)
	one.at += way if far <= pace else Gen4Fixed.scaled(ahead, pace)
	one.way = ahead


func _slide(one: Player) -> void:
	if one.stagger <= 0:
		var less: Vector2i = Gen4Fixed.scaled(Gen4Fixed.unit(one.speed), SLOWS_MORE if one.hit_in in [State.DASHES, State.RISES] else SLOWS).abs()
		one.speed = Vector2i(_nearer_to_rest(one.speed.x, less.x), _nearer_to_rest(one.speed.y, less.y))
	one.at += one.speed
	one.stay()


static func _nearer_to_rest(speed: int, by: int) -> int: ## `ov96_02215914`
	return 0 if absi(speed) < by else speed - signi(speed) * by


static func is_off(one: Player) -> bool: ## `ov96_02218934`: whether its feet are out of the ring.
	var foot: Vector2i = one.foot()
	if one.at.x <= 0 or one.at.y <= 0 or foot.y < TOP or foot.y > END:
		return true
	return foot.y * ONE < _side(LEFT, foot.x) or foot.y * ONE < _side(RIGHT, foot.x)


static func _side(side: Array[Vector2i], x: int) -> int: ## The row where it is at that column.
	var way: Vector2i = side[1] - side[0]
	return Gen4Fixed.ratio(Gen4Fixed.times(way.y * ONE, (x - side[0].x) * ONE), way.x * ONE) + side[0].y * ONE


func _fall(one: Player) -> void: ## `ov96_02219030`
	one.stagger = 0
	if one.hitter == NOBODY:
		one.points = maxi(one.points - 10, 0)
		_did(one, Gen4AthleticsRun.Did.IMPEDED)
	else:
		_win(teams[one.hitter], 10)
		one.hitter = NOBODY
	_did(one, Gen4AthleticsRun.Did.FELL)
	_did(one, Gen4AthleticsRun.Did.FAILED)
	one.enter(State.FELL)
	one.steps = OUT_FOR


func _win(one: Player, points: int) -> void:
	one.points = mini(one.points + points, MOST)
	_did(one, Gen4AthleticsRun.Did.SCORED)


func _breathe(one: Player) -> void: ## `ov96_02217FD0`
	for index: int in TEAM:
		var mon: Mon = one.mons[index]
		if index != one.now:
			mon.strength += RESTS
		elif one.rest > 0:
			one.rest -= 1
			if one.rest == 0:
				mon.strength = RESTED
				one.stay()
		elif mon.strength <= 0:
			one.rest = RESTS_FOR
			one.jumps = false
			one.dashes = false
			_did(one, Gen4AthleticsRun.Did.FAILED)
		mon.strength = mini(mon.strength, mon.most)


# --- Pushing ----------------------------------------------------------------------------------------------------------------

func _meet() -> void: ## `ov96_02217E7C`
	for index: int in TEAMS:
		var one: Player = teams[index]
		if not one.can_be_met() or one.pause > 0:
			continue
		for further: int in range(index + 1, TEAMS):
			var other: Player = teams[further]
			if not other.can_be_met() or not touch(one, other):
				continue
			if not one.pushed:
				one.met.erase(further)
			if not one.met.has(further) and _knock(one, other):
				one.met.append(further)


static func touch(one: Player, other: Player) -> bool: ## `ov96_02218598`
	if absi(one.height - other.height) > NEAR:
		return false
	var reach: int = one.mon().girth + other.mon().girth + DASH_REACH * (int(one.state == State.DASHES) + int(other.state == State.DASHES))
	return Gen4Fixed.length(one.circle() - other.circle()) <= reach * ONE


func _knock(one: Player, other: Player) -> bool:
	var way: Vector2i = one.at - other.at
	if way == Vector2i.ZERO:
		way.x = (_luck.next() & 63) - 32
		way.y = (_luck.next() & 63) - 32
	way = Gen4Fixed.unit(way)
	var is_hit: bool = _push(one, other, way)
	is_hit = _push(other, one, -way) or is_hit
	var answers: Array[State] = [_answer(one), _answer(other)]
	_take(one, answers[0])
	_take(other, answers[1])
	return is_hit


func _push(one: Player, by: Player, way: Vector2i) -> bool: ## `ov96_022178A0`
	if one.state == State.DROPS:
		return false
	var force: int = NUDGE
	if by.state == State.DASHES:
		force = by.mon().force * 3
		_strike(one, by, Blow.DASH, by.mon().hurts * 2)
	elif by.state == State.DROPS:
		force = by.mon().drop
		_strike(one, by, Blow.JUMP, by.mon().drop)
	else:
		by.faces = Gen4Athlete.facing(way)
		bumped = true
		if one.hitter == NOBODY:
			_blame(one, by)
	one.speed = (one.speed + Gen4Fixed.scaled(way, force)).clamp(-Vector2i.ONE * FASTEST, Vector2i.ONE * FASTEST)
	one.pushed = true
	one.hit_in = by.state
	return true


func _strike(one: Player, by: Player, blow: Blow, hurts: int) -> void:
	_win(by, int(blow))
	_did(by, Gen4AthleticsRun.Did.TACKLED)
	one.pause = PAUSE
	by.pause = PAUSE
	one.mon().strength = maxi(one.mon().strength - hurts, 0)
	_blame(one, by)
	if one.blow != Blow.JUMP:
		one.blow = blow
	one.blow_by = by.team
	one.blow_for = PAUSE


func _blame(one: Player, by: Player) -> void: ## Whoever pushed the one that pushes it has the points.
	one.hitter = by.team if by.hitter == NOBODY or by.hitter == one.team else by.hitter


static func _answer(one: Player) -> State: ## `ov96_02217E08`: what a blow makes it do, which is nothing new for [constant State.NONE].
	if not one.pushed or one.state == State.DROPS:
		return State.NONE
	if one.hit_in in [State.DASHES, State.DROPS]:
		return State.STAGGERS
	if one.state == State.DASHES:
		return State.RECOVERS
	return State.WALKS if one.state in [State.AIMS, State.RECOVERS, State.CROUCHES, State.LANDS] else State.NONE


static func _take(one: Player, answer: State) -> void: ## `ov96_02217DC8`
	if answer == State.NONE:
		return
	one.enter(answer)
	if answer == State.RECOVERS:
		one.steps = 1
	elif answer == State.STAGGERS:
		one.stagger = maxi((ONE - Gen4Fixed.ratio(one.mon().strength, one.mon().most)) * 10 - 3, 0) / ONE


# --- The rivals --------------------------------------------------------------------------------------------------------------

func _think(rival: Rival, one: Player) -> void: ## `ov96_0221A400`
	if one.changes():
		return
	if rival.leaves:
		if one.can_act():
			one.target = WAY_OUT[one.team] * ONE
			if Gen4Fixed.length((one.foot() - WAY_OUT[one.team]) * ONE) <= DOOR_REACH:
				_start_change(one)
				rival.leaves = false
		return
	if rival.chases:
		var prey: Player = teams[rival.prey]
		rival.chases = prey.state != State.FELL and not prey.changes() and not one.pushed
		one.target = (prey if rival.chases else one).at / ONE * ONE
	rival.wait = maxi(rival.wait - 1, 0)
	if rival.wait > 0:
		return
	rival.looks -= 1
	if rival.looks > 0:
		return
	rival.looks = LOOKS_EVERY
	if one.can_act():
		_decide(rival, one)
		rival.leaves = _is_tired(one)


func _decide(rival: Rival, one: Player) -> void: ## `ov96_0221A08C`
	var near: int = 0
	var further: bool = false
	var best: int = 0
	var goal: Player = teams[0]
	for other: Player in teams:
		var far: int = Gen4Fixed.length(one.at - other.at)
		if other == one or far > FAR_RIVAL:
			continue
		var worth: int = 2 * int(Gen4Athlete.facing(other.at - one.at) == one.faces) + int(far <= NEAR_RIVAL)
		near += int(far <= NEAR_RIVAL)
		further = further or far > NEAR_RIVAL
		if worth > best:
			best = worth
			goal = other
	if _chance() < DASH_ODDS[best]:
		_aim(one, goal.at / ONE)
		rival.wait = AFTER_DASH
		return
	if _chance() < JUMP_ODDS[near] + JUMP_MORE * int(further):
		one.jumps = true
		rival.wait = AFTER_JUMP
		return
	var luck: int = _chance()
	if luck < CHASE_ODDS:
		var wants_weakest: bool = _chance() < WEAKEST_ODDS
		if not rival.chases:
			_choose_prey(rival, one, wants_weakest)
		return
	rival.wait = AFTER_WALK
	if luck >= WAIT_ODDS:
		var x: int = _luck.next() % WANDERS.size.x
		one.target = (WANDERS.position + Vector2i(x, _luck.next() % WANDERS.size.y)) * ONE


func _chance() -> int:
	return _luck.next() % 100


func _choose_prey(rival: Rival, one: Player, wants_weakest: bool) -> void:
	var best: int = NOBODY
	var before: int = NOBODY
	for other: Player in teams: ## With nobody chosen the original looks past its teams, and what lies there forbids it: it chases no more.
		if other == one or other.state in [State.FELL, State.RETURNS] or rival.prey == NOBODY or teams[rival.prey].changes():
			continue
		if best == NOBODY or other.mon().strength / ONE < teams[best].mon().strength / ONE:
			before = best
			best = other.team
	rival.prey = best if wants_weakest else before
	rival.chases = rival.prey != NOBODY
	if rival.chases:
		rival.wait = 0


func _is_tired(one: Player) -> bool: ## `ov96_0221A3AC`
	var luck: int = _chance()
	var left: int = Gen4Fixed.ratio(one.mon().strength, one.mon().most) * 100 / ONE
	for row: Vector2i in TIRES:
		if left < row.x:
			return luck < row.y
	return false
