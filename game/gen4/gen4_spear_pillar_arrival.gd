class_name Gen4SpearPillarArrival
extends Gen4SpearPillarStage

## Dialga and Palkia come out of two spheres and are made to open the way to a new world (`DialgaPalkiaArrival_Update`).

const SPHERE: int = 79
const SPHERE_FILMS: Array[int] = [77, 78, 80, 81]
const SPHERES_AT: Array[Vector3] = [Vector3(-48, -10, -70), Vector3(48, -10, -70)]
const WHIRLPOOL: int = 84
const WHIRLPOOL_FILMS: Array[int] = [82, 83]
const WHIRLPOOLS_AT: Array[Vector3] = [Vector3(-48, -5, -70), Vector3(48, -5, -70)]
const NARROW: int = 410 ## Of a whirlpool, in 4096ths,
const WIDER: int = 82 ## wider by so much a step,
const WHIRL_STEPS: int = 35 ## as many times.
const FROM := Vector3i(0, 0, 34)
const FIRST_FADE: int = 12
const LAST_FADE: int = 6
const PAN_STEPS: int = 60
const CLOSER := Vector3i(0, 0, -46)
enum Text { DIALGA = 14, PALKIA = 16, NEW_WORLD = 18, NOTHING_REMAINS = 19 }
const TRAIL := Vector2i(4, 12)
const APART: int = 60 ## Steps from one sphere to the other.
const SIDE: int = 70
const SOUNDS: Dictionary[int, Array] = { ## By step: a sound and where it comes from.
	80: [&"SEQ_SE_DP_CLIMAX01", -SIDE], 135: [&"SEQ_SE_DP_CLIMAX01", SIDE], 165: [&"SEQ_SE_DP_CLIMAX03", -SIDE], 220: [&"SEQ_SE_DP_CLIMAX03", SIDE],
	284: [&"SEQ_SE_DP_CLIMAX09", 0], 310: [&"SEQ_SE_DP_CLIMAX06", 0], 338: [&"SEQ_SE_DP_CLIMAX09", 0], 375: [&"SEQ_SE_DP_CLIMAX06", 0],
	406: [&"SEQ_SE_DP_CLIMAX09", 0], 432: [&"SEQ_SE_DP_CLIMAX06", 0], 470: [&"SEQ_SE_DP_CLIMAX10", -SIDE], 520: [&"SEQ_SE_DP_CLIMAX10", SIDE],
}
const SHAKES: Dictionary[int, Shake] = {120: Shake.HARDER, 210: Shake.HARDEST}
const OUT_SOUND: StringName = &"SEQ_SE_DP_CLIMAX12"
const GROWS: Array[float] = [0.0, 0.6, 1.0, 1.2, 1.1, 1.0] ## How wide a bubble is on each step.
const MONS: Array[int] = [483, 484]
const CRY: int = 80
const QUIET: int = 30
const FLASHES: Array[int] = [8, 12] ## Sixteenths of white, before it is all white.
const ALL: int = 16
const REST: int = 4 ## Steps from one stage to the next.
enum Shake { NONE, HARD, HARDER, HARDEST, HARD_STILL, SLOW, LAST }
const WIDTHS: Dictionary[int, int] = {Shake.HARD: 2, Shake.HARDER: 4, Shake.HARDEST: 6, Shake.HARD_STILL: 2, Shake.SLOW: 2}
const SHAKE_STEPS: int = 2
const SLOW_STEPS: int = 4

var _spheres: Array[Gen4SpearPillarModel] = []
var _whirlpools: Array[Gen4SpearPillarModel] = []
var _growing := PackedInt32Array([-1, -1]) ## How far each bubble is through [constant GROWS].
var _shaking: bool = false
var _shake: Shake = Shake.NONE
var _swing: int = 0 ## In units, to the right.
var _left: bool = true ## The next one goes there.
var _swing_steps: int = 0
var _swing_left: int = 0
var _time: int = 0


func run() -> void:
	_set_up()
	page.fade(Gen4Page.DARK, 0, FIRST_FADE)
	await page.lit()
	await page.pan(PAN_STEPS, CLOSER)
	await page.say(Text.DIALGA)
	await page.say(Text.PALKIA)
	page.view.trail(TRAIL)
	_shaking = true
	await _spheres_land()
	await _flash()
	await _whirl()
	page.fade(0, Gen4Page.DARK, LAST_FADE)
	await page.lit()
	page.hush()
	await page.wait(REST)
	page.view.trail_off()


