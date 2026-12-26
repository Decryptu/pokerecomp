class_name Gen4MoveEffectImages
extends RefCounted

## What single moves do with images of the battlers beside or instead of them: faint, small or many.

const TEAM_WEIGHTS := Vector2i(8, 6)
const TEAM_REACH: int = 32
const TEAM_STEPS: Array[int] = [7, 10] ## Of the near images and of the far ones, fewer each time.
const TEAM_TIMES: int = 9
const TEAM_LIGHT: Array[int] = [128, 196] ## Of 256.
const TEAM_GONE := Vector2i(0, 15)
const NEAR: int = 10
const FAR: int = 20
const SMALL_WEIGHTS := Vector2i(12, 6)
const SMALLER: Array = [[100, 5, 100, 5, 5]]
const LARGER: Array = [[5, 100, 5, 100, 5]]
const SMALL_WAITS: Array[int] = [2, 7, 13]
const SMALL_TIMES: int = 3
const DREAM_WAY := Vector2i(-20, 20)
const DREAM_STEPS: int = 20
const RUSH_STEPS: Array[int] = [8, 10] ## A round of the battler, and of an image.
const RUSH_IMAGES: int = 2
const DAZE_WEIGHTS := Vector2i(28, 15)
const DAZE_SHAKE: Array[int] = [2, 1, 6]
const DAZE: Array = [[10, 12, 10, 15, 7], [12, 10, 15, 10, 4]]
const DAZE_JITTER: int = 26
const SHADE: Array[int] = [14, 10, 8, 33] ## Sizes in tenths, steps, and the wait before it shrinks.
const SHADE_LIGHT: int = 31
const SHADE_SHAKE: Array[int] = [4, 1, 4]
const FULL: int = 16
const FAINT_ROUND := Vector2i(2, 16)
const FAINT_STEPS: int = 32
const FAINT_WAIT: int = 17
const RELIC: Array[Vector2i] = [Vector2i(0, 8), Vector2i(16, 8)] ## The weights of what Memento shows.
const RELIC_STEPS: int = 8
const RELIC_SHAPES: Array = [[10, 10, 10, 20, 8], [10, 1, 20, 20, 4], [2, 10, 20, 10, 8]] ## Up, thin, and down again over the defender.
const RELIC_CUT: int = 7
const RELIC_WAIT: int = 3
const RELIC_DROP: int = 64
const PUNCH_REACH: int = 48
const PUNCH_STEPS: Array = [[3, 6, 8], [3, 6, 9]] ## The attacker's and its two images', out and back.
const PUNCH_LIGHT: int = 196
const ROLE_FROM: int = -32
const ROLE_LIGHT: int = 15
const ROLE_SHAPE: Array[int] = [51, 4] ## Of 256, how much flatter it is each step.
const MIMIC: Array[int] = [10, 20, 10]
const MIMIC_RANKS: Array = [[60, 70, 50], [30, 50, 70]]


