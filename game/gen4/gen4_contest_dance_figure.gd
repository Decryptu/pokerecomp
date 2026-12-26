class_name Gen4ContestDanceFigure
extends RefCounted
## One contestant on the dance round's stage (`ov17_0224A0FC`): it sways with the song, jumps and leans with its steps, and moves on
## to its next place.

const Way := Gen4ContestDance.Way
const FINE: int = 0x100 ## Parts of a pixel.
const PLACES: Array[Vector3i] = [Vector3i(128, 96, -0x200), Vector3i(48, 40, -0x280), Vector3i(128, 40, -0x280), Vector3i(208, 40, -0x280)] ## `Unk_ov17_022546F4`, the leader's first.
const BACK: int = -0x280
const FRONT: int = -0x200
const SMALLEST: int = 0xC0 ## Of 256, at the back.
const NOD: int = 0x20 ## How far those at the back come forward, twice in two beats.
const SWAY: int = 3 ## Pixels.
const REACH: int = 16 ## Pixels a step goes, twice as many the last.
const LEAN: int = 65536 / 360 * 5
const LEAP: int = 0x500
const OUT_PART: int = 30 ## Of 100, how much of a step's time it takes to get there.
const SMALL: int = 40 ## Of 100, how large the others' steps are.
const MOST_GROWTH: int = 100
const FEET: int = 40 ## Under the middle of a picture.
const LAYER_GAP: int = 100 ## In depth.
const HOPS: int = 2
const HOP_FALL: int = 0x200
const SHIVER := Vector3i(50, 4, 6) ## Degrees a step, pixels, and how many steps after the first turn.
const OFF_LEFT := Vector2i(-80, -100) ## Where who comes last leaves to, and where it comes back from.
const OFF_RIGHT := Vector2i(356, 80)

var who: int
var figure: Gen4DressUpFigure
var at := Vector2i.ZERO
var depth: int = BACK
var place: int = 0
var jumps: bool = true ## Those without feet do not.
var busy: bool = false ## On its way somewhere.
var swaying: bool = false
var shadow: Gen4Sprite
var _steps: Array[Way] = []
var _step: Dictionary = {}
var _how := Vector3i.ZERO ## Of the latest step: how large, the last one or not, the score.
var _airborne: bool = false
var _angle: int = 0 ## Of the sway, in degrees.
var _held: int = 0 ## Where a step stopped it.
var _catching: bool = true ## Until the song has come to where it was held.
var _new: bool = true
var _ending: bool = false
var _still: bool = false ## No more swaying.
var _nods: bool = true
var _rising: bool = false


func _init(stage: Gen4Stage, data: GameData, photo: Gen4ContestPhoto, contestant: int, in_place: int) -> void:
	who = contestant
	place = in_place
	jumps = not Gen4ContestDanceFigure.footless(photo.mon["species"])
	figure = Gen4DressUpFigure.new(stage, data, photo)
	at = Vector2i(PLACES[place].x, PLACES[place].y + figure.lower)
	depth = PLACES[place].z
	if place > 0:
		_step_back()
	show()


static func footless(species: int) -> bool: ## Diglett and Dugtrio.
	return species in [50, 51]


func _step_back() -> void:
	figure.bare = true
	figure.deepen(-LAYER_GAP)


func _step_forward() -> void:
	figure.bare = false
	figure.deepen(LAYER_GAP)


func size() -> int: ## Of 256 (`ov17_0224B06C`).
	return SMALLEST + (depth - BACK) * (FINE - SMALLEST) / (FRONT - BACK)


func show() -> void:
	figure.at = at
	figure.size = size() / float(FINE)
	figure.settle()
	if shadow == null:
		return
	if not _airborne:
		shadow.position.y = at.y + (FEET - figure.lower) * size() / FINE
	shadow.position.x = at.x
	shadow.scale = Vector2.ONE * ((100 * size() / FINE) / 100.0)


# --- Swaying ---------------------------------------------------------------------------------------------------

func sway() -> void: ## `ov17_0224BC68`
	swaying = true
	_catching = true
	_new = true
	_ending = false
	_still = false
	_nods = place > 0
	_rising = false
	_held = 0
	_angle = 0


func stop_swaying() -> void: ## `ov17_0224E584`: with the end of a beat.
	_ending = true


func rests() -> bool: ## Where its place is, neither nearer nor farther.
	return not swaying or not _nods


func upright() -> bool: ## In the middle of its place.
	return not swaying or _still


func step_sway(clock: int, beat: int) -> void: ## `ov17_0224BE50`
	if not swaying:
		return
	if _nods:
		_nod(clock * Gen4ContestDance.FINE % beat, beat)
	var before: int = _angle
	_angle = (clock * Gen4ContestDance.FINE % (beat * 2)) * 360 / (beat * 2)
	if not _step.is_empty() or _still:
		return
	if _new:
		_new = false
		before = _angle
	if _catching:
		var reached: int = before + _angle if before > _angle else _angle
		if not (_held == _angle or before <= _held and _held <= reached or _held <= _angle and before > _angle):
			return
		_catching = false
	if _ending and (_angle == 0 or before > _angle):
		_ending = false
		_still = true
		_held = 0
	at.x = int(cos(deg_to_rad(_angle)) * SWAY) + PLACES[place].x - SWAY


func _nod(time: int, beat: int) -> void: ## `ov17_0224BE64`
	var rose: bool = _rising
	var far: int = time * (NOD * FINE) / (beat / 2)
	_rising = time < beat / 2
	if not _rising:
		far = NOD * FINE * 2 - far
	var now: int = BACK * FINE + far
	if _ending and (far == 0 or not rose and _rising):
		now = BACK * FINE
		_nods = false
	depth = now / FINE


