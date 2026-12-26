class_name Gen4HurdleDash
extends RefCounted

## Hurdle Dash (`ov96_021FA34C` and those after it): each Pokémon runs its own lane, and the pen makes one jump. A
## jump close before a hurdle makes it faster, and so does one onto a hurdle it comes down on. Those without a star
## for jumps dig under them. A hurdle is in a cell of the lane, and is seen by its row of both screens as one field.

const LANES: int = 3
const LENGTH: int = 4096 ## Pixels to run,
const STOP: int = 4224 ## and where one comes to rest.
const CELL: int = 8
const CELLS: int = 512
const AHEAD: int = 336 ## Pixels before a runner where a hurdle comes into sight,
const APPEARS: int = -8 ## its row then,
const GONE: int = 520 ## the one where it is out of it,
const ROW: int = 392 ## and the runners'.
const HURDLES: int = 4 ## In sight of a lane at once.
const DEEP: int = 16
const SOON: int = 24 ## Rows before a hurdle where a jump makes one faster.
const DASHES: int = 4 ## They count so far; a fall takes them all.
const DASH: float = 1.0
const SLOW: float = 0.5
const FALLS_FOR: int = 30
const TURNS_EVERY: int = 4
const DUST_EVERY: Array[int] = [8, 6, 6, 6, 4] ## Steps, by dashes;
const DUST_FALLEN: int = 24
const DUST_ASIDE: int = 3 ## Pixels at most.
const AGAIN_AT: int = 3 ## Step of a jump where one that follows another begins,
const AGAIN: int = 5 ## and steps before the end of the first where the pen can ask for it.
const PATHS: int = 9 ## Heights in a row of the table; rows by stars, first of the way up, then down.
const STARS: int = 5
const LUCK: Array[Vector2i] = [Vector2i(10, 50), Vector2i(20, 50), Vector2i(30, 60), Vector2i(20, 70), Vector2i(30, 70), Vector2i(40, 80)] ## Of an opponent at a hurdle, in 100: below the first it gets faster, below the other it falls.
const ADDRESS: int = 0x02262626
const BEHIND: Array[int] = [0x5544, 0x50, ADDRESS, ADDRESS, 0xDDBBB, 0xDDBBB, 0xDDBBB, 0xDDB00] ## The words before those of its hurdles.
enum State { RUNNING, JUMPING, FALLEN, LEAVING, STOPPED }
enum Part { UP, OVER, DOWN }
enum Did { JUMPED, DUG, ROSE, LANDED, DASHED, FELLED, FELL, JUMPED_ON, ARRIVED, DUSTED }

var elapsed: int = 0
var clock: int = 0 ## Stands still once the three have arrived.
var runners: Array[Runner] = [] ## Of the player's team, then the opponents'.
var events: Array[Array] = [] ## Of this step: a [enum Did], whose, and which hurdle, how many dashes, whether a jump makes it faster, or how far aside.
var _course: PackedByteArray
var _heights: PackedByteArray
var _numbers: PackedByteArray
var _random: Gen3Random


class Hurdle:
	var row: int = GONE
	var stands: bool = false


class Runner:
	var far: int = 0
	var pace := Vector2.ZERO ## Pixels a step, and the part of one that is left: a vector's numbers are as short as the cartridge's.
	var limits: Vector2 ## The most it has by itself, and what it gains each step.
	var dashes: int = 0
	var arrived: int = -1 ## The step it did.
	var state: State = State.RUNNING
	var steps: int = 0 ## Of a fall or this part of a jump.
	var cell: int = 0 ## Of the last hurdle it met, or had come into sight.
	var went: int = 0 ## Pixels this step.
	var dust: int = 0 ## Steps since the last.
	var luck := Vector2i.ZERO
	var jump: int ## Its stars.
	var lasts: Vector2i ## Steps up or down, and over a hurdle.
	var part: Part = Part.UP
	var up: int = 0
	var size: float = 1.0
	var asked: int = 0 ## Touches while it comes down,
	var again: bool = false ## the first of them soon enough.
	var body: int
	var girth: int
	var hurdles: Array[Hurdle] = []
	var next: int = 0

	func hasten() -> void:
		if arrived < 0 and state != State.FALLEN and dashes == 0 and pace.x < limits.x:
			pace.x = minf(pace.x + limits.y, limits.x)

	func run() -> void:
		pace.y += pace.x
		went = int(pace.y)
		pace.y -= went
		far += went

	func dash() -> int: ## How many that makes, 0 if there were as many before.
		if dashes == DASHES:
			return 0
		dashes += 1
		pace.x = limits.x + DASH
		return dashes

	func digs() -> bool:
		return jump == 0


