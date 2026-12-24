class_name Gen3RouletteHelper
extends RefCounted # What frees a stuck ball: Shroomish, whose fall throws it up, or Taillow, who carries it off.

const MON_ANIMS: Array = [[[0, 6], [16, 6], [32, 6], [48, 6], [32, 6], [64, 6], [Gen3SpriteAnim.JUMP, 2]]]
const GLIDE: Array = [[80, 10]]
const SLOW: Array = [[80, 20], [96, 20], [Gen3SpriteAnim.JUMP, 0]]
const FAST: Array = [[80, 10], [96, 10], [Gen3SpriteAnim.JUMP, 0]]
const BIRD_ANIMS: Array = [GLIDE, GLIDE, SLOW, SLOW, FAST, FAST] # The odd ones face right.
const SHADOW_ANIMS: Array = [[[4, 0]]]
const BALL_SHADOW_ANIMS: Array = [[[0, 0]]]
const SHRINK: Array = [[[256, 256, 0, 0], [-2, 0, 0, 15], [-1, -2, 0, 15], [-1, -5, 0, 24], [Gen3AffineAnim.END, 0]]] # `sAffineAnim_TaillowShadow`.
const MON_X: int = 36
const FALL: int = 60
const SHAKE: Array[int] = [-1, 0, 1, 0]
const DIP: Array[int] = [0, 0, -1, -1, -1, -1, -2, -2] # Taillow's last frames before it has the ball.
const FADE_END: int = 19
const COUNT: int = 1
const STRENGTH: int = 2
const SPAN: int = 3
const STAGE: int = 7
const SE_FALL: int = 43
const SE_QUAKE: int = 214
const SE_WINGS: int = 94

var parts: Array[Gen3RoulettePart] = []
var mon: Gen3RoulettePart
var shadow: Gen3RoulettePart
var ball_shadow: Gen3RoulettePart
var bird: bool
var left: bool
var fade: int = 0 # The shadow's row of `sShroomishShadowAlphas`.
var _rates: Dictionary
var _timer: int = 0


func _init(board: Gen3RouletteBoard, ball: Gen3RoulettePart, by_air: bool) -> void:
	bird = by_air
	left = ball.data[Gen3RouletteWheel.LEFT] != 0
	_rates = board.rates
	var steps: int = ball.data[Gen3RouletteWheel.STEPS]
	if bird:
		_make_bird()
		ball.data[Gen3RouletteWheel.STEPS] = (steps - 2) * board.wide + int(_rates["bird_delay"]) + Gen3RouletteWheel.LIFT
	else:
		_make_mon()
	for part: Gen3RoulettePart in parts:
		part.data[STRENGTH] = steps - 2
		part.data[SPAN] = ball.data[Gen3RouletteWheel.STEPS] - Gen3RouletteWheel.LIFT if bird else steps * board.wide + board.narrow - 1


func _make_mon() -> void: # `CreateShroomishSprite`.
	mon = Gen3RoulettePart.new(MON_ANIMS, Vector2i(MON_X, -12))
	ball_shadow = Gen3RoulettePart.new(BALL_SHADOW_ANIMS, Vector2i(116, 112 if left else 44))
	shadow = Gen3RoulettePart.new(SHADOW_ANIMS, Vector2i(MON_X, 140))
	shadow.act = &"_await_fall"
	parts = [mon, ball_shadow, shadow]
	for part: Gen3RoulettePart in parts:
		part.anim.paused = true


func _make_bird() -> void: # `CreateTaillowSprite`.
	var from := Vector2i(-16 if left else 256, 84)
	mon = Gen3RoulettePart.new(BIRD_ANIMS, from)
	mon.anim.start(int(left))
	shadow = Gen3RoulettePart.new(SHADOW_ANIMS, from)
	shadow.affine = Gen3AffineAnim.new()
	shadow.affine.anims = SHRINK
	shadow.affine.paused = true
	parts = [mon, shadow]
	for part: Gen3RoulettePart in parts:
		part.act = &"_await_flight"
		part.shown = true


func step(wheel: Gen3RouletteWheel, ball: Gen3RoulettePart) -> void:
	var angle: int = ball.data[Gen3RouletteWheel.ANGLE]
	for part: Gen3RoulettePart in parts:
		if part.act != &"" and not part.gone:
			call(part.act, part, wheel, angle)
		part.animate()
	parts = parts.filter(func(part: Gen3RoulettePart) -> bool: return not part.gone)


func _darken() -> void:
	fade = (_timer - 1) / 2
	_timer = mini(_timer + 1, FADE_END)


func _await_fall(part: Gen3RoulettePart, wheel: Gen3RouletteWheel, angle: int) -> void: # `SpriteCB_Shroomish`: the shadow first, then what casts it.
	var falls: bool = part.data[STAGE] != 0
	if falls:
		_darken()
	if angle != int(_rates["mon_drop" if falls else "mon_start"]) + (180 if left else 0):
		return
	if falls:
		mon.act = &"_fall"
		mon.shown = true
		part.act = &""
		part.data[STAGE] = 0
	else:
		part.shown = true
		part.data[STAGE] = 1
		wheel.sound(SE_FALL)
		_timer = 1
		fade = 0


