class_name Gen4FieldTravel
extends RefCounted

## The player leaving a map on the spot and coming into the next: spinning away by Escape Rope, Dig and Teleport
## (`field_warp.c`), and lifted off a warp panel (`ov5_021E135C.c`).

const DELAY: int = 60 ## `MOVEMENT_ACTION_DELAY_1`
const NEARER: float = -150.0
const ROUND: Array[int] = [Gen4Object.Way.SOUTH, Gen4Object.Way.WEST, Gen4Object.Way.NORTH, Gen4Object.Way.EAST]
const FASTER: Array[int] = [2, 2, 2, 2, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0] ## `sFadeOutWarpAnimation`: how long each way is kept.
const SLOWER: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 3, 4, 5, 0] ## `sFadeInWarpAnimation`
const FAST: Array[int] = [0, 0, 0, 0] ## `sWarpFastSpinningAnimation`, from the north on.
const TURNS_BEFORE: int = 7 ## Fast ones, before the screens go.
const TURNS_AFTER: int = 2
const ROLL_BACK: int = 60
const LIFT_FRAMES: int = 20
const LIFT_TURN: Array[int] = [2, 3, 1, 0] ## The way after each on a warp panel.

var _shows: Gen4FieldShows
var _page: Gen4FieldPage


func _init(shows: Gen4FieldShows) -> void:
	_shows = shows
	_page = shows.page


static func _colour(how: int) -> int:
	return Gen4Page.DARK if how == Gen4FieldWarps.Travel.TELEPORT else Gen4Page.WHITE


func leave(how: int) -> void:
	_shows.hold_camera()
	_shows.roll(NEARER, 15)
	_page.sound(&"SEQ_SE_DP_TELE" if how == Gen4FieldWarps.Travel.TELEPORT else &"SEQ_SE_DP_KAIDAN2")
	await _spin(FASTER)
	for turn: int in TURNS_BEFORE:
		await _spin(FAST, 2)
	_page.fade(0, _colour(how), Gen4FieldShows.FADE_STEPS)
	while _page.fading():
		await _spin(FAST, 2)


func arrive(how: int) -> void:
	_shows.hold_camera()
	_shows.roll(NEARER, 1)
	_page.fade(_colour(how), 0, Gen4FieldShows.FADE_STEPS, 1, _shows.roll_back.bind(ROLL_BACK))
	while _page.fading():
		await _spin(FAST, 2)
	for turn: int in TURNS_AFTER:
		await _spin(FAST, 2)
	await _spin(SLOWER)
	while _shows.rolling():
		await _shows.ticked


func _spin(kept: Array[int], first: int = 0) -> void:
	var list := PackedInt32Array()
	for index: int in kept.size():
		list.append_array([Gen4ObjectAction.FACE + ROUND[(first + index) % ROUND.size()], 1])
		if kept[index] > 0:
			list.append_array([DELAY, kept[index]])
	var movement: Gen4ScriptMovement = Gen4ScriptMovement.of(_shows.body(), list)
	movement.step()
	while not movement.ended:
		await _shows.ticked
		movement.step()
	_shows.body().release()


func rise() -> void:
	_page.sound(&"SEQ_SE_DP_TELE2")
	var frame: int = 0
	while frame <= LIFT_FRAMES or _page.fading():
		_lift(frame, frame)
		frame += 1
		if frame == LIFT_FRAMES:
			_fade(0, Gen4Page.DARK, _page.bottom, _page.top)
		await _shows.ticked
	_shows.body().nudge = Vector3i.ZERO


func sink() -> void:
	_page.sound(&"SEQ_SE_DP_TELE2")
	for frame: int in LIFT_FRAMES + 1:
		_lift(frame, LIFT_FRAMES - frame)
		if frame == 1:
			_fade(Gen4Page.DARK, 0, _page.top, _page.bottom)
		await _shows.ticked
	await _shows.wait_fade()
	_shows.body().facing = Gen4Object.Way.SOUTH


func _fade(from: int, to: int, first: Gen4Surface, second: Gen4Surface) -> void: ## One screen after the other.
	var ahead: Array[Gen4Surface] = [first]
	var behind: Array[Gen4Surface] = [second]
	_page.fade(from, to, Gen4FieldShows.FADE_STEPS, 1, _page.fade.bind(from, to, Gen4FieldShows.FADE_STEPS, 1, Callable(), behind), ahead)


func _lift(frame: int, height: int) -> void:
	var body: Gen4Object = _shows.body()
	if frame % 2 == 1:
		body.facing = LIFT_TURN[body.facing]
	body.nudge = Vector3i(0, int((2.2 + 0.5 * height) * height * 4096.0), 0)
