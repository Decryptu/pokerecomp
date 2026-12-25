class_name Gen4MoveEffectBacks
extends RefCounted

## What single moves do on background 2, where a battler can be a flat picture that melts, waves or is
## seen through.

const HALF := Vector2i(40, 40)
const MELT_WAY := Vector2i(80, 40)
const MELT_STEPS: int = 24
const MELT_EDGE: int = 8
const MELT_WAVES: Array[int] = [5, 8, 80] ## Degrees for each line, pixels, and pace.
const GONE := Vector2i(0, 31)
const HERE := Vector2i(31, 0)
const MELT_FADE: int = 16
const MELT_WAIT: int = 9
const SPITE_WAVES: Array[int] = [5, 5, 100]
const SPITE_LIGHT: Array[Vector2i] = [Vector2i(0, 8), Vector2i(16, 8)]
const SPITE_STEPS := Vector2i(24, 33)
const SPITE_SHADE: int = 8
const FULL: int = 16
const BENDS: Array[Vector2i] = [Vector2i(5, 16), Vector2i(-5, -16), Vector2i(10, 20)] ## Extrasensory's: tenths of a pixel for each line from the middle, and pixels of a wave.
const BEND_STEPS: int = 18
const BEND_EDGE: int = 8
const BLENDING_WAVES: Array[int] = [160, 2, 12, 200] ## Lines, degrees, pixels and pace of the battlefield Camouflage shows.
const BLENDING_STEPS := Vector2i(16, 120)
const CHANGE_LIGHT := Vector2i(12, 4)
const CHANGE_STEPS: int = 22
const CHANGE_PACE: int = 3
const LINE_LIGHT: int = 8 ## Of 31.
const LINE: int = 2
const LINES: int = 39
const CURTAIN_STEPS := Vector2i(9, 8)
const WAVES_END: int = 80


