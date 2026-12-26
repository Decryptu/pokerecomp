class_name Gen4MoveEffectMons
extends RefCounted

## The effects any move may use on the battlers themselves (`script_funcs_3.c`): shaken, moved, turned,
## stretched, coloured, hidden or shown bit by bit.

const RISE: int = 8 ## How far above its place a round begins, so that it passes through it.
const SIDE: int = 80 ## How far off the screen one is gone.
const WIDTH: int = 256
const HALF := Vector2i(40, 40)
const TREMBLE: Array[int] = [2, 10] ## Pixels, and how often.
const PICTURE: int = 80


static func shake(m: Gen4MoveAnimation, a: PackedInt32Array) -> void:
	var path: Gen4MoveMotion = Gen4MoveMotion.shake(Vector2i(a[0], a[1]), a[2], a[3])
	var those: Array = []
	if a[4] & Gen4MoveAnimation.Target.BATTLERS != 0:
		those = m.mons(a[4])
	elif a[4] & Gen4MoveAnimation.Target.COPIES != 0:
		those = m.copies_of(a[4])
	var from: Array = those.map(func(one: Variant) -> Vector2i: return one.centre)
	await m.ticked
	await m.follow(path, func() -> void:
		for index: int in those.size():
			those[index].centre = from[index] + path.at()
		if a[4] & Gen4MoveAnimation.Target.GROUND != 0:
			m.ground.behind().scroll.x = path.x)
	await m.ticked


