class_name Gen4BattleIntro
extends RefCounted

## How a battle opens (`SysTask_SetupUI`): the screen is one colour, a flash of what the ground is
## made of crosses it, and it comes back as the battlefield.

const BRIGHT: Array[int] = [9, 10, 11] ## The backgrounds under the ground fade through black, the others through white.
const TURN: int = 10
const SECOND: int = 20
const SECOND_SOUND: int = 23
const THERE: int = 28
const ENDS: int = 50
const WHOLE: int = 16
const PACE: int = 2 ## Sixteenths a step of a `PaletteData_StartFade`.
const LEADS: Dictionary = {&"diamond": 2, &"platinum": 3, &"heartgold": 3} ## Steps before the count begins.
const FLASHES: Array[int] = [9, 23, 5, 19, 13, 17, 15, 7, 21, 11, 25, 11, 11, 11, 11, 11, 11, 21, 11, 11, 11, 11, 11, 11] ## `sTerrainFlashAnimIDs`: the first of two particle files, by terrain.


static func cover(view: Gen4BattleView) -> void: ## Until [method play]: the top screen of one colour, with a black message box.
	view.tint(WHOLE, WHOLE, view.ground.backdrop(), 0, false)
	view.talk.dim(WHOLE)
	_light(view, 0)


static func _light(view: Gen4BattleView, sixteenths: int) -> void: ## The bottom screen goes from black to white, but in Diamond and Pearl, where it is white already.
	var level: int = 31 * (WHOLE if Gen4Layout.family(view.data.id) == &"diamond" else sixteenths) / WHOLE
	view.page.bottom.cover([Rect2i(Vector2i.ZERO, Gen4Surface.SIZE)] as Array[Rect2i], Gen4Palette.colour_of(level << 10 | level << 5 | level))


static func play(view: Gen4BattleView) -> void:
	var goal: Color = Color.BLACK if view.ground.background in BRIGHT else Color.WHITE
	var start: Color = view.ground.backdrop()
	for step: int in LEADS[Gen4Layout.family(view.data.id)]:
		await view.stepped
	Gen4BallSparks.shoot(view, &"waza_particle", FLASHES[view.ground.terrain])
	view.sound(&"SEQ_SE_DP_PASA2")
	for count: int in range(1, ENDS + 1):
		if count == SECOND:
			Gen4BallSparks.shoot(view, &"waza_particle", FLASHES[view.ground.terrain] + 1)
		elif count == SECOND_SOUND:
			view.sound(&"SEQ_SE_DP_PASA3")
		if count < THERE:
			view.tint(WHOLE, WHOLE, start.lerp(goal, clampf(float(count - TURN) * PACE / WHOLE, 0.0, 1.0)), 0, false)
			_light(view, clampi(count - TURN + 1, 0, WHOLE))
		elif count == THERE:
			view.tint(WHOLE, 0, goal, 0, false, PACE)
			view.page.bottom.cover([])
		if count >= THERE:
			view.page.bottom.brightness = maxi(WHOLE - (count - THERE) * PACE, 0) * (1 if goal == Color.WHITE else -1)
		await view.stepped
	_show_box(view)


static func _show_box(view: Gen4BattleView) -> void: ## Beside what the battle goes on with.
	for part: int in range(WHOLE - PACE, -1, -PACE):
		view.talk.dim(part)
		await view.stepped