static func acid_armor(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## The attacker's picture on background 2 leans over, flows down and is gone for a moment.
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var layer: Gen4Layer = m.ground.over
	if layer == null:
		return
	var top: int = mon.centre.y - mon.lift - HALF.y
	var edges := Vector2i(maxi(top - MELT_EDGE, 0), mini(top + HALF.y * 2 + MELT_EDGE, Gen4MoveWaves.LINES))
	var way: int = m.way(m.attacker)
	var waves := Gen4MoveWaves.new(edges.x, edges.y, MELT_WAVES[0], MELT_WAVES[1] * way, MELT_WAVES[2])
	var path: Gen4MoveMotion = Gen4MoveMotion.line(Vector2i.ZERO, MELT_WAY * Vector2i(way, 1), MELT_STEPS)
	mon.hidden = true
	if m.type_of(m.attacker) in [3, 4]:
		m.ground.raise_over()
	await m.follow(path, _melt.bind(layer, path, waves, edges), true)
	var light: Gen4MoveMotion = Gen4MoveMotion.line(Vector2i(HERE.x, HERE.y), GONE, MELT_FADE)
	m.mix(HERE.x, HERE.y, true)
	await m.follow(light, func() -> void:
		m.remix(light.x, light.y)
		_melt(layer, path, waves, edges))
	Gen4MoveGround.bend(layer, Gen4MoveWaves.none(), Gen4MoveWaves.none())
	await m.wait(MELT_WAIT)
	await m.dissolve(Vector2i(GONE.x, HERE.x), Vector2i(GONE.y, HERE.y), MELT_FADE)
	mon.hidden = false
	await m.ticked
	m.ground.clear_over()


static func _melt(layer: Gen4Layer, path: Gen4MoveMotion, waves: Gen4MoveWaves, edges: Vector2i) -> void:
	var lines: PackedInt32Array = Gen4MoveWaves.none()
	var drops: PackedInt32Array = Gen4MoveWaves.none()
	for line: int in range(edges.x, edges.y + 1):
		var at: int = posmod(line - 1, Gen4MoveWaves.LINES)
		lines[at] = -(edges.x + HALF.y - line) * path.x / 100
		drops[at] = -(edges.y - line) * path.y / 100
	Gen4MoveGround.bend(layer, waves.step(lines), drops)


static func spite(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## The defender's picture on background 2 waves over it, dark.
	var mon: Gen4BattleMon = m.mon(m.defender)
	var layer: Gen4Layer = m.ground.over
	if layer == null:
		return
	var copy: Gen4MoveSprite = m.copies.get(0)
	var top: int = mon.centre.y - mon.lift - HALF.y
	var waves := Gen4MoveWaves.new(top, top + WAVES_END, SPITE_WAVES[0], SPITE_WAVES[1], SPITE_WAVES[2])
	var covered: bool = m.type_of(m.defender) in [2, 5]
	if copy != null:
		copy.away = not covered
		copy.rank(Gen4MoveAnimation.COPY_RANK, 2)
	if not covered:
		m.ground.raise_over()
	m.mix(SPITE_LIGHT[0].x, SPITE_LIGHT[1].x, true)
	m.ground.blend(Gen4MoveGround.MON_ROW, 1, Color.BLACK, SPITE_SHADE)
	var light: Gen4MoveMotion = Gen4MoveMotion.line(Vector2i(SPITE_LIGHT[0].x, SPITE_LIGHT[1].x), Vector2i(SPITE_LIGHT[0].y, SPITE_LIGHT[1].y), SPITE_STEPS.x)
	var each: Callable = func() -> void:
		m.remix(light.x, light.y)
		mon.hidden = mon.hidden or covered and not m.vanished(m.defender)
		Gen4MoveGround.bend(layer, waves.step(Gen4MoveWaves.none()))
	await m.follow(light, each)
	for step: int in SPITE_STEPS.y:
		await m.ticked
		each.call()
	light = Gen4MoveMotion.line(light.at(), Vector2i(SPITE_LIGHT[0].x, SPITE_LIGHT[1].x), SPITE_STEPS.x)
	await m.follow(light, each)
	await m.wait(2)
	if not m.vanished(m.defender):
		mon.hidden = false
	m.ground.clear_over()


static func extrasensory(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## The defender is bent to and fro.
	var mon: Gen4BattleMon = m.mon(m.defender)
	var layer: Gen4Layer = m.ground.over
	if layer == null:
		return
	if not m.vanished(m.defender):
		mon.hidden = true
	if m.type_of(m.defender) in [3, 4]:
		m.ground.raise_over()
	var way: int = 1
	for how: Vector2i in BENDS:
		for step: int in BEND_STEPS:
			await m.ticked
			way = -way
			Gen4MoveGround.bend(layer, _bent(mon.centre.y - mon.lift, how, way))
	await m.ticked
	if not m.vanished(m.defender):
		mon.hidden = false
	m.ground.clear_over()


static func _bent(middle: int, how: Vector2i, way: int) -> PackedInt32Array: ## `ExtrasensoryContext_UpdateScroll`: two lines in four are off by a pixel, now to one side, now to the other.
	var out: PackedInt32Array = Gen4MoveWaves.none()
	var first: int = maxi(middle - HALF.y - BEND_EDGE, 0)
	for line: int in range(first, mini(middle + HALF.y + BEND_EDGE, Gen4MoveWaves.LINES)):
		var reach: int = (how.y + (way if line & 2 != 0 else -way)) * Gen4MoveMotion.ONE
		var angle: int = Gen4MoveMotion.angle(180) + Gen4MoveMotion.angle(180) / (HALF.y * 2) * (line - first) & Gen4MoveMotion.TURN - 1
		out[posmod(line - 1, Gen4MoveWaves.LINES)] = (Gen4MoveMotion.times(Gen4MoveMotion.sine(angle), reach) >> 12) + (line - middle) * how.x / 10
	return out


static func superpower(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## The battlefield it loads for the attacker's outline is never turned on.
	if m.copies.has(0):
		m.copies[0].away = true
	await m.ticked


static func camouflage(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## The attacker turns into the battlefield behind it, which waves.
	var mon: Gen4BattleMon = m.mon(m.attacker)
	if not m.copies.has(0) or not m.copies.has(1):
		return
	m.copies[1].clear = true
	m.ground.show_field()
	m.ground.cut_out(m.copies[0])
	var layer: Gen4Layer = m.ground.over
	var waves := Gen4MoveWaves.new(0, BLENDING_WAVES[0], BLENDING_WAVES[1], BLENDING_WAVES[2], BLENDING_WAVES[3])
	var light: Gen4MoveMotion = Gen4MoveMotion.line(Vector2i(FULL, 2), Vector2i(2, FULL), BLENDING_STEPS.x)
	m.mix(FULL, 2)
	await m.follow(light, func() -> void:
		mon.hidden = true
		m.remix(light.x, light.y))
	for step: int in BLENDING_STEPS.y:
		await m.ticked
		Gen4MoveGround.bend(layer, waves.step(Gen4MoveWaves.none()))
	Gen4MoveGround.bend(layer, Gen4MoveWaves.none())
	await m.dissolve(Vector2i(2, FULL), Vector2i(FULL, 2), BLENDING_STEPS.x)
	mon.hidden = false
	await m.ticked
	m.ground.clear_over()


static func rise(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `StatChangeUp`, and `StatChangeHeal`.
	await _change(m, a, CHANGE_PACE)


static func fall(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `StatChangeDown`.
	await _change(m, a, -CHANGE_PACE)


static func shine(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `StatChangeMetal`.
	await _change(m, a, -CHANGE_PACE * 2)


static func _change(m: Gen4MoveAnimation, a: PackedInt32Array, pace: int) -> void: ## A picture that passes over the attacker or the defender, in its outline (`BattleAnimTask_StatChange`).
	var type: int = m.type_of(m.attacker if a[1] == 0 else m.defender)
	for slot: int in 2:
		if m.copies.has(slot):
			m.copies[slot].rank(Gen4MoveAnimation.COPY_RANK, 2)
	if m.copies.has(2):
		m.copies[2].away = m.copies[2].away or type < 2
		m.copies[2].rank(Gen4MoveAnimation.COPY_RANK, 3 if type in [3, 4] else 1)
	if not m.copies.has(1):
		return
	await m.ticked
	m.ground.load_change(a[0])
	var layer: Gen4Layer = m.ground.over
	if layer == null:
		return
	m.ground.raise_over()
	m.ground.cut_out(m.copies[1])
	layer.scroll.y = pace
	for step: int in CHANGE_STEPS + 1:
		await m.ticked
		layer.scroll.y += pace
		if step == 0:
			m.mix(CHANGE_LIGHT.x, CHANGE_LIGHT.y, true)
	for step: int in CHANGE_LIGHT.x:
		await m.ticked
		layer.scroll.y += pace
		m.remix(CHANGE_LIGHT.x - step - 1, CHANGE_LIGHT.y + step + 1)
	m.ground.clear_over()
	for slot: int in m.copies:
		m.copies[slot].away = m.copies[slot].away or slot < 3
	await m.ticked


static func sketch(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## The defender's picture is drawn from its feet up, one line at a time.
	var mon: Gen4BattleMon = m.mon(m.defender)
	var layer: Gen4Layer = m.ground.over
	if layer == null:
		return
	if m.type_of(m.defender) in [3, 4]:
		m.ground.raise_over()
	var solid: int = mon.actor.solid
	var corner := Vector2i(mon.centre.x - HALF.x, mon.centre.y - mon.lift + HALF.y)
	mon.actor.solid = LINE_LIGHT
	layer.shown = Rect2i(corner, Vector2i.ZERO)
	for line: int in LINES:
		await m.ticked
		mon.actor.part = Rect2i(line & 1, HALF.y * 2 - (line + LINE) * LINE, HALF.x * 2 - 1, LINE)
		await m.ticked
		for half: int in LINE:
			await m.ticked
			var grown: int = line * LINE + half + 1
			layer.shown = Rect2i(corner - Vector2i(0, grown), Vector2i(HALF.x * 2, grown * 2))
	await m.ticked
	mon.actor.part = Rect2i()
	await m.ticked
	mon.actor.solid = solid


static func curtain(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## `FakeOutCurtain`: the battlefield is shut from both sides as all goes white.
	await m.wait(CURTAIN_STEPS.x)
	m.ground.fade(0, Gen4MoveGround.FIELD_ROWS, 0, 0, FULL, Color.WHITE)
	var layer: Gen4Layer = m.ground.behind()
	var path: Gen4MoveMotion = Gen4MoveMotion.line(Vector2i(Gen4Surface.SIZE.x / 2 - 1, 0), Vector2i.ZERO, CURTAIN_STEPS.y)
	await m.follow(path, func() -> void: layer.shown = Rect2i(Gen4Surface.SIZE.x / 2 - 1 - path.x, 0, path.x * 2 + 1, Gen4Surface.SIZE.y))
	await m.once_not(m.ground.fading)
	layer.shown = Rect2i(Vector2i.ZERO, Gen4Surface.SIZE)
	m.ground.fade(0, Gen4MoveGround.FIELD_ROWS, 0, FULL, 0, Color.WHITE)
	await m.once_not(m.ground.fading)
	await m.ticked
