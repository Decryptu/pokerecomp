class_name Gen4TradeBall
extends RefCounted

## The ways a ball goes in a trade, each a task of its scene's file, played a step at a time on the page's
## [signal Gen4ScenePage.stepped] until [member busy] is false again.

const NOISE: StringName = &"SEQ_SE_DP_KON"
const PULL: int = 1920
const FLOOR: int = -16384
const SPINS: Dictionary = {1: 176, 3: 80} ## Gained at a bounce.
const REST: int = 30
const HIGHEST: int = 77824
const STRUCK: int = -45056
const DEGREE: int = 0x10000 / 360
const WHIRL: int = 0x1000
const ORBIT: Dictionary = {"angle": 55408, "pace": 62800, "wide": 75776, "high": 101376, "far": 2048, "small": 512, "steps": 12, "roll": 0x300}
const NEAR_END := Vector3i(0, -717312, 925696)
const FAR_END := Vector3i(0, 4025344, -1818624)
const HOME_END := Vector3i(0, -799232, 823296)
const LINGER: int = 9


class Ease extends RefCounted: ## A number on its way to another.
	var now: int
	var _by: int = 0
	var _goal: int = 0
	var _left: int = 0


	func _init(from: int = 0) -> void:
		now = from


	func start(goal: int, steps: int, at_once: bool = false) -> void:
		_goal = goal
		_left = steps
		_by = (goal - now) / steps
		if at_once:
			now += _by


	func tick() -> int:
		if _left > 0:
			_left -= 1
			now = now + _by if _left > 0 else _goal
		return now


var busy: bool = false
var bounces: int = 0
var whirling: bool = false
var _page: Gen4ScenePage
var _view: Gen4TradeView
var _centre := Vector3i.ZERO
var _angle: int = 0
var _pace := Ease.new()
var _wide := Ease.new()
var _high := Ease.new() ## Or deep, in the tube.
var _size := Ease.new()
var _axes: Array[Ease] = [Ease.new(), Ease.new(), Ease.new()]


func _init(page: Gen4ScenePage, view: Gen4TradeView) -> void:
	_page = page
	_view = view


func bounce() -> void: ## `BallBounceState_Task`
	busy = true
	bounces = 0
	var speed: int = 12128
	var spin: int = 0
	var rested: int = 0
	while rested <= REST:
		if rested == 0:
			_view.at.y += speed
			var falling: bool = speed < 0
			speed -= PULL
			if falling and _view.at.y <= FLOOR:
				_view.at.y = FLOOR
				speed = -(speed * 44 / 100)
				_page.sound(NOISE)
				bounces += 1
				spin += int(SPINS.get(bounces, 0))
				rested = int(speed < 4000)
		_view.turned += Vector3i(spin, 0, -spin)
		_view.at += Vector3i(spin, 0, spin) * 5
		if rested > 0:
			spin -= 14
			rested += 1
		await _page.stepped
	busy = false


func appear(from: int, to: int, steps: int) -> void: ## `ModelFadeState_Task`
	for index: int in range(1, steps + 1):
		_view.solid = from + (to - from) * index / steps
		await _page.stepped


# --- In the tube ----------------------------------------------------------------------------------------------------

func leave_tube() -> void: ## `BallPathState_EntryTask` and `_ExitTask`: round its mouth, and up out of sight.
	busy = true
	_centre = _view.at
	_angle = 0
	_pace = Ease.new(16384)
	_pace.start(3328, 30, true)
	_wide = Ease.new()
	_wide.start(167936, 30, true)
	_high = Ease.new()
	_high.start(81920, 30, true)
	_view.shown = true
	await _drift(29, (-32768 - _view.at.y) / 30)
	_wide.start(0x4000, 60, true)
	_high.start(0x4000, 60, true)
	_axes[0].start(-0x800, 30)
	await _drift(1, (-32768 - _centre.y) / 30)
	var speed: int = 0
	while _view.in_view():
		speed += 512
		await _drift(1, speed)
	_view.shown = false
	busy = false


func rise_in_tube() -> void: ## `BallPathState_StartReturn` and the five tasks after it.
	busy = true
	var by: int = (-69632 + 524288) / 20
	_view.at.y = -524288 + by
	_wide.start(0, 20, true)
	_high.start(0, 20, true)
	_axes[1].start(-_pace.now, 30)
	_axes[2].start(0x100, 50)
	_view.shown = true
	await _drift(20, by)
	await _drift(111, 0)
	await _drift(53, (-239616 - _view.at.y) / 53)
	await _drift(2, 0)
	await _drift(1, 0x20000)
	while _view.in_view():
		await _drift(1, 0x20000)
	busy = false


