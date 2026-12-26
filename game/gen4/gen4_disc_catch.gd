class_name Gen4DiscCatch
extends RefCounted

## Disc Catch (`ov96_0220F03C` and what it calls): the twelve Pokémon of four teams on one stage, which push each
## other about and jump at the discs that come over the sea. Where they are and go is in [Gen4Fixed] vectors of the
## stage's screen, all else in its pixels.

const TEAM: int = 3
const TEAMS: int = 4
const STARS: int = 5
const NUMBERS: int = 7 ## Member with a row by stars for each of [enum Number].
enum Number { HALF, RISE, PUSH, PACE } ## Half a jump's steps; how fast it rises; tenths of a pixel a bump pushes the other, and a step goes.
enum State { JUMPING = 1, STANDING, AWAY, BACK }
enum Disc { NONE, COMING, PASSING, CAUGHT } ## CAUGHT and those after it: over which part of the stage.
enum Did { JUMPED, STUCK, FELL, RETURNED, THROWN, CAUGHT, ROSE }
const STAGE := Rect2i(8, 8, 240, 172) ## Whoever stands outside falls.
const AWAY_FOR: int = 90
const ASKED_FOR: int = 10 ## Steps a jump is asked for, whether it can be or not.
const TAP: int = 5 ## Steps the pen is down at most for a jump.
const NEAR: int = 8 ## The pen moves none that is so close.
const PIXEL: int = Gen4Fixed.ONE
const REACH: int = 80 * PIXEL
const HIGHEST: int = 0x18000 ## Of a jump.
const FASTEST: int = 8 * PIXEL ## A bump pushes nobody faster along either axis.
const LIGHT := Vector2i(6, 5) ## What a small one is pushed more.
const DRAG: int = 0xCCD
const RESIST: int = 100 ## The part of its push that one that goes somewhere slows itself by.

const DISCS: int = 2
const SEA: int = 288 ## How far a disc flies before it is over the stage,
const FAR: int = 480 ## and until it is past it,
const PAST: int = 48 ## and gone.
const LANES: int = 15
const SHOWN_FOR: int = 20 ## Steps a caught one's points stand there.
const RADIUS: int = 14
const PHASES: Array[int] = [55, 40, 20, 0] ## Seconds left until which each lasts.
const PAUSE: int = 30 ## Before a disc in the first and third.
const SPEED: int = 4
const PARTS: Array[int] = [9, 15, 20] ## Rows of tiles where the next part of the stage begins,
const STAIRS: Array[int] = [8, 5, 2] ## and how many of its columns at either side reach up into the three before.
const POINTS: Array[int] = [1, 2, 3, 5]
const MOST: int = 200

const WANDER: int = 90 ## Steps a rival keeps to a place,
const DECIDE: int = 20 ## and between two looks at the discs.
const ROWS: Array[Vector2i] = [Vector2i(3, 5), Vector2i(7, 6), Vector2i(15, 6)] ## The place's row of tiles for each of the three: the least, and how many.
const LOOKS: int = 56 ## A disc closer than this is followed,
const JUMPS: int = 16 ## and jumped at when closer than this,
const CHANCES: Array[int] = [3, 6, 36] ## so many times in a hundred.
const AHEAD: int = 20 ## A team so far before the average does not jump.

var mons: Array[Dictionary] = []
var discs: Array[Dictionary] = []
var scores: Array[int] = [0, 0, 0, 0]
var events: Array[Array] = [] ## Of this step: a [enum Did], whose or which disc, and who caught it.
var _random: Gen3Random
var _pause: int = 0
var _picked: int = -1
var _last: int = 0 ## The one picked last, whose order ends with each step.
var _held: int = 0
var _pen := Vector2i.ZERO
var _met: Dictionary = {} ## Pairs that bumped on the last step.


func _init(random: Gen3Random) -> void:
	_random = random
	for index: int in DISCS:
		discs.append({"state": Disc.NONE, "at": Vector2i.ZERO, "lane": 0, "speed": SPEED, "for": 0, "team": 0})


## [param home] is on the ground, [param rises] how high over it the middle of the picture and that of the circle
## with [param girth] are; [param stars] are those of jump, power and speed.
func add(home: Vector2i, rises: Vector2i, girth: int, small: bool, numbers: PackedByteArray, stars: Vector3i) -> void:
	var index: int = mons.size()
	var at: Vector2i = (home - Vector2i(0, rises.x)) * PIXEL
	mons.append({
		"home": at, "at": at, "target": at, "way": Vector2i.ZERO, "faces": Gen4Athlete.Way.DOWN, "speed": Vector2i.ZERO, "bumped": false, "sent": false, "astray": false,
		"state": State.STANDING, "wait": 0, "asked": 0, "air": -1, "middle": rises.x, "circle": rises.y, "girth": girth, "small": small, "jump": stars.x,
		"half": _number(numbers, Number.HALF, stars.x), "rise": _number(numbers, Number.RISE, stars.x),
		"push": _number(numbers, Number.PUSH, stars.y) * PIXEL / 10, "pace": _number(numbers, Number.PACE, stars.z) * PIXEL / 10,
		"goal": Vector2i.ZERO, "toward": 0, "wander": 2 * (index / TEAM) + 8 * (index % TEAM), "decide": 2 * (index / TEAM) + 8 * (index % TEAM), "follows": -1, "chases": false,
	})
	if index >= TEAM:
		_wander(index)


