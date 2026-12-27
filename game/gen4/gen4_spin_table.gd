class_name Gen4SpinTable
extends RefCounted ## The turning table of the spin trade with an egg for each of its two players (`ov109_021D29CC` to `021D3990`). What moves is a task of its own, on the page's [signal Gen4RoutinePage.stepped]; places and degrees are counted in 4096ths.

enum Member { EGG, TABLE, SHADOW = 5, ARROW, ARROW_MOVES = 11 }
enum Part { EGG, SHADOW, ARROW }
const ARCHIVE: StringName = &"guru2"
const PLANE: int = 1
const ONE: int = NdsFixed.ONE
const TURN: int = 360 * ONE
const SEATS: Array[int] = [90 * ONE, 270 * ONE] ## The player's own is the near one.
const LEAN: int = -72 ## Degrees the table's picture is ahead of it.
const PRIZE: int = 180 ## Degrees of the table that hold a Berry,
const PRIZE_EDGE := Vector2i(-4, 5) ## and how far past them an egg still counts.
const DOWN := Vector3i(0, -0x1000, 0)
const DISTANCE: int = 323 * ONE
const ANGLE: int = -32 * 0xFFFF / 360
const HALF_VIEW: int = 6 * 0xFFFF / 360
const CLIP := Vector2(150, 900)
const TABLE_AT: int = -36
const EGG_AT: int = -6
const REACH: float = 22.0
const SHADOW_OVER: float = 2.0
const ARROW_OVER: float = 20.0
const TOP: int = 192 * ONE
const HEARD_AT: int = 104 * ONE
const LOW: int = 32 * ONE ## From there on an egg comes slower.
const PACE: int = 8 * ONE
const HOP: int = 15 ## Steps up, and down.
const HOP_PACE: int = 4 * ONE
const WHIRL: int = 24 * ONE
const SLOWEST: int = 4 * ONE
const SWAY: int = 30
const SWAY_PACE: int = 20
const PRESS: int = -8 * ONE
const SHAKE: int = 4 * ONE
const JOY: Array[int] = [4, 6, 8, 10, 11, 12, 12, 12, 11, 10, 9, 8, 6, 4, 0, 0] ## Of an egg on a Berry.
const JOY_REST: int = 15
const FALLS: StringName = &"SEQ_SE_DP_FW104"
const BOUNCES: StringName = &"SEQ_SE_DP_DANSA5"
const LANDS: StringName = &"SEQ_SE_DP_SUTYA"


class Egg extends RefCounted:
	var owner: int
	var angle: int
	var lift: int = TOP
	var yaw: int = 0
	var sway: int = 0 ## In degrees.
	var fallen: bool = false
	var hopping: bool = false
	var actors: Array[Gen4CutsceneView.Actor] = []
	var _whirls: int = 0 ## Started again, the last one is over.
	var _sways: int = 0


	func fall(page: Gen4RoutinePage) -> void: ## `ov109_021D302C`
		var pace: int = PACE
		var heard: bool = false
		while lift > 0:
			await page.stepped
			if lift <= LOW:
				pace = maxi(pace - ONE, ONE)
			lift = maxi(lift - pace, 0 if lift <= LOW else LOW)
			if not heard and lift <= HEARD_AT:
				heard = true
				page.sound(FALLS)
		fallen = true


	func hop(page: Gen4RoutinePage) -> void: ## `ov109_021D3110`
		hopping = true
		_whirl(page)
		var pace: int = HOP_PACE
		for index: int in HOP * 2:
			if index > 0:
				await page.stepped
			if index == HOP:
				pace = 0
			lift += pace
			pace -= HOP_PACE / HOP
		lift = 0
		hopping = false
		_rock(page)


	func _whirl(page: Gen4RoutinePage) -> void: ## `ov109_021D3268`: a turn, and another at half the pace.
		_whirls += 1
		var mine: int = _whirls
		var pace: int = WHIRL
		yaw = 0
		while mine == _whirls and pace >= SLOWEST:
			yaw = (yaw + pace) % TURN
			if yaw < SLOWEST:
				pace >>= 1
			await page.stepped
		if mine == _whirls:
			yaw = 0


	func _rock(page: Gen4RoutinePage) -> void: ## `ov109_021D3370`
		_sways += 1
		var mine: int = _sways
		var wide: int = SWAY
		var at: int = 0
		while mine == _sways and wide > 0:
			sway = roundi(sin(deg_to_rad(at)) * wide)
			at += SWAY_PACE
			if at >= 360:
				at -= 360
				wide >>= 1
			await page.stepped
		if mine == _sways:
			sway = 0


	func rejoice(page: Gen4RoutinePage) -> void: ## `ov109_021D3818`, for good.
		while true:
			for up: int in JOY:
				lift = up * ONE
				await page.stepped
			for rest: int in JOY_REST:
				await page.stepped


