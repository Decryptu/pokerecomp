class_name Gen4MoveEffectCopies
extends RefCounted

## The effects any move may use on copies of the battlers (`script_funcs_3.c`), which can be seen through,
## stand in front of particles and break into squares.

const FULL: int = 16
const NEAR: int = 10
const FAR: int = 20
const NO_ORDER: int = 0xFF
const SHOWN_FOR: int = 3
const PRIORITIES: Dictionary = {0: 0, 1: 1, 2: 3, 3: 1} ## `BattleAnimSystem_GetBgPriority`.
const LARGEST_SQUARES: int = 15
const PITS: Array[Rect2i] = [Rect2i(0, 160, 128, 32), Rect2i(128, 86, 128, 106)] ## What Dark Void swallows: under the player's side, and under the foe's.
const PULLS: Array[Vector3i] = [Vector3i(5, 7, 4), Vector3i(10, 12, 4), Vector3i(15, 17, 4), Vector3i(22, 24, 8)] ## From when it may sink a bit, when it must, and how far.
const SINKS_AFTER: Array[int] = [35, 5]
const SINKS: int = 4
const LOWEST: int = 130
const MOST_PULLS: int = 20


static func grow(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `ScalePokemonSprite`.
	var of: Gen4BattleMon = m.mon(m.attacker if a[0] == 0 else m.defender)
	var copy: Gen4MoveSprite = m.copies.get(a[7])
	if copy == null:
		return
	var from: int = of.centre.y - of.lift
	copy.rank(Gen4MoveAnimation.COPY_RANK, 1)
	copy.clear = true
	m.mix(a[1], FULL - a[1])
	var small := Vector2i(a[2], a[2])
	var large := Vector2i(a[3], a[3])
	for time: int in maxi(a[5], 1):
		await m.ticked
		copy.stretch = small * Gen4MoveMotion.WHOLE / a[4]
		for path: Gen4MoveMotion in [Gen4MoveMotion.swell(small, large, a[6] >> 16 & 0xFFFF, a[4]), Gen4MoveMotion.swell(large, small, a[6] & 0xFFFF, a[4])]:
			await m.follow(path, func() -> void:
				Gen4MoveEffectMons.stand(copy, path, from, of.picture_y))
			await m.ticked


static func dissolve(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `AlphaFadePokemonSprite`.
	for slot: int in 4:
		if a[0] & 1 << slot != 0 and m.copies.has(slot):
			m.copies[slot].clear = true
	m.mix(a[1], a[3])
	await m.dissolve(Vector2i(a[1], a[2]), Vector2i(a[3], a[4]), a[5])


static func tint(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `FadePokemonSprite`.
	var those: Array[Gen4MoveSprite] = m.copies_of(a[0])
	if not those.is_empty():
		await m.tint(those[0], a[1], a[2], a[3], a[4], Gen4Palette.colour_of(a[5]))


static func break_up(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `PixelatePokemonSprite`: into larger and larger squares, or back.
	var copy: Gen4MoveSprite = m.copies.get(a[0])
	if copy == null:
		return
	copy.away = false
	var by: int = a[1] if a[1] != 0 else 1
	var size: int = a[2]
	var last: int = 0 if by < 0 else LARGEST_SQUARES
	while size != last:
		size = Gen4MoveMotion.toward(size, last, by)
		copy.grain = size + 1
		await m.ticked


static func show(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `RenderPokemonSprites`.
	for slot: int in m.copies:
		m.copies[slot].rank(FAR if slot in [0, 3] else NEAR)
	await m.wait(a[0] if a[0] != 0 else SHOWN_FOR)


static func order(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `SetPokemonSpritePriority`: in front of or behind others for a while, then gone.
	var copy: Gen4MoveSprite = m.copies.get(a[0])
	if copy == null:
		return
	if not m.view.pairs and a[4] in [2, 3]:
		copy.away = true
		return
	var over: int = PRIORITIES.get(a[2], copy.plane)
	var type: int = m.type_of(m.attacker if a[4] in [0, 2] else m.defender)
	if a[3] == NO_ORDER:
		copy.rank(Gen4MoveAnimation.COPY_RANK, over)
	elif m.view.pairs:
		copy.rank(NEAR if (type in [3, 4]) == (a[4] < 2) else FAR, over)
	else:
		copy.rank(a[3], over)
	if a[5] != 0:
		await _sink(m, copy, a[1], PITS[1 if a[6] != 0 else 0])
	else:
		await m.wait(maxi(a[1], 1))
	copy.away = true


static func _sink(m: Gen4MoveAnimation, copy: Gen4MoveSprite, steps: int, pit: Rect2i) -> void: ## `SetPokemonSpritePriorityContext_DoDarkVoidEffects`: pulled down bit by bit.
	copy.hole = pit
	var after: int = SINKS_AFTER[0] + randi() % SINKS_AFTER[1]
	var done: int = 0
	for step: int in maxi(steps, 1):
		await m.ticked
		var by: int = SINKS if step > after else 0
		for index: int in PULLS.size():
			if step >= PULLS[index].x and step <= PULLS[index].y and done == index and (step == PULLS[index].y or randi() & 1 != 0):
				by = PULLS[index].z
		if by == 0:
			continue
		copy.centre.y += by
		done += 1
		if step > after and (copy.centre.y > LOWEST or done > MOST_PULLS):
			copy.away = true