static func _number(numbers: PackedByteArray, kind: Number, stars: int) -> int:
	return numbers.decode_s32((kind * STARS + stars) * 4)


func ground(index: int) -> Vector2i:
	return _spot(mons[index]) + Vector2i(0, mons[index]["middle"])


static func _spot(mon: Dictionary) -> Vector2i: ## In pixels, over the edge before the first as well.
	return Vector2i(mon["at"].x >> 12, mon["at"].y >> 12)


func active(index: int) -> bool:
	return int(mons[index]["state"]) <= State.STANDING


func step(seconds: int, at: Vector2i = Gen4Pad.NO_TOUCH, touched: bool = false) -> void: ## [param seconds] left, and where the pen is.
	events.clear()
	for index: int in range(TEAM, mons.size()):
		_think(index)
		if index % TEAM == 0:
			mons[index]["sent"] = false
	_throw(seconds)
	for index: int in DISCS:
		_fly(index)
	_take_pen(at, touched)
	for index: int in mons.size():
		_live(index)
	_bump_all()


# --- The pen -------------------------------------------------------------------------------------------------------

func _take_pen(at: Vector2i, touched: bool) -> void: ## `ov96_0220F8C8`
	mons[_last]["sent"] = false
	if touched:
		_held = 1
		_pen = at
		_picked = _nearest(at)
		_last = _picked if _picked >= 0 else _last
	elif at != Gen4Pad.NO_TOUCH:
		_held += 1
		_pen = at
		if _picked >= 0:
			_lead(at)
	elif _picked >= 0:
		if mons[_picked]["state"] == State.STANDING and _nearest(_pen) == _picked and _held <= TAP:
			_jump(_picked)
		_picked = -1


func _lead(at: Vector2i) -> void:
	var mon: Dictionary = mons[_picked]
	var off: Vector2i = (at - _spot(mon)).abs()
	if mon["state"] == State.AWAY:
		_picked = -1
	elif off.x > NEAR or off.y > NEAR:
		_send(mon, at)
		mon["astray"] = not STAGE.has_point(at + Vector2i(0, mon["middle"]))


func _nearest(at: Vector2i) -> int:
	var out: int = -1
	var least: int = REACH
	for index: int in TEAM:
		var far: int = Gen4Fixed.length(mons[index]["at"] - at * PIXEL)
		if far < least:
			least = far
			out = index
	return out


func _send(mon: Dictionary, to: Vector2i) -> void:
	mon["target"] = to * PIXEL
	mon["sent"] = true


func _jump(index: int) -> void: ## `ov96_0220D630`
	var mon: Dictionary = mons[index]
	mon["asked"] = ASKED_FOR
	if int(mon["jump"]) > 0:
		mon["state"] = State.JUMPING
		mon["wait"] = int(mon["half"]) * 2
		events.append([Did.JUMPED, index])


# --- The Pokémon ---------------------------------------------------------------------------------------------------

func _live(index: int) -> void: ## `ov96_0220D9A4`
	var mon: Dictionary = mons[index]
	match mon["state"]:
		State.BACK:
			mon["state"] = State.STANDING
		State.AWAY:
			mon["wait"] -= 1
			if int(mon["wait"]) == 0:
				mon.merge({"at": mon["home"], "target": mon["home"], "speed": Vector2i.ZERO, "bumped": false, "faces": Gen4Athlete.Way.DOWN, "state": State.BACK}, true)
				events.append([Did.RETURNED, index])
		State.STANDING:
			_move(mon)
			if not STAGE.has_point(ground(index)):
				mon.merge({"state": State.AWAY, "wait": AWAY_FOR}, true)
				events.append([Did.FELL, index, mon["astray"]])
				mon["astray"] = false
		State.JUMPING:
			mon["wait"] -= 1
			if int(mon["wait"]) == 0:
				mon["state"] = State.STANDING
			_move(mon)
	_rise(index)