var eggs: Array[Egg] = []
var pressed: bool = false ## A press of the button is not over yet,
var loose: bool = false ## and the eggs are in the air while the table goes on twice as fast.
var turned: int = 0
var _drop: int = 0
var _shake: int = 0
var _page: Gen4RoutinePage
var _view: Gen4CutsceneView
var _table: Gen4CutsceneView.Actor


func _init(page: Gen4RoutinePage) -> void:
	_page = page
	_view = Gen4CutsceneView.over(page.top, PLANE)
	_view.outline(NdsEdgeLines.ALL_DARK)
	_view.light([Vector3(DOWN) / ONE, Vector3(DOWN) / ONE], [Gen4TitleView.WHITE, Vector3.ZERO])
	_view.aim(Vector3i.ZERO, DISTANCE, Vector2i(ANGLE, 0), HALF_VIEW, CLIP)
	_table = _view.act(page.files, ARCHIVE, Member.TABLE)
	for seat: int in SEATS.size():
		var egg := Egg.new()
		egg.owner = seat
		egg.angle = SEATS[seat]
		egg.actors = [_view.act(page.files, ARCHIVE, Member.EGG), _view.act(page.files, ARCHIVE, Member.SHADOW), _view.act(page.files, ARCHIVE, Member.ARROW + seat, [Member.ARROW_MOVES + seat])]
		for actor: Gen4CutsceneView.Actor in egg.actors:
			actor.shown = false
		eggs.append(egg)
	pose()


func bring(egg: Egg) -> void:
	for actor: Gen4CutsceneView.Actor in egg.actors:
		actor.shown = true
	egg.fall(_page)


func turn(by: int) -> void: ## `ov109_021D39FC`
	turned = (turned + (by * 2 if loose else by)) % TURN
	for egg: Egg in ([] as Array[Egg] if loose else eggs):
		egg.angle = (egg.angle + by) % TURN


func press() -> void: ## `ov109_021D34A8`: the table gives way and throws the eggs up.
	pressed = true
	while _drop > PRESS:
		_drop -= ONE
		await _page.stepped
	while _drop < 0:
		_drop += 2 * ONE
		if _drop < 0:
			await _page.stepped
	loose = true
	_page.sound(BOUNCES)
	for egg: Egg in eggs:
		egg.hop(_page)
	await _page.stepped
	await _tremble()
	while eggs.any(func(egg: Egg) -> bool: return egg.hopping):
		await _page.stepped
	_page.sound(LANDS)
	loose = false
	pressed = false


func _tremble() -> void:
	var by: int = SHAKE
	while by >= ONE:
		for index: int in 4:
			_shake = by if index % 2 == 0 else -by
			await _page.stepped
		by >>= 1
	_shake = 0


func nearest() -> Egg: ## `ov109_021D2DF8`: the next to come before the player.
	return eggs.reduce(func(first: Egg, other: Egg) -> Egg: return other if left(other) < left(first) else first)


static func left(egg: Egg) -> int: ## That it has to go until then.
	return posmod(SEATS[0] - egg.angle, TURN) / ONE


func align(egg: Egg) -> bool: ## `ov109_021D16A4`: a last bit of the way, and whether it is there.
	var way: int = posmod(SEATS[0] - egg.angle, TURN)
	turn(mini(2 * ONE if way <= 16 * ONE else 4 * ONE, way))
	return egg.angle / ONE == SEATS[0] / ONE


func wins(egg: Egg) -> bool: ## `ov109_021D3C08`
	for edge: int in [PRIZE_EDGE.x, PRIZE_EDGE.y]:
		if posmod(egg.angle - turned + edge * ONE, TURN) / ONE <= PRIZE:
			return true
	return false


func pose() -> void: ## As it is now, on both the picture and what it casts.
	var drop: float = float(_drop) / ONE
	_table.at = Vector3(0.0, TABLE_AT + drop + float(_shake) / ONE, 0.0)
	_table.body.place.basis = Basis(Vector3.UP, -deg_to_rad(posmod(turned + LEAN * ONE, TURN) / ONE))
	for egg: Egg in eggs:
		var lift: float = float(egg.lift) / ONE
		var angle: float = deg_to_rad(egg.angle / ONE)
		var stands := Vector3(cos(angle) * REACH, EGG_AT + drop, sin(angle) * REACH)
		egg.actors[Part.EGG].at = stands + Vector3.UP * lift
		egg.actors[Part.EGG].body.place.basis = Basis(Vector3.BACK, deg_to_rad(egg.sway)) * Basis(Vector3.UP, deg_to_rad(egg.yaw / ONE))
		egg.actors[Part.SHADOW].at = stands + Vector3.UP * SHADOW_OVER
		egg.actors[Part.SHADOW].size = Vector3.ONE * (1.0 - minf(lift / 128.0, 0.5))
		egg.actors[Part.ARROW].at = stands + Vector3.UP * (lift + ARROW_OVER)
		egg.actors[Part.ARROW].films[0].turn(1.0)
	_view.step()
