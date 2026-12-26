class_name Gen4MoveEffectThings
extends RefCounted

## Sprites that single moves throw, drop or lead about (`BattleAnimSpriteFunc_*`). Each begins with the one
## its script made, and ends by taking it away.

const FULL: int = 16
const FIELD: int = 3 ## Priorities: behind the battlers' own, and with them.
const BEHIND: int = 2
const WITH: int = 1
const THREADS: Array[Vector2i] = [Vector2i(8, 2), Vector2i(13, 1), Vector2i(18, 3)] ## When each thread begins to flicker, and how fast.
const THREAD_STEPS: int = 45
const THREAD_TOP: int = 32
const THREAD_GAP: int = 4
const THREAD_SIZE := Vector4i(100, 60, 100, 10)
const THREAD_MIX := Vector2i(15, 0)
const SPEAR_TURNS: Array[Vector2i] = [Vector2i(20, 130), Vector2i(90, 130)]
const SPEAR_STEPS: int = 10
const CRACK_Y: Array[int] = [32, 126]
const BAG_ITEM: Array = [Vector2i(-30, 160), Vector2i(112, 112), 21, 64]
const HAND_LOW: int = 12
const HAND_WAY: Array[int] = [5, 5, 5, 5, 4, 4, 4, 3, 3, 3, 0, -3, -3, -3, -4, -4, -4, -5, -5, -5, -5, -5, -5, -5, -5, -4, -4, -4, -3, -3, -3, 0, 3, 3, 3, 4, 4, 4, 5, 5, 5, 5] ## Nothing is where it goes behind, or comes back.
const HAND_PIVOT := Vector2i(-8, 16)
const HAND_WAGS: Array[Vector3i] = [Vector3i(0, 20, 4), Vector3i(20, -20, 4), Vector3i(-20, 20, 4), Vector3i(20, -20, 4), Vector3i(-20, 20, 4), Vector3i(20, 0, 2)]
const CUPS: Array[Vector2i] = [Vector2i(100, 106), Vector2i(180, 91)]
const HALL_CUPS: Array[Vector2i] = [Vector2i(160, 106), Vector2i(80, 91)] ## In a contest.
const HALL_CRACK := Vector2i(72, 32)
const HALL_WAVE := Vector3i(179, 120, 2)
const CUP_WAIT: int = 29
const CUP_WAYS: Array[int] = [1, -1, 1, 1, 1]
const CUP_STEPS: int = 10
const CUP_REACH: int = 40
const CUP_SHAPES: Array = [[100, 100, 100, 70, 8], [100, 100, 70, 120, 3], [100, 100, 120, 100, 3]]
const SPOON_LIGHT: int = 31
const SPOON_GAP: int = 8
const SPOON_REACH := Vector2i(-32, -8)
const SPOON_WAY: Array = [[Vector2i(90, 90), Vector2i(280, 270), 19], [Vector2i(280, 280), Vector2i(380, 180), 10]] ## Degrees from and to, and steps.
const VINES: int = 4
const VINE_GAP: int = 4
const VINE_PLACES: Array[int] = [16, 10] ## The lowest one's height under a middle, and how much higher each other is.
const VINE_SHAKE: Array[int] = [4, 1, 1]
const VINE_SIZES: Array[Vector2i] = [Vector2i(10, 8), Vector2i(8, 10), Vector2i(10, 8), Vector2i(8, 10)]
const VINE_STEPS: int = 8
const BONE_THROW := Vector3i(-16, 4, 2) ## How far its thrower leans, and steps there and back.
const BONE_CATCH := Vector3i(-32, 4, 4)
const BONE_ARC: Array[int] = [10, 32]
const BALL_STEPS: int = 8
const FLAMES: int = 6
const FLAME_STEPS: int = 48
const FLAME_REACH := Vector2i(50, 10)
const FLAME_WAVES: int = 5
const FLAME_LIGHT: int = 10
const CLAWS: Array[Vector2i] = [Vector2i(-32, 0), Vector2i(-32, 32), Vector2i(32, 0), Vector2i(32, 32)]
const CLAW_GAP: int = 10
const CLAW_STEPS: int = 40
const ROOTS: Array[Vector2i] = [Vector2i(-32, 0), Vector2i(40, 4), Vector2i(32, 0), Vector2i(-40, 4)]
const ROOT_Y: Array[int] = [140, 84] ## The player's, then the foe's.
const ROOT_RANKS: Array[int] = [10, 18]
const ROOT_WAIT: int = 20
const ROOT_GLOWS: Array[int] = [50, 60, 70, 80, 90, 100]
const ROOT_GLOW: int = 14
const ROOTS_END: int = 110
const ROOT_LIGHT: int = 15
const WAVES_AT: Array[Vector3i] = [Vector3i(76, 120, 2), Vector3i(144, 64, 1)] ## Where the wave under a player's Pokémon and a foe's is, and its priority.
const WAVE_SHAPES: Array = [[100, 60, 5, 150, 12], [60, 150, 150, 10, 12]]
const WAVE_LIGHT := Vector2i(31, 4)
const WAVE_WAIT: int = 4
const PLANTS: int = 8
const PLANT_WAIT: int = 32
const PLANT_END: int = 160
const POPS: Array = [[Vector2i(24, -16), 5], [Vector2i(-24, -24), 2]] ## Where, and how long until the next.


