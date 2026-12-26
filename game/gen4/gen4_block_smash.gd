class_name Gen4BlockSmash
extends RefCounted

## The rules of Block Smash, apart from how it looks: a pile of ten blocks that has to be broken again and again, by one
## Pokémon at a time, while the others get their breath back. The opponents' three teams strike at piles that are not
## seen. In whole pixels and steps throughout (`asm/overlay_96.s`, from `ov96_02209130`).

const TIME: int = 900
const FULL_PILE: int = 10
const MOST: int = 200
const BLOCK_LIFE: int = 100
const SPLITS_AT := Vector2i(20, 60) ## The life up to which a block crumbles, and up to which it is split.
const PILE_AT := Vector2i(120, 168) ## Where the lowest block lies; each lies 4 above the one below it.
const FALLS_EVERY: int = 3
const GRAVITY: int = 20
const MARKS: Array[Vector2i] = [Vector2i(-12, -12), Vector2i(2, -13), Vector2i(-16, -4), Vector2i(-2, -4)] ## Where a block's weak point may be, of which it is up to
const MARK_IN := Vector2i(16, 12) ## this much to the right and below.
const WEAK: Array[Array] = [[Rect2i(-1, -2, 2, 4), Rect2i(-2, -1, 4, 2)], [Rect2i(-2, -2, 4, 4), Rect2i(-3, -1, 6, 2)], [Rect2i(-3, -2, 6, 4), Rect2i(-2, -3, 4, 6)]] ## What counts as the weak point, by skill.
const TOP: Vector2i = Vector2i(-18, 12) ## The rows of a block that can be struck,
const TOP_LEFT: int = -30 ## the left end of the lowest,
const TOP_WIDE: int = 46
const SLOPE := Vector2i(14, 30) ## and how far to the right it leans, for how many rows.
const BUTTON := Rect2i(0, 8, 64, 24) ## What calls the next one, as a stroke upwards does.
const STROKE := Rect2i(96, 72, 81, 81) ## Where one may begin,
const STROKE_UP: int = 32
const STROKE_FOR: int = 10
const CRITICAL: int = 160
const EAGER: int = 150
const STRAIN: int = 30 ## What a blow at the weak point adds to the zeal,
const ZEAL: int = 100
const ZEAL_FOR: int = 90
const CALMS_EVERY: int = 2
const SPENT: int = 10 ## and the strength that is left after it, as the zeal lost with a change.
const STRIKES_FOR: int = 10
const AGAIN_FROM: int = 2 ## Steps after which one may strike again before it has finished,
const COSTS: Array[int] = [0, 4, 4, 4, 3, 3, 3, 2, 2, 2] ## which costs strength, the less the later.
const CHANGES_FOR: int = 26
const FILLS_FOR: int = 42
const WAKES_AT: int = 8
const RESTS := Vector2i(30, 5) ## Every so many steps, so much, on the bench,
const BREATHES := Vector2i(60, 8) ## and on the floor.
const BITS: int = 16
const BITS_OF_BLOCK: int = 4
const MOTION: int = 11 ## Bits of a count of steps.
const HURRY: int = 4 ## An opponent's steps between two blows, and up to 2 more.
const AIMS: Array[int] = [4, 8, 16] ## In a hundred, by skill: that an opponent finds the weak point.
const GIVES_WAY: Array[Vector2i] = [Vector2i(5, 85), Vector2i(10, 75), Vector2i(15, 10), Vector2i(20, 10), Vector2i(30, 0)] ## In a hundred, below what strength: that it calls the next one,
const HOLDS_ON: Array[Vector2i] = [Vector2i(90, -50), Vector2i(80, -20), Vector2i(70, -10)] ## less so from what zeal.
const PRESSES: Array[Vector2i] = [Vector2i(100, 100), Vector2i(40, 100), Vector2i(20, 100), Vector2i(8, 80), Vector2i(0, 60)] ## That it strikes again at once, by strength,
const PRESSES_MORE: Array[Vector2i] = [Vector2i(100, 100), Vector2i(90, 60), Vector2i(80, 20), Vector2i(70, 10)] ## and by zeal.

enum State { READY, STRIKES, TIRED, CHANGES, FILLS } ## FILLS for an opponent only.
enum Blow { NONE, HELD, BROKE, BROKE_ALL } ## What the player's last step did to the pile.


class Mon:
	var power: int
	var most: int
	var strength: int
	var skill: int


