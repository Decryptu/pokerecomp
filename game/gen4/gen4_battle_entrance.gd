class_name Gen4BattleEntrance
extends RefCounted

## How a Pokémon comes onto the battlefield and leaves it again: by itself, out of a ball its
## trainer throws, or back into one.

const SHINY: int = 11 ## `BATTLE_ANIMATION_*`.
const GROW: int = 0x20
const FADE: int = 16
const HALF_FADE: int = 8 ## How dark a wild Pokémon slides in.
const SECOND_WAIT: int = 12 ## Steps the player's second one is late by.
const BALL_COLOURS: Array[Color] = [ ## `sFadeColors`: a Pokémon's as it leaves each ball, in 31sts.
	Color(0, 0, 0), Color(23, 20, 28), Color(31, 31, 15), Color(16, 23, 30), Color(31, 22, 30), Color(23, 30, 20), Color(21, 31, 25), Color(12, 25, 30),
	Color(30, 27, 10), Color(31, 24, 16), Color(29, 30, 30), Color(31, 17, 10), Color(31, 9, 10), Color(14, 14, 17), Color(31, 24, 28), Color(17, 26, 31), Color(30, 8, 5),
]


static func encounter(view: Gen4BattleView, row: Dictionary) -> void: ## `Task_SetEncounter`: in on the ground it stands on.
	var battler: int = row["battler"]
	var mon: Gen4BattleMon = view.put_mon(battler, row["mon"], false)
	var side: int = battler & 1
	var aside: int = Gen4BattleMon.ENDS[mon.type] - Gen4BattleGround.PATCH_HOME[side]
	mon.fade(HALF_FADE, HALF_FADE, 0, Color.BLACK)
	if not view.ground.moving():
		view.ground.slide_in()
	while view.ground.moving():
		mon.centre.x = int(view.ground.patches[side].position.x) + aside
		await view.stepped
	mon.centre.x = Gen4BattleMon.ENDS[mon.type]
	mon.fade(HALF_FADE, 0, 0, Color.BLACK)
	await _greet(view, battler, mon, [true])


static func _greet(view: Gen4BattleView, battler: int, mon: Gen4BattleMon, burst: Array[bool]) -> void: ## What it does and cries once it is there, and the sparks of a shiny one.
	mon.animate()
	view.cry(battler, mon.mon, _voice(mon.mon), mon.motion.cry_delay)
	while mon.animating() or mon.fading() or not burst[0]:
		await view.stepped
	if bool(mon.mon.get("shiny", false)):
		await Gen4MoveAnimation.play(view, {"move": 0, "effect": SHINY, "attacker": battler, "defender": battler})


static func _voice(mon: Dictionary) -> Gen4AudioCries.Way:
	return Gen4AudioCries.Way.PINCH if bool(mon.get("weak", false)) else Gen4AudioCries.Way.NORMAL


static func _ball_colour(mon: Dictionary) -> Color:
	var colour: Color = BALL_COLOURS[clampi(int(mon.get("ball", 0)), 0, BALL_COLOURS.size() - 1)]
	return Color(colour.r / 31.0, colour.g / 31.0, colour.b / 31.0)


static func appear(view: Gen4BattleView, row: Dictionary) -> void: ## `Task_ShowEncounter`; or out of the ball that did not hold it.
	var battler: int = row["battler"]
	var quick: bool = row.get("from_ball", false)
	var ball := Gen4BallThrow.showing(view, battler, row["mon"], Gen4BallThrow.Flight.QUICK if quick else Gen4BallThrow.Flight.OPEN)
	view.drop_ball(battler)
	view.balls[battler] = ball
	if quick or view.trainers[battler if view.trainers[battler] != null else battler ^ 2] == null:
		ball.let_go()
	await _come_out(view, battler, row["mon"], ball)


static func send_out(view: Gen4BattleView, row: Dictionary) -> void: ## `Task_ShowPokemon`.
	var battler: int = row["battler"]
	var ball := Gen4BallThrow.showing(view, battler, row["mon"])
	view.drop_ball(battler)
	view.balls[battler] = ball
	ball.let_go()
	await _come_out(view, battler, row["mon"], ball)
	if bool(row["mon"].get("substitute", false)):
		await Gen4MoveAnimation.dress(view, battler, true)


static func _come_out(view: Gen4BattleView, battler: int, look: Dictionary, ball: Gen4BallThrow) -> void:
	while not ball.opened:
		await view.stepped
	if view.type_of(battler) == 4 and ball.flight == Gen4BallThrow.Flight.OPEN:
		for count: int in SECOND_WAIT:
			await view.stepped
	var mon: Gen4BattleMon = view.put_mon(battler, look)
	mon.stretch = Vector2i.ZERO
	mon.settle()
	mon.shadow_follows[1] = false
	mon.fade(FADE, FADE, 0, _ball_colour(look))
	view.sound(&"SEQ_SE_DP_SLOT01", Gen4BattleView.pan_of(battler))
	var burst: Array[bool] = [false]
	_burst(view, battler, look, burst)
	while mon.stretch.x < Gen4BattleMon.WHOLE:
		mon.stretch += Vector2i(GROW, GROW)
		mon.shrink_to_feet()
		await view.stepped
	mon.shadow_stretches = false
	mon.fade(FADE, 0, 1, _ball_colour(look))
	await _greet(view, battler, mon, burst)
	while ball.busy:
		await view.stepped
	if view.balls[battler] == ball:
		view.drop_ball(battler)


static func _burst(view: Gen4BattleView, battler: int, look: Dictionary, done: Array[bool]) -> void:
	await Gen4BallSparks.open(view, battler, look)
	done[0] = true


static func recall(view: Gen4BattleView, row: Dictionary) -> void: ## `Task_ReturnPokemon`.
	var battler: int = row["battler"]
	var mon: Gen4BattleMon = view.mons[battler]
	if mon == null:
		return
	if bool(row["mon"].get("substitute", false)):
		await Gen4MoveAnimation.dress(view, battler, false)
	var ball := Gen4BallThrow.new(view, view.type_of(battler), int(row["mon"].get("ball", 0)))
	ball.recall()
	mon.fade(0, FADE, 0, _ball_colour(row["mon"]))
	view.sound(&"SEQ_SE_DP_SLOT01", Gen4BattleView.pan_of(battler))
	while mon.fading():
		await view.stepped
	while mon.stretch.x > 0:
		mon.stretch -= Vector2i(GROW, GROW)
		mon.shrink_to_feet()
		await view.stepped
	view.drop_mon(battler)
	while ball.busy:
		await view.stepped
	ball.close()
