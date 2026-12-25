class_name Gen4MoveEffectBodies
extends RefCounted

## What single moves do to the battlers themselves (`script_funcs_0.c`): out of shape, off the ground,
## coloured or shaken.

const BULK: Array = [[100, 150, 100, 50, 10], [150, 50, 50, 150, 10], [50, 100, 150, 100, 5], [100, 150, 100, 150, 5], [150, 100, 150, 100, 5]]
const MEDITATION: Array = [[100, 150, 100, 50, 8], [150, 50, 50, 150, 8], [50, 100, 150, 100, 8]]
const THINNER: Array = [[100, 10, 100, 180, 10]]
const FLATTER: Array = [[10, 10, 180, 0, 5]]
const TELEPORT_STEPS: int = 5
const GROWTH: Array[int] = [100, 115, 6]
const SPLASH: Array = [[100, 120, 100, 80, 0, 16], [120, 100, 80, 120, 16, 0], [100, 100, 120, 100, 0, 0]] ## Shapes, then how much lower.
const SPLASH_STEPS: int = 5
const SPLASHES: int = 3
const FLASH_WAIT: int = 6
const FULL: int = 16
const RED_MIX: int = 10
const WHITE_MIX: int = 6
const QUAKES: Array[int] = [12, 10, 8, 6, 4, 2, 1, 0]
const QUAKE_SWINGS: int = 5
const QUAKE_MIX: int = 10
const QUAKE_FLASH: int = 3
const FIELD_ROWS: int = Gen4MoveGround.FIELD_ROWS
const STRENGTHS: Dictionary = {150: 6, 110: 5, 90: 4, 70: 3, 50: 2, 30: 1} ## Magnitude's, by its power.
const SWINGS: int = 10
const WIGGLES: Array[Vector2i] = [Vector2i(20, 3), Vector2i(15, 3), Vector2i(10, 2), Vector2i(5, 2), Vector2i(0, 1)] ## Degrees and steps.
const WIGGLE_PIVOT: int = 100
const HOPS: int = 4
const HOP_PIVOT := Vector2i(16, 50)
const HOP_ANGLE: int = 15
const HOP_STEPS := Vector2i(3, 2) ## To lean, and to sink.
const HOP_DEPTH: int = 2
const SWAGGER: Array[int] = [10, 15, 8, 5, 18] ## Tenths, steps, then how long it stays large and how long after.
const NODS: int = 4
const NOD := Vector2i(0, 32)
const NOD_STEPS: int = 6
const THROW_ROUND: int = 64
const THROW_REACH: int = 32
const THROW_STEPS := Vector2i(2, 8)
const STARTLE: Array = [[100, 70, 100, 300, 4], [70, 100, 300, 100, 3]]
const STARTLE_SHAKE: Array[int] = [2, 1, 2]
const HORN_SHAKE: Array[int] = [4, 1, 4]
const HORN_STEPS: int = 4
const HORN_WAIT: int = 9
const HORN_WAYS: Array[Vector2i] = [Vector2i(40, -7), Vector2i(-40, 16)] ## Of who strikes, and of who is struck.
const SNATCH_STEPS: int = 15
const SNATCH_DEPTHS := Vector2i(10, -650)
const DRILL_BACK := Vector2i(-32, 0)
const DRILL_STEPS: Array[int] = [3, 8, 2, 4] ## Back, leaning, forward and upright again.
const DRILL_ANGLE: int = 20
const DRILL_WAITS: Array[int] = [3, 33]


static func strength(m: Gen4MoveAnimation, a: PackedInt32Array) -> void:
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var from: int = mon.centre.y
	await Gen4MoveEffectMons.tremble(m, mon, a[0], a[2])
	for time: int in 3:
		await m.ticked
		mon.fade(0, RED_MIX, 0, Color.RED)
		await m.once_not(mon.fading)
		mon.fade(RED_MIX, 0, 0, Color.RED)
		await m.once_not(mon.fading)
	await Gen4MoveEffectMons.unbend(m, mon, [[a[0], a[1], a[0], a[1], a[3]]], from)