func _init(random: Gen3Random, course: PackedByteArray, heights: PackedByteArray, numbers: PackedByteArray) -> void:
	_random = random
	_course = course
	_heights = heights
	_numbers = numbers


func add(speed: int, skill: int, jump: int, body: int = 0, girth: int = 0) -> void: ## Its stars; the first three have a lane to be seen.
	var one := Runner.new()
	one.limits = Vector2(_number(3, speed) / 10.0, _number(2, skill) / 100.0)
	one.jump = jump
	one.body = body
	one.girth = girth
	one.lasts = Vector2i(_number(0, jump), _number(1, jump))
	if runners.size() < LANES:
		one.pace.x = 1.0
		for index: int in HURDLES:
			one.hurdles.append(Hurdle.new())
	else:
		one.luck = LUCK[_random.next() % LUCK.size()]
	runners.append(one)


func _number(row: int, stars: int) -> int:
	return _numbers.decode_s32((row * STARS + stars) * 4)


func step(lane: int = -1) -> void: ## [param lane] is the one the pen has just come down on.
	events.clear()
	elapsed += 1
	clock += int(not arrived())
	for index: int in runners.size():
		runners[index].hasten()
		if index < LANES:
			_step_own(index, index == lane)
		else:
			_step_rival(index)


func arrived() -> bool:
	return runners.slice(0, LANES).all(func(one: Runner) -> bool: return one.arrived >= 0)


func stopped() -> bool:
	return runners.slice(0, LANES).all(func(one: Runner) -> bool: return one.state == State.STOPPED)


func time(index: int) -> int: ## `ov96_021F9380`: of one that has not arrived, what it would be at its usual pace.
	var one: Runner = runners[index]
	return one.arrived if one.arrived >= 0 else elapsed + ceili((LENGTH - one.far) / maxf(one.pace.x, one.limits.x))


func score(team: int) -> int: ## Its three times, cut to tenths of a second.
	var steps: int = time(team * LANES) + time(team * LANES + 1) + time(team * LANES + 2)
	return steps / 30 * 30 + steps % 30 * 10 / 30 * 30 / 10


func ranks() -> Array: ## From 1, by who has arrived first, then by who is farthest.
	return runners.map(func(one: Runner) -> int: return 1 + runners.filter(func(other: Runner) -> bool: return _leads(other, one)).size())


static func _leads(one: Runner, other: Runner) -> bool:
	if one.arrived >= 0 and other.arrived >= 0:
		return one.arrived < other.arrived
	return one.arrived >= 0 or other.arrived < 0 and one.far > other.far


func _has_hurdle(lane: int, cell: int) -> bool:
	return cell >= 0 and cell < CELLS and _course[lane * CELLS + cell] != 0


# --- The player's --------------------------------------------------------------------------------------------------

func _step_own(index: int, touched: bool) -> void:
	var one: Runner = runners[index]
	if touched and one.arrived < 0:
		_ask(index, one)
	one.run()
	_dust(index, one)
	_raise(index, one)
	for hurdle: Hurdle in one.hurdles:
		hurdle.row = mini(hurdle.row + one.went, GONE)
	match one.state:
		State.RUNNING:
			one.again = false
			one.asked = 0
		State.JUMPING:
			one.steps += 1
			_jump(index, one)
		State.FALLEN:
			one.steps += 1
			if one.steps > FALLS_FOR:
				one.steps = 0
				one.state = State.RUNNING
	if one.arrived >= 0:
		_leave(one)
		return
	if one.state != State.JUMPING or one.again and one.asked == 1:
		_meet(index, one)
	if one.far >= LENGTH:
		one.arrived = elapsed
		events.append([Did.ARRIVED, index])


func _dust(index: int, one: Runner) -> void: ## `ov96_021FB6C8`
	if one.state == State.JUMPING or one.arrived >= 0:
		return
	one.dust += 1
	if one.dust >= (DUST_FALLEN if one.state == State.FALLEN else DUST_EVERY[one.dashes]):
		one.dust = 0
		events.append([Did.DUSTED, index, _random.next() % (2 * DUST_ASIDE + 1) - DUST_ASIDE])


func _raise(lane: int, one: Runner) -> void: ## `ov96_021FC0FC`: the next hurdle comes into sight.
	var cell: int = (one.far + AHEAD) / CELL - 1
	if cell > one.cell and _has_hurdle(lane, cell):
		one.cell = cell
		one.hurdles[one.next].row = APPEARS + (one.far + AHEAD) % CELL
		one.hurdles[one.next].stands = true
		one.next = (one.next + 1) % HURDLES


