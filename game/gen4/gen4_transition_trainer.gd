class_name Gen4TransitionTrainer
extends Gen4TransitionEffect

## How a battle with a trainer begins (`overlay005/encounter_effect_core.c`; HeartGold's overlays 114,
## 117 and 119): Poké Balls that take the field away, by the ground and by who is the stronger, and
## the ones of Team Galactic, the Battle Frontier and double battles.

enum Kind { GRASS = 6, STRONG_GRASS, WATER, STRONG_WATER, CAVE, STRONG_CAVE, GRUNT = 27, BOSS, FRONTIER, DOUBLE }
const BALL: Array[int] = [2, 4, 3] ## The members with its characters, cells and animations.
const LARGE_BALL: Array[int] = [5, 7, 6]
const MARK: Array[int] = [8, 10, 9] ## Team Galactic's.
const BALL_COLOURS: int = 0
const MARK_COLOURS: int = 1
const JOHTO: Dictionary[int, Kind] = { ## HeartGold's numbers. It has the same ones, but the stronger trainer's where the weaker's were.
	6: Kind.STRONG_GRASS, 7: Kind.GRASS, 8: Kind.STRONG_WATER, 9: Kind.WATER, 10: Kind.STRONG_CAVE, 11: Kind.CAVE,
	37: Kind.FRONTIER, 38: Kind.DOUBLE, 39: Kind.GRUNT,
}
const JOHTO_BALL: Array[int] = [4, 6, 5]
const JOHTO_LARGE_BALL: Array[int] = [7, 9, 8]
const JOHTO_MARK: Array[int] = [156, 158, 157] ## Team Rocket's, in place of the grunts' balls.
const JOHTO_MARK_COLOURS: int = 3
const MIDDLE := Vector2(128, 96)
const ABOVE: int = -32
const BELOW: int = 224
const STAIR: Array[int] = [0, 2, 5, 7, 1, 6, 3, 4] ## `Unk_ov5_021F9988`: the columns a row of blocks falls in.
const BLOCK: int = 32
const GRUNT_BALLS: Array[Array] = [ ## `Unk_ov5_021F9E94`: from, to and the rate at first, across and down; the wait before, and the turns.
	[260.0, 128.0, -30.0, 0.0, 100.0, 20.0, 4, 2], [-16.0, 128.0, 30.0, 160.0, 100.0, -20.0, 3, 1], [0.0, 128.0, 30.0, -16.0, 100.0, 20.0, 4, -3],
	[140.0, 128.0, -10.0, 160.0, 100.0, -20.0, 2, -2], [260.0, 128.0, -30.0, 80.0, 100.0, 1.0, 3, -3], [0.0, 128.0, 30.0, 160.0, 100.0, -20.0, 3, 1],
]
const SECTORS: Array[Array] = [[0x00, 0x17], [0x2D, 0x16], [0x2D, 0x44], [0x5A, 0x43], [0x5B, 0x71], [0x87, 0x70], [0x87, 0x9E], [0xB4, 0x9D]] ## `Unk_ov5_021F9A2C`, in degrees.

var _ball: Array[int] = BALL
var _large_ball: Array[int] = LARGE_BALL
var _coloured: int = BALL_COLOURS
var _over: int = 0 ## Of the balls thrown one after another, how many are.


func play(kind: int) -> void:
	if family == &"heartgold":
		kind = JOHTO[kind]
		_ball = JOHTO_MARK if kind == Kind.GRUNT else JOHTO_BALL
		_large_ball = JOHTO_LARGE_BALL
		_coloured = JOHTO_MARK_COLOURS if kind == Kind.GRUNT else BALL_COLOURS
	await ticked
	match kind:
		Kind.GRASS:
			await _halves()
		Kind.STRONG_GRASS:
			await _crossing()
		Kind.WATER:
			await _sinking()
		Kind.STRONG_WATER:
			await _rising()
		Kind.CAVE:
			await _nearing()
		Kind.STRONG_CAVE:
			await _falling()
		Kind.GRUNT:
			await _swarm()
		Kind.BOSS:
			await _mark()
		Kind.FRONTIER:
			await _looming()
		Kind.DOUBLE:
			await _four_ways()
	await ticked