static func bulk_up(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void:
	var mon: Gen4BattleMon = m.mon(m.attacker)
	await Gen4MoveEffectMons.unbend(m, mon, BULK, mon.centre.y)


static func meditate(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void:
	var mon: Gen4BattleMon = m.mon(m.attacker)
	await Gen4MoveEffectMons.squeeze(m, mon, MEDITATION, true, mon.centre.y, mon.picture_y)
	await m.ticked


static func growth(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## Not on its feet.
	var mon: Gen4BattleMon = m.mon(m.attacker)
	for time: int in 4:
		await m.ticked
		var back: bool = time & 1 != 0
		var small := Vector2i(GROWTH[0], GROWTH[0])
		var large := Vector2i(GROWTH[1], GROWTH[1])
		var path: Gen4MoveMotion = Gen4MoveMotion.swell(large if back else small, small if back else large, GROWTH[2])
		mon.fade(WHITE_MIX if back else 0, 0 if back else WHITE_MIX, 0, Color.WHITE)
		await m.follow(path, func() -> void: mon.stretch = path.at())
		while mon.fading():
			await m.ticked
	await m.ticked


static func teleport(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void:
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var from: int = mon.centre.y
	await Gen4MoveEffectMons.squeeze(m, mon, THINNER, true, from, mon.picture_y)
	await m.ticked
	var rise: Gen4MoveMotion = Gen4MoveMotion.line(Vector2i(0, mon.centre.y), Vector2i.ZERO, TELEPORT_STEPS)
	await m.follow(rise, func() -> void: mon.centre.y = rise.y)
	await m.ticked
	var path: Gen4MoveMotion = Gen4MoveMotion.swell(Vector2i(FLATTER[0][0], FLATTER[0][2]), Vector2i(FLATTER[0][1], FLATTER[0][3]), FLATTER[0][4])
	await m.follow(path, func() -> void:
		mon.stretch = path.at()
		mon.centre.y = -mon.picture_y - Gen4MoveMotion.sunk(mon.picture_y, path.y)) # Hung from its head.
	await m.ticked
	mon.centre.y = from
	mon.hidden = true
	mon.stretch = Vector2i(Gen4BattleMon.WHOLE, Gen4BattleMon.WHOLE)


static func flash(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void:
	var mon: Gen4BattleMon = m.mon(m.attacker)
	for ends: Vector2i in [Vector2i(0, FULL), Vector2i(FULL, 0)]:
		await m.ticked
		m.ground.fade(0, FIELD_ROWS, -2, ends.x, ends.y, Color.WHITE)
		mon.fade(ends.x, ends.y, 0, Color.BLACK)
		await m.once_not(func() -> bool: return m.ground.fading() or mon.fading())
		if ends.x == 0:
			await m.wait(FLASH_WAIT)
	await m.ticked


static func splash(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void:
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var from: int = mon.centre.y
	for time: int in SPLASHES:
		if time > 0:
			await m.ticked
		for row: Array in SPLASH:
			await m.ticked
			var path: Gen4MoveMotion = Gen4MoveMotion.swell(Vector2i(row[0], row[2]), Vector2i(row[1], row[3]), SPLASH_STEPS)
			var height: Gen4MoveMotion = Gen4MoveMotion.line(Vector2i(0, from + row[4]), Vector2i(0, from + row[5]), SPLASH_STEPS)
			await m.follow(path, func() -> void:
				height.update()
				Gen4MoveEffectMons.stand(mon, path, height.y, mon.picture_y))
	await m.ticked


static func earthquake(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void:
	var those: Array[Gen4BattleMon] = m.mons(Gen4MoveAnimation.Target.ALL if m.view.pairs else Gen4MoveAnimation.Target.ATTACKER | Gen4MoveAnimation.Target.DEFENDER)
	var from: Array = those.map(func(one: Gen4BattleMon) -> int: return one.centre.x)
	await m.ticked
	m.ground.fade(0, FIELD_ROWS, 1, 0, QUAKE_MIX, Color.BLACK)
	await m.once_not(m.ground.fading)
	for index: int in QUAKES.size():
		if index > 0:
			await m.ticked
		var path: Gen4MoveMotion = Gen4MoveMotion.shake(Vector2i(QUAKES[index], 0), 0, QUAKE_SWINGS)
		m.ground.blend(0, FIELD_ROWS, Color.BLACK if index & 1 == 0 else Color.WHITE, QUAKE_MIX)
		var lit: Array[int] = [QUAKE_FLASH]
		await m.follow(path, func() -> void:
			lit[0] -= 1
			if lit[0] == 0:
				m.ground.blend(0, FIELD_ROWS, Color.BLACK, 0)
			shift(m, those, from, path.x), true)
	await m.ticked


static func shift(m: Gen4MoveAnimation, those: Array[Gen4BattleMon], from: Array, by: int) -> void: ## All, and the battlefield with them.
	for index: int in those.size():
		those[index].centre.x = from[index] + by
	m.ground.behind().scroll.x = by


static func magnitude(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void:
	var reach: int = STRENGTHS.get(int(m.row.get("power", 0)), 0)
	var those: Array[Gen4BattleMon] = m.mons(Gen4MoveAnimation.Target.ALL)
	var from: Array = those.map(func(one: Gen4BattleMon) -> int: return one.centre.x)
	var path: Gen4MoveMotion = Gen4MoveMotion.shake(Vector2i(2 + reach, reach), 0, SWINGS)
	await m.ticked
	await m.follow(path, func() -> void:
		shift(m, those, from, path.x)
		m.ground.behind().scroll.y = path.y)
	await m.ticked


static func flail(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## The attacker rocks, or the defender is shaken from wherever the last swing left it.
	if a[0] != 0:
		var hit: Gen4BattleMon = m.mon(m.defender)
		var blows: Gen4MoveMotion = Gen4MoveMotion.shake(Vector2i(a[1], a[2]), a[3], a[4])
		await m.ticked
		await m.follow(blows, func() -> void: hit.centre += blows.at())
		await m.ticked
		return
	var mon: Gen4BattleMon = m.mon(m.attacker)
	mon.pivot.y = WIGGLE_PIVOT
	for time: int in WIGGLES.size() * 2:
		var side: int = Gen4MoveMotion.angle(WIGGLES[time / 2].x) * (-1 if time & 1 == 0 else 1)
		var path: Gen4MoveMotion = Gen4MoveMotion.value(side, -side, WIGGLES[time / 2].y)
		await m.follow(path, func() -> void: mon.turn.z = Gen4MoveEffectMons.radians(path.x))
	await m.ticked
	mon.turn.z = 0.0
	mon.pivot.y = 0


static func drill_peck(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void:
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var from: Vector2i = mon.centre
	var way: int = m.way(m.attacker)
	var across: bool = m.theirs(m.attacker) != m.theirs(m.defender)
	mon.pivot = Vector2i((m.way(m.defender) if across else -way) * Gen4BattleMon.HALF, Gen4BattleMon.HALF)
	var path: Gen4MoveMotion = Gen4MoveMotion.line(Vector2i.ZERO, DRILL_BACK * way, DRILL_STEPS[0])
	await m.follow(path, func() -> void: mon.centre = from + path.at())
	var lean: Gen4MoveMotion = Gen4MoveMotion.value(0, Gen4MoveMotion.angle(DRILL_ANGLE), DRILL_STEPS[1], way)
	await m.follow(lean, func() -> void: mon.turn.z = Gen4MoveEffectMons.radians(lean.x))
	await m.wait(DRILL_WAITS[0])
	path = Gen4MoveMotion.line(path.at(), Vector2i.ZERO, DRILL_STEPS[2])
	await m.follow(path, func() -> void: mon.centre = from + path.at())
	await m.wait(DRILL_WAITS[1])
	lean = Gen4MoveMotion.value(lean.x, 0, DRILL_STEPS[3])
	await m.follow(lean, func() -> void: mon.turn.z = Gen4MoveEffectMons.radians(lean.x))
	await m.ticked
	mon.centre = from
	mon.pivot = Vector2i.ZERO
	mon.turn.z = 0.0


static func playful_hops(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## From one foot to the other.
	var mon: Gen4BattleMon = m.mon(m.attacker if a[0] == 0 else m.defender)
	var from: Vector2i = mon.centre
	for hop: int in HOPS:
		var side: int = 1 if (hop & 1 != 0) == (m.way(m.attacker) > 0) else -1
		mon.pivot = HOP_PIVOT * Vector2i(side, 1)
		var top: int = Gen4MoveMotion.angle(HOP_ANGLE) * -side
		var lean: Gen4MoveMotion = Gen4MoveMotion.line(Vector2i.ZERO, Vector2i(top, 0), HOP_STEPS.x)
		await m.ticked
		lean.update()
		mon.turn.z = Gen4MoveEffectMons.radians(lean.x)
		var path: Gen4MoveMotion = Gen4MoveMotion.line(from, from + Vector2i(0, HOP_DEPTH), HOP_STEPS.y)
		await m.follow(path, func() -> void:
			lean.update()
			mon.centre = path.at()
			mon.turn.z = Gen4MoveEffectMons.radians(lean.x))
		lean = Gen4MoveMotion.line(Vector2i(top, 0), Vector2i.ZERO, HOP_STEPS.x)
		path = Gen4MoveMotion.line(from + Vector2i(0, HOP_DEPTH), from, HOP_STEPS.y)
		await m.follow(lean, func() -> void:
			path.update()
			mon.centre = path.at()
			mon.turn.z = Gen4MoveEffectMons.radians(lean.x))
		mon.centre = from
		mon.turn.z = 0.0
	await m.wait(2)
	mon.pivot = Vector2i.ZERO


static func swagger(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void:
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var from: int = mon.centre.y
	for size: Vector2i in [Vector2i(SWAGGER[0], SWAGGER[1]), Vector2i(SWAGGER[1], SWAGGER[0])]:
		var path: Gen4MoveMotion = Gen4MoveMotion.swell(Vector2i(size.x, size.x), Vector2i(size.y, size.y), SWAGGER[2], 10)
		await m.follow(path, func() -> void: Gen4MoveEffectMons.stand(mon, path, from, mon.picture_y))
		if size.x < size.y:
			await m.wait(SWAGGER[3])
	await m.ticked
	mon.stretch = Vector2i(Gen4BattleMon.WHOLE, Gen4BattleMon.WHOLE)
	await m.wait(SWAGGER[4])


static func nod(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## `Return`: twice down and up.
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var from: Vector2i = mon.centre
	for time: int in NODS:
		await m.ticked
		var ends: Array[Vector2i] = [Vector2i.ZERO, NOD]
		await _go(m, mon, from + ends[time & 1], from + ends[1 - (time & 1)], NOD_STEPS)
	await m.ticked


static func _go(m: Gen4MoveAnimation, mon: Gen4BattleMon, from: Vector2i, to: Vector2i, steps: int) -> void:
	var path: Gen4MoveMotion = Gen4MoveMotion.line(from, to, steps)
	await m.follow(path, func() -> void: mon.centre = path.at())


static func vital_throw(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void:
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var hit: Gen4BattleMon = m.mon(m.defender)
	var from: Vector2i = mon.centre
	var place: Vector2i = hit.centre
	var by := Vector2i(THROW_REACH * m.way(m.attacker), 0)
	await m.ticked
	await Gen4MoveEffectMons.revolve_once(m, mon, THROW_ROUND, m.theirs(m.attacker))
	var path: Gen4MoveMotion = Gen4MoveMotion.line(from, from + by, THROW_STEPS.x)
	await m.follow(path, func() -> void: mon.centre = path.at(), true)
	await _go(m, hit, place, place + by, THROW_STEPS.x)
	await _go(m, mon, from + by, from, THROW_STEPS.y)
	await _go(m, hit, place + by, place, THROW_STEPS.y)
	await m.ticked


static func startle(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## `FakeOut`: the defender starts, shaking.
	var mon: Gen4BattleMon = m.mon(m.defender)
	var from: Vector2i = mon.centre
	var shaking: Gen4MoveMotion = Gen4MoveMotion.shake(Vector2i(STARTLE_SHAKE[0], 0), STARTLE_SHAKE[1], STARTLE_SHAKE[2])
	for row: Array in STARTLE:
		var path: Gen4MoveMotion = Gen4MoveMotion.swell(Vector2i(row[0], row[2]), Vector2i(row[1], row[3]), row[4])
		await m.follow(path, func() -> void:
			shaking.update()
			mon.centre.x = from.x + shaking.x
			Gen4MoveEffectMons.stand(mon, path, from.y, mon.picture_y))
	await m.ticked
	mon.centre = from
	mon.stretch = Vector2i(Gen4BattleMon.WHOLE, Gen4BattleMon.WHOLE)


static func strike(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## `MegahornAttacker`.
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var from: Vector2i = mon.centre
	var far: Vector2i = from + HORN_WAYS[0] * m.way(m.attacker)
	var shaking: Gen4MoveMotion = Gen4MoveMotion.shake(Vector2i(HORN_SHAKE[0], 0), HORN_SHAKE[1], HORN_SHAKE[2])
	await m.ticked
	await m.follow(shaking, func() -> void: mon.centre = from + shaking.at())
	await _go(m, mon, from, far, HORN_STEPS)
	await m.wait(HORN_WAIT)
	await _go(m, mon, far, from, HORN_STEPS)
	await m.ticked
	mon.centre = from


static func be_struck(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## `MegahornDefender`, which shakes from wherever the last swing left it.
	var mon: Gen4BattleMon = m.mon(m.defender)
	var from: Vector2i = mon.centre
	var far: Vector2i = from + HORN_WAYS[1] * m.way(m.defender)
	var shaking: Gen4MoveMotion = Gen4MoveMotion.shake(Vector2i(HORN_SHAKE[0], 0), HORN_SHAKE[1], HORN_SHAKE[2])
	await m.ticked
	await _go(m, mon, from, far, HORN_STEPS)
	await m.follow(shaking, func() -> void: mon.centre += shaking.at())
	await _go(m, mon, far, from, HORN_STEPS)
	await m.ticked
	mon.centre = from


static func snatch(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## Off one side, past the defender, seen from the other side unless it is a partner, and in again.
	var mon: Gen4BattleMon = m.one(a[0])
	if mon == null:
		return
	var from: Vector2i = mon.centre
	var depth: int = mon.actor.depth
	var past: int = m.home(m.defender).y + from.y - m.home(m.attacker).y
	var sides := Vector2i(Gen4MoveEffectMons.WIDTH + Gen4MoveEffectMons.SIDE - 1, -Gen4MoveEffectMons.SIDE)
	var depths: Vector2i = SNATCH_DEPTHS
	if m.theirs(m.attacker):
		sides = Vector2i(sides.y, sides.x)
		depths = Vector2i(depths.y, depths.x)
	var turns: bool = m.theirs(m.attacker) != m.theirs(m.defender)
	mon.shadow_follows[1] = true
	await _pass(m, mon, Vector2i(from.x, sides.x), from.y, depths.x)
	if turns:
		mon.show_picture(Gen4Pics.picture(mon.data, mon.mon, Gen4Pics.Face.FRONT if mon.face() == Gen4Pics.Face.BACK else Gen4Pics.Face.BACK), mon.picture_y)
	await _pass(m, mon, sides, past, depths.y)
	if turns:
		mon.wear(mon.mon)
	await _pass(m, mon, Vector2i(sides.y, m.home(m.attacker).x), from.y, depth)
	mon.shadow_follows[1] = not mon.foe()


static func _pass(m: Gen4MoveAnimation, mon: Gen4BattleMon, ends: Vector2i, height: int, depth: int) -> void:
	mon.actor.depth = depth
	await _go(m, mon, Vector2i(ends.x, height), Vector2i(ends.y, height), SNATCH_STEPS)