func _rise(index: int) -> void: ## A jump as it is seen, `ov96_0220DEAC`: one that is still asked for as the last ends begins at once.
	var mon: Dictionary = mons[index]
	var asked: bool = int(mon["asked"]) > 0
	mon["asked"] = maxi(int(mon["asked"]) - 1, 0)
	if mon["state"] == State.AWAY:
		return
	if int(mon["jump"]) == 0:
		if asked:
			events.append([Did.STUCK, index, int(mon["air"]) < 0])
		mon["air"] = 0 if asked else -1
		return
	if int(mon["air"]) >= 0:
		mon["air"] = int(mon["air"]) + 1 if int(mon["air"]) < int(mon["half"]) * 2 else -1
	if asked and int(mon["air"]) < 0:
		mon["air"] = 0
		events.append([Did.ROSE, index])


func _move(mon: Dictionary) -> void: ## `ov96_0220D744`
	var off: Vector2i = mon["target"] - mon["at"]
	if mon["bumped"]:
		var slowed: Vector2i = Gen4Fixed.scaled(Gen4Fixed.unit(mon["speed"]), DRAG).abs()
		if mon["sent"]:
			slowed += Gen4Fixed.scaled(mon["way"], int(mon["push"]) / RESIST).abs()
		mon["speed"] = Vector2i(_slowed(mon["speed"].x, slowed.x), _slowed(mon["speed"].y, slowed.y))
		mon["at"] += mon["speed"]
		mon["target"] = mon["at"]
		mon["bumped"] = mon["speed"] != Vector2i.ZERO
	if off == Vector2i.ZERO or mon["bumped"]:
		return
	mon["way"] = Gen4Fixed.unit(off)
	mon["faces"] = Gen4Athlete.facing(off)
	mon["at"] += off if Gen4Fixed.length(off) <= int(mon["pace"]) else Gen4Fixed.scaled(mon["way"], mon["pace"])


static func _slowed(speed: int, by: int) -> int: ## `ov96_0220E890`
	return 0 if absi(speed) < by else speed - signi(speed) * by


func _bump_all() -> void: ## `ov96_0220F710`: as long as two touch, they push each other on every other step.
	var met: Dictionary = {}
	for one: int in mons.size():
		for other: int in range(one + 1, mons.size()):
			var pair := Vector2i(one, other)
			if active(one) and active(other) and _touch(mons[one], mons[other]) and not _met.has(pair):
				met[pair] = true
				_bump(mons[one], mons[other])
	_met = met


func _touch(one: Dictionary, other: Dictionary) -> bool:
	return Gen4Fixed.length(_circle(one) - _circle(other)) <= (int(one["girth"]) + int(other["girth"])) * PIXEL


func _circle(mon: Dictionary) -> Vector2i:
	return mon["at"] + Vector2i(0, int(mon["middle"]) - int(mon["circle"])) * PIXEL


func _bump(one: Dictionary, other: Dictionary) -> void:
	var apart: Vector2i = Gen4Fixed.unit(one["at"] - other["at"])
	one["speed"] = _pushed(Gen4Fixed.scaled(apart, _force(other, one)) + one["way"])
	other["speed"] = _pushed(-(Gen4Fixed.scaled(apart, _force(one, other)) + other["way"]))
	other["faces"] = Gen4Athlete.facing(apart)
	one["bumped"] = true
	other["bumped"] = true


static func _force(by: Dictionary, on: Dictionary) -> int:
	return int(by["push"]) * LIGHT.x / LIGHT.y if on["small"] else int(by["push"])


static func _pushed(speed: Vector2i) -> Vector2i:
	return speed.clamp(-Vector2i.ONE * FASTEST, Vector2i.ONE * FASTEST)


## `ov96_0220E8C0`: pixels over the ground, and how much larger it is seen there.
func lift(index: int) -> Dictionary:
	var mon: Dictionary = mons[index]
	if int(mon["air"]) <= 0:
		return {"up": 0, "scale": 1.0}
	var half: int = mon["half"]
	var off: int = int(mon["air"]) - half
	var up: int = mini((half * half - off * off) * (int(mon["rise"]) * PIXEL / 10), HIGHEST)
	return {"up": (up + PIXEL - 1) / PIXEL, "scale": 1.0 if up == 0 else 1.0 + (up + PIXEL * 4) / 100 / float(PIXEL)}


# --- The discs -----------------------------------------------------------------------------------------------------

func _throw(seconds: int) -> void: ## `ov96_02210030`
	if _pause > 0:
		_pause -= 1
		return
	var phase: int = 0
	while PHASES[phase] > seconds:
		phase += 1
	_pause = PAUSE if phase % 2 == 0 else 0
	var speed: int = SPEED if phase < PHASES.size() - 1 else SPEED * (_random.next() % 2 + 1)
	for index: int in (1 if phase == 0 else DISCS):
		if discs[index]["state"] == Disc.NONE:
			discs[index].merge({"state": Disc.COMING, "at": Vector2i.ZERO, "lane": _random.next() % LANES, "speed": speed, "for": 0}, true)
			events.append([Did.THROWN, index])
			return