static func double_team(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## `DoubleTeam`: two images to each side, and back.
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var from: int = mon.centre.x
	m.mix(TEAM_WEIGHTS.x, TEAM_WEIGHTS.y)
	for slot: int in m.copies:
		if slot < 4:
			var far: int = (slot >> 1) ^ int(m.theirs(m.attacker))
			var copy: Gen4MoveSprite = m.copies[slot]
			copy.clear = true
			copy.rank(FAR if far == 1 else NEAR, 1)
			copy.recolour(Gen4MoveGround.greyed(copy.plain, TEAM_LIGHT[far]))
			copy.centre = Vector2i(from, mon.centre.y - mon.lift)
	for time: int in TEAM_TIMES:
		var paths: Array[Gen4MoveMotion] = []
		for index: int in 2:
			var ends := Vector2i(0, TEAM_REACH) if time & 1 == 0 else Vector2i(TEAM_REACH, 0)
			paths.append(Gen4MoveMotion.line(Vector2i(ends.x, 0), Vector2i(ends.y, 0), TEAM_STEPS[index] - (time + 1) / 2))
		await m.follow(paths[1], func() -> void:
			paths[0].update()
			for slot: int in m.copies:
				if slot < 4:
					m.copies[slot].centre.x = from + paths[slot >> 1].x * (1 if slot & 1 == 0 else -1))
	await m.lead_mix(TEAM_GONE.x, TEAM_GONE.y)
	await m.ticked


static func minimize(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## Three images shrink one after the other, three times, then grow together.
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var from: int = mon.centre.y - mon.lift
	var those: Array[Gen4MoveSprite] = []
	m.mix(SMALL_WEIGHTS.x, SMALL_WEIGHTS.y)
	for slot: int in SMALL_WAITS.size():
		if m.copies.has(slot):
			those.append(m.copies[slot])
			those[slot].clear = true
			those[slot].rank(slot + 1)
	if those.size() < SMALL_WAITS.size():
		return
	for time: int in SMALL_TIMES:
		await m.ticked
		mon.actor.solid = 0
		for index: int in those.size():
			if time > 0:
				those[index].centre.y = from
			those[index].stretch = Vector2i(Gen4MoveMotion.WHOLE, Gen4MoveMotion.WHOLE)
		_shrink(m, those[0], SMALL_WAITS[0], from, mon.picture_y)
		_shrink(m, those[1], SMALL_WAITS[1], from, mon.picture_y)
		await _shrink(m, those[2], SMALL_WAITS[2], from, mon.picture_y)
		await m.ticked
	await m.ticked
	for copy: Gen4MoveSprite in those:
		copy.clear = false
	Gen4MoveEffectMons.squeeze(m, those[0], LARGER, false, from, mon.picture_y)
	Gen4MoveEffectMons.squeeze(m, those[1], LARGER, false, from, mon.picture_y)
	await Gen4MoveEffectMons.squeeze(m, those[2], LARGER, false, from, mon.picture_y)
	await m.ticked
	mon.actor.solid = Gen4Actor.FULL


static func _shrink(m: Gen4MoveAnimation, copy: Gen4MoveSprite, wait: int, from: int, height: int) -> void:
	await m.wait(wait)
	await Gen4MoveEffectMons.squeeze(m, copy, SMALLER, false, from, height)


static func nightmare(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## An image leaves its battler and fades.
	var battler: int = m.defender if a[0] == 0 else m.attacker
	var mon: Gen4BattleMon = m.mon(battler)
	var copy: Gen4MoveSprite = m.copies.get(0)
	if copy == null:
		return
	var from: Vector2i = mon.centre - Vector2i(0, mon.lift)
	var path: Gen4MoveMotion = Gen4MoveMotion.line(from, from + DREAM_WAY * m.way(battler), DREAM_STEPS)
	copy.clear = true
	m.mix()
	m.dissolve(Vector2i(31, 0), Vector2i(0, 31), DREAM_STEPS - 5)
	await m.follow(path, func() -> void: copy.centre = path.at())
	await m.ticked


static func quick_attack(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void:
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var from: Vector2i = mon.centre
	var low := Vector2i(0, Gen4MoveEffectMons.RISE)
	var path: Gen4MoveMotion = _round(m, RUSH_STEPS[0])
	var images: Array[Gen4MoveSprite] = m.copies_of((2 << RUSH_IMAGES) - 2)
	for image: Gen4MoveSprite in images:
		image.rank(Gen4MoveAnimation.COPY_RANK, 1)
		image.clear = true
	var trail := Gen4MoveTrail.new(images, _round.bind(m, RUSH_STEPS[1]), from + low - Vector2i(0, mon.lift), 2)
	m.mix()
	while true:
		await m.ticked
		var goes: bool = path.update()
		if goes:
			mon.centre = from + low + path.at()
		if not trail.update() and not goes:
			break
	mon.centre = from


static func _round(m: Gen4MoveAnimation, steps: int) -> Gen4MoveMotion:
	var out: Gen4MoveMotion = Gen4MoveMotion.oval(1, steps)
	if m.theirs(m.attacker):
		out.mirror()
	return out


static func confusion(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## An image trembles over the defender.
	var mon: Gen4BattleMon = m.mon(m.defender)
	var copy: Gen4MoveSprite = m.copies.get(0)
	if copy == null:
		return
	var from: Vector2i = mon.centre
	var shaking: Gen4MoveMotion = Gen4MoveMotion.shake(Vector2i(DAZE_SHAKE[0], 0), DAZE_SHAKE[1], DAZE_SHAKE[2])
	copy.clear = true
	copy.rank(Gen4MoveAnimation.COPY_RANK, 1)
	m.mix(DAZE_WEIGHTS.x, DAZE_WEIGHTS.y)
	var jitter: int = DAZE_JITTER
	for row: Array in DAZE:
		var path: Gen4MoveMotion = Gen4MoveMotion.swell(Vector2i(row[0], row[2]), Vector2i(row[1], row[3]), row[4], 10)
		for step: int in int(row[4]) + 1:
			await m.ticked
			shaking.update()
			path.update()
			mon.centre = from + shaking.at()
			copy.centre = mon.centre - Vector2i(0, mon.lift)
			copy.stretch = path.at() + Vector2i(jitter, 0)
			jitter = -jitter
	mon.centre = from
	await m.ticked


static func shade_rises(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## `NightShadeAttacker`.
	var copy: Gen4MoveSprite = m.copies.get(0)
	if copy == null:
		return
	copy.clear = true
	copy.flip_x = m.view.contest
	copy.stretch = Vector2i(SHADE[0], SHADE[0]) * Gen4MoveMotion.WHOLE / SHADE[1]
	copy.rank(Gen4MoveAnimation.COPY_RANK, 1)
	m.mix(0, SHADE_LIGHT)
	var light: Gen4MoveMotion = Gen4MoveMotion.line(Vector2i.ZERO, Vector2i(FULL, 0), SHADE[2])
	await m.follow(light, func() -> void: m.remix(light.x, SHADE_LIGHT - light.x))
	await m.wait(SHADE[3])
	var path: Gen4MoveMotion = Gen4MoveMotion.swell(Vector2i(SHADE[0], SHADE[0]), Vector2i(SHADE[1], SHADE[1]), SHADE[2], SHADE[1])
	await m.follow(path, func() -> void: copy.stretch = path.at())
	copy.away = true
	await m.ticked


static func shade_strikes(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## `NightShadeDefender`: a partner behind the attacker is shown by its image.
	var mon: Gen4BattleMon = m.mon(m.defender)
	var from: Vector2i = mon.centre
	var copy: Gen4MoveSprite = m.copies.get(1) if m.types() in [[2, 4], [5, 3]] else null
	var shaking: Gen4MoveMotion = Gen4MoveMotion.shake(Vector2i(SHADE_SHAKE[0], 0), SHADE_SHAKE[1], SHADE_SHAKE[2])
	shaking.x += m.way(m.defender)
	if copy != null:
		mon.hidden = mon.hidden or not m.vanished(m.defender)
	for ends: Vector2i in [Vector2i(0, FULL), Vector2i(FULL, 0)]:
		mon.fade(ends.x, ends.y, 0, Color.BLACK)
		if copy != null:
			m.tint(copy, 1, 2, ends.x, ends.y, Color.BLACK)
		while true:
			await m.ticked
			shaking.update()
			mon.centre = from + shaking.at()
			if copy != null:
				copy.centre = mon.centre - Vector2i(0, mon.lift)
			if not mon.fading():
				break
	mon.centre = from
	if copy != null:
		mon.hidden = mon.hidden and m.vanished(m.defender)
		copy.centre = from - Vector2i(0, mon.lift)
	await m.ticked


static func faint_attack(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## Round and gone, then there again.
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var copy: Gen4MoveSprite = m.copies.get(0)
	if copy == null:
		return
	var from: Vector2i = mon.centre + Vector2i(0, Gen4MoveEffectMons.RISE - mon.lift)
	copy.clear = true
	mon.hidden = true
	m.mix(FULL, 0)
	m.dissolve(Vector2i(FULL, 0), Vector2i(0, FULL), FAINT_STEPS)
	var path: Gen4MoveMotion = Gen4MoveMotion.oval(FAINT_ROUND.x, FAINT_ROUND.y)
	if m.theirs(m.attacker):
		path.mirror()
	await m.follow(path, func() -> void: copy.centre = from + path.at())
	await m.wait(FAINT_WAIT)
	await m.dissolve(Vector2i(0, FULL), Vector2i(FULL, 0), FAINT_STEPS)
	mon.hidden = false
	await m.ticked


static func memento(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## The attacker's shade shoots up, and falls on the defender.
	for slot: int in m.copies:
		m.copies[slot].away = true
	if not m.copies.has(0) or not m.copies.has(1):
		return
	await m.ticked
	m.mix(0, FULL)
	await m.dissolve(RELIC[0], RELIC[1], RELIC_STEPS)
	var shade: Gen4MoveSprite = _shade_of(m, 0, m.attacker)
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var from: int = shade.centre.y
	var path: Gen4MoveMotion = _shape(RELIC_SHAPES[0])
	for step: int in RELIC_CUT:
		await m.ticked
		path.update()
		Gen4MoveEffectMons.stand(shade, path, from, mon.picture_y)
	path = _shape(RELIC_SHAPES[1])
	await m.follow(path, func() -> void: Gen4MoveEffectMons.stand(shade, path, from, mon.picture_y))
	shade.away = true
	_show_partner(m, 0, false)
	await m.wait(RELIC_WAIT)
	shade = _shade_of(m, 1, m.defender)
	shade.pivot = Vector2i(0, Gen4BattleMon.HALF)
	path = _shape(RELIC_SHAPES[2])
	shade.stretch = path.at()
	var fall: Gen4MoveMotion = Gen4MoveMotion.line(shade.centre - Vector2i(0, RELIC_DROP), shade.centre, RELIC_STEPS)
	fall.update()
	shade.centre = fall.at()
	for step: int in RELIC_CUT:
		await m.ticked
		fall.update()
		shade.centre = fall.at()
	await m.follow(path, func() -> void: shade.stretch = path.at())
	await m.dissolve(Vector2i(RELIC[0].y, RELIC[0].x), Vector2i(RELIC[1].y, RELIC[1].x), RELIC_STEPS)
	await m.ticked


static func _shape(row: Array) -> Gen4MoveMotion: ## A width and the next, a height and the next, in tenths, and steps.
	return Gen4MoveMotion.line(Vector2i(row[0], row[2]) * Gen4MoveMotion.WHOLE / 10, Vector2i(row[1], row[3]) * Gen4MoveMotion.WHOLE / 10, row[4])


static func _shade_of(m: Gen4MoveAnimation, slot: int, battler: int) -> Gen4MoveSprite:
	var mon: Gen4BattleMon = m.mon(battler)
	var out: Gen4MoveSprite = m.copies[slot]
	out.centre = mon.centre - Vector2i(0, mon.lift)
	out.rank(Gen4MoveAnimation.COPY_RANK, 1)
	out.clear = true
	out.away = false
	out.blend(FULL / 2, Color.BLACK)
	_show_partner(m, slot, m.type_of(battler) in [2, 5])
	return out


static func _show_partner(m: Gen4MoveAnimation, slot: int, on: bool) -> void:
	if m.copies.has(slot + 2):
		m.copies[slot + 2].away = not on


static func shadow_punch(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## To the right for either side.
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var from: Vector2i = mon.centre
	var those: Array = [mon]
	m.mix(FULL / 2, FULL / 2)
	for copy: Gen4MoveSprite in m.copies_of(2 | 4):
		copy.rank(Gen4MoveAnimation.COPY_RANK, 2)
		copy.recolour(Gen4MoveGround.greyed(copy.plain, PUNCH_LIGHT))
		copy.clear = true
		those.append(copy)
	for steps: Array in PUNCH_STEPS:
		var back: bool = steps == PUNCH_STEPS[1]
		var paths: Array[Gen4MoveMotion] = []
		for index: int in those.size():
			var at: Vector2i = from - Vector2i(0, 0 if index == 0 else mon.lift)
			var far: Vector2i = at + Vector2i(PUNCH_REACH, 0)
			paths.append(Gen4MoveMotion.line(far if back else at, at if back else far, steps[index]))
		await m.ticked
		await m.follow(paths[-1], func() -> void:
			for index: int in those.size():
				if index < those.size() - 1:
					paths[index].update()
				those[index].centre = paths[index].at())
	await m.ticked


static func role_play(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void: ## The attacker, dressed up, appears before itself, then is squashed.
	var copy: Gen4MoveSprite = m.copies.get(0)
	var own: Gen4MoveSprite = m.copies.get(1)
	if copy == null or own == null:
		return
	copy.centre = Vector2i(own.centre.x + ROLE_FROM * m.way(m.attacker), m.home(m.attacker).y + m.mon(m.attacker).picture_y)
	copy.rank(0, 2 if m.theirs(m.attacker) else 1)
	copy.away = false
	m.mix(0, ROLE_LIGHT)
	var those: Array[Gen4MoveSprite] = m.copies_of(2 | 8)
	for one: Gen4MoveSprite in those:
		m.tint(one, 0, 1, 0, ROLE_LIGHT, Color.WHITE)
	for step: int in ROLE_LIGHT:
		m.remix(step + 1, ROLE_LIGHT - step - 1)
		await m.ticked
	for step: int in ROLE_SHAPE[1]:
		copy.stretch += Vector2i(ROLE_SHAPE[0], -ROLE_SHAPE[0])
		await m.ticked
	copy.away = true
	await m.ticked
	if those.size() > 1:
		await m.tint(those[1], 0, 1, ROLE_LIGHT, 0, Color.WHITE)
	await m.ticked


static func mimic(m: Gen4MoveAnimation, _a: PackedInt32Array) -> void:
	var mon: Gen4BattleMon = m.mon(m.defender)
	var copy: Gen4MoveSprite = m.copies.get(0)
	if copy == null:
		return
	var ranks: Array = MIMIC_RANKS[int(m.type_of(m.defender) in [3, 4])]
	for slot: int in ranks.size():
		if m.copies.has(slot):
			m.copies[slot].rank(ranks[slot], 1)
	var from: int = mon.centre.y
	var path: Gen4MoveMotion = Gen4MoveMotion.swell(Vector2i(MIMIC[0], MIMIC[0]), Vector2i(MIMIC[1], MIMIC[1]), MIMIC[2], 10)
	await m.follow(path, func() -> void: Gen4MoveEffectMons.stand(copy, path, from, mon.picture_y))
	for one: Gen4MoveSprite in m.copies_of(2 | 4):
		one.away = true
