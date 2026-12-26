class_name Gen4MoveEffectGround
extends RefCounted

## The effects any move may use on what is behind the battlers (`script_funcs_3.c`): the battlefield
## coloured, shaken or grey, and pictures that roll over it.

const ROWS: Array[Vector2i] = [Vector2i(0, 8), Vector2i(8, 1), Vector2i(9, 1)] ## Of colours: the battlefield's, a battler's, and a picture's.
const LOW: int = 84 ## How far down a picture begins.
const ENDS := Vector2i(-412, 512)
const STEP: int = 2
const GONE := Vector2i(0, 31)
const SWAY: Array[int] = [160, 1, 32, 200] ## Lines, degrees for each, pixels, and hundredths of a line each step.


static func fade(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `FadeBg`.
	var rows: Vector2i = ROWS[clampi(a[0], 0, 2)]
	m.ground.fade(rows.x, m.ground.field_rows if a[0] == 0 else rows.y, a[1], a[2], a[3], Gen4Palette.colour_of(a[4]))
	await m.once_not(m.ground.fading)


static func grey(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `SetBgGrayscale`.
	m.ground.grey(a[0] != 0)


static func shake(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `ShakeBg`; nothing between two swings is not shown.
	for time: int in a[4] + 1:
		var layer: Gen4Layer = m.ground.behind() if a[5] == 0 else m.ground.over
		var path: Gen4MoveMotion = Gen4MoveMotion.shake(Vector2i(a[0], a[1]), a[2], a[3])
		await m.follow(path, func() -> void:
			if is_instance_valid(layer) and path.at() != Vector2i.ZERO:
				layer.scroll = path.at())
		if is_instance_valid(layer):
			layer.scroll = Vector2i.ZERO
	await m.ticked


static func roll(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `ScrollCustomBg`.
	await _roll(m, a, GONE, Vector3i(a[6] - STEP, 9, 29), Vector2i(a[6], 7))


static func roll_mud(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `MuddyWater`.
	await _roll(m, a, Vector2i(0, 16), Vector3i(16, 4, 16), Vector2i(16, 4))


## A picture on background 2 that comes, rolls until it is through, and goes. Its weight and that of what
## is under it go from [param parts] past [param limits], the last for the way out, to [param full].
static func _roll(m: Gen4MoveAnimation, a: PackedInt32Array, parts: Vector2i, limits: Vector3i, full: Vector2i) -> void:
	var foe: bool = m.theirs(m.attacker)
	var way: int = -1 if foe and a[5] != 0 else 1
	var at: Vector2i = Vector2i(a[1], a[2] + LOW) * way
	var by: Vector2i = Vector2i(-a[3] if m.view.contest else a[3], a[4]) * way
	var layer: Gen4Layer = m.ground.show_over()
	m.ground.load_picture(layer, a[0], foe)
	layer.scroll = at
	m.mix(parts.x, parts.y, true)
	var stage: int = 0
	var through: bool = false
	var wait: int = 0
	while true:
		await m.ticked
		if stage == 0:
			var more := Vector2i(int(parts.x < limits.x), int(parts.y > limits.y))
			parts = parts + Vector2i(more.x, -more.y) * STEP if more != Vector2i.ZERO else full
			stage = 1 if more == Vector2i.ZERO else 0
			m.remix(parts.x, parts.y)
		elif stage == 1:
			stage = 2 if through else 1
		elif stage == 2:
			var more := Vector2i(int(parts.x > STEP), int(parts.y < limits.z))
			parts = parts + Vector2i(-more.x, more.y) * STEP if more != Vector2i.ZERO else GONE
			stage = 3 if more == Vector2i.ZERO else 2
			m.remix(parts.x, parts.y)
		else:
			break
		through = through or by.y > 0 and at.y >= ENDS.y or by.y < 0 and at.y <= ENDS.x
		at += by
		wait += 1
		if wait > a[7] + 1:
			wait = 0
			by = Vector2i(mini(by.x + 1, 0), mini(by.y + 1, 0))
		layer.scroll = at
	m.ground.clear_over()


static func sway(m: Gen4MoveAnimation, a: PackedInt32Array) -> void: ## `ScrollSwitchedBg`: the picture in waves.
	var waves := Gen4MoveWaves.new(0, SWAY[0], SWAY[1], SWAY[2], SWAY[3])
	await m.ticked
	for step: int in maxi(a[0], 1):
		if m.ground.back != null:
			Gen4MoveGround.bend(m.ground.back, waves.step(Gen4MoveWaves.none()))
		await m.ticked
	if m.ground.back != null:
		Gen4MoveGround.bend(m.ground.back, Gen4MoveWaves.none())