class Team:
	var mons: Array[Mon] = []
	var now: int = 0
	var state: State = State.READY
	var counter: int = 0
	var zeal: int = 0
	var eager: bool = false
	var calms: int = 0
	var clock: int = 0
	var broken: int = 0
	## The rest is an opponent's.
	var life: int = BLOCK_LIFE
	var due: int = 0
	var again: int = -1 ## Steps since its last blow, for as long as they count.
	var aimed: bool = false


	func mon() -> Mon:
		return mons[now]


	func spend() -> void: ## `ov96_0220C7FC`
		eager = false
		calms = 0
		zeal = 0
		mon().strength = SPENT


	func calm() -> void: ## `ov96_0220C680`
		if eager:
			calms += 1
			if calms >= ZEAL_FOR:
				spend()
		elif zeal > 0:
			calms += 1
			if calms >= CALMS_EVERY:
				calms = 0
				zeal -= 1


	func strain(critical: bool) -> void: ## `ov96_0220C714`
		zeal = mini(zeal + STRAIN * int(critical), ZEAL)
		if zeal == ZEAL:
			eager = true
			calms = 0


	func rest() -> void: ## `ov96_0220D2AC`
		for index: int in mons.size():
			var pace: Vector2i = BREATHES if index == now else RESTS
			if clock > 0 and clock % pace.x == 0 and mons[index].strength < mons[index].most:
				mons[index].strength = mini(mons[index].strength + pace.y, mons[index].most)
		clock = (clock + 1) % (1 << MOTION)


	func tire(steps: int) -> bool: ## `ov96_0220D33C`: whether nothing is left.
		mon().strength = maxi(mon().strength - COSTS[steps], 0)
		return mon().strength == 0


	func change() -> void:
		zeal = maxi(zeal - SPENT, 0)
		if eager:
			spend()
		now = (now + 1) % mons.size()


	func enter(next: State) -> void:
		state = next
		counter = 0


class Block:
	var at := PILE_AT
	var pace: int = 0
	var falls: bool = false
	var kind: int = 0 ## Which of MARKS.
	var mark := Vector2i.ZERO
	var life: int = 0


class Bit:
	var flies: bool = false
	var at := Vector2i.ZERO
	var pace := Vector2i.ZERO ## In 4096ths.


var random: Gen3Random
var luck: Gen3Random ## The other generator the original draws from, `MTRandom`.
var clock: int = TIME
var teams: Array[Team] = [] ## The player's first.
var blocks: Array[Block] = []
var bits: Array[Bit] = []
var pile: int = 0
var filling: bool = true
var blow: Blow = Blow.NONE
var struck := Vector2i.ZERO ## Where,
var weak: bool = false ## and whether that was the weak point.
var pitch: int = 0 ## Of the sound of a block that is cracked.
var landed: bool = false ## Whether the pile has just been filled,
var dropped: bool = false ## or another block let fall.
var called: int = 0 ## 1 if the button has just called the next one, -1 if it could not.
var is_open: bool = false ## Whether the button could.
var events: Array[Vector3i] = [] ## The team, its Pokémon and what it did, a [enum Gen4AthleticsRun.Did].
var _wait: int = 0
var _pen := Gen4Pad.NO_TOUCH
var _stroke: Vector3i = Vector3i(0, 0, -1) ## The rows where it began and is, and for how many steps; none below 0.


func _init(from: Gen3Random, others: Gen3Random) -> void:
	random = from
	luck = others
	for index: int in FULL_PILE:
		blocks.append(Block.new())
	for index: int in BITS:
		bits.append(Bit.new())


func add(numbers: PackedByteArray, stars: Vector3i) -> void: ## One of the twelve, by its stars in power, stamina and skill, with a table of what they mean.
	if teams.is_empty() or teams[-1].mons.size() == Gen4Athletics.TEAM:
		teams.append(Team.new())
	var out := Mon.new()
	out.power = numbers.decode_u32(stars.x * 4)
	out.most = numbers.decode_u32(20 + stars.y * 4)
	out.strength = out.most
	out.skill = numbers.decode_u32(40 + stars.z * 4)
	teams[-1].mons.append(out)


func step() -> void: ## `ov96_022091B4`: what goes on by itself,
	events.clear()
	fill()
	_step_player()
	for index: int in range(1, teams.size()):
		_step_foe(index)


func obey(pen: Vector2i) -> void: ## and what the player does in the same step.
	var pressed: bool = pen != Gen4Pad.NO_TOUCH and _pen == Gen4Pad.NO_TOUCH
	_pen = pen
	blow = Blow.NONE
	called = 0
	var hits: bool = pressed and not filling and _is_struck(pen)
	_follow(pen, pressed, hits)
	var one: Team = teams[0]
	is_open = can_change()
	if hits and (one.state == State.READY or one.state == State.STRIKES and one.counter >= AGAIN_FROM):
		_strike(pen)
	clock = maxi(clock - 1, 0)