func ball(of: Array[int], at: Vector2 = MIDDLE, order: int = 0) -> Gen4Sprite:
	return sprite(of, _coloured, at, false, 0, 0, order)


static func _size(ball_of: Gen4Sprite, tween: Gen4Tween) -> void:
	ball_of.scale = Vector2.ONE * tween.at()


func _halves() -> void: ## One ball comes nearer and breaks in two, each half taking its half of the screen along.
	var upper: Gen4Sprite = ball(_large_ball)
	var lower: Gen4Sprite = ball(_large_ball, MIDDLE, 2)
	await after_flash(DARK)
	await ticked
	var near: Gen4Tween = Gen4Tween.curved(0.01, 1.0, 2.0 / Gen4Tween.ONE, 10)
	var turned: Gen4Tween = Gen4Tween.whole(0, WHOLE_TURN, 10)
	_size(upper, near)
	_size(lower, near)
	upper.visible = true
	lower.visible = true
	await follow([near, turned], func() -> void:
		_size(upper, near)
		_size(lower, near)
		turn(upper, turned.value)
		turn(lower, turned.value - 0x100))
	await ticked
	slice(LINES / 2, 6, 0.0, EDGE, 10.0)
	upper.play(1)
	lower.play(2)
	turn(upper, 0)
	turn(lower, 0)
	var apart: Gen4Tween = Gen4Tween.curved(0.0, EDGE, 10.0, 6)
	var close: Gen4Tween = pull(-500.0, -10.0, 6)
	while not gone:
		await ticked
		apart.step()
		close.step()
		look_from(close)
		upper.position.x = MIDDLE.x - apart.at()
		lower.position.x = MIDDLE.x + apart.at()


func _crossing() -> void: ## Two balls roll past each other and the screen comes apart between them.
	var first: Gen4Sprite = ball(_ball)
	var second: Gen4Sprite = ball(_ball)
	await after_flash(WHITE)
	await ticked
	var across: Gen4Tween = Gen4Tween.straight(-192.0, 192.0, 8)
	var turned: Gen4Tween = Gen4Tween.whole(0, WHOLE_TURN * 2, 8)
	first.visible = true
	second.visible = true
	var roll: Callable = func() -> void:
		first.position = Vector2(MIDDLE.x - across.at(), 64.0)
		second.position = Vector2(MIDDLE.x + across.at(), 128.0)
		turn(first, turned.value)
		turn(second, -turned.value)
	roll.call()
	await follow([across, turned], roll)
	await ticked
	split(8, 1.0)
	await _close_until_gone(pull(-500.0, -10.0, 8))


func _close_until_gone(close: Gen4Tween) -> void:
	while not gone:
		await ticked
		close.step()
		look_from(close)


func _sinking() -> void: ## A ball comes out of the waves and draws the screen into itself.
	var balls: Array[Gen4Sprite] = [ball(_large_ball), ball(_large_ball, MIDDLE, 1)]
	_wave_after(12)
	await after_flash(DARK)
	await ticked
	var solid: Gen4Tween = Gen4Tween.whole(0, 16, 8)
	var turned: Gen4Tween = Gen4Tween.whole(0, WHOLE_TURN, 8)
	for each: Gen4Sprite in balls:
		see_through(each, 0)
		each.visible = true
	while not solid.done:
		await ticked
		solid.step()
		var late: int = turned.value
		turned.step()
		turn(balls[0], 0 if turned.done else turned.value)
		turn(balls[1], 0 if turned.done else late)
		for each: Gen4Sprite in balls:
			see_through(each, solid.value)
	await ticked
	var small: Gen4Tween = Gen4Tween.curved(1.0, 0.01, 0.1, 8)
	var close: Gen4Tween = pull(-500.0, -10.0, 8)
	wipe(24, 8)
	while not (small.done and gone):
		await ticked
		small.step()
		close.step()
		look_from(close)
		for each: Gen4Sprite in balls:
			_size(each, small)


