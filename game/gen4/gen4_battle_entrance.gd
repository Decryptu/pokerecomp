class_name Gen4BattleEntrance
extends RefCounted

## How a Pokémon comes onto the battlefield and leaves it again: by itself, out of a ball its
## trainer throws, or back into one.

const SHINY: int = 11 ## `BATTLE_ANIMATION_*`.
const WALKS_IN: int = 41
const WALKS_OUT: int = 42
const WALK_STARTS: int = 2 ## Steps the effect's script and its own task take to begin.
const GROW: int = 0x20
const FADE: int = 16
const HALF_FADE: int = 8 ## How dark a wild Pokémon slides in.
const ENDS: int = 4 ## Steps the ball and its task take to end, one after the other, once it has taken a Pokémon in.
const TOLD: int = 2 ## Steps until `Task_ShowPokemon` asks for its motion once the sparks are out.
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
	await _greet(view, battler, mon, [])
	await view.stepped


static func _greet(view: Gen4BattleView, battler: int, mon: Gen4BattleMon, burst: Array[bool]) -> void: ## What it does and cries once it is there, and the sparks of a shiny one.
	mon.animate()
	mon.motion.hold(1) # A task of its own, which first runs in the next step.
	view.cry(battler, mon.mon, _voice(mon.mon), mon.motion.cry_delay)
	if not burst.is_empty():
		while not burst[0]:
			await view.stepped
		for count: int in TOLD:
			await view.stepped
	while mon.animating() or mon.fading():
		await view.stepped
	if bool(mon.mon.get("shiny", false)):
		await Gen4MoveAnimation.play(view, {"move": 0, "effect": SHINY, "attacker": battler, "defender": battler})


static func _voice(mon: Dictionary) -> Gen4AudioCries.Way:
	return Gen4AudioCries.Way.PINCH if bool(mon.get("weak", false)) else Gen4AudioCries.Way.NORMAL


static func _ball_colour(mon: Dictionary) -> Color:
	var ball: int = int(mon.get("ball", 0))
	var colour: Color = BALL_COLOURS[ball if ball < BALL_COLOURS.size() else Gen4Mon.POKE_BALL] ## Johto's are like it.
	return Color(colour.r / 31.0, colour.g / 31.0, colour.b / 31.0)


static func appear(view: Gen4BattleView, row: Dictionary) -> void: ## `Task_ShowEncounter`; or out of the ball that did not hold it.
	var battler: int = row["battler"]
	var quick: bool = row.get("from_ball", false)
	if not quick and view.type_of(battler) < 4 and Gen4BattleSetup.afoot(view.setup, battler) != Gen4BattleSetup.NOBODY:
		await view.stepped
		await _walk_in(view, battler, row["mon"])
		return
	var ball := Gen4BallThrow.showing(view, battler, row["mon"], Gen4BallThrow.Flight.QUICK if quick else Gen4BallThrow.Flight.OPEN)
	view.drop_ball(battler)
	view.balls[battler] = ball
	if quick or view.trainers[battler if view.trainers[battler] != null else battler ^ 2] == null:
		ball.let_go()
	await _come_out(view, battler, row["mon"], ball)
	await view.stepped


static func send_out(view: Gen4BattleView, row: Dictionary) -> void: ## `Task_ShowPokemon`.
	var battler: int = row["battler"]
	if _walks(view, battler, row["mon"]):
		await _walk_in(view, battler, row["mon"])
		return
	var ball := Gen4BallThrow.showing(view, battler, row["mon"])
	view.drop_ball(battler)
	view.balls[battler] = ball
	await view.stepped # The ball has a task of its own, which first runs in the next step.
	ball.let_go()
	await _come_out(view, battler, row["mon"], ball)
	await view.stepped
	if bool(row["mon"].get("substitute", false)):
		await Gen4MoveAnimation.dress(view, battler, true)
	await view.stepped


static func _walks(view: Gen4BattleView, battler: int, look: Dictionary) -> bool:
	return Gen4BattleSetup.afoot(view.setup, battler) == int(look.get("slot", 0))


static func _walk_in(view: Gen4BattleView, battler: int, look: Dictionary) -> void: ## `ov12_0225BE38`, `ov12_0225C6C8`
	var mon: Gen4BattleMon = view.put_mon(battler, look)
	mon.centre.x = Gen4BattleTrainer.COMES_FROM[battler & 1]
	mon.settle()
	await view.stepped
	await _walk(view, battler, WALKS_IN)
	await _greet(view, battler, mon, [])
	if bool(look.get("substitute", false)):
		await Gen4MoveAnimation.dress(view, battler, true)
	await view.stepped


static func _walk(view: Gen4BattleView, battler: int, way: int) -> void:
	for count: int in WALK_STARTS:
		await view.stepped
	await Gen4MoveAnimation.play(view, {"move": 0, "effect": way, "attacker": battler, "defender": battler, "mons": []})


static func _come_out(view: Gen4BattleView, battler: int, look: Dictionary, ball: Gen4BallThrow) -> void:
	while ball.opened_at < 0 or ball.opened_at >= view.steps: # Its task runs before the ball's, and knows a step later.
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
	await view.stepped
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
	if _walks(view, battler, row["mon"]): # `ov12_0225CC58`
		await view.stepped
		await _walk(view, battler, WALKS_OUT)
		view.drop_mon(battler)
		return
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
	for count: int in ENDS:
		await view.stepped
	ball.close()