func _ask(index: int, one: Runner) -> void:
	if one.state == State.JUMPING and one.part == Part.DOWN and not one.digs():
		one.again = true
		one.asked += 1
	if one.state != State.RUNNING:
		return
	one.state = State.JUMPING
	one.part = Part.UP
	one.steps = 0
	if one.digs():
		events.append([Did.DUG, index])
		return
	var reach: int = ROW - one.girth
	var soon: bool = one.hurdles.any(func(hurdle: Hurdle) -> bool: return hurdle.stands and reach >= hurdle.row and reach - SOON < hurdle.row)
	events.append([Did.JUMPED, index, soon])
	if soon:
		events.append([Did.DASHED, index, one.dash()])


func _jump(index: int, one: Runner) -> void: ## `ov96_021FA83C`
	if one.part != Part.OVER:
		var row: int = one.jump + STARS * int(one.part == Part.DOWN)
		one.up = _heights.decode_s8(row * PATHS + one.steps - 1)
		var shrunk: int = one.steps - 1 if one.part == Part.UP else one.lasts.x - one.steps + 1
		one.size = 1.0 - shrunk / 10.0 if one.digs() else 1.0 + maxi(one.up, 0) / 50.0
	match one.part:
		Part.UP:
			if one.steps >= one.lasts.x:
				one.part = Part.OVER
				one.steps = 0
		Part.OVER:
			if one.steps >= one.lasts.y:
				one.part = Part.DOWN
				one.steps = 0
				if one.digs():
					events.append([Did.ROSE, index])
		Part.DOWN:
			if one.steps >= one.lasts.x:
				one.state = State.RUNNING
				one.steps = 0
				one.up = 0
				one.size = 1.0
				one.again = false
				one.asked = 0
				if not one.digs():
					events.append([Did.LANDED, index])
			elif one.steps < one.lasts.x - AGAIN:
				one.again = false


func _leave(one: Runner) -> void:
	if one.state != State.LEAVING and one.state != State.JUMPING:
		one.state = State.LEAVING if one.state == State.RUNNING else one.state
		return
	one.dashes = 0
	one.pace = Vector2(1.0, 0.0)
	if one.far >= STOP:
		one.pace.x = 0.0
		one.state = State.STOPPED


func _meet(index: int, one: Runner) -> void:
	for slot: int in HURDLES:
		var hurdle: Hurdle = one.hurdles[slot]
		if not hurdle.stands or hurdle.row < ROW - one.body - one.girth or hurdle.row - DEEP > ROW - one.body + one.girth:
			continue
		hurdle.stands = false
		events.append([Did.FELLED, index, slot])
		if one.again and one.asked == 1:
			one.part = Part.UP
			one.steps = AGAIN_AT
			events.append([Did.JUMPED_ON, index])
			events.append([Did.DASHED, index, one.dash()])
		else:
			one.pace.x = SLOW
			one.dashes = 0
			one.state = State.FALLEN
			events.append([Did.FELL, index])
		one.again = false
		one.asked = 0


# --- The opponents' --------------------------------------------------------------------------------------------------

## They run on when they have arrived, and `ov96_021FC164` does not mind the end of a lane: they meet the hurdles of the
## next one, and after the last whatever is not 0 behind it. That is the cells the player's three had last, then the
## heap's next block, with the hurdles of the first lane.
func _meets(at: int) -> bool:
	if at < _course.size():
		return _course[at] != 0
	at -= _course.size()
	var word: int = at / 4 - LANES
	var kept: int = ADDRESS
	if word < 0:
		kept = runners[at / 4].cell
	elif word < BEHIND.size():
		kept = BEHIND[word]
	elif (word + 1) % 4 < 2: # In sight, two addresses, standing.
		var hurdle: Hurdle = runners[0].hurdles[(word - BEHIND.size()) / 4 % HURDLES]
		kept = int(hurdle.row < GONE if word % 4 == 0 else hurdle.stands)
	return kept >> at % 4 * 8 & 0xFF != 0


func _step_rival(index: int) -> void: ## `ov96_021FBA3C`
	var one: Runner = runners[index]
	var cell: int = one.far / CELL
	if one.state == State.FALLEN:
		one.steps -= 1
		if one.steps == 0:
			one.state = State.RUNNING
	elif cell != one.cell and _meets(index % LANES * CELLS + cell):
		one.cell = cell
		var drawn: int = _random.next() % 100
		if drawn < one.luck.x:
			events.append([Did.DASHED, index, one.dash()])
		elif drawn < one.luck.y:
			one.state = State.FALLEN
			one.steps = FALLS_FOR
			one.dashes = 0
			one.pace.x = SLOW
			events.append([Did.FELL, index])
		if drawn < one.luck.x or drawn >= one.luck.y:
			events.append([Did.JUMPED, index])
	one.run()
	if one.arrived < 0 and one.far >= LENGTH:
		one.arrived = elapsed
		events.append([Did.ARRIVED, index])