func _fall(part: Gen3RoulettePart, wheel: Gen3RouletteWheel, _angle: int) -> void:
	part.data[COUNT] += 1
	var time: int = part.data[COUNT]
	part.by.y = int(Gen3RouletteWheel.f32(Gen3RouletteWheel.f32(time * Gen3RouletteWheel.f32(0.039)) * time))
	_darken()
	if time <= FALL:
		return
	part.data[COUNT] = 0
	part.act = &"_leave"
	shadow.data[COUNT] = -2
	shadow.act = &"_leave"
	ball_shadow.shown = true
	ball_shadow.act = &"_quake"
	wheel.sound(SE_QUAKE)


func _quake(part: Gen3RoulettePart, wheel: Gen3RouletteWheel, _angle: int) -> void: # `SpriteCB_ShroomishShakeScreen`, on the shadow of the ball in the air.
	part.data[COUNT] += 1
	if part.data[COUNT] > part.data[SPAN]:
		wheel.offset.y = 0
		mon.anim.paused = false
		part.gone = true
		return
	if part.data[COUNT] & 1 != 0:
		wheel.offset.y = SHAKE[part.data[STAGE]] * (part.data[STRENGTH] / 2 + 1)
		part.data[STAGE] = (part.data[STAGE] + 1) % SHAKE.size()
	part.shown = not part.shown


func _leave(part: Gen3RoulettePart, wheel: Gen3RouletteWheel, _angle: int) -> void: # `SpriteCB_ShroomishExit`.
	part.data[COUNT] += 1
	if part.data[COUNT] <= part.data[SPAN]:
		return
	part.at.x -= 2
	if part.at.x < -16:
		wheel.freed = true
		part.gone = true


func _await_flight(_part: Gen3RoulettePart, wheel: Gen3RouletteWheel, angle: int) -> void: # `SpriteCB_Taillow`.
	if angle != (int(_rates["bird_left"]) + 270 if left else int(_rates["bird_right"]) + 90):
		return
	mon.data[COUNT] = 46 if left else 52
	mon.act = &"_fly_in"
	shadow.data[COUNT] = mon.data[COUNT]
	shadow.act = &"_follow"
	wheel.sound(SE_FALL)


func _fly_in(part: Gen3RoulettePart, wheel: Gen3RouletteWheel, _angle: int) -> void:
	part.data[COUNT] -= 1
	var count: int = part.data[COUNT]
	var way: int = 2 if left else -2
	if count >= DIP.size() - 1:
		part.at.x += way
		wheel.pan_sounds(-((Gen3RouletteWheel.CENTER.x - part.at.x) / 2))
	elif count >= 0:
		part.at += Vector2i(way, DIP[DIP.size() - 1 - count])
	else:
		wheel.sound(SE_WINGS)
		wheel.cry(Gen3RouletteWheel.TAILLOW, -Gen3RouletteWheel.PAN if left else Gen3RouletteWheel.PAN)
		part.anim.start(int(left) + 2)
		part.data[COUNT] = Gen3RouletteWheel.LIFT
		part.act = &"_lift"


func _lift(part: Gen3RoulettePart, wheel: Gen3RouletteWheel, _angle: int) -> void: # `SpriteCB_Taillow_PickUpBall`.
	if part.data[COUNT] >= 0:
		part.data[COUNT] -= 1
		part.at.y -= 1
		if part.data[COUNT] == 0 and part.anim.cmd_index == 1:
			part.by.y += 1
	elif part.data[SPAN] >= 0:
		part.data[SPAN] -= 1
		if part.anim.delay == 0:
			part.by.y += 1 if part.anim.cmd_index == 1 else -1
	else:
		wheel.sound(SE_FALL)
		part.anim.start(int(left) + 4)
		part.act = &"_fly_off"
		shadow.affine.paused = false


func _fly_off(part: Gen3RoulettePart, wheel: Gen3RouletteWheel, _angle: int) -> void:
	if part.at.y > -16:
		part.at.y -= 1
		return
	wheel.sounds.append({"kind": "stop", "id": SE_WINGS})
	part.gone = true
	shadow.gone = true


func _follow(part: Gen3RoulettePart, _wheel: Gen3RouletteWheel, _angle: int) -> void: # `SpriteCB_TaillowShadow_FlyIn`.
	part.data[COUNT] -= 1
	if part.data[COUNT] < -1:
		part.act = &"_flicker"
		return
	part.at.x += 2 if left else -2
	part.shown = not part.shown


func _flicker(part: Gen3RoulettePart, _wheel: Gen3RouletteWheel, _angle: int) -> void:
	part.shown = not part.shown
