class_name Gen4SpearPillarGuardians
extends Gen4SpearPillarStage

## Uxie, Mesprit and Azelf wake one after another on the bottom screen, and each goes off as a ball of light over the
## mountain (`LakeGuardiansArrival_Update`).

const GUARDIANS: Array[Array] = [[59, 57, 58], [45, 43, 44], [17, 15, 16]] ## A model and its two animations.
const BACKLIGHT: int = 60
const SKY := {&"tiles": 70, &"map": 72, &"before": 73, &"colours": 71}
const SWING: int = 2 ## Of the sky's waves, in lines.
const NEAR_EYE := {&"distance": 819200, &"angle": 1274, &"half_view": 0xA66, &"clip": Vector2(0.1, 2048)}
const HEIGHT: int = 25
const INK: int = 0x0421 ## What is behind the three.
const FADE: int = 6
const MUSIC_OUT: int = 10
const SPECIES: Array[int] = [480, 481, 482]
const STEPS: Array[int] = [210, 120, 120] ## Of each, before it flashes,
const CRIES: Array[int] = [145, 119, 100] ## cries,
const SOUNDS: Array[int] = [100, 19, 18] ## and is heard.
const CRY: int = 100
const WHITE: int = 16
const LAST: int = 119
const STARTS: Array[Vector2] = [Vector2(180, 128), Vector2(-20, 190), Vector2(280, 150)]
const SIZES: Array[float] = [0.1, 0.3, 0.2]
const OVER_THE_MOUNTAIN: int = 1 ## The one that comes from this side of it.
const SMALLEST: float = 0.1
const SHRINK: float = 0.002
const PACE: float = 3.0
const CENTRE := Vector2(128, 36)
const CIRCLE := Vector2(32, 12)

var _models: Array[Gen4SpearPillarModel] = []
var _goals: Array[Gen4SpearPillarSky.Ball] = [] ## Going round unseen, for the lights to come to.
var _come: int = 0


func run() -> void:
	_set_up()
	page.sounds.append({"kind": "fade_out_music", "frames": MUSIC_OUT, "volume": 0})
	page.fade(Gen4Page.DARK, 0, FADE)
	await page.lit()
	page.music(&"SEQ_D_RYAYHY")
	for index: int in SPECIES.size():
		await _wake(index)
	await page.wait(LAST)
	for white: int in range(1, WHITE):
		await page.stepped
		page.top.brightness = white
	await page.stepped
	page.fade(WHITE - 1, WHITE, 1)
	await page.lit()


func _set_up() -> void:
	page.show_below(SKY, SWING)
	page.bottom.colours.set_colour(0, Gen4Palette.colour_of(INK))
	page.look_from(Vector3i(0, HEIGHT, 0), NEAR_EYE, true)
	for guardian: Array in GUARDIANS:
		_models.append(page.act(guardian[0], [guardian[1], guardian[2]]))
		_models[-1].actor.shown = _models.size() == 1
	page.act(BACKLIGHT)
	for index: int in page.sky.balls.size():
		var ball: Gen4SpearPillarSky.Ball = page.sky.balls[index]
		ball.at = STARTS[index]
		ball.picture.scale = Vector2.ONE * SIZES[index]
		ball.picture.z_index = Gen4Surface.depth(0 if index == OVER_THE_MOUNTAIN else Gen4SpearPillarSky.BEHIND, 0)
		var goal := Gen4SpearPillarSky.Ball.new()
		goal.round_by = ball.round_by
		_goals.append(goal)


func _wake(index: int) -> void:
	await page.stepped
	_models[index].play()
	_models[index].second = true
	for time: int in STEPS[index]:
		await page.stepped
		if time == SOUNDS[index]:
			page.sound(&"SEQ_SE_PL_W392")
		if time == CRIES[index]:
			page.sounds.append({"kind": "cry", "species": SPECIES[index], "volume": CRY})
	for white: int in range(1, WHITE):
		await page.stepped
		page.view.brightness = white
	await page.stepped
	_models[index].actor.shown = false
	_come += 1
	if _come < SPECIES.size():
		for white: int in range(WHITE - 1, 0, -1): ## The last sixteenth stays.
			await page.stepped
			page.view.brightness = white
		await page.stepped


func step() -> void:
	for index: int in _goals.size():
		_goals[index].circle(CENTRE, CIRCLE)
		if index < _come:
			var ball: Gen4SpearPillarSky.Ball = page.sky.balls[index]
			ball.near(_goals[index].at, PACE, 1.0)
			if ball.picture.scale.x > SMALLEST:
				ball.picture.scale -= Vector2.ONE * SHRINK
	page.sky.redden(_come)
	page.sky.step()
