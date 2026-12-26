class_name Gen4SpearPillarGiratina
extends Gen4SpearPillarStage

## The lake's three over the Spear Pillar, and the shadow that rises there and takes Cyrus away
## (`GiratinaIntervention_Update`).

const SKY := {&"tiles": 18, &"map": 20, &"colours": 19}
const SWING: int = 4
const SPLASH: Array[int] = [53, 51, 52]
const RIPPLE: Array[int] = [55, 54, 56]
const POOL: Array[int] = [41, 40]
const EYES: int = 42
const SHAPES: Array[Array] = [[26, 25, 27], [29, 28, 30], [32, 31, 33], [35, 34, 36], [38, 37, 39]] ## Of the shadow, one after another.
const DEEP: float = -90.0
const HALF_UP: float = -50.0
const RISE: float = 0.5
const FADE: int = 6
const PAN_STEPS: int = 60
const LOOK_DOWN: int = 20 ## Degrees.
const TO_PLAYER := Vector3i(0, 0, 70)
const PAUSE: int = 9
const TO_SHADOW := Vector3i(0, 0, -80)
const TO_SHADOW_STEPS: int = 90
enum Text { AS_EXPECTED = 20, NO_BALANCE = 21, MY_DREAM = 22, PRESSURE = 23, A_SHADOW = 24, HARNESSED = 25, NO_MORE = 26 }
const TURNS_ROUND: Array[Vector3] = [Vector3(Gen4SpearPillarModel.Pose.SOUTH, 4, 0)]
const TURNS_BACK: Array[Vector3] = [Vector3(Gen4SpearPillarModel.Pose.SOUTH, 4, 0), Vector3(Gen4SpearPillarModel.Pose.NORTH, 4, 0)]
const STEPS_BACK: Array[Vector3] = [Vector3(Gen4SpearPillarModel.Pose.BACK, 2, -0.25)]
const PUSHED_BACK: Array[Vector3] = [Vector3(Gen4SpearPillarModel.Pose.PUSHED, 2, -0.25)]
const MUSIC_OUT: int = 10
const SCATTER: int = 15
const DARKENS: int = 30
const DARK: int = -6
const RUMBLE: StringName = &"SEQ_SE_PL_W060"
const RUMBLES: Array[int] = [15, 45, 75, 95, 115, 130, 145]
const CYRUS_BACK: int = 60
const ROAR: int = 1
const CYRUS_PUSHED: int = 20
const MONS_BACK: Array[int] = [40, 65] ## When Dialga and Palkia cry, and give way faster.
const MONS: Array[int] = [483, 484]
const MONS_CRY: int = 40
const GIRATINA: int = 487
const GIRATINA_CRY: int = 127
const LAST_WORDS: int = 170
const LAST_CRY: int = 238
const LAST_WAIT: int = 60

var _shockwave: Gen4SpearPillarModel
var _splash: Gen4SpearPillarModel
var _ripple: Gen4SpearPillarModel
var _pool: Gen4SpearPillarModel
var _eyes: Gen4SpearPillarModel
var _shapes: Array[Gen4SpearPillarModel] = []


func run() -> void:
	_set_up()
	page.fade(Gen4Page.WHITE, 0, FADE)
	await page.lit()
	await page.stepped
	await _words()
	await _darken()
	await page.say(Text.PRESSURE)
	cyrus.strike(TURNS_BACK)
	await page.pan(TO_SHADOW_STEPS, TO_SHADOW)
	await page.stepped
	await _pool_spreads()
	await _rise()
	await _give_way()
	await page.heard()
	await _attack()
	page.fade(Gen4Page.DARK, Gen4Page.DARK, 1)
	await page.wait(LAST_WAIT)


func _set_up() -> void:
	page.show_below(SKY, SWING)
	page.bottom.colours.load(page.files, ARCHIVE, SKY[&"colours"], 0, 2)
	page.look_from(Vector3i.ZERO, EYE, true)
	page.act(FLOOR)
	_shockwave = page.act(SHOCKWAVE, [SHOCKWAVE - 2, SHOCKWAVE - 1])
	_splash = _of(SPLASH)
	_ripple = _of(RIPPLE)
	_pool = page.act(POOL[0], [POOL[1]])
	_eyes = page.act(EYES)
	for shape: Array in SHAPES:
		_shapes.append(_of(shape))
		_shapes[-1].second_loops = true
	_shapes[0].actor.at = Vector3(0, DEEP, 0)
	for hidden: Gen4SpearPillarModel in [_pool, _eyes] + _shapes:
		hidden.actor.shown = false
	_bubbles()
	_people()