func can_change() -> bool:
	return teams[0].state == State.READY or teams[0].state == State.STRIKES


# --- The pile ----------------------------------------------------------------------------------------------------------

func fill() -> void: ## `ov96_0220A840`; the first time before the count.
	landed = false
	dropped = false
	if filling:
		_let_fall()
	elif pile == 0:
		filling = true
	for bit: Bit in bits:
		if bit.flies:
			_fly(bit)


func _let_fall() -> void: ## `ov96_0220AD64`
	if pile == FULL_PILE:
		if not blocks.any(func(block: Block) -> bool: return block.falls):
			landed = true
			filling = false
	else:
		_wait += 1
		if _wait >= FALLS_EVERY:
			_wait = 0
			dropped = true
			_drop(blocks[pile])
			pile += 1
	for index: int in blocks.size():
		var block: Block = blocks[index]
		if block.falls:
			block.pace += GRAVITY
			block.at.y += block.pace
			var floor_at: int = PILE_AT.y - index * 4
			if block.at.y >= floor_at:
				block.at.y = floor_at
				block.falls = false


func _drop(block: Block) -> void: ## `ov96_0220AED4`
	block.life = BLOCK_LIFE
	block.at = Vector2i(PILE_AT.x, 0)
	block.pace = 0
	block.falls = true
	var kind: int = _luck() % (MARKS.size() - 1)
	block.kind = kind + int(kind >= block.kind) ## Not where it was the last time.
	block.mark.x = MARKS[block.kind].x + _luck() % MARK_IN.x
	block.mark.y = MARKS[block.kind].y + _luck() % MARK_IN.y


func _is_struck(pen: Vector2i) -> bool: ## `ov96_0220A910`
	if pile == 0:
		return false
	var at: Vector2i = pen - blocks[pile - 1].at
	if at.y < TOP.x or at.y > TOP.y:
		return false
	var past: int = (at.x - TOP_LEFT) * SLOPE.y - (TOP.y - at.y) * SLOPE.x ## Its sides lean to the right.
	return past >= 0 and past <= TOP_WIDE * SLOPE.y


func _is_weak(pen: Vector2i) -> bool: ## `ov96_0220B0A4`
	var block: Block = blocks[pile - 1]
	return WEAK[teams[0].mon().skill].any(func(area: Rect2i) -> bool: return area.has_point(pen - block.at - block.mark))


func _strike(pen: Vector2i) -> void: ## `ov96_0220AAEC`
	var one: Team = teams[0]
	weak = _is_weak(pen)
	var force: int = one.mon().power
	if one.eager:
		force += EAGER
	elif weak:
		force += CRITICAL
	struck = pen
	blow = Blow.HELD
	while pile > 0 and force > 0:
		var block: Block = blocks[pile - 1]
		block.life -= force
		if block.life > 0:
			break
		blow = Blow.BROKE
		pile -= 1
		one.broken = mini(one.broken + 1, MOST)
		_break(block.at)
		_tell(0, Gen4AthleticsRun.Did.SCORED)
		force = -block.life
	if blow == Blow.HELD and blocks[pile - 1].life > SPLITS_AT.x and blocks[pile - 1].life <= SPLITS_AT.y:
		pitch = random.next()
	elif pile == 0:
		blow = Blow.BROKE_ALL
	_be_done()


func _be_done() -> void: ## `ov96_0220B634`
	var one: Team = teams[0]
	if one.state == State.STRIKES and one.tire(one.counter):
		_drop_out(0)
		return
	if not one.eager:
		one.strain(weak)
	_tell(0, Gen4AthleticsRun.Did.TACKLED)
	one.enter(State.STRIKES)


func _drop_out(team: int) -> void:
	_tell(team, Gen4AthleticsRun.Did.FAILED)
	teams[team].clock = 0
	teams[team].enter(State.TIRED)


func _break(at: Vector2i) -> void: ## `ov96_0220B1D8`; two are drawn for every one that is used.
	var left: int = BITS_OF_BLOCK
	for index: int in bits.size():
		var bit: Bit = bits[index]
		if bit.flies:
			continue
		bit.flies = true
		bit.at = at
		_luck()
		bit.pace.x = (_luck() % 8 + 4) * (4096 if index % 2 == 0 else -4096)
		_luck()
		bit.pace.y = (_luck() % 8 + 8) * 4096
		left -= 1
		if left == 0:
			return