static func fade(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `FadeBattlerSprite`: into a colour and back.
	var mon: Gen4BattleMon = m.one(a[0])
	if mon == null:
		return
	var colour: Color = Gen4Palette.colour_of(a[3])
	var held: int = a[5]
	for time: int in maxi(a[2], 1):
		await m.ticked
		mon.fade(0, a[4], a[1], colour)
		await m.once_not(mon.fading)
		await m.wait(held + 1)
		held = 0
		mon.fade(a[4], 0, a[1], colour)
		await m.once_not(mon.fading)
	await m.ticked


static func stretch(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `ScaleBattlerSprite`; it stays so only the first time.
	var mon: Gen4BattleMon = m.one(a[0])
	if mon == null:
		return
	var from: int = mon.centre.y
	var height: int = mon.lift + 16
	var held: int = a[6] >> 16 & 0xFFFF
	var small := Vector2i(a[1], a[3])
	var large := Vector2i(a[2], a[4])
	for time: int in maxi(a[6] & 0xFFFF, 1):
		if time > 0:
			await m.ticked
		await _swell(m, mon, Gen4MoveMotion.swell(small, large, a[7] >> 16 & 0xFFFF, a[5]), from, height)
		await m.wait(held + 1)
		held = 0
		await _swell(m, mon, Gen4MoveMotion.swell(large, small, a[7] & 0xFFFF, a[5]), from, height)
	await m.ticked
	mon.stretch = Vector2i(Gen4BattleMon.WHOLE, Gen4BattleMon.WHOLE)


static func _swell(m: Gen4MoveAnimation, mon: Gen4BattleMon, path: Gen4MoveMotion, from: int, height: int) -> void:
	path.update()
	mon.stretch = path.at()
	await m.follow(path, func() -> void: stand(mon, path, from, height))


static func stand(one: Variant, path: Gen4MoveMotion, from: int, height: int) -> void: ## A battler or a copy of one, as large as [param path] says, on its feet.
	one.stretch = path.at()
	one.centre.y = from + Gen4MoveMotion.sunk(height, path.y)


## Through [param rows] of a width and the next, a height and the next, and steps; [param gap] is a step
## more before each.
static func squeeze(m: Gen4MoveAnimation, one: Variant, rows: Array, gap: bool, from: int, height: int) -> void:
	for row: Array in rows:
		if gap:
			await m.ticked
		var path: Gen4MoveMotion = Gen4MoveMotion.swell(Vector2i(row[0], row[2]), Vector2i(row[1], row[3]), row[4])
		await m.follow(path, func() -> void: stand(one, path, from, height))


static func hide(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## Only the first of those asked for.
	var mon: Gen4BattleMon = m.one(a[0])
	if mon != null and (a[1] != 0 or not m.vanished(m.battlers(a[0])[0])):
		mon.hidden = a[1] != 0


static func blink(m: Gen4MoveAnimation, a: PackedInt32Array) -> void:
	var mon: Gen4BattleMon = m.mon(m.attacker)
	for time: int in a[0] * 2 + 1:
		await m.wait(a[1] + 1)
		mon.hidden = not mon.hidden if time < a[0] * 2 else false


static func move_x(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `MoveBattlerX`.
	await m.ticked
	await _move(m, a[2], Vector2i(a[1], 0), a[0], true)


static func move_x_now(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `MoveBattlerX2`.
	await _move(m, a[2], Vector2i(a[1], 0), a[0])


static func move(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `MoveBattler`.
	await _move(m, a[3], Vector2i(a[1], -a[2] if m.view.contest else a[2]), a[0])


static func _move(m: Gen4MoveAnimation, target: int, by: Vector2i, steps: int, late: bool = false) -> void:
	var battler: int = m.target(target)
	if battler < 0:
		return
	var mon: Gen4BattleMon = m.mon(battler)
	var path: Gen4MoveMotion = Gen4MoveMotion.line(mon.centre, mon.centre + by * m.way(battler), steps)
	await m.follow(path, func() -> void: _put(mon, path, by), not late)
	await m.ticked


static func _put(mon: Gen4BattleMon, path: Gen4MoveMotion, by: Vector2i) -> void:
	mon.centre.x = path.x
	if by.y != 0:
		mon.centre.y = path.y


static func grow_trembling(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `ShakeAndScaleAttacker`.
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var from: int = mon.centre.y
	await tremble(m, mon, a[0], a[2])
	await m.wait(a[4] + 1)
	await unbend(m, mon, [[a[0], a[1], a[0], a[1], a[3]]], from)


static func tremble(m: Gen4MoveAnimation, mon: Gen4BattleMon, size: int, steps: int) -> void: ## Until it is of that size.
	var from: int = mon.centre.y
	var shaking: Gen4MoveMotion = Gen4MoveMotion.shake(Vector2i(TREMBLE[0], 0), 0, TREMBLE[1])
	var path: Gen4MoveMotion = Gen4MoveMotion.swell(Vector2i(100, 100), Vector2i(size, size), steps)
	await m.follow(path, func() -> void:
		shaking.update()
		mon.centre.x += shaking.x
		stand(mon, path, from, mon.picture_y))


static func unbend(m: Gen4MoveAnimation, mon: Gen4BattleMon, rows: Array, from: int) -> void: ## Through [param rows] and back to its own shape.
	await squeeze(m, mon, rows, false, from, mon.picture_y)
	await m.ticked
	mon.stretch = Vector2i(Gen4BattleMon.WHOLE, Gen4BattleMon.WHOLE)
	mon.centre.y = from
	await m.ticked


static func revolve(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `RevolveBattler`.
	var mon: Gen4BattleMon = m.one(a[0])
	if mon == null:
		return
	var path: Gen4MoveMotion = Gen4MoveMotion.oval(a[1], a[2])
	path.shrink(2)
	await _go_round(m, mon, path)


static func revolve_once(m: Gen4MoveAnimation, mon: Gen4BattleMon, steps: int, mirrored: bool) -> void:
	var path: Gen4MoveMotion = Gen4MoveMotion.oval(1, steps)
	if mirrored:
		path.mirror()
	await _go_round(m, mon, path)


static func submission(m: Gen4MoveAnimation, a: PackedInt32Array) -> void:
	var path: Gen4MoveMotion = Gen4MoveMotion.oval(a[0], a[1])
	if a[2] in [Gen4MoveAnimation.Target.ATTACKER, Gen4MoveAnimation.Target.FRIEND]:
		path.mirror()
	await _go_round(m, m.mon(maxi(m.target(a[2]), 0)), path)
	m.mon(maxi(m.target(a[2]), 0)).turn.z = 0.0


static func _go_round(m: Gen4MoveAnimation, mon: Gen4BattleMon, path: Gen4MoveMotion) -> void:
	var from: Vector2i = mon.centre
	await m.follow(path, func() -> void: mon.centre = from + Vector2i(path.x, path.y + RISE))
	mon.centre = from


static func leave(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `MoveBattlerOffScreen`.
	await _slide(m, a[0], a[1], false)


static func leave_or_come(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `MoveBattlerOnOrOffScreen`.
	await _slide(m, a[1], a[2], a[0] != 0)


static func _slide(m: Gen4MoveAnimation, target: int, steps: int, comes: bool) -> void:
	var battler: int = m.target(target)
	if battler < 0 or not m.has(battler):
		return
	var mon: Gen4BattleMon = m.mon(battler)
	var away: int = WIDTH + SIDE if m.theirs(battler) else -SIDE
	var path: Gen4MoveMotion = Gen4MoveMotion.line(Vector2i(away if comes else mon.centre.x, 0), Vector2i(m.home(battler).x if comes else away, 0), steps)
	await m.follow(path, func() -> void: mon.centre.x = path.x)
	await m.ticked


static func to_place(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `MoveBattlerToDefaultPos`.
	var battler: int = m.target(a[0])
	if battler >= 0:
		m.mon(battler).centre = m.home(battler) + Vector2i(0, m.mon(battler).picture_y)


static func rotate(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `RotateMon`: there and back about a corner.
	var battler: int = m.attacker if a[3] & 1 != 0 else m.defender
	var mon: Gen4BattleMon = m.mon(battler)
	var way: int = m.way(battler)
	mon.pivot = Vector2i(a[4], a[5]) if a[3] == 1 else Vector2i(HALF.x * (-way if a[3] == 2 else way), HALF.y)
	var path: Gen4MoveMotion = Gen4MoveMotion.value(a[0], a[1], a[2], way)
	await m.follow(path, func() -> void: mon.turn.z = radians(path.x))
	path = Gen4MoveMotion.value(path.x, a[0], a[2])
	await m.follow(path, func() -> void: mon.turn.z = radians(path.x))
	await m.ticked
	mon.pivot = Vector2i.ZERO
	mon.turn.z = 0.0


static func radians(of: int) -> float:
	return (of & Gen4MoveMotion.TURN - 1) * TAU / Gen4MoveMotion.TURN


static func show_part(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `BattlerPartialDraw`: into the ground, out of it, or drawn from the feet up.
	var mon: Gen4BattleMon = m.one(a[0])
	if mon == null:
		return
	var whole: int = PICTURE - mon.picture_y
	if a[5] != 0:
		await _draw(m, mon, whole, a[3], a[4])
	else:
		await _sink(m, mon, whole, a[3], a[4])
	mon.actor.part = Rect2i()


static func _draw(m: Gen4MoveAnimation, mon: Gen4BattleMon, whole: int, by: int, every: int) -> void:
	var from: int = whole
	mon.actor.part = Rect2i(0, from, PICTURE, 0)
	while from >= 0:
		await m.wait(maxi(every, 1))
		from -= maxi(by, 1)
		mon.actor.part = Rect2i(0, maxi(from, 0), PICTURE, whole - from)
	await m.ticked


static func _sink(m: Gen4MoveAnimation, mon: Gen4BattleMon, whole: int, by: int, every: int) -> void:
	var home: int = mon.centre.y
	var seen: int = whole if by > 0 else 0
	if by <= 0:
		mon.centre.y += whole
	mon.actor.part = Rect2i(0, 0, PICTURE, seen)
	while by != 0 and seen >= 0 and seen <= whole:
		await m.wait(maxi(every, 1))
		mon.centre.y += by
		seen -= by
		mon.actor.part = Rect2i(0, 0, PICTURE, clampi(seen, 0, whole))
	await m.ticked
	mon.centre.y = home
