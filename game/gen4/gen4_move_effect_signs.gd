class_name Gen4MoveEffectSigns
extends RefCounted

## Sprites that single moves show rather than throw: hands, eyes, faces, sights and words. Each begins with
## the one its script made, and ends by taking it away.

const WITH: int = 1 ## The battlers' own priority.
const FULL: int = 16
const MOST: int = 15
const STRONG := Vector2i(31, 26) ## Both more than whole: the sprite is added to what is under it.
const FINGER_FROM := Vector2i(40, 0)
const FINGER_PIVOT := Vector2i(-12, 12)
const FINGER_ENDS: Array[Vector2i] = [Vector2i(359, 320), Vector2i(0, 40)]
const FINGER_WAGS: int = 6
const FINGER_STEPS: Array[int] = [8, 4] ## To grow, and to wag once.
const FACE_FROM := Vector2i(32, 0)
const FACE_RISE: Array[int] = [-24, 8]
const FACE_SIZE := Vector3i(5, 12, 32)
const FACE_FADE: Array = [Vector2i(16, 0), Vector2i(14, 16), 8]
const LOOM := Vector3i(10, 15, 12) ## Tenths of the height of who makes the face, and steps.
const GLASS_WAYS: Array[Vector2i] = [Vector2i(40, 40), Vector2i(0, -80), Vector2i(-80, 80), Vector2i(0, -80), Vector2i(80, 80), Vector2i(-40, -40)]
const GLASS_STEPS: Array[int] = [8, 5] ## Of a way, and until it is taken.
const GLASS_GLOW: int = 10
const SIGHT_WAYS: Array[Vector2i] = [Vector2i(80, 80), Vector2i(0, -80), Vector2i(-80, 80), Vector2i(40, -40)]
const SIGHT_STEPS: Array[int] = [4, 2]
const SIGHT_WAITS: Array[int] = [16, 9]
const SIGHT_FLASH: Array = [[0, 16, 14, 16], [16, 0, 2, 0]] ## The ground's colours, then the battlers'.
const SIGHT_BLINKS: int = 4
const SIGHT_BLINK: int = 5
const EYE_FRAME: int = 4
const EYE_LIGHT := Vector2i(16, 10)
const EYE_WAIT: int = 30
const EYE_FLASH: int = 8
const BUBBLES: int = 6
const BUBBLE_REACH: int = 48
const BUBBLE_START: float = 55.0
const BUBBLE_GAPS: Array[int] = [9, 1]
const TAUNTING: Array = [[100, 90, 100, 80, 2], [90, 110, 80, 150, 2], [110, 100, 150, 100, 2]]
const TAUNT_AT := Vector2i(128, 80)
const TAUNT_STEPS: int = 45
const HANDS: Array = [[80, 50, 0, true], [180, 50, 0, false], [80, 100, 1, false], [180, 100, 1, true], [80, 75, 2, false], [180, 75, 3, false]] ## Where, which sequence, and whether turned round.
const CLAPS: Array = [[0, 3, 120, 136, 5], [1, 2, 120, 136, 5], [4, 5, 120, 136, 5], [4, 5, 88, 168, 3]] ## Two hands, how far they go and how fast.
const CLAP_Y: int = 80
const PAWS: int = 12
const PAW_PLACES: Array[Vector2i] = [Vector2i(40, 30), Vector2i(93, 30), Vector2i(146, 30), Vector2i(40, 80), Vector2i(93, 80), Vector2i(146, 80)]
const PAW_SPREAD := Vector2i(53, 50)
const PAW_ENDS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(128, 0), Vector2i(256, 0), Vector2i(0, 170), Vector2i(128, 170), Vector2i(256, 170)]
const PAW_SIZE: Array[int] = [100, 130, 3]
const PAW_WAIT: int = 31