func _wave_after(frames: int) -> void:
	await wait(frames)
	wave(2, 12, true)


func _rising() -> void: ## Three balls come up through the waves, each leaving a third of the screen black.
	_wave_after(14)
	await after_flash(WHITE)
	await wait(7)
	var close: Gen4Tween = pull(-500.0, -10.0, 16)
	_rise(43.0, 1)
	await wait(5)
	_rise(215.0, -1)
	await wait(3)
	_rise(129.0, 1)
	while _over < 3:
		await ticked
		close.step()
		look_from(close)


func _rise(x: float, turns: int) -> void:
	var up: Gen4Tween = Gen4Tween.whole(231, ABOVE, 6)
	var turned: Gen4Tween = Gen4Tween.whole(0, WHOLE_TURN * turns, 6)
	var below: Gen4Tween = Gen4Tween.whole(312, 0, 6)
	var risen: Gen4Sprite = ball(_ball, Vector2(x, 231.0), _over)
	risen.visible = true
	await beside([up, turned, below], func() -> void:
		risen.position.y = up.value
		turn(risen, turned.value)
		curtain.fill(Rect2i(int(x) - 43, below.value - 32, 86, 64)))
	_over += 1


func _nearing() -> void: ## One ball falls past, larger and larger.
	var one: Gen4Sprite = ball(_ball, Vector2(MIDDLE.x, ABOVE))
	await after_flash(DARK)
	await ticked
	var down: Gen4Tween = Gen4Tween.curved(0.0, 256.0, 2.0, 12)
	var near: Gen4Tween = Gen4Tween.curved(0.1, 2.0, 0.0, 12)
	var turned: Gen4Tween = Gen4Tween.whole(0, WHOLE_TURN, 12)
	_size(one, near)
	one.visible = true
	await follow([down, near, turned], func() -> void:
		one.position.y = ABOVE + down.at()
		_size(one, near)
		turn(one, turned.value))
	one.visible = false
	await ticked
	wipe(18, 8)
	await _close_until_gone(pull(-1000.0, 10.0, 8))


func _falling() -> void: ## Three balls fall past, and then the dark does, block by block.
	await after_flash(WHITE)
	await ticked
	_fall(128.0, 1)
	await ticked
	_fall(208.0, -1)
	await wait(3)
	_fall(48.0, 1)
	while _over < 3:
		await ticked
	await ticked
	var close: Gen4Tween = pull(-1000.0, 10.0, 64)
	_over = 0
	for block: int in LINES / BLOCK * STAIR.size() + 1:
		await ticked
		close.step()
		look_from(close)
		if block > 0:
			curtain.fill(Rect2i(STAIR[(block - 1) % 8] * BLOCK, LINES - ((block - 1) / 8 + 1) * BLOCK, BLOCK, BLOCK))


func _fall(x: float, turns: int) -> void:
	var down: Gen4Tween = Gen4Tween.whole(ABOVE, BELOW, 5)
	var turned: Gen4Tween = Gen4Tween.whole(0, WHOLE_TURN * turns, 5)
	var fallen: Gen4Sprite = ball(_ball, Vector2(x, ABOVE))
	fallen.visible = true
	await beside([down, turned], func() -> void:
		fallen.position.y = down.value
		turn(fallen, turned.value))
	_over += 1


func _swarm() -> void: ## Six balls whirl into the middle.
	await after_flash(DARK)
	for row: Array in GRUNT_BALLS:
		await wait(int(row[6]) + 1)
		_whirl(row)
	while _over < GRUNT_BALLS.size():
		await ticked
	await ticked
	await wipe_away(34, 12)