func _drift(steps: int, by: int) -> void: ## `BallPathState_Tick`
	for index: int in steps:
		_angle += _pace.tick()
		var way: Vector2i = _way()
		_view.at = Vector3i(_centre.x + NdsFixed.times(way.x, _wide.tick()), _view.at.y + by, _centre.z + NdsFixed.times(way.y, _high.tick()))
		_view.turned += Vector3i(_axes[0].tick(), _pace.now + _axes[1].tick(), _axes[2].tick())
		await _page.stepped


func _way() -> Vector2i: ## In whole degrees, as the cartridge's own table is.
	var turn: int = (_angle & 0xFFFF) / DEGREE % 360 * 0xFFFF / 360
	return Vector2i(NdsFixed.cosine(turn), NdsFixed.sine(turn))


# --- Across the sky -------------------------------------------------------------------------------------------------

func fly_off(change: Callable) -> void: ## `BallOrbitState_Task`. [param change] gives the other screen the models.
	busy = true
	_begin_orbit(NEAR_END, ORBIT["wide"], ORBIT["high"], NdsFixed.ONE)
	_orbit(1)
	await _fly(60, (FAR_END - NEAR_END) / 60, 1, false, change)
	_wide.start(ORBIT["far"], ORBIT["steps"])
	_high.start(ORBIT["far"], ORBIT["steps"])
	_size.start(ORBIT["small"], ORBIT["steps"])
	await _fly(ORBIT["steps"], Vector3i.ZERO, 1, false, change)
	await _go()


func fly_in(change: Callable) -> void: ## `BallArrivalPathState_Task`
	busy = true
	_begin_orbit(FAR_END, ORBIT["far"], ORBIT["far"], ORBIT["small"])
	_wide.start(ORBIT["wide"], ORBIT["steps"])
	_high.start(ORBIT["high"], ORBIT["steps"])
	_size.start(NdsFixed.ONE, ORBIT["steps"])
	_orbit(-1)
	await _fly(6, Vector3i.ZERO, -1, false, change)
	await _fly(70, (HOME_END - FAR_END) / 70, -1, true, change)
	await _go()


func _begin_orbit(centre: Vector3i, wide: int, high: int, size: int) -> void:
	_centre = centre
	_angle = ORBIT["angle"]
	_wide = Ease.new(wide)
	_high = Ease.new(high)
	_size = Ease.new(size)
	_view.turned = Vector3i(0x2000, 0xE000, 0)
	_view.shown = true


func _orbit(way: int) -> void: ## `BallOrbitState_Tick`, and `BallArrivalPathState_Tick` the other way round.
	var across: Vector2i = _way()
	_angle += way * int(ORBIT["pace"])
	_view.size = _size.tick()
	_view.turned.x += way * int(ORBIT["roll"])
	_view.at = _centre + Vector3i(NdsFixed.times(across.x, _wide.tick()), NdsFixed.times(across.y, _high.tick()), 0)


func _fly(steps: int, by: Vector3i, way: int, seen: bool, change: Callable) -> void: ## Once [param seen] it leaves the screen, and comes back on the other.
	var gone: bool = by == Vector3i.ZERO
	for index: int in steps:
		if seen and not gone and not _view.in_view():
			gone = true
			change.call()
		else:
			_centre += by
			_orbit(way)
			seen = seen or _view.in_view()
		await _page.stepped


func _go() -> void:
	_view.shown = false
	for index: int in LINGER:
		await _page.stepped
	busy = false


# --- Down to its Pokémon ----------------------------------------------------------------------------------------------

func whirl() -> void: ## Until [member whirling] is false.
	whirling = true
	while whirling:
		_view.turned.y += WHIRL
		await _page.stepped


func lower(to: int, steps: int) -> void: ## `ModelSlideState_Task`
	busy = true
	var by: int = (to - _view.at.y) / steps
	for index: int in steps:
		_view.at.y += by
		await _page.stepped
	_view.at.y = to
	busy = false


func strike(struck: Callable) -> void: ## `BallOpenState_Task`: it comes out of the air, falls, and flies up again as [param struck] is called.
	busy = true
	_pace = Ease.new(WHIRL)
	_view.shown = true
	for index: int in 21:
		_view.solid = Gen4TradeView.SOLID * mini(index + 1, 20) / 20
		await _spin()
	await _spin()
	_pace.start(384, 30)
	for index: int in 11:
		await _spin()
	var speed: int = 0
	while _view.at.y + speed >= STRUCK:
		_view.at.y += speed
		speed -= PULL
		await _spin()
	_view.at.y += speed
	speed = PULL - speed
	_page.sound(NOISE)
	struck.call()
	while _view.at.y < HIGHEST:
		await _spin()
		_view.at.y = mini(_view.at.y + speed, HIGHEST)
	busy = false


func _spin() -> void:
	_view.turned.y += _pace.tick()
	await _page.stepped