# --- Steps -----------------------------------------------------------------------------------------------------

func take(step: Gen4ContestDance.Step, score: int) -> void: ## `ov17_0224B528`
	_steps.append(step.way)
	_how = Vector3i(100 if step.place == 0 else SMALL, int(step.last), score)


func dancing() -> bool:
	return not _steps.is_empty()


func step_dance(beat: int) -> void: ## `ov17_0224B5F0`
	if _steps.is_empty():
		return
	if _step.is_empty():
		if not _catching:
			_held = _angle
		_step = {"from": at, "off": Vector2i.ZERO, "turn": 0, "back": false}
	var way: Way = _steps[0]
	var time: int = beat / Gen4ContestDance.FINE - 1
	var done: bool = false
	if way == Way.UP and jumps:
		done = _jump(time)
	else:
		done = _lean(way, time)
	var share: int = _how.x + mini(2 * _how.z, MOST_GROWTH)
	var off: Vector2i = _step["off"]
	at = (Vector2i(_step["from"]) * FINE + off * share / 100) / FINE
	if done:
		_steps.pop_front()
		_step = {}
		_catching = true
		_ending = false


func _jump(time: int) -> bool: ## `ov17_0224B7BC`
	var times: int = 1 + _how.y
	if not _step.has("speed"):
		_step["speed"] = -LEAP * times
		_airborne = true
	var off: int = _step["off"].y + _step["speed"]
	_step["speed"] += LEAP / (time / 2) * times
	_step["off"].y = mini(off, 0)
	_airborne = off < 0
	return off >= 0


func _lean(way: Way, time: int) -> bool: ## `ov17_0224B8D0`, `ov17_0224BA50`: there and back again.
	var times: int = 1 + _how.y
	var sign: int = -1 if way in [Way.UP, Way.LEFT] else 1
	var there: int = time * OUT_PART / 100
	var pace: int = (-1 if _step["back"] else 1) * times
	var part: int = time - there if _step["back"] else there
	var far: int = (_step["off"].x + _step["off"].y) * sign + REACH * FINE / part * pace
	if way in [Way.LEFT, Way.RIGHT]:
		_step["turn"] += LEAN * FINE / part * pace * sign
	var done: bool = _step["back"] and far <= 0
	if not _step["back"] and far >= REACH * FINE * times:
		far = REACH * FINE * times
		_step["back"] = true
	if done:
		far = 0
		_step["turn"] = 0
	_step["off"] = (Vector2i(sign, 0) if way in [Way.LEFT, Way.RIGHT] else Vector2i(0, sign)) * far
	figure.turn = int(_step["turn"]) / FINE
	return done


# --- Moving ----------------------------------------------------------------------------------------------------

func greet(page: Gen4ContestPage) -> void: ## `ov17_0224C6B0`: two hops, or a shiver.
	busy = true
	var home: Vector2i = at
	if jumps:
		await _hop(page, home)
	else:
		await _shiver(page, home)
	at = home
	_airborne = false
	show()
	await page.wait()
	busy = false


func _hop(page: Gen4ContestPage, home: Vector2i) -> void:
	for hop: int in HOPS:
		_airborne = true
		var y: int = home.y * FINE
		var speed: int = LEAP
		while y != home.y * FINE or speed == LEAP:
			y = mini(y - speed, home.y * FINE)
			speed -= HOP_FALL
			at.y = y / FINE
			show()
			await page.wait()


func _shiver(page: Gen4ContestPage, home: Vector2i) -> void:
	var degrees: int = 0
	var after: int = 0
	while after < SHIVER.z:
		at.x = home.x + int(sin(deg_to_rad(degrees)) * SHIVER.y)
		degrees += SHIVER.x
		after += int(degrees >= 360)
		if after == SHIVER.z:
			at.x = home.x
		show()
		await page.wait()


func move_on(page: Gen4ContestPage, to: int, time: int) -> void: ## `ov17_0224E1F4`: to place [param to], who led by way of the screen's edges.
	busy = true
	swaying = false
	await page.wait()
	var now: Vector3i = Vector3i(at.x, at.y, depth) * FINE
	var from: Vector3i = PLACES[place] * FINE
	var goal := Vector3i(PLACES[to].x, PLACES[to].y + figure.lower, PLACES[to].z)
	if place == 1 or place == 0:
		var edge: int = OFF_LEFT.x if to == 0 else OFF_RIGHT.x
		await _glide(page, now, Vector3i((edge * FINE - from.x) / (time / 2), 0, 0), time / 2 - 1)
		if to == 0:
			_step_forward()
		else:
			_step_back()
		var start := Vector3i(OFF_LEFT.y if to == 0 else goal.x + OFF_RIGHT.y, goal.y, goal.z) * FINE
		var left: int = time - time / 2 - 1
		_put(start)
		await page.wait()
		await _glide(page, start, (goal * FINE - start) / left, left)
	else:
		await _glide(page, now, (PLACES[to] * FINE - from) / time, time - 1, goal.x * FINE)
	place = to
	_put(goal * FINE)
	await page.wait()
	busy = false


func _glide(page: Gen4ContestPage, from: Vector3i, by: Vector3i, steps: int, least: int = -Gen4Surface.SIZE.x * FINE) -> void:
	for step: int in range(1, steps + 1):
		_put((from + by * step).max(Vector3i(least, 0, BACK * FINE)))
		await page.wait()


func _put(fine: Vector3i) -> void:
	at = Vector2i(fine.x, fine.y) / FINE
	depth = fine.z / FINE
	show()