func _set_up() -> void:
	page.look_from(FROM, EYE)
	page.act(FLOOR)
	page.act(SHOCKWAVE, [SHOCKWAVE - 2, SHOCKWAVE - 1])
	_bubbles()
	for at: Vector3 in SPHERES_AT:
		_spheres.append(page.act(SPHERE, SPHERE_FILMS, at))
	_people()
	for index: int in bubbles.size():
		bubbles[index].actor.shown = false
		shadows[index].actor.shown = false
	page.bottom.colours.load(page.files, Gen4ScenePage.UNAVAILABLE, Gen4ScenePage.Unavailable.COLOURS)
	page.bottom.layer(0).load_tiles(page.files, Gen4ScenePage.UNAVAILABLE, Gen4ScenePage.Unavailable.TILES)
	page.bottom.layer(0).load_map(page.files, Gen4ScenePage.UNAVAILABLE, Gen4ScenePage.Unavailable.MAP)


func step() -> void:
	if _shaking:
		_swing_on()
	for index: int in bubbles.size():
		_grow(index)
	super()


func _spheres_land() -> void:
	_start(0)
	for step_number: int in range(1, APART):
		await page.stepped
	_shake = Shake.HARD
	_start(1)
	_time = APART
	while true:
		await page.stepped
		_time += 1
		if SOUNDS.has(_time):
			page.sounds.append({"kind": "sound", "id": SOUNDS[_time][0], "pan": SOUNDS[_time][1]})
		_shake = SHAKES.get(_time, _shake)
		if not _spheres[0].playing:
			break
	_come_out(0, Shake.HARD_STILL)
	await page.stepped
	while _spheres[1].playing:
		await page.stepped
	_come_out(1, Shake.SLOW)


func _start(index: int) -> void:
	_spheres[index].playing = true
	_spheres[index].together = true


func _come_out(index: int, shake: Shake) -> void:
	_shake = shake
	_growing[index] = 0
	page.sounds.append({"kind": "sound", "id": OUT_SOUND, "pan": -SIDE if index == 0 else SIDE})


func _grow(index: int) -> void: ## `DialgaPalkiaArrival_UpdateSummonBubble`
	var now: int = _growing[index]
	if now < 0:
		return
	if now < GROWS.size():
		for model: Gen4SpearPillarModel in [bubbles[index], shadows[index]]:
			model.actor.size = Vector3(GROWS[now], 1.0, 1.0)
			model.actor.shown = GROWS[now] > 0.0
		_growing[index] += 1
	else:
		page.sounds.append({"kind": "cry", "species": MONS[index], "pan": -PAN if index == 0 else PAN, "volume": CRY})
		_growing[index] = -1


func _flash() -> void:
	await page.wait(QUIET)
	_shake = Shake.LAST
	for goal: int in FLASHES:
		while page.view.brightness < goal:
			await page.stepped
			page.view.brightness += 1
		await page.stepped
		while page.view.brightness > 0:
			await page.stepped
			page.view.brightness -= 2
		await page.stepped
	while page.view.brightness < ALL:
		await page.stepped
		page.view.brightness += 2
	await page.stepped
	for index: int in _spheres.size():
		_spheres[index].actor.shown = false
		_whirlpools.append(page.act(WHIRLPOOL, WHIRLPOOL_FILMS, WHIRLPOOLS_AT[index]))
	_widen(0)
	while page.view.brightness > 0:
		await page.stepped
		page.view.brightness -= 1
	await page.stepped


func _whirl() -> void:
	for whirlpool: Gen4SpearPillarModel in _whirlpools:
		whirlpool.playing = true
		whirlpool.looping = true
		whirlpool.second = true
	for times: int in range(1, WHIRL_STEPS + 1):
		await page.stepped
		_widen(times)
	await page.stepped
	await page.say(Text.NEW_WORLD)
	await page.say(Text.NOTHING_REMAINS, false)
	for times: int in range(WHIRL_STEPS - 1, -1, -1):
		_widen(times)
		await page.stepped


func _widen(times: int) -> void:
	var wide: float = (NARROW + times * WIDER) / float(NdsFixed.ONE)
	for whirlpool: Gen4SpearPillarModel in _whirlpools:
		whirlpool.actor.size = Vector3(wide, 1.0, wide)


## `DialgaPalkiaArrival_UpdateCameraShake`: there and back, a pan that is short of its last step each way.
func _swing_on() -> void:
	if _swing_left == 0:
		_swing_steps = SLOW_STEPS if _shake == Shake.SLOW else SHAKE_STEPS
		_swing_left = _swing_steps
		if WIDTHS.has(_shake):
			_swing = WIDTHS[_shake] * (-1 if _left else 1)
		_left = not _left
	_swing_left -= 1
	if _swing_left > 0:
		page.target.x += _swing * NdsFixed.ONE / _swing_steps
	else:
		_shaking = _shake != Shake.LAST