func _of(members: Array) -> Gen4SpearPillarModel:
	return page.act(members[0], [members[1], members[2]])


func step() -> void:
	super()
	for ball: Gen4SpearPillarSky.Ball in page.sky.balls:
		ball.step()
	page.sky.by_depth()
	page.sky.darken()
	page.sky.step()


func _words() -> void:
	await page.pan(PAN_STEPS, Vector3i.ZERO, LOOK_DOWN)
	await page.say(Text.AS_EXPECTED)
	await page.stepped
	await page.pan(PAN_STEPS, TO_PLAYER)
	await page.wait(PAUSE)
	cyrus.strike(TURNS_ROUND)
	await page.say(Text.NO_BALANCE)
	page.sounds.append({"kind": "fade_out_music", "frames": MUSIC_OUT, "volume": 0})
	await page.say(Text.MY_DREAM)


func _darken() -> void:
	await page.wait(SCATTER - 1)
	for ball: Gen4SpearPillarSky.Ball in page.sky.balls:
		ball.way = Gen4SpearPillarSky.Way.DRIFT
	await page.wait(DARKENS - SCATTER)
	var time: int = DARKENS
	while page.view.brightness > DARK:
		await page.stepped
		time += 1
		if time % 2 == 1:
			_shade(page.view.brightness - 1)
	await page.stepped


func _shade(sixteenths: int) -> void:
	page.view.brightness = sixteenths
	page.top.brightness = sixteenths


func _pool_spreads() -> void:
	_pool.play()
	page.music(&"SEQ_PL_EV_GIRA")
	var time: int = 0
	while _pool.playing:
		await page.stepped
		time += 1
		if time == CYRUS_BACK:
			cyrus.strike(STEPS_BACK)
		if time in RUMBLES:
			page.sounds.append({"kind": "sound", "id": RUMBLE, "pitch": time / 30 * 32 + time % 32 * 10})
	_pool.actor.shown = false
	_eyes.actor.shown = true
	_shapes[0].play()


func _rise() -> void:
	await page.stepped
	while _shapes[0].actor.at.y < HALF_UP:
		_shapes[0].actor.at += Vector3(0, RISE, 0)
		await page.stepped
	await page.stepped
	while _shapes[0].playing:
		await page.stepped
	_shapes[1].actor.at = _shapes[0].actor.at
	_shapes[1].looping = true
	_become(1)
	_shockwave.playing = true
	_shockwave.second = true
	_ripple.playing = true
	_ripple.second_loops = true


func _become(shape: int) -> void:
	_shapes[shape - 1].actor.shown = false
	_shapes[shape].play()


func _give_way() -> void:
	var time: int = 0
	var shape: Gen4CutsceneView.Actor = _shapes[1].actor
	while true:
		await page.stepped
		time += 1
		if time == ROAR:
			page.sound(&"SEQ_SE_PL_W082C")
		if time == CYRUS_PUSHED:
			cyrus.strike(PUSHED_BACK)
		for index: int in MONS.size():
			if time == MONS_BACK[index]:
				page.sounds.append({"kind": "cry", "species": MONS[index], "pan": -PAN if index == 0 else PAN, "volume": MONS_CRY})
			bubbles[index].actor.at -= Vector3(0, 0, 0.25 if time < MONS_BACK[index] else 0.5)
		if shape.at.y >= 0.0:
			break
		shape.at += Vector3(0, RISE, 0)
	page.tell(Text.A_SHADOW)


func _cry() -> void:
	page.sounds.append({"kind": "cry", "species": GIRATINA, "volume": GIRATINA_CRY, "variation": Gen4AudioCries.Way.FIELD_EVENT})


func _attack() -> void:
	_splash.playing = true
	_splash.second = true
	_become(2)
	_cry()
	while _shapes[2].playing:
		await page.stepped
	_shapes[3].looping = true
	_splash.actor.shown = false
	_become(3)
	await page.say(Text.HARNESSED)
	page.music(&"SEQ_PL_EV_GIRA2")
	_become(4)
	var time: int = 0
	while _shapes[4].playing:
		await page.stepped
		time += 1
		if time == LAST_WORDS:
			page.tell(Text.NO_MORE)
		if time == LAST_CRY:
			_cry()
	_shade(Gen4Page.DARK)
	page.sounds.append({"kind": "stop_music"})
	page.hush()
	await page.stepped