func _whirl(row: Array) -> void:
	var one: Gen4Sprite = ball(_ball, Vector2(row[0], row[3]))
	var across: Gen4Tween = Gen4Tween.curved(row[0], row[1], row[2], 8)
	var down: Gen4Tween = Gen4Tween.curved(row[3], row[4], row[5], 8)
	var small: Gen4Tween = Gen4Tween.curved(2.0, 0.01, -0.4, 8)
	var turned: Gen4Tween = Gen4Tween.whole(0, WHOLE_TURN * int(row[7]), 8)
	one.visible = true
	await beside([across, down, small, turned], func() -> void:
		one.position = Vector2(across.at(), down.at())
		_size(one, small)
		turn(one, turned.value))
	one.visible = false
	_over += 1


func _looming() -> void: ## A ball shows, and shrinks with what is left of the screen.
	var one: Gen4Sprite = ball(_large_ball)
	await after_flash(WHITE)
	await ticked
	await _appear(one, 12)
	await ticked
	var small: Gen4Tween = Gen4Tween.curved(1.0, 0.1, 1.0 / Gen4Tween.ONE, 6)
	wipe(16, 6)
	while not (small.done and gone):
		await ticked
		small.step()
		_size(one, small)


func _appear(one: Gen4Sprite, steps: int) -> void:
	var solid: Gen4Tween = Gen4Tween.whole(0, 16, steps)
	see_through(one, 0)
	one.visible = true
	await follow([solid], func() -> void: see_through(one, solid.value))


func _four_ways() -> void:
	var balls: Array[Gen4Sprite] = [ball(_ball), ball(_ball), ball(_ball), ball(_ball)]
	await after_flash(WHITE)
	await ticked
	var down: Gen4Tween = Gen4Tween.curved(0.0, 128.0, 0.1, 4)
	var across: Gen4Tween = Gen4Tween.curved(0.0, 160.0, 0.1, 4)
	for each: Gen4Sprite in balls:
		each.visible = true
	await follow([across, down], func() -> void:
		balls[0].position.y = MIDDLE.y - down.at()
		balls[1].position.y = MIDDLE.y + down.at()
		balls[2].position.x = MIDDLE.x - across.at()
		balls[3].position.x = MIDDLE.x + across.at())
	await ticked
	await wipe_away(34, 8)


func _mark() -> void: ## Team Galactic's mark, and eight black fans that close over it.
	var mark: Gen4Sprite = sprite(MARK, MARK_COLOURS, MIDDLE, false, 0, 1)
	await after_flash(WHITE)
	await ticked
	await _appear(mark, 15)
	await wait(16)
	curtain.fill(Rect2i(0, 93, EDGE + 1, 6))
	var grain: Gen4Tween = Gen4Tween.whole(0, 14, 16)
	var closed: Array[Gen4Tween] = [grain]
	for sector: Array in SECTORS:
		closed.append(Gen4Tween.whole(sector[0] * WHOLE_TURN / 360, sector[1] * WHOLE_TURN / 360, 16))
	await follow(closed, func() -> void:
		coarsen(mark, grain.value)
		_close_fans(closed))


func _close_fans(closed: Array[Gen4Tween]) -> void: ## `ov5_021DEB04`: each from the angle it starts at to the one it is at, above the middle and, turned round, below it.
	var parts: Array[Rect2i] = []
	for fan: int in SECTORS.size():
		var first: int = NdsFixed.slope(SECTORS[fan][0] * WHOLE_TURN / 360)
		var last: int = NdsFixed.slope(closed[fan + 1].value)
		for line: int in LINES / 2:
			var high: int = (LINES / 2 - 1 - line) * NdsFixed.ONE
			var from: int = NdsFixed.times(first, high) >> NdsFixed.SHIFT
			var to: int = NdsFixed.times(last, high) >> NdsFixed.SHIFT
			var wide: int = absi(to - from) + 1
			parts.append(_inside(MIDDLE.x - maxi(from, to), line, wide))
			parts.append(_inside(MIDDLE.x + mini(from, to), LINES - 1 - line, wide))
	curtain.shape(parts.filter(func(part: Rect2i) -> bool: return part.has_area()))


static func _inside(x: float, line: int, wide: int) -> Rect2i:
	return Rect2i(int(x), line, wide, 1).intersection(Rect2i(Vector2i.ZERO, Gen4Surface.SIZE))