static func play_through(m: Gen4MoveAnimation, sprite: Gen4MoveSprite) -> void: ## Its animation, once.
	await m.ticked
	while sprite.playing:
		sprite.advance(1.0)
		await m.ticked
	m.drop(sprite)


static func beside(m: Gen4MoveAnimation, a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## `OffsetAndAnimate`.
	sprite.centre += Vector2i(a[0], a[1])
	await play_through(m, sprite)


static func fissure(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void:
	var side: int = int(not m.theirs(m.defender))
	sprite.centre = Vector2i(m.home(m.defender).x, CRACK_Y[side]) if not m.view.contest else HALL_CRACK
	sprite.play(side)
	sprite.rank(Gen4MoveAnimation.COPY_RANK, FIELD)
	await play_through(m, sprite)


static func threads(m: Gen4MoveAnimation, a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## `StringShot`.
	var those: Array[Gen4MoveSprite] = m.more(sprite, mini(a[0], THREADS.size()))
	m.mix(THREAD_MIX.x, THREAD_MIX.y)
	var side: int = int(m.theirs(m.defender)) if not m.view.contest else m.type_of(m.defender)
	for index: int in those.size():
		those[index].centre = Vector2i(Gen4BattleMon.ENDS[side], Gen4BattleMon.PLACES[side].y + THREAD_TOP - index * THREAD_GAP)
		those[index].clear = true
	for step: int in THREAD_STEPS:
		await m.ticked
		for index: int in those.size():
			var since: int = step + 1 - THREADS[index].x
			those[index].away = since < 0 or (since + 1) / THREADS[index].y & 1 == 0
			those[index].advance(1.0)
	for one: Gen4MoveSprite in those:
		one.away = false
	await m.ticked
	var path: Gen4MoveMotion = Gen4MoveMotion.swell(Vector2i(THREAD_SIZE.x, 100), Vector2i(THREAD_SIZE.y, 100), THREAD_SIZE.w)
	await m.follow(path, func() -> void:
		for one: Gen4MoveSprite in those:
			one.stretch = path.at()
			one.advance(1.0))
	await m.wait(THREAD_STEPS - 1)
	await m.lead_mix(THREAD_MIX.y, THREAD_MIX.x)
	await m.ticked
	m.drop_all(those)


static func spear(m: Gen4MoveAnimation, a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## `IcicleSpear`: in an arc, turning.
	var way: int = m.way(m.attacker)
	var path: Gen4MoveMotion = Gen4MoveMotion.arc(m.mon(m.attacker).centre, m.mon(m.defender).centre + Vector2i(a[0], a[1]) * way, a[2], a[3])
	if m.types() in [[4, 2], [5, 3]]:
		way = -way
	var turns: Vector2i = SPEAR_TURNS[0 if way > 0 else 1]
	var turn: Gen4MoveMotion = Gen4MoveMotion.value(Gen4MoveMotion.angle(turns.x) * way, Gen4MoveMotion.angle(turns.y) * way, SPEAR_STEPS)
	sprite.turn = turn.x
	path.update()
	sprite.centre = path.at()
	sprite.advance(1.0)
	await m.follow(path, func() -> void:
		sprite.centre = path.at()
		turn.update()
		sprite.turn = turn.x
		sprite.advance(1.0))
	m.drop(sprite)


static func escape_item(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void:
	var path: Gen4MoveMotion = Gen4MoveMotion.arc(BAG_ITEM[0], BAG_ITEM[1], BAG_ITEM[2], BAG_ITEM[3])
	sprite.centre = BAG_ITEM[0]
	sprite.rank(Gen4MoveAnimation.COPY_RANK, FIELD)
	await m.ticked
	sprite.advance(1.0)
	await m.follow(path, func() -> void:
		sprite.centre = path.at()
		sprite.advance(1.0))
	sprite.advance(1.0)
	await m.ticked
	while sprite.playing:
		sprite.advance(1.0)
		await m.ticked
	sprite.clear = true
	m.mix(16, 0)
	await m.lead_mix(0, 16)
	await m.ticked
	m.drop(sprite)


static func follow_me(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## A hand goes round its battler, then wags.
	sprite.centre = m.home(m.defender) + Vector2i(0, HAND_LOW)
	sprite.play(int(m.theirs(m.attacker)))
	sprite.rank(Gen4MoveAnimation.COPY_RANK, WITH)
	for by: int in HAND_WAY:
		await m.ticked
		if by == 0:
			sprite.rank(Gen4MoveAnimation.COPY_RANK, FIELD if sprite.plane == WITH else WITH)
		sprite.centre.x += by
		sprite.advance(1.0)
	await m.ticked
	sprite.pivot = HAND_PIVOT
	for wag: Vector3i in HAND_WAGS:
		var path: Gen4MoveMotion = Gen4MoveMotion.value(Gen4MoveMotion.angle(wag.x), Gen4MoveMotion.angle(wag.y), wag.z)
		await m.follow(path, func() -> void:
			sprite.turn = path.x
			sprite.advance(1.0))
		sprite.advance(1.0)
	await m.wait(2)
	m.drop(sprite)


static func swagger(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## Anger pops up on both sides of a head.
	var from: Vector2i = m.mon(m.defender).centre
	sprite.away = true
	await m.ticked
	for pop: Array in POPS:
		sprite.away = false
		sprite.centre = from + Vector2i(pop[0].x * m.way(m.attacker), pop[0].y)
		for size: Vector3i in [Vector3i(10, 14, 4), Vector3i(14, 12, 2)]:
			var path: Gen4MoveMotion = Gen4MoveMotion.swell(Vector2i(size.x, size.x), Vector2i(size.y, size.y), size.z, 10)
			await m.follow(path, func() -> void: sprite.stretch = path.at())
		sprite.away = true
		await m.wait(pop[1])
	m.drop(sprite)


static func trick(m: Gen4MoveAnimation, a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## Two cups change places.
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var those: Array[Gen4MoveSprite] = m.more(sprite, mini(a[0], CUPS.size()))
	m.mix(0, 16)
	for index: int in those.size():
		those[index].clear = true
		those[index].centre = CUPS[index] if not m.view.contest else HALL_CUPS[index]
		_order_cup(those[index])
	await Gen4MoveEffectMons.squeeze(m, mon, CUP_SHAPES, true, mon.centre.y, mon.picture_y)
	await m.wait(CUP_WAIT)
	m.remix(16, 0)
	await m.wait(1)
	if those.size() == CUPS.size():
		for way: int in CUP_WAYS:
			await _change_places(m, those, way)
	await m.lead_mix(0, 16, 2)
	await m.ticked
	m.drop_all(those)


static func _change_places(m: Gen4MoveAnimation, those: Array[Gen4MoveSprite], way: int) -> void:
	await m.ticked
	var paths: Array[Gen4MoveMotion] = []
	for index: int in 2:
		paths.append(Gen4MoveMotion.arc(those[index].centre, those[1 - index].centre, CUP_STEPS, CUP_REACH * way * (1 if index == 0 else -1)))
	await m.follow(paths[0], func() -> void:
		paths[1].update()
		for index: int in 2:
			those[index].centre = paths[index].at()
			_order_cup(those[index])
			those[index].advance(1.0))


static func _order_cup(one: Gen4MoveSprite) -> void:
	one.rank(Gen4MoveAnimation.COPY_RANK, WITH if one.centre.y < 80 or one.centre.x > 128 else BEHIND)


static func kinesis(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## A spoon appears, swings with two images after it, bends and goes.
	var from: Vector2i = m.home(m.attacker)
	var paths: Array[Gen4MoveMotion] = _spoon_way(m)
	var images: Array[Gen4MoveSprite] = m.more(sprite, 3)
	m.mix(0, SPOON_LIGHT)
	for image: Gen4MoveSprite in images:
		image.centre = from
		image.clear = true
		image.away = image != sprite
	await m.ticked
	paths[0].update()
	sprite.centre = from + paths[0].at()
	await m.lead_mix(SPOON_LIGHT, 0)
	sprite.clear = false
	await m.ticked
	m.remix(SPOON_LIGHT, SPOON_LIGHT)
	_swing_spoon(m, sprite, paths, from)
	await m.wait(SPOON_GAP)
	_swing_spoon(m, images[1], _spoon_way(m), from)
	await m.wait(SPOON_GAP)
	await _swing_spoon(m, images[2], _spoon_way(m), from)
	await m.ticked
	while sprite.playing:
		sprite.advance(1.0)
		await m.ticked
	sprite.clear = true
	m.remix(SPOON_LIGHT, 0)
	await m.lead_mix(0, SPOON_LIGHT)
	await m.ticked
	m.drop_all(images)


static func _spoon_way(m: Gen4MoveAnimation) -> Array[Gen4MoveMotion]:
	var out: Array[Gen4MoveMotion] = []
	for part: Array in SPOON_WAY:
		out.append(Gen4MoveMotion.round_about(part[0], part[1], SPOON_REACH * Vector2i(m.way(m.attacker), 1), part[2]))
	return out


static func _swing_spoon(m: Gen4MoveAnimation, one: Gen4MoveSprite, paths: Array[Gen4MoveMotion], from: Vector2i) -> void:
	var image: bool = one.away
	if image:
		await m.ticked
		one.away = false
	for path: Gen4MoveMotion in paths:
		await m.follow(path, func() -> void: one.centre = from + path.at(), image and path == paths[0])
	await m.ticked
	one.away = image


static func constrict(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## Vines close round the defender one after the other, then tighten.
	var mon: Gen4BattleMon = m.mon(m.defender)
	var from: Vector2i = mon.centre
	var those: Array[Gen4MoveSprite] = m.more(sprite, VINES)
	for index: int in VINES:
		those[index].centre = from + Vector2i(0, VINE_PLACES[0] - index * VINE_PLACES[1])
		those[index].rank(Gen4MoveAnimation.COPY_RANK, WITH)
		those[index].flip_x = index & 1 != 0
		those[index].away = true
	await m.ticked
	for one: Gen4MoveSprite in those:
		await m.wait(VINE_GAP)
		one.away = false
		one.speed = Gen4Sprite.SPEED
	var shaking: Gen4MoveMotion = Gen4MoveMotion.shake(Vector2i(VINE_SHAKE[0], 0), VINE_SHAKE[1], VINE_SHAKE[2])
	await m.follow(shaking, func() -> void: mon.centre = from + shaking.at())
	for size: Vector2i in VINE_SIZES:
		var path: Gen4MoveMotion = Gen4MoveMotion.swell(Vector2i(size.x, 10), Vector2i(size.y, 10), VINE_STEPS, 10)
		await m.follow(path, func() -> void:
			for one: Gen4MoveSprite in those:
				one.stretch.x = path.x)
	await m.ticked
	mon.centre = from
	m.drop_all(those)


static func bonemerang(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void:
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var ends: Array[Vector2i] = [mon.centre, m.mon(m.defender).centre]
	sprite.speed = Gen4Sprite.SPEED
	sprite.rank(Gen4MoveAnimation.COPY_RANK, WITH)
	await _lean(m, mon, BONE_THROW)
	for way: int in 2:
		var path: Gen4MoveMotion = Gen4MoveMotion.arc(ends[way], ends[1 - way], BONE_ARC[0], BONE_ARC[1] * (1 if way == 0 else -1))
		await m.follow(path, func() -> void: sprite.centre = path.at())
	sprite.away = true
	await _lean(m, mon, BONE_CATCH)
	await m.ticked
	m.drop(sprite)


static func _lean(m: Gen4MoveAnimation, mon: Gen4BattleMon, how: Vector3i) -> void: ## So far, in so many steps, and back.
	var from: Vector2i = mon.centre
	var far := Vector2i(how.x * m.way(m.attacker), 0)
	for path: Gen4MoveMotion in [Gen4MoveMotion.line(Vector2i.ZERO, far, how.y), Gen4MoveMotion.line(far, Vector2i.ZERO, how.z)]:
		await m.follow(path, func() -> void: mon.centre = from + path.at())
	mon.centre = from


static func baton_pass(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## The attacker goes into a ball, which leaves up the screen.
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var to: Vector2i = m.home(m.attacker)
	mon.hidden = false
	sprite.centre = to
	sprite.rank(Gen4MoveAnimation.COPY_RANK, WITH)
	await m.ticked
	sprite.speed = Gen4Sprite.SPEED
	await m.once_not(func() -> bool: return sprite.playing)
	var path: Gen4MoveMotion = Gen4MoveMotion.line(mon.centre, to, BALL_STEPS)
	var size: Gen4MoveMotion = Gen4MoveMotion.swell(Vector2i(10, 10), Vector2i.ZERO, BALL_STEPS, 10)
	await m.follow(size, func() -> void:
		path.update()
		mon.centre = path.at()
		mon.stretch = size.at())
	mon.hidden = true
	mon.stretch = Vector2i(Gen4BattleMon.WHOLE, Gen4BattleMon.WHOLE)
	sprite.play(1)
	sprite.speed = 1.0
	await m.once_not(func() -> bool: return sprite.playing)
	var rise: Gen4MoveMotion = Gen4MoveMotion.line(to, Vector2i(to.x, 0), BALL_STEPS)
	await m.follow(rise, func() -> void: sprite.centre = rise.at())
	await m.ticked
	m.drop(sprite)


static func grudge(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## Flames go round the attacker, up and down.
	var from: Vector2i = m.mon(m.attacker).centre
	var way: int = m.way(m.attacker)
	var those: Array[Gen4MoveSprite] = m.more(sprite, FLAMES)
	for one: Gen4MoveSprite in those:
		one.clear = true
		one.speed = Gen4Sprite.SPEED
	await m.ticked
	m.mix(0, FULL)
	for step: int in FLAME_STEPS + 3:
		if step > 0:
			await m.ticked
		var light: int = clampi(mini(step * FULL / FLAME_LIGHT, (FLAME_STEPS + 2 - step) * FULL / FLAME_LIGHT), 0, FULL)
		m.remix(light, FULL - light)
		for index: int in FLAMES:
			var angle: int = Gen4MoveMotion.angle(360) / FLAMES * index + Gen4MoveMotion.angle(180) / FLAME_STEPS * mini(step + 1, FLAME_STEPS) * way & Gen4MoveMotion.TURN - 1
			var wave: int = angle * FLAME_WAVES & Gen4MoveMotion.TURN - 1
			those[index].centre = from + Vector2i(Gen4MoveMotion.sine(angle) * FLAME_REACH.x >> 12, Gen4MoveMotion.sine(wave) * FLAME_REACH.y * way >> 12)
			those[index].rank(Gen4MoveAnimation.COPY_RANK, WITH if angle >= Gen4MoveMotion.angle(90) and angle <= Gen4MoveMotion.angle(269) else BEHIND)
	await m.ticked
	m.drop_all(those)


static func metal_claw(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## Two claws from the left, then two from the right.
	var those: Array[Gen4MoveSprite] = m.more(sprite, CLAWS.size())
	for index: int in CLAWS.size():
		those[index].centre += CLAWS[index]
		those[index].flip_x = index < 2
	for step: int in CLAW_STEPS:
		await m.ticked
		for index: int in CLAWS.size():
			if index < 2 or step >= CLAW_GAP:
				those[index].advance(1.0)
	m.drop_all(those)


static func ingrain(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## Roots grow round the attacker, glow three times and fade.
	var those: Array[Gen4MoveSprite] = m.more(sprite, ROOTS.size())
	var since := PackedInt32Array()
	var foe: int = int(m.theirs(m.attacker))
	for index: int in ROOTS.size():
		since.append(0 if index == 0 else randi() % ROOTS.size() + index * ROOT_WAIT / ROOTS.size())
		those[index].centre = Vector2i(m.mon(m.attacker).centre.x, ROOT_Y[foe]) + ROOTS[index]
		those[index].flip_x = index in [1, 2]
		those[index].rank(ROOT_RANKS[(index & 1) ^ foe])
	while since[0] < ROOTS_END:
		await m.ticked
		for index: int in ROOTS.size():
			since[index] += 1
			if since[index] >= ROOT_WAIT:
				those[index].advance(1.0)
		var glow: int = ROOT_GLOWS.find(since[0])
		if glow >= 0:
			m.tint(sprite, 0, 2, ROOT_GLOW * (glow & 1), ROOT_GLOW * (1 - (glow & 1)), Color.WHITE)
	for one: Gen4MoveSprite in those:
		one.clear = true
	m.mix(ROOT_LIGHT - 1, 1)
	await m.lead_mix(0, ROOT_LIGHT)
	m.drop_all(those)


static func frenzy_plant(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## Roots break out along the way to the defender.
	var those: Array[Gen4MoveSprite] = m.more(sprite, PLANTS)
	var path: Gen4MoveMotion = Gen4MoveMotion.line(m.mon(m.attacker).centre, m.mon(m.defender).centre, (PLANTS + 2) * 2)
	var foe: bool = m.theirs(m.attacker)
	if foe:
		path.update()
		path.update()
	for index: int in PLANTS:
		path.update()
		path.update()
		those[index].centre = path.at()
		those[index].flip_x = index & 1 != 0
		if not m.view.contest:
			those[index].rank(PLANTS - index, FIELD if (index < PLANTS / 2) != foe else WITH)
	for step: int in PLANT_END - 4:
		await m.ticked
		for index: int in PLANTS:
			var age: int = (PLANTS - index) * 4 + step + 1
			those[index].away = age >= PLANT_END
			if age >= PLANT_WAIT and age < PLANT_END:
				those[index].advance(1.0)
	m.drop_all(those)


static func surf(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## The wave the attacker rides on: it rises, then breaks.
	var foe: int = int(m.theirs(m.attacker))
	var wave: Gen4MoveSprite = m.sprites.get(foe)
	if wave == null:
		return
	if m.sprites.has(1 - foe):
		m.sprites[1 - foe].away = true
	wave.play(foe)
	var spot: Vector3i = HALL_WAVE if m.view.contest else WAVES_AT[foe]
	wave.flip_x = m.view.contest
	wave.rank(Gen4MoveAnimation.COPY_RANK, spot.z)
	wave.clear = true
	m.mix(0, WAVE_LIGHT.x)
	for part: int in WAVE_SHAPES.size():
		var row: Array = WAVE_SHAPES[part]
		var path: Gen4MoveMotion = Gen4MoveMotion.swell(Vector2i(row[0], row[2]), Vector2i(row[1], row[3]), row[4])
		var ends := Vector2i(WAVE_LIGHT.x, WAVE_LIGHT.y) if part == 0 else Vector2i(0, WAVE_LIGHT.x)
		wave.centre = Vector2i(spot.x, spot.y + Gen4MoveMotion.sunk(FULL, path.y))
		await m.follow(path, func() -> void:
			wave.stretch = path.at()
			wave.centre.y = spot.y + Gen4MoveMotion.sunk(FULL, path.y)
			m.remix(int(move_toward(m.weights.x, ends.x, 1)), int(move_toward(m.weights.y, ends.y, 1))))
		if part == 0:
			await m.wait(WAVE_WAIT)
	await m.ticked
	for slot: int in 2:
		if m.sprites.has(slot):
			m.drop(m.sprites[slot])
			m.sprites.erase(slot)