func _fly(bit: Bit) -> void: ## `ov96_0220B2D4`
	bit.at += Vector2i(bit.pace.x >> 12, -(bit.pace.y >> 12))
	bit.pace = Vector2i(bit.pace.x * 4 / 3, bit.pace.y - 4)
	bit.flies = bit.at.x >= 0 and bit.at.x <= 256


func _luck() -> int:
	return luck.next()


# --- The player's three --------------------------------------------------------------------------------------------------

func _step_player() -> void: ## `ov96_0220B528`
	var one: Team = teams[0]
	one.counter += 1
	match one.state:
		State.STRIKES:
			if one.counter >= STRIKES_FOR:
				one.enter(State.READY)
		State.TIRED:
			if one.mon().strength >= WAKES_AT:
				one.enter(State.READY)
		State.CHANGES:
			if one.counter >= CHANGES_FOR:
				one.enter(State.READY)
	if not filling and one.state != State.CHANGES:
		one.calm()
	one.rest()


func _follow(pen: Vector2i, pressed: bool, hits: bool) -> void: ## `ov96_0220A298`
	if pressed:
		if hits or STROKE.has_point(pen):
			_stroke = Vector3i(pen.y, pen.y, 1)
	elif _stroke.z >= 0:
		if pen == Gen4Pad.NO_TOUCH:
			if _stroke.x - _stroke.y >= STROKE_UP and can_change():
				_change()
			_stroke.z = -1
		else:
			_stroke = Vector3i(_stroke.x, pen.y, _stroke.z + 1)
			if _stroke.z >= STROKE_FOR:
				_stroke.z = -1
	if pressed and BUTTON.has_point(pen):
		called = 1 if can_change() else -1
		if can_change():
			_change()


func _change() -> void:
	_tell(0, Gen4AthleticsRun.Did.SWITCHED)
	teams[0].change()
	teams[0].enter(State.CHANGES)


# --- The opponents -------------------------------------------------------------------------------------------------------

func _step_foe(team: int) -> void: ## `ov96_0220CA28`
	var one: Team = teams[team]
	one.aimed = false
	one.counter += 1
	match one.state:
		State.READY:
			if one.counter >= one.due:
				_act(team)
				one.counter = 0
				one.due = HURRY + _luck() % 3
			if one.again >= 0:
				one.again += 1
				if one.again >= STRIKES_FOR:
					one.again = -1
		State.CHANGES, State.FILLS:
			if one.counter >= (CHANGES_FOR if one.state == State.CHANGES else FILLS_FOR):
				one.enter(State.READY)
		State.TIRED:
			if one.mon().strength >= WAKES_AT:
				one.enter(State.READY)
	if one.state != State.FILLS:
		one.calm()
	one.rest()


func _act(team: int) -> void: ## `ov96_0220CAC4`
	var one: Team = teams[team]
	var way: int = _luck() % 100
	if way < _below(GIVES_WAY, one.mon().strength) + _from(HOLDS_ON, one.zeal):
		one.spend()
		_tell(team, Gen4AthleticsRun.Did.SWITCHED)
		one.change()
		one.enter(State.CHANGES)
		return
	one.aimed = _luck() % 100 < AIMS[one.mon().skill]
	if one.again < 0 or one.again >= AGAIN_FROM and _luck() % 100 < _from(PRESSES, one.mon().strength) + _from(PRESSES_MORE, one.zeal):
		_strike_unseen(team)


func _strike_unseen(team: int) -> void: ## `ov96_0220CE04`
	var one: Team = teams[team]
	var before: int = one.broken
	one.life -= one.mon().power + CRITICAL * int(one.aimed)
	while one.life <= 0:
		one.life += BLOCK_LIFE
		one.broken += 1
		_tell(team, Gen4AthleticsRun.Did.SCORED)
	if not one.eager:
		if one.again >= 0 and one.tire(one.again):
			_drop_out(team)
			return
		one.strain(one.aimed)
	if one.broken > before and one.broken % FULL_PILE == 0:
		one.enter(State.FILLS)
	one.again = 0
	_tell(team, Gen4AthleticsRun.Did.TACKLED)


func _tell(team: int, did: Gen4AthleticsRun.Did) -> void:
	events.append(Vector3i(team, teams[team].now, did))


static func _below(rows: Array[Vector2i], value: int) -> int:
	for row: Vector2i in rows:
		if value < row.x:
			return row.y
	return 0


static func _from(rows: Array[Vector2i], value: int) -> int:
	for row: Vector2i in rows:
		if value >= row.x:
			return row.y
	return 0
