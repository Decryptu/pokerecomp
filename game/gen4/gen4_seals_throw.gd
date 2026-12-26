class_name Gen4SealsThrow
extends Gen4BattleView

## The ball thrown to see what its seals do (`THROW_*_STATE_ID` of `capsule_menu/manager.c`).

const SPOT: int = 1 ## The foe's, as battler and as the kind of throw.
const MON_AT := Vector2i(192, 48)
const GROW: int = 0x20
const OPEN_FOR: int = 3 ## Steps before anything comes out.
const LINGER: int = 30


func _init(over: Gen4Page) -> void:
	super(over, {}, {})


func _furnish(_options: Dictionary) -> void:
	stage = Gen4Stage.on(top, SCENE_PRIORITY)


func step(_pad: Gen4Pad) -> void:
	if mons[SPOT] != null:
		mons[SPOT].step()
	stage.step()
	stepped.emit()


func show(mon: Dictionary, seals: Array) -> void: ## [param seals] as `[kind, x, y]`.
	var number: int = Gen4HeartGoldSummaryMarks.ball_of(mon)
	var ball := Gen4BallThrow.new(self, SPOT, number)
	ball.let_go()
	while not ball.opened:
		await stepped
	for count: int in OPEN_FOR:
		await stepped
	var burst: Array[bool] = [seals.is_empty()]
	_burst(seals, burst)
	page.sound(&"SEQ_SE_DP_CUSTOM05")
	var out: Gen4BattleMon = put_mon(SPOT, mon)
	out.centre = MON_AT + Vector2i(0, out.picture_y)
	out.lift = 0
	out.shadowless = true
	await _stretch(out, 0, Gen4BattleMon.WHOLE)
	while ball.busy:
		await stepped
	ball.close()
	out.animate()
	while not burst[0] or out.animating():
		await stepped
	for count: int in LINGER:
		await stepped
	ball = Gen4BallThrow.new(self, SPOT, number)
	stage.opaque = true
	ball.recall()
	await _stretch(out, Gen4BattleMon.WHOLE, 0)
	while ball.busy:
		await stepped
	ball.close()
	stage.opaque = false
	drop_mon(SPOT)


func _burst(seals: Array, done: Array[bool]) -> void:
	if not seals.is_empty():
		await Gen4BallSparks.open(self, SPOT, {"seals": seals})
		done[0] = true


func _stretch(mon: Gen4BattleMon, from: int, to: int) -> void: ## Its feet stay where they are.
	var reach: int = Gen4BattleMon.HALF - mon.picture_y
	var now: int = from
	while true:
		mon.stretch = Vector2i(now, now)
		mon.offset.y = reach - (reach * now >> 8)
		mon.settle()
		if now == to:
			return
		await stepped
		now = int(move_toward(now, to, GROW))


func close() -> void:
	drop_mon(SPOT)
	stage.queue_free()