static func across(y: int, lane: int) -> int: ## `ov96_0220E6DC`
	return 128 + y * (lane - LANES / 2) * 38 / 1000 + (roundi(sin(deg_to_rad(y * 2)) * PIXEL) >> 10)


func _fly(index: int) -> void: ## `ov96_0220FE38`
	var disc: Dictionary = discs[index]
	match disc["state"]:
		Disc.NONE:
			pass
		Disc.COMING:
			if _is_caught(index, disc):
				return
			if disc["at"].y >= FAR:
				disc["state"] = Disc.PASSING
				disc["for"] = 0
				return
			var y: int = disc["at"].y + int(disc["speed"])
			disc["at"] = Vector2i(across(y, disc["lane"]), y)
		Disc.PASSING:
			disc["for"] += disc["speed"]
			disc["at"] = Vector2i(across(FAR + int(disc["for"]), disc["lane"]), FAR + int(disc["for"]))
			if int(disc["for"]) >= PAST:
				disc["state"] = Disc.NONE
		_:
			disc["for"] += 1
			if int(disc["for"]) >= SHOWN_FOR:
				disc["state"] = Disc.NONE


func _is_caught(index: int, disc: Dictionary) -> bool: ## `ov96_0220FBEC`
	if disc["at"].y < SEA:
		return false
	var over: Vector2i = disc["at"] - Vector2i(0, SEA)
	for who: int in mons.size():
		if mons[who]["state"] == State.JUMPING and Vector2(ground(who)).distance_to(over) <= int(mons[who]["girth"]) + RADIUS:
			var worth: int = part(ground(who))
			var team: int = who / TEAM
			disc.merge({"state": Disc.CAUGHT + worth, "for": 0, "team": team}, true)
			scores[team] = mini(scores[team] + POINTS[worth], MOST)
			events.append([Did.CAUGHT, index, who])
			return true
	return false


static func part(at: Vector2i) -> int: ## Of the stage, by what a disc is worth there (`ov96_0220FD28`).
	var tile: Vector2i = at / 8
	for index: int in PARTS.size():
		if tile.y < PARTS[index]:
			var before: int = PARTS[index] - 1 - tile.y
			return index + int(before < STAIRS.size() and (tile.x < STAIRS[before] or tile.x > 31 - STAIRS[before]))
	return PARTS.size()


# --- The rivals ----------------------------------------------------------------------------------------------------

func _think(index: int) -> void: ## `ov96_02210AE0`
	var mon: Dictionary = mons[index]
	if not active(index):
		return
	mon["wander"] -= 1
	if int(mon["wander"]) == 0:
		_wander(index)
		mon["wander"] = WANDER
	mon["decide"] -= 1
	if int(mon["decide"]) == 0:
		_decide(mon)
		mon["decide"] = DECIDE
	if int(mon["follows"]) < 0 or not _sees(mon, mon["follows"], JUMPS):
		return
	var average: int = scores.reduce(func(sum: int, one: int) -> int: return sum + one, 0) / TEAMS
	var drawn: int = _random.next() % 100
	## The game takes the score of the team before for its own.
	if average + AHEAD >= scores[index / TEAM - 1] and drawn < CHANCES[index % TEAM]:
		_jump(index)


func _wander(index: int) -> void: ## `ov96_0221090C`
	var mon: Dictionary = mons[index]
	var rows: Vector2i = ROWS[index % TEAM]
	var y: int = (rows.x + _random.next() % rows.y) * 8
	mon["goal"] = Vector2i(int(mon["home"].x) / PIXEL + (_random.next() % 5 - 2) * 8, y)
	mon["follows"] = -1
	mon["chases"] = false


func _decide(mon: Dictionary) -> void: ## `ov96_022109D8`
	if not mon["chases"]:
		mon["toward"] = mon["goal"].x
		for index: int in DISCS:
			if discs[index]["state"] != Disc.NONE and _sees(mon, index, LOOKS):
				mon["follows"] = index
				mon["chases"] = true
	elif discs[mon["follows"]]["state"] != Disc.NONE:
		mon["toward"] = across(int(mon["goal"].y) + SEA, discs[mon["follows"]]["lane"])
	else:
		mon["follows"] = -1
		mon["chases"] = false
	_send(mon, Vector2i(mon["toward"], mon["goal"].y))


func _sees(mon: Dictionary, index: int, within: int) -> bool: ## `ov96_02210BD0`
	var disc: Dictionary = discs[index]
	return disc["state"] != Disc.PASSING and disc["at"].y >= SEA and _spot(mon).distance_to(disc["at"] - Vector2i(0, SEA)) <= int(mon["girth"]) + within
