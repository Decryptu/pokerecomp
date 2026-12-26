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
const FLASHES: Array[int] = [9, 23, 5, 19, 13, 17, 15, 7, 21, 11, 25, 11, 11, 11, 11, 11, 11, 21, 11, 11, 11, 11, 11, 11] ## `sTerrainFlashAnimIDs`: the first of two particle files, by terrain.


static func play(view: Gen4BattleView) -> void:
	var goal: Color = Color.BLACK if view.ground.background in BRIGHT else Color.WHITE
	var start: Color = view.ground.backdrop()
	var bodies: Array = [view.top.colours, view.top.sprite_colours]
	var kept: Array = bodies.map(func(palette: Gen4Palette) -> PackedByteArray: return palette.bytes.duplicate())
	Gen4BallSparks.shoot(view, &"waza_particle", FLASHES[view.ground.terrain])
	view.sound(&"SEQ_SE_DP_PASA2")
	for count: int in range(1, ENDS + 1):
		if count == SECOND:
			Gen4BallSparks.shoot(view, &"waza_particle", FLASHES[view.ground.terrain] + 1)
		elif count == SECOND_SOUND:
			view.sound(&"SEQ_SE_DP_PASA3")
		if count < THERE:
			var colour: Color = start.lerp(goal, clampf(float(count - TURN) / WHOLE, 0.0, 1.0))
			for index: int in bodies.size():
				bodies[index].blend(0, Gen4Palette.WIDTH, colour, WHOLE, kept[index])
		elif count == THERE:
			for index: int in bodies.size():
				bodies[index].put(kept[index])
			view.tint(WHOLE, 0, goal, 0, false)
		await view.stepped