static func metronome(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## A finger grows, wags and shrinks.
	var way: int = m.way(m.attacker)
	sprite.centre = m.home(m.attacker) + FINGER_FROM * way
	sprite.pivot = FINGER_PIVOT * Vector2i(way, 1)
	sprite.play(int(m.theirs(m.attacker)))
	sprite.rank(Gen4MoveAnimation.COPY_RANK, WITH)
	await _swell(m, sprite, Vector3i(1, 10, FINGER_STEPS[0]))
	var ends: Vector2i = FINGER_ENDS[int(m.theirs(m.attacker))]
	var from: int = Gen4MoveMotion.angle(ends.x)
	var to: int = Gen4MoveMotion.angle(ends.y)
	for wag: int in FINGER_WAGS:
		var path: Gen4MoveMotion = Gen4MoveMotion.value(from, to, FINGER_STEPS[1])
		await m.follow(path, func() -> void: sprite.turn = path.x)
		to = from
		from = path.x
	await _swell(m, sprite, Vector3i(10, 1, FINGER_STEPS[0]))
	await m.ticked
	m.drop(sprite)


static func _swell(m: Gen4MoveAnimation, sprite: Gen4MoveSprite, how: Vector3i) -> void: ## Tenths from and to, and steps.
	var path: Gen4MoveMotion = Gen4MoveMotion.swell(Vector2i(how.x, how.x), Vector2i(how.y, how.y), how.z, 10)
	await m.follow(path, func() -> void: sprite.stretch = path.at())


static func scary_face(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void:
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var from: Vector2i = mon.centre + FACE_FROM * m.way(m.attacker)
	sprite.clear = true
	sprite.speed = Gen4Sprite.SPEED
	sprite.rank(Gen4MoveAnimation.COPY_RANK, WITH)
	sprite.centre = from
	m.mix(STRONG.x, STRONG.y)
	_loom(m, mon)
	_swell(m, sprite, FACE_SIZE)
	var path: Gen4MoveMotion = Gen4MoveMotion.line(Vector2i.ZERO, Vector2i(0, FACE_RISE[int(m.theirs(m.attacker))]), FACE_SIZE.z)
	await m.follow(path, func() -> void: sprite.centre = from + path.at())
	await m.dissolve(FACE_FADE[0], FACE_FADE[1], FACE_FADE[2])
	sprite.away = true
	await m.ticked
	m.drop(sprite)


static func _loom(m: Gen4MoveAnimation, mon: Gen4BattleMon) -> void:
	for size: Vector2i in [Vector2i(LOOM.x, LOOM.y), Vector2i(LOOM.y, LOOM.x)]:
		var path: Gen4MoveMotion = Gen4MoveMotion.swell(Vector2i(10, size.x), Vector2i(10, size.y), LOOM.z, 10)
		await m.follow(path, func() -> void: mon.stretch.y = path.y)
	mon.stretch.y = Gen4BattleMon.WHOLE


static func _roam(m: Gen4MoveAnimation, sprite: Gen4MoveSprite, ways: Array[Vector2i], steps: Array[int]) -> void:
	for way: Vector2i in ways:
		await m.wait(steps[1])
		var from: Vector2i = sprite.centre
		var path: Gen4MoveMotion = Gen4MoveMotion.line(Vector2i.ZERO, way, steps[0])
		await m.follow(path, func() -> void: sprite.centre = from + path.at())


static func foresight(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## A glass looks the defender over.
	var mon: Gen4BattleMon = m.mon(m.defender)
	sprite.rank(Gen4MoveAnimation.COPY_RANK, WITH)
	await _roam(m, sprite, GLASS_WAYS, GLASS_STEPS)
	sprite.clear = true
	m.mix(FULL, 0)
	m.dissolve(Vector2i(FULL, 0), Vector2i(0, FULL), FULL)
	for ends: Vector2i in [Vector2i(0, GLASS_GLOW), Vector2i(GLASS_GLOW, 0)]:
		mon.fade(ends.x, ends.y, 0, Color.WHITE)
		await m.once_not(mon.fading)
	await m.ticked
	m.drop(sprite)


static func lock_on(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void:
	sprite.centre -= SIGHT_WAYS[0] / 2
	sprite.clear = true
	sprite.rank(Gen4MoveAnimation.COPY_RANK, WITH)
	m.mix(STRONG.x, STRONG.y)
	await m.wait(SIGHT_WAITS[0])
	await _roam(m, sprite, SIGHT_WAYS, SIGHT_STEPS)
	sprite.play(1)
	sprite.speed = Gen4Sprite.SPEED
	await m.wait(SIGHT_WAITS[1])
	for ends: Array in SIGHT_FLASH:
		m.ground.fade(0, m.ground.field_rows, -8, ends[0], ends[1], Color.WHITE)
		for mon: Gen4BattleMon in m.mons(Gen4MoveAnimation.Target.ALL):
			mon.fade(ends[2], ends[3], 0, Color.WHITE)
		await m.once_not(m.ground.fading)
	for blink: int in SIGHT_BLINKS:
		await m.wait(SIGHT_BLINK)
		sprite.away = blink & 1 == 0
	await m.wait(SIGHT_BLINK + 1)
	m.drop(sprite)


static func mean_look(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## An eye beats, smaller each time, then opens in a flash.
	sprite.clear = true
	sprite.rank(Gen4MoveAnimation.COPY_RANK, WITH)
	sprite.set_frame(EYE_FRAME)
	var beat := Vector3i(1500, 1000, 400)
	for time: int in 4:
		m.mix(EYE_LIGHT.x, 0)
		m.dissolve(EYE_LIGHT, Vector2i(FULL - EYE_LIGHT.x, FULL - EYE_LIGHT.y), beat.z / 100 * 2)
		for part: int in 4:
			await _swell(m, sprite, Vector3i(beat.x / 100, beat.y / 100, beat.z / 100) if part & 1 == 0 else Vector3i(beat.y / 100, beat.x / 100, beat.z / 100))
		await m.ticked
		beat -= beat / 3
	sprite.play(0, true)
	sprite.speed = Gen4Sprite.SPEED
	sprite.stretch = Vector2i(Gen4MoveMotion.WHOLE, Gen4MoveMotion.WHOLE)
	m.dissolve(Vector2i(0, FULL), Vector2i(FULL, 0), 4)
	await _open(m, sprite)
	m.mix(FULL, 0)
	await m.dissolve(Vector2i(FULL, 0), Vector2i(0, FULL), EYE_FLASH)
	await m.ticked
	m.drop(sprite)


static func _open(m: Gen4MoveAnimation, sprite: Gen4MoveSprite) -> void: ## Until its sequence is over; the flash waits a while, and is waited for once it has begun.
	var step: int = 0
	var lit: int = 0
	while sprite.playing or lit > 0 and lit < EYE_FLASH * 2:
		await m.ticked
		step += 1
		if step > EYE_WAIT and lit < EYE_FLASH * 2 and (sprite.playing or lit > 0):
			lit += 1
			_whiten(m, (EYE_FLASH - absi(EYE_FLASH - lit)) * FULL / EYE_FLASH)


static func _whiten(m: Gen4MoveAnimation, level: int) -> void: ## All but the sprites (`BrightnessController_StartTransition`).
	m.ground.blend(0, Gen4MoveGround.BACK_ROW + 1, Color.WHITE, level)
	for mon: Gen4BattleMon in m.mons(Gen4MoveAnimation.Target.ALL):
		mon.fade(level, level, 0, Color.WHITE)


static func torment(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## Words all round the attacker, one after the other, then all at once.
	var mon: Gen4BattleMon = m.mon(m.attacker)
	var from: Vector2i = mon.centre
	var those: Array[Gen4MoveSprite] = m.more(sprite, BUBBLES)
	for index: int in BUBBLES:
		var angle: int = Gen4MoveMotion.angle(90) / (BUBBLES / 2) * (index / 2)
		var at := Vector2i(Gen4MoveMotion.cosine(angle), Gen4MoveMotion.sine(angle)) * BUBBLE_REACH / Gen4MoveMotion.ONE
		those[index].centre = from + Vector2i(at.x if index & 1 == 0 else -at.x, -at.y)
		those[index].flip_x = index & 1 == 0
		those[index].away = true
		those[index].rank(Gen4MoveAnimation.COPY_RANK, WITH)
	for index: int in BUBBLES:
		await m.ticked
		_speak(those[index])
		await Gen4MoveEffectMons.squeeze(m, mon, TAUNTING, false, from.y, mon.picture_y)
		mon.stretch = Vector2i(Gen4BattleMon.WHOLE, Gen4BattleMon.WHOLE)
		while those[index].playing:
			await m.ticked
		those[index].play(1)
		await m.wait(BUBBLE_GAPS[0 if index < 2 else 1])
	await m.ticked
	for one: Gen4MoveSprite in those:
		_speak(one)
	await m.once_not(func() -> bool: return those[-1].playing)
	await m.ticked
	m.drop_all(those)


static func _speak(one: Gen4MoveSprite) -> void:
	one.away = false
	one.speed = Gen4Sprite.SPEED
	one.play(0, true)
	one.advance(BUBBLE_START)


static func taunt(m: Gen4MoveAnimation, a: PackedInt32Array, sprite: Gen4MoveSprite) -> void:
	var those: Array[Gen4MoveSprite] = m.more(sprite, maxi(a[0], 1))
	sprite.play(int(m.theirs(m.attacker)))
	sprite.centre = TAUNT_AT
	m.mix(0, MOST)
	for one: Gen4MoveSprite in those:
		one.clear = true
		one.flip_x = m.view.contest
		one.speed = 1.0
	m.lead_mix(MOST, 0)
	await m.wait(TAUNT_STEPS)
	await m.lead_mix(0, MOST)
	await m.ticked
	m.drop_all(those)


static func helping_hand(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## Three pairs of hands clap.
	var those: Array[Gen4MoveSprite] = m.more(sprite, HANDS.size())
	m.mix(0, MOST)
	for index: int in HANDS.size():
		those[index].centre = Vector2i(HANDS[index][0], HANDS[index][1])
		those[index].play(HANDS[index][2])
		those[index].flip_x = HANDS[index][3] != m.view.contest
		those[index].clear = true
		those[index].speed = Gen4Sprite.SPEED + 1.0
		those[index].away = index not in [0, 3]
	await m.lead_mix(MOST, 0)
	for index: int in CLAPS.size():
		await m.ticked
		await _clap(m, those[CLAPS[index][0]], those[CLAPS[index][1]], CLAPS[index], index < CLAPS.size() - 1)
	for one: Gen4MoveSprite in those:
		one.speed = Gen4Sprite.SPEED
	await m.lead_mix(0, MOST)
	await m.ticked
	m.drop_all(those)


static func _clap(m: Gen4MoveAnimation, left: Gen4MoveSprite, right: Gen4MoveSprite, how: Array, goes: bool) -> void:
	left.away = false
	right.away = false
	var paths: Array[Gen4MoveMotion] = [Gen4MoveMotion.line(left.centre, Vector2i(how[2], CLAP_Y), how[4]), Gen4MoveMotion.line(right.centre, Vector2i(how[3], CLAP_Y), how[4])]
	await m.follow(paths[0], func() -> void:
		paths[1].update()
		left.centre = paths[0].at()
		right.centre = paths[1].at())
	left.away = goes
	right.away = goes


static func assist(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## Paws pop up all over and run off.
	var those: Array[Gen4MoveSprite] = m.more(sprite, PAWS)
	var states := PackedInt32Array()
	states.resize(PAWS)
	var shared: Array[PackedInt32Array] = [states]
	for index: int in PAWS:
		those[index].centre = PAW_PLACES[index % PAW_PLACES.size()] + Vector2i(randi() % PAW_SPREAD.x, randi() % PAW_SPREAD.y)
		those[index].away = true
		those[index].speed = 1.0
		_pop_up(m, those[index], index, shared)
	while shared[0].count(2) < PAWS:
		await m.ticked
	await m.ticked
	m.drop_all(those)


static func _pop_up(m: Gen4MoveAnimation, paw: Gen4MoveSprite, index: int, states: Array[PackedInt32Array]) -> void: ## One of [method assist]'s; its state is 1 once it is there, 2 once it is gone.
	await m.wait(randi() % 10 + index + 3)
	paw.away = false
	for size: Vector2i in [Vector2i(PAW_SIZE[0], PAW_SIZE[1]), Vector2i(PAW_SIZE[1], PAW_SIZE[0])]:
		var path: Gen4MoveMotion = Gen4MoveMotion.swell(Vector2i(size.x, size.x), Vector2i(size.y, size.y), PAW_SIZE[2])
		await m.follow(path, func() -> void: paw.stretch = path.at())
	await m.ticked
	states[0][index] = 1
	for step: int in PAW_WAIT:
		await m.ticked
		if states[0].count(0) == 0:
			break
	await m.ticked
	var way: Gen4MoveMotion = Gen4MoveMotion.line(paw.centre, PAW_ENDS[randi() % PAW_ENDS.size()], 10 + randi() % 10)
	await m.follow(way, func() -> void: paw.centre = way.at())
	paw.away = true
	states[0][index] = 2


static func fake_out(m: Gen4MoveAnimation, _a: PackedInt32Array, sprite: Gen4MoveSprite) -> void: ## Hands clap in front of the defender.
	sprite.clear = true
	sprite.speed = Gen4Sprite.SPEED
	await m.ticked
	m.mix(0, FULL)
	await m.dissolve(Vector2i(0, FULL), Vector2i(FULL, 0), FULL / 2)
	await m.once_not(func() -> bool: return sprite.playing)
	await m.dissolve(Vector2i(FULL, 0), Vector2i(0, FULL), FULL / 2)
	await m.ticked
	m.drop(sprite)
